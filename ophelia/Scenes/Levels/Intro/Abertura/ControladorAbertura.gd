class_name ControladorAbertura
extends Node
## Coordena a cinemática de abertura de Ophelia, de ponta a ponta:
##   voo pela trajetória -> pouso -> caminhada, pulos e lenço pelas plataformas -> chegada ao portal
##   -> estrela acorda -> feixe -> roubo da centelha -> portas abrem -> Ophelia olha para trás e
##   para a frente -> asas somem -> ela entra no portal -> transição para o tutorial.
##
## Cada etapa espera um sinal ou uma condição REAL de conclusão (pouso no chão, portas abertas,
## asas terminaram de sumir...). Os tempos exportados são só pausas dramáticas.
signal abertura_concluida
signal abertura_abortada(motivo: String)
signal etapa_iniciada(nome: String)

@export_group("Componentes")
## Deixe vazio para usar Ophelia (grupo "jogador").
@export var jogador: CharacterBody2D
@export var trajetoria: TrajetoriaVoo
@export var sequenciador: SequenciadorPlataformas
@export var portal: PortalAbertura
@export var efeito: EfeitoRouboCentelha
## Passo final: caminhar até dentro do portal (cruza ZonaEntrada). Fica fora do sequenciador.
@export var ponto_atravessar: PontoCinematica
@export_group("Início")
@export var iniciar_automaticamente: bool = true
@export_range(0.0, 10.0, 0.05) var atraso_inicial: float = 0.3
@export_group("Tempos (segundos)")
## Tempo máximo esperando ela tocar o chão depois do voo.
@export_range(0.5, 20.0, 0.1) var limite_pouso: float = 6.0
@export_range(0.0, 5.0, 0.05) var pausa_apos_pouso: float = 0.7
@export_range(0.0, 5.0, 0.05) var pausa_diante_do_portal: float = 0.9
## Pausa (s) com tudo apagado antes de as portas abrirem.
@export_range(0.0, 5.0, 0.05) var pausa_antes_de_abrir: float = 0.6
@export_range(0.0, 5.0, 0.05) var pausa_apos_abertura: float = 1.0
@export_range(0.0, 5.0, 0.05) var duracao_olhando_para_tras: float = 1.5
@export_range(0.0, 5.0, 0.05) var duracao_olhando_para_frente: float = 0.8
@export_range(0.0, 5.0, 0.05) var pausa_apos_asas_sumirem: float = 0.6
## Tempo (s) parada, já escondida atrás do portal, antes de a cena trocar.
@export_range(0.0, 5.0, 0.05) var pausa_dentro_do_portal: float = 0.5
@export_range(1.0, 30.0, 0.5) var limite_asas_sumirem: float = 6.0

var _asas: Node2D
var _em_andamento: bool = false
var _abortada: bool = false

# Preparar o nó
# ---------------------
# Prepara Ophelia antes do primeiro quadro de física e agenda o início.
func _ready() -> void:

	# Campo vazio: procura Ophelia pelo grupo "jogador"
	if jogador == null:

		jogador = get_tree().get_first_node_in_group("jogador") as CharacterBody2D

	if jogador == null or trajetoria == null or sequenciador == null or portal == null or efeito == null:

		push_error("ControladorAbertura: faltam componentes no Inspetor.")
		return

	process_priority = 100   # depois da câmera: a guia da câmera sempre vence no quadro

	if iniciar_automaticamente:

		_preparar()
		_executar.call_deferred()

# Iniciar
# ---------------------
# Inicia a abertura manualmente (se iniciar_automaticamente estiver desligado).
func iniciar() -> void:

	if _em_andamento:

		return

	_preparar()
	_executar()

# Preparar
# ---------------------
# Assume o controle de Ophelia: entrada real desligada, asas abertas, câmera sem olhar para cima/baixo.
func _preparar() -> void:

	_em_andamento = true
	_abortada = false
	_asas = jogador.find_child("Asas", true, false) as Node2D
	jogador.entrada.habilitada = false
	jogador.bloquear_inatividade = true   # não senta por inatividade durante a cinemática
	jogador.global_position = trajetoria.posicao_inicial_global()

	efeito.configurar(portal, jogador, _asas)
	portal.jogador_entrou_na_zona_de_ativacao.connect(_ao_zona_ativacao, CONNECT_ONE_SHOT)
	sequenciador.sequencia_falhou.connect(_ao_falha)

# Executar a abertura
# ---------------------
# Roda todas as etapas em ordem.
func _executar() -> void:

	await _esperar(atraso_inicial)

	# 1. Voo pela trajetória, 2. pouso
	etapa_iniciada.emit("voo")

	if _abortada or not trajetoria.iniciar(jogador):

		return _abortar("não foi possível iniciar o voo")

	await trajetoria.voo_concluido
	jogador.entrada.habilitada = false   # a transformação em boneca reativa a entrada

	if not await _aguardar_pouso():

		return _abortar("Ophelia não pousou depois do voo (confira a posição final da trajetória e as plataformas)")

	# As asas surgem (efeito original) e ficam abertas durante todo o percurso
	if _asas != null:

		_asas.call("definir_forcar_visivel", true)

	await _esperar(pausa_apos_pouso)

	# 3. Plataformas: caminhar, pular, pular, lenço, pular, pular, chegar ao portal
	etapa_iniciada.emit("plataformas")
	sequenciador.iniciar(jogador)
	await _esperar_sequencia_ou_portal()

	if _abortada:

		return

	# 4-9. Portal: estrela, feixe, roubo da centelha, abertura
	await _etapa_portal()

	if _abortada:

		return

	# 10-11. Reação final e entrada
	await _etapa_final()

# Etapa do portal
# ---------------------
# Estrela desperta, feixe atinge Ophelia, centelha é roubada e absorvida, portas abrem.
func _etapa_portal() -> void:

	etapa_iniciada.emit("portal")
	jogador.velocity.x = 0.0
	await _esperar(pausa_diante_do_portal)
	await portal.ativar_estrela()
	await efeito.disparar_feixe()
	efeito.centelha_chegou.connect(func() -> void: portal.absorver_centelha(), CONNECT_ONE_SHOT)
	await efeito.extrair_centelha()
	await get_tree().create_timer(portal.duracao_pulso_absorcao).timeout
	# Toda a luz (linhas e brilho da estrela) acaba ANTES de as portas começarem a abrir
	efeito.recolher_feixes(portal.duracao_apagar)   # mesma duração do brilho: terminam juntos
	await portal.apagar_estrela()
	await _esperar(pausa_antes_de_abrir)
	await portal.abrir_cinematica()
	await _esperar(pausa_apos_abertura)

# Etapa final
# ---------------------
# Olha para trás, volta a olhar para a frente, recolhe as asas e entra no portal.
func _etapa_final() -> void:

	etapa_iniciada.emit("reacao")
	var olhava_esquerda: bool = jogador.olhando_esquerda
	jogador.olhando_esquerda = not olhava_esquerda
	await _esperar(duracao_olhando_para_tras)
	jogador.olhando_esquerda = olhava_esquerda
	await _esperar(duracao_olhando_para_frente)

	# As asas só somem agora, pelo efeito original de recolhimento
	etapa_iniciada.emit("asas")

	if _asas != null:

		_asas.call("definir_forcar_visivel", false)
		var terminou: Array = [false]
		_asas.connect("transicao_concluida", func(visivel: bool) -> void:
			if not visivel:
				terminou[0] = true, CONNECT_ONE_SHOT)
		var espera: float = 0.0

		while not terminou[0] and espera < limite_asas_sumirem:

			await get_tree().physics_frame
			espera += get_physics_process_delta_time()

	await _esperar(pausa_apos_asas_sumirem)

	# Caminha até o portal; ao pisar em ZonaEntrada a sobreposição frontal liga e a cena troca
	etapa_iniciada.emit("entrada")
	var entrada: EntradaPortalAbertura = portal.get_node("EntradaPortalAbertura") as EntradaPortalAbertura
	entrada.liberar()
	# Anda até ficar totalmente atrás das portas; só então a cena troca
	await sequenciador.executar_ponto(ponto_atravessar)
	portal.iniciar_entrada(jogador)   # garante as camadas mesmo se a zona não foi tocada
	await _esperar(pausa_dentro_do_portal)
	portal.concluir_entrada()
	abertura_concluida.emit()

# Esperar sequência ou portal
# ---------------------
# Espera ela entrar em ZonaAtivarCinematica (gatilho normal) ou a sequência terminar.
func _esperar_sequencia_ou_portal() -> void:

	while not _abortada and not portal.ativacao_disparada():

		if not sequenciador.esta_ativo():

			push_warning("Abertura: a sequência terminou sem Ophelia tocar em ZonaAtivarCinematica. Continuando mesmo assim; ajuste a zona ou o último ponto.")
			break

		await get_tree().physics_frame

	sequenciador.parar()
	jogador.velocity.x = 0.0

# Ao entrar na zona de ativação
# ---------------------
# O sequenciador para na hora para ela não passar do ponto.
func _ao_zona_ativacao(_corpo: Node2D) -> void:

	sequenciador.parar()

# Ao falhar
# ---------------------
# Um passo das plataformas falhou: devolve o controle com segurança.
func _ao_falha(motivo: String) -> void:

	_abortar(motivo)

# Aguardar pouso
# ---------------------
# Espera ela tocar o chão de verdade (física normal); falha se passar do limite.
func _aguardar_pouso() -> bool:

	var tempo: float = 0.0

	while tempo < limite_pouso:

		if jogador.is_on_floor():

			return true

		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()

	return false

# Esperar
# ---------------------
# Pausa em tempo de jogo.
func _esperar(segundos: float) -> void:

	if segundos > 0.0:

		await get_tree().create_timer(segundos, true, true).timeout

# Abortar
# ---------------------
# Falha segura: nada é forçado. Devolve o controle ao jogador e limpa os efeitos.
func _abortar(motivo: String) -> void:

	if _abortada:

		return

	_abortada = true
	_em_andamento = false
	push_error("Abertura abortada: %s" % motivo)
	sequenciador.parar()
	trajetoria.cancelar()
	efeito.limpar()
	jogador.entrada.habilitada = true
	jogador.bloquear_inatividade = false

	if _asas != null:

		_asas.call("definir_forcar_visivel", false)

	abertura_abortada.emit(motivo)

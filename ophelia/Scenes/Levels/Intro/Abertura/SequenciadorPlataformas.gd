class_name SequenciadorPlataformas
extends Node2D
## Conduz Ophelia pelas plataformas da abertura usando os sistemas REAIS do jogo:
## caminhada, pulo, gravidade, colisão e lenço. Nada de teletransporte.
##
## Como funciona: a cada quadro de física, ANTES do corpo dela se mover, este nó "aperta" as mesmas
## ações do Input Map que o jogador apertaria (andar, pular, lançar o lenço). A entrada real do
## teclado/mouse fica desligada durante a cinemática. Nenhuma ação nova foi criada.
##
## Se um passo falhar (ela não pousa onde deveria dentro do tempo), o passo é repetido pelas
## tentativas configuradas; se ainda assim falhar, emite sequencia_falhou e para. Nunca força
## a posição nem atravessa o cenário.
signal passo_iniciado(indice: int, ponto: PontoCinematica)
signal passo_concluido(indice: int)
signal sequencia_concluida
signal sequencia_interrompida
signal sequencia_falhou(motivo: String)

const ACAO_ESQUERDA: StringName = &"ControleAndarEsquerda"
const ACAO_DIREITA: StringName = &"ControleAndarDireita"
## Valor de EstadoLenco.GANCHO no ControladorLenco.
const ESTADO_GANCHO: int = 4

@export var jogador: CharacterBody2D
@export_group("Segurança")
## Segundos sem tocar o chão que fazem um passo de CAMINHAR contar como falha (ela caiu da plataforma).
@export_range(0.2, 5.0, 0.1) var tolerancia_queda: float = 0.8

var _pontos: Array[PontoCinematica] = []
var _ativo: bool = false
var _indice: int = -1

# Ativo
# ---------------------
# true enquanto a sequência está em andamento.
func esta_ativo() -> bool:

	return _ativo

# Coletar pontos
# ---------------------
# Lê os marcadores filhos, na ordem da árvore.
func coletar_pontos() -> Array[PontoCinematica]:

	var lista: Array[PontoCinematica] = []

	for filho in get_children():

		if filho is PontoCinematica:

			lista.append(filho as PontoCinematica)

	return lista

# Iniciar a sequência
# ---------------------
# Executa todos os marcadores em ordem. Use await sequencia_concluida / sequencia_falhou /
# sequencia_interrompida, ou chame com await para esperar o fim.
func iniciar(corpo: CharacterBody2D = null) -> void:

	if corpo != null:

		jogador = corpo

	if jogador == null:

		push_error("SequenciadorPlataformas: sem jogador.")
		sequencia_falhou.emit("sem jogador")
		return

	_pontos = coletar_pontos()
	_ativo = true
	_indice = -1

	for i in _pontos.size():

		if not _ativo:

			return

		_indice = i
		var ponto: PontoCinematica = _pontos[i]
		passo_iniciado.emit(i, ponto)
		var tentativa: int = 0
		var ok: bool = false

		while _ativo:

			await executar_ponto(ponto)
			ok = _ultimo_resultado

			if ok or not _ativo:

				break

			tentativa += 1

			if tentativa > ponto.novas_tentativas:

				break

			push_warning("Abertura: o passo %d (%s) falhou; tentando de novo (%d)." % [i, ponto.name, tentativa])

		if not _ativo:

			return

		if not ok:

			_encerrar()
			sequencia_falhou.emit("o passo %d (%s) não foi concluído" % [i, ponto.name])
			return

		passo_concluido.emit(i)

	_encerrar()
	sequencia_concluida.emit()

# Parar
# ---------------------
# Interrompe a sequência (por exemplo quando ela chega ao portal) e solta as teclas simuladas.
func parar() -> void:

	if not _ativo:

		_soltar_teclas()
		return

	_encerrar()
	sequencia_interrompida.emit()

# Encerrar
# ---------------------
# Desliga a sequência e solta as teclas simuladas.
func _encerrar() -> void:

	_ativo = false
	_soltar_teclas()

# Finalizar o nó
# ---------------------
# Garante que nenhuma tecla simulada fica presa.
func _exit_tree() -> void:

	_soltar_teclas()

var _ultimo_resultado: bool = false

# Executar um ponto
# ---------------------
# Executa UM marcador (também usado pelo controlador para passos avulsos). Resultado em _ultimo_resultado.
func executar_ponto(ponto: PontoCinematica) -> void:

	var estava_ativo: bool = _ativo
	_ativo = true
	_ultimo_resultado = false

	if ponto.pausa_antes > 0.0:

		await _esperar(ponto.pausa_antes)

	var resultado: bool = false

	match ponto.acao:

		PontoCinematica.Acao.CAMINHAR:

			resultado = await _passo_caminhar(ponto)

		PontoCinematica.Acao.PULAR:

			resultado = await _passo_pular(ponto)

		PontoCinematica.Acao.LENCO:

			resultado = await _passo_lenco(ponto)

		PontoCinematica.Acao.ESPERAR:

			resultado = await _esperar(ponto.duracao_espera)

	_direcao(0.0)

	if resultado and ponto.pausa_depois > 0.0 and _ativo:

		resultado = await _esperar(ponto.pausa_depois)

	_ultimo_resultado = resultado and _ativo

	if not estava_ativo:

		_ativo = false

# --- PASSOS ---

# Passo: caminhar
# ---------------------
# Anda até o X do marcador, sem sair do chão.
func _passo_caminhar(ponto: PontoCinematica) -> bool:

	var alvo: Vector2 = ponto.global_position
	var tempo: float = 0.0
	var sem_chao: float = 0.0

	while _ativo:

		var dx: float = alvo.x - _pes().x

		if absf(dx) <= ponto.tolerancia_x:

			return true

		_direcao(signf(dx) * ponto.velocidade_caminhada)
		await get_tree().physics_frame
		var delta: float = get_physics_process_delta_time()
		tempo += delta
		sem_chao = 0.0 if jogador.is_on_floor() else sem_chao + delta

		if tempo > ponto.tempo_limite or sem_chao > tolerancia_queda:

			return false

	return false

# Passo: pular
# ---------------------
# Pula pelo sistema real (pedido ControlePular) e conduz o avanço horizontal no ar até o marcador.
func _passo_pular(ponto: PontoCinematica) -> bool:

	if not await _aguardar_chao(1.5):

		return false

	var alvo: Vector2 = ponto.global_position
	jogador.entrada.injetar_pedido(&"ControlePular")
	var tempo: float = 0.0
	var no_ar: bool = false

	while _ativo:

		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		var pes: Vector2 = _pes()
		var chao: bool = jogador.is_on_floor()

		if not chao:

			no_ar = true
			_conduzir_no_ar(pes, alvo, ponto.velocidade_no_ar, ponto.margem_subida, ponto.tolerancia_x)

		elif no_ar:

			_direcao(0.0)
			return _pousou_em(pes, alvo, ponto)

		if tempo > ponto.tempo_limite:

			return false

	return false

# Passo: lenço
# ---------------------
# Pula, prende o lenço na âncora, balança empurrando rumo ao destino e solta quando ela está
# alta o bastante para pousar. Tudo pelo ControladorLenco real.
func _passo_lenco(ponto: PontoCinematica) -> bool:

	if ponto.ancora == null:

		push_error("PontoCinematica '%s' (LENCO) precisa de uma Âncora." % ponto.name)
		return false

	if not await _aguardar_chao(1.5):

		return false

	var lenco: Node = jogador.get_node_or_null("Lenco")

	if lenco == null:

		return false

	var alvo: Vector2 = ponto.global_position
	var ancora: Vector2 = ponto.ancora.global_position
	var sinal: float = signf(alvo.x - _pes().x)
	jogador.entrada.injetar_pedido(&"ControlePular")
	_direcao(sinal * ponto.forca_balanco)
	var tempo: float = 0.0
	var disparou: bool = false
	var tempo_disparo: float = 0.0
	var soltou: bool = false
	var no_ar: bool = false

	while _ativo:

		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		var pes: Vector2 = _pes()
		var chao: bool = jogador.is_on_floor()

		if not chao:

			no_ar = true

		if not soltou:

			if not disparou:

				if no_ar and tempo >= ponto.atraso_gancho:

					jogador.entrada.injetar_pedido(&"ControleAcaoLenco", ancora)
					disparou = true
					tempo_disparo = tempo

			elif int(lenco.get("estado_atual")) == ESTADO_GANCHO:

				_direcao(sinal * ponto.forca_balanco)

				if _pode_soltar(pes, alvo, ponto):

					lenco.call("soltar_gancho")
					soltou = true

			elif tempo - tempo_disparo > 0.35:

				# O lenço não prendeu (âncora fora de alcance ou sem colisão): falha honesta.
				push_warning("Abertura: o lenço não prendeu na âncora '%s'." % ponto.ancora.name)
				return false

		else:

			if not chao:

				_conduzir_no_ar(pes, alvo, ponto.velocidade_apos_soltar, 0.0, ponto.tolerancia_x)

		if soltou and chao and no_ar:

			_direcao(0.0)
			return _pousou_em(pes, alvo, ponto)

		if chao and disparou and not soltou and tempo - tempo_disparo > 0.5:

			# Pousou sem soltar (balanço curto demais).
			lenco.call("soltar_gancho")
			return false

		if tempo > ponto.tempo_limite:

			lenco.call("soltar_gancho")
			return false

	return false

# --- AUXILIARES ---

# Condução no ar
# ---------------------
# Avança rumo ao X do alvo só quando os pés já estão acima do destino (margem); para ao alinhar.
func _conduzir_no_ar(pes: Vector2, alvo: Vector2, velocidade: float, margem: float, tolerancia: float) -> void:

	var dx: float = alvo.x - pes.x

	if pes.y > alvo.y - margem or absf(dx) <= minf(tolerancia, 8.0):

		_direcao(0.0)
		return

	# Desacelera ao chegar perto do X do alvo, para o pouso não parecer cortado
	_direcao(signf(dx) * velocidade * clampf(absf(dx) / 120.0, 0.3, 1.0))

# Pode soltar
# ---------------------
# Solta o lenço quando os pés estão acima do destino e dá tempo de chegar ao X dele caindo.
func _pode_soltar(pes: Vector2, alvo: Vector2, ponto: PontoCinematica) -> bool:

	if pes.y > alvo.y - ponto.altura_para_soltar:

		return false

	var gravidade: float = jogador.get_gravity().y
	var vy: float = jogador.velocity.y
	var altura_restante: float = alvo.y - pes.y
	var tempo_queda: float = 0.0
	var y: float = 0.0

	while y < altura_restante and tempo_queda < 4.0:

		var g: float = gravidade * (jogador.gravidade_multiplicador_queda if vy > 0.0 else 1.0)
		vy += g / 60.0
		y += vy / 60.0
		tempo_queda += 1.0 / 60.0

	var alcance_x: float = jogador.velocidade_movimento * ponto.velocidade_apos_soltar * tempo_queda
	return alcance_x >= absf(alvo.x - pes.x) - ponto.tolerancia_x

# Pousou em
# ---------------------
# true se os pés ficaram dentro das tolerâncias do marcador.
func _pousou_em(pes: Vector2, alvo: Vector2, ponto: PontoCinematica) -> bool:

	return absf(pes.x - alvo.x) <= ponto.tolerancia_x + 40.0 and absf(pes.y - alvo.y) <= ponto.tolerancia_y

# Aguardar chão
# ---------------------
# Espera ela estar firme no chão (por exemplo logo depois de pousar do voo).
func _aguardar_chao(limite: float) -> bool:

	var tempo: float = 0.0
	_direcao(0.0)

	while _ativo and tempo < limite:

		if jogador.is_on_floor() and absf(jogador.velocity.y) < 5.0:

			return true

		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()

	return false

# Esperar
# ---------------------
# Fica parada pelo tempo indicado, em quadros de física.
func _esperar(segundos: float) -> bool:

	var tempo: float = 0.0
	_direcao(0.0)

	while _ativo and tempo < segundos:

		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()

	return _ativo

# Pés
# ---------------------
# Posição global dos pés (base da cápsula de colisão).
func _pes() -> Vector2:

	return jogador._posicao_pes_global()

# Direção
# ---------------------
# Simula andar: valor de -1 (esquerda) a 1 (direita); a força fracionária dá passos mais lentos.
func _direcao(valor: float) -> void:

	if valor > 0.001:

		Input.action_release(ACAO_ESQUERDA)
		Input.action_press(ACAO_DIREITA, minf(valor, 1.0))

	elif valor < -0.001:

		Input.action_release(ACAO_DIREITA)
		Input.action_press(ACAO_ESQUERDA, minf(-valor, 1.0))

	else:

		_soltar_teclas()

# Soltar teclas
# ---------------------
# Solta as duas direções simuladas.
func _soltar_teclas() -> void:

	Input.action_release(ACAO_ESQUERDA)
	Input.action_release(ACAO_DIREITA)

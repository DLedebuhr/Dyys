extends Node
## Congelamento ambiental do Inverno. Coloque UMA instância por nível.
##
## - Longe de uma tocha acesa o congelamento (0 a 100%) sobe; perto dela, desce.
## - A lentidão entra como multiplicador nomeado em Ophelia.modificadores (junto das frutas etc.).
## - O gelo na tela é um CanvasLayer com shader; não captura mouse nem teclas.
## - Ao chegar no limite, chama Vitalidade.matar(): é a morte comum (CicloVida, checkpoint, chapéu).
## - Ao renascer (sinal Vitalidade.restaurada) tudo volta ao valor inicial.
## O frio NÃO tira vidas aos poucos: é um perigo independente do dano convencional.

signal congelamento_alterado(porcentagem: float)
signal morreu_congelada()
signal reiniciado()

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")
const CENA_EFEITO_PADRAO: PackedScene = preload("res://Scenes/Levels/Inverno/Mecanicas/Congelamento/EfeitoCongelamento.tscn")
## As tochas entram neste grupo e respondem a taxa_recuperacao_para(jogador, taxa_base).
const GRUPO_CALOR: StringName = &"fontes_calor"
const ORIGEM_MULTIPLICADOR: StringName = &"congelamento"
const DURACAO_FECHAMENTO_MORTE: float = 0.6

@export_group("Frio ambiental")
@export var frio_ativo: bool = true
## false = o frio pausa enquanto o modo debug (666) estiver ligado.
@export var congelar_no_modo_debug: bool = true
@export_range(0.0, 100.0, 0.1) var congelamento_inicial: float = 0.0
@export_range(1.0, 100.0, 0.5) var congelamento_maximo: float = 100.0
## Ao atingir este valor a Ophelia morre.
@export_range(1.0, 100.0, 0.5) var limite_para_morte: float = 100.0
## Segundos fora do calor antes do congelamento voltar a subir.
@export_range(0.0, 20.0, 0.1) var atraso_antes_de_congelar: float = 2.0
@export_group("Velocidades (% por segundo)")
@export_range(0.0, 50.0, 0.1) var velocidade_congelamento: float = 2.0
## Taxa base de recuperação perto do fogo. Cada tocha pode ter a sua.
@export_range(0.0, 200.0, 0.5) var velocidade_recuperacao: float = 14.0
@export_group("Lentidão")
## Multiplicador de velocidade quando o congelamento chega ao máximo.
@export_range(0.05, 1.0, 0.01) var multiplicador_minimo_velocidade: float = 0.35
## 1 = linear. Acima de 1 a lentidão pesa mais perto do fim; é sempre contínua.
@export_range(0.5, 3.0, 0.05) var expoente_lentidao: float = 1.2
@export_group("Efeito visual (vidro embaçado)")
@export var efeito_ativo: bool = true
## Quão rápido o embaçado acompanha o valor (fração por segundo).
@export_range(0.1, 5.0, 0.05) var suavidade_visual: float = 1.2
## Em que fração do congelamento (0 a 1 do limite de morte) a tela já está totalmente fosca.
## Depois desse ponto continua assim até a morte.
@export_range(0.3, 1.0, 0.01) var ponto_do_congelamento_total: float = 0.9
@export var cena_efeito: PackedScene = CENA_EFEITO_PADRAO
@export_subgroup("Aparência do vidro")
## Nível de desfoque no congelamento total.
@export_range(0.0, 6.0, 0.1) var desfoque_maximo: float = 4.5
## Quanto o relevo do vidro martelado desvia a imagem.
@export_range(0.0, 0.05, 0.001) var distorcao_maxima: float = 0.012
## Maior = ondulações menores.
@export_range(10.0, 300.0, 1.0) var escala_do_relevo: float = 90.0
## Variação de luz (cinza) do relevo.
@export_range(0.0, 0.3, 0.01) var brilho_do_relevo: float = 0.05
## Vinheta branca nas bordas (a única cor do efeito). 0 desliga.
@export_range(0.0, 0.6, 0.01) var opacidade_da_vinheta_branca: float = 0.18
@export_range(0.2, 1.5, 0.05) var tamanho_da_vinheta: float = 0.7
@export_group("Ligações")
## Opcional. Vazio = procura o nó do grupo "jogador".
@export var caminho_jogador: NodePath

## Congelamento atual em porcentagem (0 a congelamento_maximo).
var congelamento: float = 0.0

var _jogador = null   # CharacterBody2D (Ophelia). Sem tipo para poder acessar .modificadores
var _vitalidade: Node = null
var _tempo_fora_do_calor: float = 0.0
var _morrendo: bool = false
var _visual: float = 0.0
var _fechamento: float = 0.0
var _efeito: CanvasLayer = null
var _gelo: ColorRect = null
var _material: ShaderMaterial = null

# Preparar o nó
# ---------------------
# Cria a camada do gelo e valida os valores iniciais.
func _ready() -> void:

	add_to_group(&"controlador_congelamento")
	congelamento = clampf(congelamento_inicial, 0.0, congelamento_maximo)
	_visual = _alvo_visual()
	_criar_efeito()
	_aplicar_visual()

# Remover o nó
# ---------------------
# Não deixa um multiplicador antigo na Ophelia se o nível for descarregado.
func _exit_tree() -> void:

	_remover_multiplicador()

# Atualizar a física
# ---------------------
# Frio, recuperação, lentidão e morte.
func _physics_process(delta: float) -> void:

	_resolver_jogador()

	if _jogador == null or _vitalidade == null:

		return

	if not _vitalidade.call("esta_viva"):

		return   # morta (por qualquer causa): o frio espera o renascimento

	if not _frio_ligado():

		if not frio_ativo:

			_definir_valor(congelamento_inicial)

		_aplicar_multiplicador()
		return

	var taxa_calor: float = _taxa_de_recuperacao()

	if taxa_calor > 0.0:

		_tempo_fora_do_calor = 0.0
		_definir_valor(congelamento - taxa_calor * delta)

	else:

		_tempo_fora_do_calor += delta

		if _tempo_fora_do_calor >= atraso_antes_de_congelar:

			_definir_valor(congelamento + velocidade_congelamento * delta)

	_aplicar_multiplicador()

	if congelamento >= limite_para_morte and not _morrendo:

		_morrer_congelada()

# Atualizar a cada quadro
# ---------------------
# Suaviza o efeito visual (independente da física).
func _process(delta: float) -> void:

	if _morrendo:

		_fechamento = move_toward(_fechamento, 1.0, delta / DURACAO_FECHAMENTO_MORTE)

	_visual = move_toward(_visual, _alvo_visual(), delta * suavidade_visual)
	_aplicar_visual()

# Definir congelamento
# ---------------------
# Ajusta o valor (0 a máximo). Útil para testes e eventos de nível.
func definir_congelamento(valor: float) -> void:

	_definir_valor(valor)
	_aplicar_multiplicador()

# Adicionar congelamento
# ---------------------
# Soma (ou subtrai, se negativo) pontos de congelamento, por exemplo numa rajada de vento gelado.
func adicionar_congelamento(pontos: float) -> void:

	definir_congelamento(congelamento + pontos)

# Porcentagem
# ---------------------
# Congelamento atual em relação ao limite de morte (0 a 100).
func porcentagem() -> float:

	return clampf(congelamento / maxf(limite_para_morte, 0.01), 0.0, 1.0) * 100.0

# Reiniciar
# ---------------------
# Volta ao valor inicial e limpa efeito e multiplicador. Chamado no renascimento.
func reiniciar() -> void:

	_morrendo = false
	_fechamento = 0.0
	_tempo_fora_do_calor = 0.0
	congelamento = clampf(congelamento_inicial, 0.0, congelamento_maximo)
	_visual = _alvo_visual()
	_aplicar_multiplicador()
	_aplicar_visual()
	congelamento_alterado.emit(porcentagem())
	reiniciado.emit()

# Está congelando
# ---------------------
# true enquanto o valor sobe (fora do calor e depois do atraso).
func esta_congelando() -> bool:

	return _frio_ligado() and _tempo_fora_do_calor >= atraso_antes_de_congelar and _taxa_de_recuperacao() <= 0.0

# Frio ligado
# ---------------------
# Frio ativo e, se configurado, não pausado pelo modo debug.
func _frio_ligado() -> bool:

	if not frio_ativo:

		return false

	if not congelar_no_modo_debug and _jogador != null and _jogador.has_method("em_modo_debug") and _jogador.call("em_modo_debug"):

		return false

	return true

# Taxa de recuperação
# ---------------------
# Maior taxa entre as fontes de calor (nunca soma: várias tochas não geram recuperação absurda).
func _taxa_de_recuperacao() -> float:

	var melhor: float = 0.0

	for fonte in get_tree().get_nodes_in_group(GRUPO_CALOR):

		if fonte.has_method("taxa_recuperacao_para"):

			melhor = maxf(melhor, float(fonte.call("taxa_recuperacao_para", _jogador, velocidade_recuperacao)))

	return melhor

# Definir valor
# ---------------------
# Limita e avisa quando muda.
func _definir_valor(valor: float) -> void:

	var novo: float = clampf(valor, 0.0, congelamento_maximo)

	if is_equal_approx(novo, congelamento):

		return

	congelamento = novo
	congelamento_alterado.emit(porcentagem())

# Aplicar multiplicador
# ---------------------
# Entra como multiplicador NOMEADO: não sobrescreve a velocidade nem o bônus das frutas.
func _aplicar_multiplicador() -> void:

	if _jogador == null or not ("modificadores" in _jogador):

		return

	var fracao: float = clampf(congelamento / maxf(limite_para_morte, 0.01), 0.0, 1.0)
	var lentidao: float = pow(fracao, expoente_lentidao)
	var multiplicador: float = lerpf(1.0, multiplicador_minimo_velocidade, lentidao)

	if lentidao <= 0.0:

		_jogador.modificadores.remover_multiplicador(ORIGEM_MULTIPLICADOR)

	else:

		_jogador.modificadores.definir_multiplicador(ORIGEM_MULTIPLICADOR, multiplicador)

# Remover multiplicador
# ---------------------
# Tira o multiplicador do congelamento da Ophelia.
func _remover_multiplicador() -> void:

	if is_instance_valid(_jogador) and "modificadores" in _jogador:

		_jogador.modificadores.remover_multiplicador(ORIGEM_MULTIPLICADOR)

# Morrer congelada
# ---------------------
# Usa o sistema de morte existente (Vitalidade.matar -> morreu -> CicloVida).
func _morrer_congelada() -> void:

	_morrendo = true
	morreu_congelada.emit()

	if _vitalidade.has_method("matar"):

		_vitalidade.call("matar", _jogador.global_position)

	else:

		push_warning("ControladorCongelamento: Vitalidade.matar() não existe; aplicando dano máximo comum.")
		_vitalidade.call("receber_dano", 9999.0, _jogador.global_position, false)

# Ao renascer
# ---------------------
# Sinal Vitalidade.restaurada.
func _ao_restaurar() -> void:

	reiniciar()

# Resolver jogador
# ---------------------
# Encontra a Ophelia (mesmo se ela entrar na cena depois) e liga o sinal de renascimento.
func _resolver_jogador() -> void:

	if is_instance_valid(_jogador):

		return

	_jogador = null
	_vitalidade = null
	var candidato: Node = get_node_or_null(caminho_jogador) if not caminho_jogador.is_empty() else null

	if candidato == null:

		candidato = Util.encontrar_jogador(get_tree())

	if candidato == null or not (candidato is CharacterBody2D):

		return

	_jogador = candidato as CharacterBody2D
	_vitalidade = _jogador.get_node_or_null("Vitalidade")

	if _vitalidade == null:

		_jogador = null
		return

	if not _vitalidade.is_connected("restaurada", _ao_restaurar):

		_vitalidade.connect("restaurada", _ao_restaurar)

	_aplicar_multiplicador()

# Valor visual alvo
# ---------------------
# 0 a 1.
func _alvo_visual() -> float:

	var fracao: float = clampf(congelamento / maxf(limite_para_morte, 0.01), 0.0, 1.0)
	return clampf(fracao / maxf(ponto_do_congelamento_total, 0.01), 0.0, 1.0)

# Criar efeito
# ---------------------
# Instancia a camada do gelo (CanvasLayer) e guarda o material.
func _criar_efeito() -> void:

	if cena_efeito == null:

		return

	_efeito = cena_efeito.instantiate() as CanvasLayer

	if _efeito == null:

		push_warning("ControladorCongelamento: a cena do efeito precisa ter um CanvasLayer na raiz.")
		return

	add_child(_efeito)
	_gelo = _efeito.get_node_or_null("%Gelo") as ColorRect

	if _gelo == null:

		_gelo = _efeito.get_node_or_null("Gelo") as ColorRect

	if _gelo != null:

		_gelo.mouse_filter = Control.MOUSE_FILTER_IGNORE   # nunca atrapalha cliques nem a interface
		_material = _gelo.material as ShaderMaterial

# Aplicar visual
# ---------------------
# Envia os valores ao shader e mostra/esconde a camada.
func _aplicar_visual() -> void:

	if _gelo == null or _material == null:

		return

	var visivel: bool = efeito_ativo and (_visual > 0.002 or _fechamento > 0.0)

	if _gelo.visible != visivel:

		_gelo.visible = visivel

	if not visivel:

		return

	var tamanho: Vector2 = get_viewport().get_visible_rect().size
	_material.set_shader_parameter("proporcao", tamanho.x / maxf(tamanho.y, 1.0))
	_material.set_shader_parameter("progresso", _visual)
	_material.set_shader_parameter("fechamento", _fechamento)
	_material.set_shader_parameter("desfoque_maximo", desfoque_maximo)
	_material.set_shader_parameter("distorcao_maxima", distorcao_maxima)
	_material.set_shader_parameter("escala_relevo", escala_do_relevo)
	_material.set_shader_parameter("brilho_relevo", brilho_do_relevo)
	_material.set_shader_parameter("opacidade_vinheta", opacidade_da_vinheta_branca)
	_material.set_shader_parameter("tamanho_vinheta", tamanho_da_vinheta)

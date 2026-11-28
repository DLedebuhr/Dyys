extends Area2D
## Bolota explosiva. Fica presa em um ponto, treme (aviso), cai com gravidade e explode ao tocar
## uma superfície, um obstáculo ou a Ophelia. O escudo REBATE a bolota (ela não explode no escudo).
##
## O escudo da Ophelia (EscudoOphelia.gd) chama bloquear_pelo_escudo() em qualquer Area2D da camada
## PROJETEIS_HOSTIS; este script usa esse gancho e só LÊ o estado do lenço para escolher a direção.

signal solta()
signal rebatida(velocidade_nova: Vector2)
signal explodiu(posicao: Vector2)

const CENA_EXPLOSAO: PackedScene = preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/ExplosaoOutono.tscn")
const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")
const REBATIMENTO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/RebatimentoOutono.gd")

enum Estado { PRESA, AVISO, CAINDO, REBATIDA, EXPLODIDA }

@export_group("Queda")
@export_range(0.0, 6000.0, 10.0) var gravidade: float = 1500.0
@export_range(50.0, 6000.0, 10.0) var velocidade_maxima_queda: float = 1100.0
@export_range(0.05, 5.0, 0.05) var tempo_aviso: float = 0.8
@export_range(0.0, 20.0, 0.5) var intensidade_tremor: float = 5.0
## Segurança: se a bolota passar deste tempo no ar ela explode onde estiver.
@export_range(1.0, 60.0, 0.5) var tempo_vida_maximo: float = 15.0
@export_group("Rebatimento")
@export_enum("Orientação da Ophelia", "Mira do lenço", "Normal do escudo", "Direção fixa") var modo_rebatimento: int = 0
@export_range(100.0, 4000.0, 10.0) var intensidade_rebatimento: float = 950.0
@export_range(-85.0, 85.0, 1.0) var angulo_rebatimento: float = 35.0
@export var direcao_rebatimento: Vector2 = Vector2(1.0, -0.5)
@export_range(0.0, 2.0, 0.05) var tempo_ignorar_jogador: float = 0.35
@export_range(0.0, 2.0, 0.05) var tempo_ignorar_escudo: float = 0.45
@export_group("Explosão")
@export_range(10.0, 1500.0, 5.0) var raio_explosao: float = 220.0
@export_range(0, 20, 1) var dano_explosao: int = 1
@export_range(0, 20, 1) var dano_obstaculos: int = 1
@export_range(0.0, 3000.0, 10.0) var forca_empurrao: float = 520.0
@export_group("Colisão")
@export_flags_2d_physics var mascara_colisao: int = CamadasFisica.SOLIDOS | CamadasFisica.JOGADOR

var estado: Estado = Estado.PRESA
var velocidade: Vector2 = Vector2.ZERO
## Marcador de onde a bolota pende (definido pela armadilha). Sem âncora válida ela some com segurança.
var ancora: Node2D = null
## Corpos ignorados na varredura (ex.: o galho/plataforma que a segura).
var excluir: Array[RID] = []

var _tempo: float = 0.0
var _idade: float = 0.0
var _ignorar_jogador: float = 0.0
var _ignorar_escudo: float = 0.0
var _explodida: bool = false
var _raio: float = 28.0
var _visual: Node2D = null
var _forma: CollisionShape2D = null

func _ready() -> void:

	add_to_group("projeteis_hostis")
	add_to_group(DANO.GRUPO_ARMADILHAS)
	top_level = true
	_visual = get_node_or_null("Visual") as Node2D
	_forma = get_node_or_null("Forma") as CollisionShape2D
	_raio = DANO.raio_da_forma(_forma, 28.0)

# Configurar visual
# ---------------------
# Copia arte, escala e posição do modelo editado na armadilha (nada é redimensionado por código).
func configurar_visual(textura: Texture2D, escala_visual: Vector2, deslocamento: Vector2, cor_visual: Color) -> void:

	var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D") as Sprite2D

	if sprite == null:

		return

	sprite.texture = textura
	sprite.scale = escala_visual
	sprite.position = deslocamento
	sprite.modulate = cor_visual
	var provisorio: CanvasItem = get_node_or_null("Visual/Provisorio") as CanvasItem

	if provisorio != null:

		provisorio.visible = false

# Iniciar aviso
# ---------------------
# Começa a tremer; ao fim do tempo a bolota se solta e cai.
func iniciar_aviso(tempo: float) -> void:

	if estado != Estado.PRESA:

		return

	tempo_aviso = tempo
	_tempo = tempo
	estado = Estado.AVISO

func _physics_process(delta: float) -> void:

	_ignorar_jogador = maxf(0.0, _ignorar_jogador - delta)
	_ignorar_escudo = maxf(0.0, _ignorar_escudo - delta)

	match estado:

		Estado.PRESA:

			_seguir_ancora()

			if _visual != null:

				_visual.rotation = sin(Time.get_ticks_msec() * 0.003) * 0.05

		Estado.AVISO:

			_seguir_ancora()
			_tempo -= delta

			if _visual != null:

				var tremor: float = intensidade_tremor * (1.0 - clampf(_tempo / maxf(tempo_aviso, 0.01), 0.0, 1.0) * 0.5)
				_visual.position = Vector2(sin(_tempo * 70.0) * tremor, cos(_tempo * 55.0) * tremor * 0.4)

			if _tempo <= 0.0:

				_soltar()

		Estado.CAINDO, Estado.REBATIDA:

			_mover(delta)

func _seguir_ancora() -> void:

	if is_instance_valid(ancora) and ancora.is_inside_tree():

		global_position = ancora.global_position

	else:

		queue_free()

func _soltar() -> void:

	estado = Estado.CAINDO
	velocidade = Vector2.ZERO

	if _visual != null:

		_visual.position = Vector2.ZERO
		_visual.rotation = 0.0

	solta.emit()

# Mover
# ---------------------
# Gravidade + varredura do trajeto: bolotas rápidas não atravessam colisões.
func _mover(delta: float) -> void:

	_idade += delta

	if _idade > tempo_vida_maximo:

		_explodir(global_position)
		return

	velocidade.y = minf(velocidade.y + gravidade * delta, velocidade_maxima_queda)
	var passo: Vector2 = velocidade * delta
	var ignorados: Array[RID] = []
	ignorados.append_array(excluir)
	var jogador: Node2D = DANO.encontrar_jogador(get_tree())

	if _ignorar_jogador > 0.0 and jogador is CollisionObject2D:

		ignorados.append((jogador as CollisionObject2D).get_rid())

	var impacto: Dictionary = ColisaoLenco.varrer(self, global_position, passo, _raio, mascara_colisao, ignorados)

	if impacto.is_empty():

		global_position += passo

		if _visual != null:

			_visual.rotation += velocidade.x * 0.004 * delta

		return

	var alvo: Object = impacto.get("collider") as Object

	# Se o corpo atingido é Ophelia COM a defesa ativa, é rebatimento, não explosão.
	if DANO.eh_jogador(alvo) and DANO.defendendo(alvo as Node):

		_rebater(alvo as Node2D)
		return

	var ponto: Vector2 = impacto.get("posicao", global_position)
	global_position = ponto
	_explodir(ponto)

# Bloquear pelo escudo
# ---------------------
# Gancho chamado pelo escudo da Ophelia. Não consome nem destrói a bolota.
func bloquear_pelo_escudo() -> void:

	if _explodida or estado == Estado.PRESA or estado == Estado.AVISO or _ignorar_escudo > 0.0:

		return

	var jogador: Node2D = DANO.encontrar_jogador(get_tree())

	if jogador != null:

		_rebater(jogador)

func _rebater(jogador: Node2D) -> void:

	var direcao: Vector2 = REBATIMENTO.direcao(modo_rebatimento, jogador, global_position, angulo_rebatimento, direcao_rebatimento)
	velocidade = direcao * intensidade_rebatimento
	estado = Estado.REBATIDA
	_ignorar_jogador = tempo_ignorar_jogador
	_ignorar_escudo = tempo_ignorar_escudo
	_idade = maxf(0.0, _idade - 3.0)
	rebatida.emit(velocidade)

# Explodir
# ---------------------
# Garante uma única explosão por bolota.
func _explodir(posicao: Vector2) -> void:

	if _explodida:

		return

	_explodida = true
	estado = Estado.EXPLODIDA
	set_physics_process(false)
	monitorable = false
	var explosao: Node2D = CENA_EXPLOSAO.instantiate() as Node2D
	explosao.set("raio", raio_explosao)
	explosao.set("dano_jogador", dano_explosao)
	explosao.set("dano_obstaculos", dano_obstaculos)
	explosao.set("forca_empurrao", forca_empurrao)
	var destino: Node = get_tree().current_scene

	if destino == null:

		destino = get_tree().root

	destino.add_child(explosao)
	explosao.global_position = posicao
	explosao.call("detonar", self)
	explodiu.emit(posicao)
	queue_free()

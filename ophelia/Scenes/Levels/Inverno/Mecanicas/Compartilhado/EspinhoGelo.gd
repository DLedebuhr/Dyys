extends Area2D
## Espinho de gelo lançado como PROJÉTIL (usado pela flor estourada e pelo cristal enganoso).
## Voa em linha reta, machuca a Ophelia uma única vez (via Ophelia.receber_dano: respeita escudo e
## invulnerabilidade) e some ao bater em cenário sólido ou ao fim do alcance.
## Não é criado pelo editor: quem lança chama configurar() ANTES de adicionar à cena.

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")

@export var comprimento: float = 34.0
@export var largura: float = 10.0
@export var cor: Color = Color(0.82, 0.95, 1.0, 1.0)

var _inicio: Vector2 = Vector2.ZERO
var _direcao: Vector2 = Vector2.RIGHT
var _velocidade: float = 560.0
var _vida: float = 1.0
var _dano: int = 1
var _dono: Node = null
var _acertou: bool = false

# Configurar
# ---------------------
# Define de onde sai, para onde vai, a que velocidade, o alcance, o dano e quem o lançou
# (o dono e seus filhos são ignorados nas colisões).
func configurar(inicio: Vector2, direcao: Vector2, velocidade: float, alcance: float, dano: int, dono: Node) -> void:

	_inicio = inicio
	_direcao = direcao.normalized() if direcao.length() > 0.001 else Vector2.RIGHT
	_velocidade = maxf(velocidade, 1.0)
	_vida = alcance / _velocidade
	_dano = dano
	_dono = dono

# Preparar o nó
# ---------------------
# Posiciona e liga a detecção de jogador e cenário sólido.
func _ready() -> void:

	global_position = _inicio
	rotation = _direcao.angle()
	collision_layer = 0
	collision_mask = Util.MASCARA_JOGADOR
	monitorable = false
	body_entered.connect(_ao_colidir)

# Mover
# ---------------------
# Voo reto; some ao fim do tempo.
func _physics_process(delta: float) -> void:

	global_position += _direcao * _velocidade * delta
	_vida -= delta

	if _vida <= 0.0:

		queue_free()

# Ao colidir
# ---------------------
# Jogador: dano único. Cenário: some. O dono é ignorado.
func _ao_colidir(corpo: Node2D) -> void:

	if _acertou:

		return

	if is_instance_valid(_dono) and (corpo == _dono or _dono.is_ancestor_of(corpo)):

		return

	if Util.eh_jogador(corpo):

		_acertou = true
		Util.aplicar_dano(corpo, _dano, global_position - _direcao * 10.0)
		queue_free()
		return

	if corpo is StaticBody2D or corpo is AnimatableBody2D or corpo is TileMapLayer:

		_acertou = true
		queue_free()

# Desenhar
# ---------------------
# Espinho em losango fino com brilho.
func _draw() -> void:

	var pontas := PackedVector2Array([Vector2(comprimento, 0.0), Vector2(0.0, -largura * 0.5), Vector2(-comprimento * 0.25, 0.0), Vector2(0.0, largura * 0.5)])
	draw_colored_polygon(pontas, cor)
	draw_polyline(pontas + PackedVector2Array([pontas[0]]), Color(1, 1, 1, 0.95), 1.5)

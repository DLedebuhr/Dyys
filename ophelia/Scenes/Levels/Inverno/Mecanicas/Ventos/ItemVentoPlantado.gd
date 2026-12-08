extends Node2D
## Cristal de vento plantado. Aponta numa direção (a do mouse, definida ao plantar). Quando o lenço o
## quebra (golpe), nasce uma corrente de vento PEQUENA e temporária nessa direção, usando a mesma
## CorrenteVento das outras mecânicas (ajuda a planar, não causa dano).

signal quebrado()

const CENA_VENTO: PackedScene = preload("res://Scenes/Levels/Inverno/Mecanicas/Ventos/CorrenteVento.tscn")

@export var direcao: Vector2 = Vector2.RIGHT
@export_group("Corrente criada")
@export_range(50.0, 1500.0, 10.0) var comprimento_da_corrente: float = 520.0
@export_range(40.0, 600.0, 10.0) var largura_da_corrente: float = 200.0
@export_range(0.5, 30.0, 0.1) var duracao: float = 4.0
@export_range(0.0, 1500.0, 10.0) var forca: float = 420.0
@export_range(10.0, 6000.0, 10.0) var aceleracao: float = 2600.0
@export_range(0.0, 3.0, 0.05) var multiplicador_planando: float = 1.0
@export_range(0.0, 3.0, 0.05) var multiplicador_sem_planar: float = 0.45
@export_group("Visual provisório")
@export var desenhar_provisorio: bool = true
@export var cor: Color = Color(0.75, 0.95, 1.0, 1.0)

@onready var _area_toque: Area2D = get_node_or_null("AreaToque") as Area2D

var _tempo: float = 0.0
var _quebrado: bool = false

# Preparar o nó
# ---------------------
# A área de toque fica na camada RecebeDano, que o lenço enxerga.
func _ready() -> void:

	if _area_toque != null:

		_area_toque.collision_layer = CamadasFisica.RECEBE_DANO
		_area_toque.collision_mask = 0
		_area_toque.monitoring = false

# Atualizar a cada quadro
# ---------------------
# Animação leve.
func _process(delta: float) -> void:

	_tempo += delta
	queue_redraw()

# Receber dano
# ---------------------
# O lenço chama isto ao acertar o cristal (via OpheliaDano). true = quebrou.
func receber_dano(_quantidade: int = 1) -> bool:

	if _quebrado:

		return false

	_quebrado = true
	_criar_corrente.call_deferred()
	return true

# Receber golpe
# ---------------------
# Variante usada quando o lenço informa o trajeto do golpe.
func receber_golpe(quantidade: int, _inicio: Vector2, _fim: Vector2) -> bool:

	return receber_dano(quantidade)

# Criar corrente
# ---------------------
# Instancia uma CorrenteVento com forma própria (nasce no cristal e segue a direção apontada).
func _criar_corrente() -> void:

	var vento: Area2D = CENA_VENTO.instantiate() as Area2D
	var zona: CollisionShape2D = vento.get_node("Zona") as CollisionShape2D
	var forma := RectangleShape2D.new()
	forma.size = Vector2(comprimento_da_corrente, largura_da_corrente)
	zona.shape = forma
	zona.position = Vector2(comprimento_da_corrente * 0.5, 0.0)
	vento.set("direcao_graus", 0.0)
	vento.set("forca", forca)
	vento.set("aceleracao", aceleracao)
	vento.set("duracao", duracao)
	vento.set("multiplicador_planando", multiplicador_planando)
	vento.set("multiplicador_sem_planar", multiplicador_sem_planar)
	vento.set("afeta_no_chao", true)
	vento.set("quantidade_de_linhas", 4)
	vento.set("quantidade_de_cristais", 20)
	vento.rotation = direcao.angle()
	get_parent().add_child(vento)
	vento.global_position = global_position
	vento.rotation = direcao.angle()
	quebrado.emit()
	queue_free()

# Desenhar
# ---------------------
# Cristal com uma seta fina indicando para onde o vento vai soprar.
func _draw() -> void:

	if not desenhar_provisorio:

		return

	var losango := PackedVector2Array([Vector2(0, -20), Vector2(12, 0), Vector2(0, 20), Vector2(-12, 0)])
	draw_colored_polygon(losango, Color(cor.r, cor.g, cor.b, 0.9))
	draw_polyline(losango + PackedVector2Array([losango[0]]), Color(1, 1, 1, 0.95), 2.0)
	var d: Vector2 = direcao.normalized()
	var pulso: float = 0.6 + 0.4 * sin(_tempo * 5.0)
	draw_line(d * 26.0, d * (60.0 * pulso + 26.0), Color(1, 1, 1, 0.8), 2.0, true)
	var ponta: Vector2 = d * (60.0 * pulso + 26.0)
	var lado: Vector2 = d.orthogonal() * 5.0
	draw_colored_polygon(PackedVector2Array([ponta + d * 8.0, ponta + lado, ponta - lado]), Color(1, 1, 1, 0.9))

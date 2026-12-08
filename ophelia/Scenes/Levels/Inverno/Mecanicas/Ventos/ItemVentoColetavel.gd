extends Area2D
## Cristal de vento coletável. Chegue perto e aperte F para pegar. Depois: segure F e clique para plantar
## (veja PortadorItemVento). Cada instância tem a própria arte (Artes/Imagem), quantidade e área.

signal coletado(jogador: Node2D)

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")
const Portador = preload("res://Scenes/Levels/Inverno/Mecanicas/Ventos/PortadorItemVento.gd")

@export var tecla: Key = KEY_F
@export_range(1, 9, 1) var quantidade: int = 1
## 0 = não volta. Acima de 0 reaparece depois desses segundos (bom para testes).
@export_range(0.0, 120.0, 1.0) var reaparecer_apos: float = 0.0
@export_flags_2d_physics var mascara_jogador: int = Util.MASCARA_JOGADOR
@export_group("Visual provisório")
@export var desenhar_provisorio: bool = true
@export var cor: Color = Color(0.75, 0.95, 1.0, 1.0)

@onready var _artes: Node2D = get_node_or_null("Artes") as Node2D

var _tempo: float = 0.0
var _perto: bool = false
var _ativo: bool = true

# Preparar o nó
# ---------------------
# Configura a detecção do jogador.
func _ready() -> void:

	collision_layer = 0
	collision_mask = mascara_jogador
	monitorable = false

# Atualizar a cada quadro
# ---------------------
# Flutua e mostra a dica "F" quando a Ophelia está perto.
func _process(delta: float) -> void:

	_tempo += delta
	_perto = _ativo and _jogador_na_area() != null
	queue_redraw()

	if _artes != null:

		_artes.position.y = sin(_tempo * 2.2) * 4.0

# Entrada
# ---------------------
# F perto do cristal = pegar.
func _input(event: InputEvent) -> void:

	if not _ativo or not (event is InputEventKey) or not event.pressed or event.echo:

		return

	if event.physical_keycode != tecla and event.keycode != tecla:

		return

	var jogador: Node2D = _jogador_na_area()

	if jogador != null:

		_coletar(jogador)
		get_viewport().set_input_as_handled()

# Jogador na área
# ---------------------
# A Ophelia que está dentro da área (ou null).
func _jogador_na_area() -> Node2D:

	for corpo in get_overlapping_bodies():

		if Util.eh_jogador(corpo):

			return corpo as Node2D

	return null

# Coletar
# ---------------------
# Entrega os cristais ao portador (criado na Ophelia se ainda não existir) e some.
func _coletar(jogador: Node2D) -> void:

	var portador: Node = jogador.get_node_or_null("PortadorItemVento")

	if portador == null:

		portador = Portador.new()
		portador.name = "PortadorItemVento"
		jogador.add_child(portador)

	portador.call("adicionar", quantidade)
	coletado.emit(jogador)
	_ativo = false
	visible = false
	set_deferred("monitoring", false)

	if reaparecer_apos > 0.0:

		await get_tree().create_timer(reaparecer_apos).timeout
		_ativo = true
		visible = true
		monitoring = true

	else:

		queue_free()

# Desenhar
# ---------------------
# Cristal provisório com a dica de tecla.
func _draw() -> void:

	if not _ativo:

		return

	var arte: bool = false

	if _artes != null:

		for filho in _artes.get_children():

			if filho is Sprite2D and (filho as Sprite2D).texture != null:

				arte = true

	if desenhar_provisorio and not arte:

		var y: float = sin(_tempo * 2.2) * 4.0
		var losango := PackedVector2Array([Vector2(0, -22 + y), Vector2(13, y), Vector2(0, 22 + y), Vector2(-13, y)])
		draw_colored_polygon(losango, Color(cor.r, cor.g, cor.b, 0.85))
		draw_polyline(losango + PackedVector2Array([losango[0]]), Color(1, 1, 1, 0.95), 2.0)

	if _perto:

		draw_circle(Vector2(0, -46), 13.0, Color(0, 0, 0, 0.55))
		draw_string(ThemeDB.fallback_font, Vector2(-5, -40), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

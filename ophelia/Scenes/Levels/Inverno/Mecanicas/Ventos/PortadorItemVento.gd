extends Node2D
## Carrega os "cristais de vento" da Ophelia. É criado sozinho pelo item coletável (nada para configurar).
## Segure F e clique com o mouse: o cristal é plantado perto dos pés e APONTA para onde o mouse está.
## O clique é consumido aqui (antes da entrada da Ophelia), então não dispara o gancho do lenço.
## Enquanto F está segurado aparece uma seta de pontaria.

signal quantidade_alterada(quantidade: int)

const CENA_PLANTADO: PackedScene = preload("res://Scenes/Levels/Inverno/Mecanicas/Ventos/ItemVentoPlantado.tscn")

@export var tecla: Key = KEY_F
@export var altura_da_colocacao: float = 24.0

var quantidade: int = 0
var _jogador: Node2D = null
var _hud: CanvasLayer = null
var _texto: Label = null

# Preparar o nó
# ---------------------
# Fica sempre na posição da Ophelia sem herdar escala ou rotação dela.
func _ready() -> void:

	top_level = true
	z_index = 20
	_jogador = get_parent() as Node2D
	_criar_hud()
	_atualizar_hud()

# Adicionar
# ---------------------
# Soma cristais ao inventário.
func adicionar(n: int = 1) -> void:

	quantidade += n
	_atualizar_hud()
	quantidade_alterada.emit(quantidade)

# Atualizar a cada quadro
# ---------------------
# Segue a Ophelia e redesenha a seta.
func _process(_delta: float) -> void:

	if _jogador != null:

		global_position = _jogador.global_position

	queue_redraw()

# Entrada
# ---------------------
# F + clique esquerdo planta o cristal. Usa _input para ser o primeiro e consumir o clique.
func _input(event: InputEvent) -> void:

	if quantidade <= 0 or _jogador == null:

		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.is_physical_key_pressed(tecla):

		_plantar()
		get_viewport().set_input_as_handled()

# Plantar
# ---------------------
# Cria o cristal plantado nos pés da Ophelia, apontando para o mouse.
func _plantar() -> void:

	var origem: Vector2 = _jogador.global_position + Vector2(0.0, -altura_da_colocacao)
	var direcao: Vector2 = (get_global_mouse_position() - origem).normalized()

	if direcao.length() < 0.1:

		direcao = Vector2.RIGHT

	var plantado: Node2D = CENA_PLANTADO.instantiate() as Node2D
	plantado.set("direcao", direcao)
	_jogador.get_parent().add_child(plantado)
	plantado.global_position = origem
	quantidade -= 1
	_atualizar_hud()
	quantidade_alterada.emit(quantidade)

# Desenhar
# ---------------------
# Seta de pontaria enquanto a tecla está segurada.
func _draw() -> void:

	if quantidade <= 0 or not Input.is_physical_key_pressed(tecla):

		return

	var origem: Vector2 = Vector2(0.0, -altura_da_colocacao)
	var alvo: Vector2 = get_global_mouse_position() - global_position
	var direcao: Vector2 = (alvo - origem).normalized()
	var fim: Vector2 = origem + direcao * 90.0
	var lado: Vector2 = direcao.orthogonal() * 8.0
	draw_line(origem, fim, Color(0.85, 0.97, 1.0, 0.9), 2.5, true)
	draw_colored_polygon(PackedVector2Array([fim + direcao * 12.0, fim + lado, fim - lado]), Color(0.85, 0.97, 1.0, 0.95))
	draw_circle(origem, 5.0, Color(1, 1, 1, 0.85))

# Criar HUD
# ---------------------
# Texto discreto no canto: só aparece com cristais no inventário.
func _criar_hud() -> void:

	_hud = CanvasLayer.new()
	_hud.layer = 11
	add_child(_hud)
	_texto = Label.new()
	_texto.position = Vector2(24.0, 120.0)
	_texto.add_theme_font_size_override("font_size", 20)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_texto)

# Atualizar HUD
# ---------------------
# Mostra a quantidade e a dica de uso.
func _atualizar_hud() -> void:

	if _texto == null:

		return

	_texto.visible = quantidade > 0
	_texto.text = "Cristal de vento x%d   (segure F e clique para plantar)" % quantidade

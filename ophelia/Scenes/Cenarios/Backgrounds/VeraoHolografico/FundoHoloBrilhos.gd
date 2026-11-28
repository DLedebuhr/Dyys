@tool
class_name FundoHoloBrilhos
extends Node2D
## BRILHOS DELICADOS: poucos brilhos de 4 pontas em losango fino (como cristais), com um traço de luz horizontal bem sutil.
## Não são "faíscas soltas": ficam concentrados perto do eixo da luz e cintilam muito devagar. Coordenadas de TELA.

var tela: Vector2 = Vector2(1152.0, 648.0)
var luz_px: Vector2 = Vector2(576.0, 260.0)
var quantidade: int = 16
var tamanho: float = 1.0
var intensidade: float = 0.8
var concentracao: float = 0.6        # 0 = espalhados; 1 = bem perto do eixo da luz
var animado: bool = true
var semente: int = 5
var cores: Array[Color] = [Color("FFFFFF"), Color("FED48A"), Color("FFC661"), Color("FEA666")]

var _itens: Array[Dictionary] = []
var _t: float = 0.0

# Preparar o nó
# ---------------------
# Mistura aditiva: os brilhos somam luz sobre o fundo.
func _ready() -> void:

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	reconstruir()

# Reconstruir
# ---------------------
# Sorteia (com semente) posição, tamanho e fase de cada brilho.
func reconstruir() -> void:

	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_itens.clear()

	for i in maxi(quantidade, 0):

		var x: float = lerpf(rng.randf(), clampf(luz_px.x / maxf(tela.x, 1.0) + rng.randfn(0.0, 0.2), 0.02, 0.98), concentracao)
		var y: float = rng.randf_range(0.12, 0.95)
		var grande: bool = rng.randf() < 0.22
		_itens.append({
			"pos": Vector2(x, y),
			"tam": rng.randf_range(11.0, 20.0) if grande else rng.randf_range(4.0, 10.0),
			"fase": rng.randf() * TAU,
			"vel": rng.randf_range(0.25, 0.7),
			"cor": rng.randi() % maxi(cores.size(), 1),
			"traco": grande,
		})

	queue_redraw()

# Atualizar
# ---------------------
# Cintilação lenta (só em jogo).
func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not animado:

		return

	_t += delta
	queue_redraw()

# Desenhar
# ---------------------
# Losango fino de 4 pontas + traço de luz opcional.
func _draw() -> void:

	for it in _itens:

		var pisca: float = 0.5 + 0.5 * sin(_t * it["vel"] * TAU * 0.5 + it["fase"]) if animado else 0.8
		var a: float = intensidade * (0.25 + 0.75 * pisca * pisca)
		var c: Color = cores[it["cor"]] if not cores.is_empty() else Color.WHITE
		var p: Vector2 = it["pos"] * tela
		var r: float = it["tam"] * tamanho * (0.8 + 0.3 * pisca)
		var cor: Color = Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))
		# losango alongado na vertical (ponta fina), como os brilhos de cristal
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.22, 0), p + Vector2(0, r), p + Vector2(-r * 0.22, 0)]), cor)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.7, 0), p + Vector2(0, -r * 0.1), p + Vector2(r * 0.7, 0), p + Vector2(0, r * 0.1)]), Color(cor.r, cor.g, cor.b, cor.a * 0.7))

		if it["traco"]:

			var l: float = r * 6.0
			var forte := Color(c.r, c.g, c.b, cor.a * 0.28)
			var zero := Color(c.r, c.g, c.b, 0.0)
			draw_primitive(PackedVector2Array([p + Vector2(-l, 0), p + Vector2(0, -0.8), p + Vector2(0, 0.8)]), PackedColorArray([zero, forte, forte]), PackedVector2Array())
			draw_primitive(PackedVector2Array([p + Vector2(l, 0), p + Vector2(0, 0.8), p + Vector2(0, -0.8)]), PackedColorArray([zero, forte, forte]), PackedVector2Array())

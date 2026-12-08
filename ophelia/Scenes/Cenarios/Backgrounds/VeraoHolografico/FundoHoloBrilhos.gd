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
		# Estrela de quatro pontas proporcionais, com reentrancias suaves.
		# Sem os longos tracos horizontais da versao anterior.
		# O nucleo discreto mantem o brilho sem modificar cores nem intensidade.
		var ponta_x: float = r * 0.88
		var ponta_y: float = r
		var cintura: float = r * 0.13
		var estrela := PackedVector2Array([
			p + Vector2(0.0, -ponta_y),
			p + Vector2(cintura, -cintura),
			p + Vector2(ponta_x, 0.0),
			p + Vector2(cintura, cintura),
			p + Vector2(0.0, ponta_y),
			p + Vector2(-cintura, cintura),
			p + Vector2(-ponta_x, 0.0),
			p + Vector2(-cintura, -cintura),
		])
		draw_colored_polygon(estrela, cor)
		# Centro luminoso pequeno, sem alongar as pontas.
		draw_circle(p, r * 0.12, Color(c.r, c.g, c.b, cor.a * 0.5))

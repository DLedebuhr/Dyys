@tool
class_name EfeitoLente
extends Node2D
## Efeito de "olhar para o sol" e luz em primeiro plano. Tudo é geometria 2D desenhada por código, em coordenadas
## de TELA (pixels), sem texturas externas:
##   FLARE      : hexágonos, círculos, anéis e brilhos ao longo do eixo que passa pelo sol e pelo centro da tela,
##                mais um brilho estrelado delicado sobre o sol. Reage à posição do sol na tela e aparece "ocasionalmente".
##   MANCHAS    : manchas de luz translúcidas perto das bordas.
##   RAIOS      : raios muito suaves, largos e quase transparentes, que cruzam parcialmente a frente.
##   BRILHOS    : pequenas cintilações atmosféricas nas bordas.
## Cada grupo liga/desliga individualmente. Configurado pelo BackgroundVerao.

var tela: Vector2 = Vector2(1152.0, 648.0)
var sol_px: Vector2 = Vector2(576.0, 270.0)
var deslocamento_camera: Vector2 = Vector2.ZERO
var flare_ativo: bool = true
var manchas_ativas: bool = true
var raios_frente_ativos: bool = true
var brilhos_ativos: bool = true
var quantidade: int = 6
var intensidade_min: float = 0.15
var intensidade_max: float = 0.7
var tamanho: float = 1.0
var opacidade: float = 0.5
var velocidade_transicao: float = 1.5
var sensibilidade: float = 1.0
var ocasional: bool = true
var cores: Array[Color] = [Color("FED48A"), Color("FEA666"), Color("D34D8C"), Color("B94D92"), Color("FFC661")]
var intensidade_frente: float = 0.6
var fator_qualidade: float = 1.0
var animar_secundarias: bool = true
var semente: int = 21

var _flares: Array[Dictionary] = []
var _manchas: Array[Dictionary] = []
var _raios: Array[Dictionary] = []
var _brilhos: Array[Dictionary] = []
var _intensidade: float = 0.0
var _t: float = 0.0
var _tex_suave: GradientTexture2D

# Preparar o nó
# ---------------------
# Mistura aditiva (a luz soma com o fundo) e gradiente radial procedural.
func _ready() -> void:

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.0)])
	_tex_suave = GradientTexture2D.new()
	_tex_suave.gradient = g
	_tex_suave.fill = GradientTexture2D.FILL_RADIAL
	_tex_suave.fill_from = Vector2(0.5, 0.5)
	_tex_suave.fill_to = Vector2(1.0, 0.5)
	_tex_suave.width = 128
	_tex_suave.height = 128
	reconstruir()

# Reconstruir
# ---------------------
# Sorteia (com semente) os elementos de cada grupo.
func reconstruir() -> void:

	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_flares.clear()
	_manchas.clear()
	_raios.clear()
	_brilhos.clear()
	var n: int = maxi(int(round(float(quantidade) * fator_qualidade)), 0)

	for i in n:

		var f: float = (float(i) + rng.randf() * 0.6) / float(maxi(n, 1))
		var grande: bool = i == 1
		_flares.append({
			"k": lerpf(-0.3, 1.55, f),
			"tipo": 0 if (grande or rng.randf() < 0.45) else (1 if rng.randf() < 0.6 else 2),
			"tam": rng.randf_range(0.2, 0.3) if grande else rng.randf_range(0.025, 0.12),
			"alfa": 0.05 if grande else rng.randf_range(0.04, 0.13),
			"cor": rng.randi() % maxi(cores.size(), 1),
			"rot": rng.randf() * TAU,
		})

	for i in int(round(4.0 * fator_qualidade)):

		var lado: int = rng.randi() % 4
		var u: float = rng.randf_range(0.1, 0.9)
		var pos: Vector2 = Vector2(u, 0.0) if lado == 0 else (Vector2(u, 1.0) if lado == 1 else (Vector2(0.0, u) if lado == 2 else Vector2(1.0, u)))
		_manchas.append({"pos": pos, "tam": rng.randf_range(0.22, 0.45), "alfa": rng.randf_range(0.05, 0.11), "fase": rng.randf() * TAU, "cor": rng.randi() % maxi(cores.size(), 1)})

	for i in int(round(3.0 * fator_qualidade)):

		_raios.append({"desvio": rng.randf_range(-35.0, 35.0), "largura": rng.randf_range(3.5, 7.0), "alfa": rng.randf_range(0.035, 0.07), "fase": rng.randf() * TAU})

	for i in int(round(10.0 * fator_qualidade)):

		var lado: int = rng.randi() % 4
		var u: float = rng.randf()
		var b: float = rng.randf_range(0.0, 0.12)
		var pos: Vector2 = Vector2(u, b) if lado == 0 else (Vector2(u, 1.0 - b) if lado == 1 else (Vector2(b, u) if lado == 2 else Vector2(1.0 - b, u)))
		_brilhos.append({"pos": pos, "tam": rng.randf_range(5.0, 12.0), "fase": rng.randf() * TAU, "vel": rng.randf_range(0.5, 1.2)})

	queue_redraw()

# Atualizar
# ---------------------
# Suaviza a intensidade (sem flashes) e redesenha. No editor mostra uma pré-visualização estática.
func _process(delta: float) -> void:

	if Engine.is_editor_hint():

		_intensidade = lerpf(intensidade_min, intensidade_max, 0.6)
		return

	_t += delta
	var centro: Vector2 = tela * 0.5
	var proximidade: float = clampf(1.0 - sol_px.distance_to(centro) / (0.5 * tela.length()), 0.0, 1.0)
	var alvo: float = lerpf(intensidade_min, intensidade_max, lerpf(1.0, proximidade, clampf(sensibilidade, 0.0, 1.0)))

	if ocasional:

		var onda: float = sin(_t * 0.23) + 0.5 * sin(_t * 0.11 + 2.0)
		alvo *= lerpf(0.25, 1.0, smoothstep(-0.4, 0.8, onda))

	_intensidade = lerpf(_intensidade, alvo, 1.0 - exp(-velocidade_transicao * delta))
	queue_redraw()

# Desenhar
# ---------------------
# Cada grupo é opcional e tem a sua própria força.
func _draw() -> void:

	if _tex_suave == null or tela.x <= 1.0:

		return

	var luz: float = _intensidade if not Engine.is_editor_hint() else lerpf(intensidade_min, intensidade_max, 0.6)

	if flare_ativo:

		_desenhar_flare(luz)

	var fg: float = clampf(intensidade_frente, 0.0, 1.0)

	if fg <= 0.0:

		return

	if manchas_ativas:

		_desenhar_manchas(fg)

	if raios_frente_ativos:

		_desenhar_raios(fg)

	if brilhos_ativos:

		_desenhar_brilhos(fg)

# Flare
# ---------------------
# Elementos de lente ao longo do eixo sol-centro, mais o brilho estrelado sobre o sol.
func _desenhar_flare(luz: float) -> void:

	var centro: Vector2 = tela * 0.5
	var eixo: Vector2 = centro - sol_px

	# brilho estrelado delicado sobre o sol
	_estrela(sol_px, tela.y * 0.10 * tamanho, 0.16 * luz * opacidade * 2.0, Color(1.0, 0.97, 0.88))

	for fl in _flares:

		var cor_base: Color = cores[fl["cor"]] if not cores.is_empty() else Color.WHITE
		var parallax: Vector2 = -deslocamento_camera * 0.012 * (1.0 + fl["k"] * 0.8)
		var pos: Vector2 = sol_px + eixo * fl["k"] + parallax
		var raio: float = fl["tam"] * tela.y * tamanho
		var alfa: float = fl["alfa"] * opacidade * luz * 1.6
		var cor: Color = Color(cor_base.r, cor_base.g, cor_base.b, clampf(alfa, 0.0, 1.0))

		match int(fl["tipo"]):

			0:

				_hexagono(pos, raio, fl["rot"], cor)

				if raio > tela.y * 0.1:

					_hexagono(pos, raio * 0.66, fl["rot"], Color(cor.r, cor.g, cor.b, cor.a * 0.8))

			1:

				draw_circle(pos, raio * 0.7, cor, true, -1.0, true)

			2:

				draw_arc(pos, raio * 0.85, 0.0, TAU, 40, cor, maxf(raio * 0.07, 1.2), true)

	# halo largo, muito discreto, no meio do eixo
	var m: Vector2 = sol_px + eixo * 0.5
	var r: float = tela.y * 0.35 * tamanho
	var c0: Color = cores[0] if not cores.is_empty() else Color.WHITE
	draw_texture_rect(_tex_suave, Rect2(m - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color(c0.r, c0.g, c0.b, 0.12 * luz * opacidade * 2.0))

# Manchas de luz
# ---------------------
# Manchas translúcidas e suaves perto das bordas, flutuando devagar.
func _desenhar_manchas(fg: float) -> void:

	for m in _manchas:

		var mexe: float = 0.015 * sin(_t * 0.15 + m["fase"]) if animar_secundarias else 0.0
		var pos: Vector2 = (m["pos"] + Vector2(mexe, -mexe * 0.6)) * tela - deslocamento_camera * 0.02
		var r: float = m["tam"] * tela.y * tamanho
		var cor: Color = cores[m["cor"]] if not cores.is_empty() else Color.WHITE
		draw_texture_rect(_tex_suave, Rect2(pos - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color(cor.r, cor.g, cor.b, m["alfa"] * fg * 1.5))

# Raios suaves na frente
# ---------------------
# Triângulos largos e quase transparentes saindo do sol e passando parcialmente pela tela.
func _desenhar_raios(fg: float) -> void:

	var diag: float = tela.length() * 1.3
	var base_ang: float = (tela * 0.5 - sol_px).angle()
	var c: Color = cores[1] if cores.size() > 1 else Color.WHITE

	for r in _raios:

		var vive: float = 0.7 + 0.3 * sin(_t * 0.25 + r["fase"]) if animar_secundarias else 1.0
		var ang: float = base_ang + deg_to_rad(r["desvio"]) + (0.02 * sin(_t * 0.1 + r["fase"]) if animar_secundarias else 0.0)
		var lg: float = deg_to_rad(r["largura"]) * 0.5
		var forte := Color(c.r, c.g, c.b, r["alfa"] * fg * vive * 1.2)
		var zero := Color(c.r, c.g, c.b, 0.0)
		draw_primitive(PackedVector2Array([sol_px, sol_px + Vector2.from_angle(ang + lg) * diag, sol_px + Vector2.from_angle(ang - lg) * diag]), PackedColorArray([forte, zero, zero]), PackedVector2Array())

# Brilhos atmosféricos
# ---------------------
# Pequenas cintilações de 4 pontas perto das bordas.
func _desenhar_brilhos(fg: float) -> void:

	for b in _brilhos:

		var pisca: float = 0.5 + 0.5 * sin(_t * b["vel"] + b["fase"]) if animar_secundarias else 0.7
		_estrela(b["pos"] * tela - deslocamento_camera * 0.03, b["tam"] * tamanho, 0.5 * fg * pisca * pisca, Color(1.0, 0.95, 0.8))

# Estrela de 4 pontas
# ---------------------
# Brilho estrelado vetorial: pontas longas e finas.
func _estrela(centro: Vector2, tam: float, alfa: float, cor: Color) -> void:

	if alfa <= 0.002:

		return

	var pts := PackedVector2Array()
	var inter: float = tam * 0.12

	for i in 8:

		var ang: float = float(i) * PI * 0.25 - PI * 0.5
		var raio: float = tam if i % 2 == 0 else inter
		pts.append(centro + Vector2.from_angle(ang) * raio)

	draw_colored_polygon(pts, Color(cor.r, cor.g, cor.b, clampf(alfa, 0.0, 1.0)))

# Hexágono
# ---------------------
# Polígono regular de 6 lados.
func _hexagono(centro: Vector2, raio: float, rot: float, cor: Color) -> void:

	var pts := PackedVector2Array()

	for i in 6:

		pts.append(centro + Vector2.from_angle(rot + float(i) * TAU / 6.0) * raio)

	draw_colored_polygon(pts, cor)

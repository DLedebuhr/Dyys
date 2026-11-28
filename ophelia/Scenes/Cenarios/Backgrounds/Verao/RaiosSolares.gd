@tool
class_name RaiosSolares
extends Node2D
## Raios solares decorativos (NÃO causam dano; nada de colisão). Triângulos muito alongados que saem do sol,
## com transparência gradual até a ponta, larguras e comprimentos diferentes e animação lenta e orgânica.
## Desenhado em coordenadas de TELA (pixels). Configurado pelo BackgroundVerao.

var origem: Vector2 = Vector2(576.0, 270.0)
var raio_inicio: float = 130.0          # px: onde os raios começam (borda do disco)
var diagonal_tela: float = 1300.0       # px
var quantidade: int = 36
var angulo_inicial: float = -175.0      # graus (0 = direita, 90 = baixo, -90 = cima)
var angulo_final: float = -5.0
var comprimento_min: float = 0.35       # fração da diagonal
var comprimento_max: float = 1.1
var largura_min: float = 0.35           # graus (largura angular da ponta)
var largura_max: float = 2.4
var intensidade: float = 1.0
var opacidade: float = 0.30
var animado: bool = true
var velocidade: float = 1.0
var oscilacao_angular: float = 0.4      # graus
var semente: int = 7
var cor_a: Color = Color(1.0, 0.776, 0.38)
var cor_b: Color = Color(0.996, 0.651, 0.4)
## Vem do sol, para pulsar em sincronia.
var fator_pulso: float = 1.0

var _raios: Array[Dictionary] = []
var _t: float = 0.0

# Reconstruir
# ---------------------
# Sorteia (com semente) os parâmetros de cada raio. Chamado quando algo da distribuição muda.
func reconstruir() -> void:

	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_raios.clear()

	for i in maxi(quantidade, 0):

		var f: float = (float(i) + rng.randf_range(-0.35, 0.35)) / float(maxi(quantidade - 1, 1))
		var longo: bool = rng.randf() < 0.28
		_raios.append({
			"angulo": lerpf(angulo_inicial, angulo_final, clampf(f, 0.0, 1.0)),
			"comprimento": lerpf(comprimento_min, comprimento_max, rng.randf() if longo else rng.randf() * 0.55),
			"largura": lerpf(largura_min, largura_max, rng.randf()),
			"opacidade": rng.randf_range(0.35, 1.0) * (0.3 if rng.randf() < 0.18 else 1.0),
			"fase": rng.randf() * TAU,
			"vel": rng.randf_range(0.5, 1.3),
			"cor": rng.randf(),
		})

	queue_redraw()

# Atualizar
# ---------------------
# Animação lenta só em jogo (no editor o desenho fica estático).
func _process(delta: float) -> void:

	if not animado or Engine.is_editor_hint():

		return

	_t += delta * velocidade
	queue_redraw()

# Desenhar
# ---------------------
# Cada raio: triângulo principal + triângulo de halo mais largo e fraco, ambos com vertex alpha.
func _draw() -> void:

	if _raios.is_empty():

		return

	for r in _raios:

		var oscila: float = sin(_t * 0.6 * r["vel"] + r["fase"]) if animado else 0.0
		var ang: float = deg_to_rad(r["angulo"] + oscilacao_angular * oscila)
		var comp: float = diagonal_tela * r["comprimento"] * (1.0 + 0.05 * sin(_t * 0.4 * r["vel"] + r["fase"] * 1.7))
		var alfa: float = opacidade * intensidade * r["opacidade"] * (0.78 + 0.22 * sin(_t * 0.9 * r["vel"] + r["fase"])) * fator_pulso
		var cor: Color = cor_a.lerp(cor_b, r["cor"])
		var dir: Vector2 = Vector2.from_angle(ang)
		var largura: float = deg_to_rad(r["largura"]) * 0.5
		var base: Vector2 = origem + dir * raio_inicio
		var fim: float = raio_inicio + comp

		# halo do raio (mais largo, mais fraco)
		_triangulo(origem + dir * raio_inicio, origem + Vector2.from_angle(ang + largura * 2.4) * fim, origem + Vector2.from_angle(ang - largura * 2.4) * fim, cor, alfa * 0.32)
		# núcleo do raio
		_triangulo(base, origem + Vector2.from_angle(ang + largura) * fim, origem + Vector2.from_angle(ang - largura) * fim, cor, alfa)

# Triângulo com transparência gradual
# ---------------------
# Opaco no vértice próximo ao sol e totalmente transparente na ponta.
func _triangulo(ponta_base: Vector2, a: Vector2, b: Vector2, cor: Color, alfa: float) -> void:

	var forte := Color(cor.r, cor.g, cor.b, clampf(alfa, 0.0, 1.0))
	var zero := Color(cor.r, cor.g, cor.b, 0.0)
	draw_primitive(PackedVector2Array([ponta_base, a, b]), PackedColorArray([forte, zero, zero]), PackedVector2Array())

@tool
class_name NeveInverno
extends Node2D
## UMA camada de neve caindo, em coordenadas de TELA. O FundoInverno usa três: longe, meio e perto
## (a de perto fica acima da personagem).
##
## Mistura FLOCOS (recortes do atlas de flocos do SVG, 9 colunas x 1 linha, brancos com alfa) e BOLINHAS
## de neve (textura radial macia criada por código). Pequenos e delicados: o tamanho é em pixels para uma
## tela de 648 px de altura e escala com a resolução.
## Movimento: queda lenta com balanço lateral (pêndulo), vento com rajadas lentas, rotação suave e um leve
## achatamento do floco. Sem física e sem nós por partícula: uma chamada de desenho por flocos/bolinha.

## Atlas de flocos (9 colunas x 1 linha). Pode ser trocado por outro no mesmo formato.
@export var textura_flocos: Texture2D = null:
	set(v):
		textura_flocos = v
		queue_redraw()

var tela: Vector2 = Vector2(1152.0, 648.0)
var colunas: int = 9
var quantidade: int = 40
## 0 = só bolinhas; 1 = só flocos.
var proporcao_flocos: float = 0.4
var opacidade: float = 0.8
## Tamanho VISÍVEL do floco (min, max), em px de uma tela de 648 px de altura.
var tamanho_floco: Vector2 = Vector2(9.0, 15.0)
var tamanho_bolinha: Vector2 = Vector2(2.0, 4.0)
## Fração da célula do atlas ocupada pelo floco (o resto é margem para o desfoque). Deve casar com o atlas.
var fracao_floco: float = 0.72
## 0 = bolinha com borda definida; 1 = bolinha totalmente desfocada.
var suavidade_bolinhas: float = 0.3
var velocidade_queda: Vector2 = Vector2(28.0, 52.0)
var balanco: Vector2 = Vector2(10.0, 24.0)
var vento: float = 10.0
var cor: Color = Color(0.94, 0.96, 1.0, 1.0)
## 0 = nada; 1 = a neve quase some ao passar pelo centro da tela (onde costuma estar a personagem).
var proteger_centro: float = 0.0
var semente: int = 11
var animado: bool = true

var _particulas: Array[Dictionary] = []
var _t: float = 0.0
var _escala_tela: float = 1.0
var _margem: float = 60.0
var _textura_ponto: Texture2D = null

# Reconstruir
# ---------------------
# Sorteia as partículas (determinístico pela semente), já espalhadas pela tela: sem "chuva inicial".
func reconstruir() -> void:

	_particulas.clear()
	_escala_tela = maxf(tela.y, 1.0) / 648.0
	_margem = (tamanho_floco.y + 40.0) * _escala_tela
	_textura_ponto = _criar_textura_ponto()
	var rng := RandomNumberGenerator.new()
	rng.seed = semente

	for i in range(maxi(quantidade, 0)):

		var eh_floco: bool = rng.randf() < proporcao_flocos and textura_flocos != null
		var tamanho: float = rng.randf_range(tamanho_floco.x, tamanho_floco.y) if eh_floco else rng.randf_range(tamanho_bolinha.x, tamanho_bolinha.y)
		_particulas.append({
			"x": rng.randf_range(-_margem, tela.x + _margem),
			"y": rng.randf_range(-_margem, tela.y + _margem),
			"floco": eh_floco,
			"tamanho": tamanho * _escala_tela,
			"vy": rng.randf_range(velocidade_queda.x, velocidade_queda.y) * _escala_tela,
			"amp": rng.randf_range(balanco.x, balanco.y) * _escala_tela,
			"freq": rng.randf_range(0.5, 1.2),
			"fase": rng.randf() * TAU,
			"rot": rng.randf() * TAU,
			"giro": rng.randf_range(-0.35, 0.35),
			"quadro": rng.randi() % maxi(colunas, 1),
			"vento": rng.randf_range(0.7, 1.3),
			"alfa": rng.randf_range(0.6, 1.0),
			"tombo_freq": rng.randf_range(0.5, 1.3),
			"tombo_fase": rng.randf() * TAU,
		})

	queue_redraw()

func _process(delta: float) -> void:

	if not animado or _particulas.is_empty():

		return

	var dt: float = minf(delta, 0.05)
	_t += dt
	var rajada: float = 0.5 * sin(_t * 0.11) + 0.5 * sin(_t * 0.27 + 1.3)
	var vento_atual: float = vento * (1.0 + 0.7 * rajada) * _escala_tela

	for p in _particulas:

		var lateral: float = float(p["amp"]) * cos(_t * float(p["freq"]) + float(p["fase"]))
		p["x"] = float(p["x"]) + (vento_atual * float(p["vento"]) + lateral) * dt
		p["y"] = float(p["y"]) + float(p["vy"]) * (0.88 + 0.12 * cos(_t * 0.8 + float(p["fase"]))) * dt
		p["rot"] = float(p["rot"]) + float(p["giro"]) * dt

		if float(p["y"]) > tela.y + _margem:

			p["y"] = -_margem - randf() * 60.0
			p["x"] = randf_range(-_margem, tela.x + _margem)

		elif float(p["x"]) > tela.x + _margem:

			p["x"] = -_margem

		elif float(p["x"]) < -_margem:

			p["x"] = tela.x + _margem

	queue_redraw()

# Fator de centro
# ---------------------
# Reduz a opacidade perto do centro da tela, onde costuma estar a personagem.
func _fator_centro(x: float, y: float) -> float:

	if proteger_centro <= 0.0:

		return 1.0

	var dx: float = (x - tela.x * 0.5) / (tela.x * 0.22)
	var dy: float = (y - tela.y * 0.55) / (tela.y * 0.38)
	var distancia: float = sqrt(dx * dx + dy * dy)
	return 1.0 - proteger_centro * (1.0 - smoothstep(0.5, 1.3, distancia))

# Criar textura da bolinha
# ---------------------
# Círculo branco macio (radial). Quanto maior a suavidade, mais desfocado.
func _criar_textura_ponto() -> Texture2D:

	var gradiente := Gradient.new()
	var duro: float = clampf(1.0 - suavidade_bolinhas, 0.0, 1.0)
	gradiente.offsets = PackedFloat32Array([0.0, 0.25 + 0.45 * duro, 1.0])
	gradiente.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.85 * duro + 0.15), Color(1, 1, 1, 0)])
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.0, 0.5)
	textura.width = 64
	textura.height = 64
	return textura

# Desenhar
# ---------------------
# Primeiro as bolinhas (sem transformação), depois os flocos (girando e levemente achatados).
func _draw() -> void:

	if _particulas.is_empty():

		return

	if _textura_ponto != null:

		for p in _particulas:

			if bool(p["floco"]):

				continue

			var x: float = float(p["x"])
			var y: float = float(p["y"])
			var raio: float = float(p["tamanho"]) * 1.6
			var alfa: float = opacidade * float(p["alfa"]) * _fator_centro(x, y)
			draw_texture_rect(_textura_ponto, Rect2(x - raio, y - raio, raio * 2.0, raio * 2.0), false, Color(cor.r, cor.g, cor.b, alfa))

	if textura_flocos == null:

		return

	var largura_celula: float = float(textura_flocos.get_width()) / float(maxi(colunas, 1))
	var altura_celula: float = float(textura_flocos.get_height())

	for p in _particulas:

		if not bool(p["floco"]):

			continue

		var x: float = float(p["x"])
		var y: float = float(p["y"])
		var tombo: float = cos(_t * float(p["tombo_freq"]) + float(p["tombo_fase"]))
		var achatamento: float = 0.78 + 0.22 * absf(tombo)
		var lado: float = float(p["tamanho"]) / maxf(fracao_floco, 0.1)
		var alfa: float = opacidade * float(p["alfa"]) * _fator_centro(x, y)
		draw_set_transform(Vector2(x, y), float(p["rot"]), Vector2(1.0, achatamento))
		draw_texture_rect_region(textura_flocos, Rect2(-lado * 0.5, -lado * 0.5, lado, lado), Rect2(float(p["quadro"]) * largura_celula, 0.0, largura_celula, altura_celula), Color(cor.r, cor.g, cor.b, alfa))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

@tool
class_name NuvensOutono
extends Node2D
## NUVENS do fundo de Outono. Mesmo sistema do fundo de Verão: coordenadas de TELA, sem câmera, em camadas
## de profundidade (longe = menor, mais lenta, mais transparente), deslizando devagar e reaparecendo do lado
## oposto SEMPRE fora da tela. Silhuetas de cúmulo (união de círculos sobre uma base achatada) com luz do lado
## do sol, barriga em sombra e halo suave. Cada nuvem é desenhada UMA vez; depois só o nó se move
## (nada é triangulado a cada quadro). Texturas próprias são opcionais e mantêm a cor original.
##
## "filtro_profundidade" permite usar dois nós com a mesma semente: um com as camadas de trás
## (atrás dos raios de luz) e outro com as da frente (diante dos raios).

class NuvemDesenho extends Node2D:

	var poligono: PackedVector2Array = PackedVector2Array()
	var cores: PackedColorArray = PackedColorArray()
	var cor_halo: Color = Color(1.0, 1.0, 1.0, 0.2)

	func _draw() -> void:

		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.08, 1.18))
		draw_colored_polygon(poligono, cor_halo)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_polygon(poligono, cores)

var tela: Vector2 = Vector2(1152.0, 648.0)
var quantidade: int = 14
var opacidade: float = 0.85
var velocidade: Vector2 = Vector2(4.0, 10.0)
var escala: Vector2 = Vector2(0.8, 1.5)
var faixa_vertical: Vector2 = Vector2(0.02, 0.62)
var camadas: int = 4
var cor_luz: Color = Color("FFE8CE")
var cor_sombra: Color = Color("FFB564")
var cores_corpo: Array[Color] = [Color("FFE8CE"), Color("FFD19D"), Color("FFE8CE")]
var semente: int = 21
var animado: bool = true
var texturas: Array[Texture2D] = []
## Posição da luz em fração da tela: define de que lado as nuvens recebem luz.
var luz_posicao: Vector2 = Vector2(0.22, 0.14)
## Só cria nuvens cuja profundidade (0 = longe, 1 = perto) esteja neste intervalo.
var filtro_profundidade: Vector2 = Vector2(0.0, 1.0)

var _nuvens: Array[Dictionary] = []
var _t: float = 0.0
var _periodo: float = 2000.0

# Reconstruir
# ---------------------
# Sorteia as nuvens (determinístico pela semente) e monta as silhuetas. Só roda quando algo muda.
func reconstruir() -> void:

	for filho in get_children():

		filho.queue_free()

	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	_nuvens.clear()
	var validas: Array[Texture2D] = []

	for textura in texturas:

		if textura != null:

			validas.append(textura)

	var maior: float = tela.x * 0.5 * maxf(escala.y, 0.1)
	_periodo = tela.x + 2.0 * (maior + 200.0)
	var total_camadas: int = maxi(camadas, 1)

	for i in range(maxi(quantidade, 0)):

		var camada: int = i % total_camadas
		var profundidade: float = 0.5 if total_camadas == 1 else float(camada) / float(total_camadas - 1)
		var esc: float = rng.randf_range(escala.x, escala.y) * lerpf(0.6, 1.15, profundidade)
		var largura: float = tela.x * rng.randf_range(0.22, 0.4) * esc
		var altura: float = largura * rng.randf_range(0.3, 0.42)
		var corpo: Color = Color("FFD19D")

		if not cores_corpo.is_empty():

			corpo = cores_corpo[rng.randi() % cores_corpo.size()]

		var x_inicial: float = rng.randf() * _periodo
		var y_nuvem: float = lerpf(faixa_vertical.x, faixa_vertical.y, rng.randf()) * tela.y + lerpf(-20.0, 20.0, 1.0 - profundidade)
		var velocidade_nuvem: float = rng.randf_range(velocidade.x, velocidade.y) * lerpf(0.5, 1.3, profundidade)
		var alfa: float = lerpf(0.55, 1.0, profundidade) * rng.randf_range(0.85, 1.0)
		var fase: float = rng.randf() * TAU
		var silhueta: PackedVector2Array = _montar_silhueta(rng, largura, altura)
		var espelhar: bool = rng.randf() < 0.5
		var textura_sorteada: int = rng.randi()

		if profundidade < filtro_profundidade.x - 0.001 or profundidade > filtro_profundidade.y + 0.001:

			continue

		var item: Dictionary = {"x": x_inicial, "y": y_nuvem, "vel": velocidade_nuvem, "fase": fase, "no": null}
		var no_nuvem: Node2D = null

		if not validas.is_empty() and i % 2 == 0:

			var sprite := Sprite2D.new()
			sprite.texture = validas[textura_sorteada % validas.size()]
			sprite.scale = Vector2.ONE * esc
			sprite.flip_h = espelhar
			sprite.modulate = Color(1.0, 1.0, 1.0, opacidade * alfa)
			no_nuvem = sprite

		else:

			var desenho := NuvemDesenho.new()
			desenho.poligono = silhueta
			desenho.cores = _colorir(silhueta, corpo, altura, alfa * opacidade, Vector2(x_inicial, y_nuvem))
			desenho.cor_halo = Color(corpo.r, corpo.g, corpo.b, alfa * opacidade * 0.2)
			no_nuvem = desenho

		add_child(no_nuvem)
		item["no"] = no_nuvem
		_nuvens.append(item)

	_posicionar()

# Colorir
# ---------------------
# Luz do lado do sol (rim), topo claro, barriga em sombra. Cores por vértice, calculadas uma vez.
func _colorir(silhueta: PackedVector2Array, corpo: Color, altura: float, alfa: float, origem: Vector2) -> PackedColorArray:

	var resultado := PackedColorArray()
	var total: int = silhueta.size()
	var alvo_luz: Vector2 = luz_posicao * tela
	var direcao_luz: Vector2 = (alvo_luz - Vector2(fposmod(origem.x, tela.x), origem.y)).normalized()
	var topo: Color = corpo.lerp(cor_luz, 0.7)
	var barriga: Color = corpo.lerp(cor_sombra, 0.75)

	for i in range(total):

		var ponto: Vector2 = silhueta[i]
		var e_base: bool = i >= total - 2
		var altura_relativa: float = clampf(-ponto.y / maxf(altura, 1.0), 0.0, 1.0)
		var cor: Color = barriga.lerp(corpo, smoothstep(0.0, 0.55, altura_relativa)).lerp(topo, smoothstep(0.45, 1.0, altura_relativa))

		if not e_base:

			var normal: Vector2 = Vector2(ponto.x / maxf(altura * 2.0, 1.0), (ponto.y + altura * 0.4) / maxf(altura, 1.0)).normalized()
			var luz_na_borda: float = clampf(normal.dot(direcao_luz) * 0.5 + 0.3, 0.0, 1.0)
			cor = cor.lerp(cor_luz, luz_na_borda * 0.55)

		resultado.append(Color(cor.r, cor.g, cor.b, alfa))

	return resultado

# Montar silhueta
# ---------------------
# Topo = envelope superior de círculos grandes na base e menores por cima; base = linha achatada.
func _montar_silhueta(rng: RandomNumberGenerator, largura: float, altura: float) -> PackedVector2Array:

	var circulos: Array[Vector3] = []
	var total: int = rng.randi_range(6, 8)

	for k in range(total):

		var u: float = float(k) / float(total - 1) * 2.0 - 1.0
		var raio: float = altura * rng.randf_range(0.5, 0.9) * (1.0 - 0.4 * pow(absf(u), 1.5))
		circulos.append(Vector3(u * largura * 0.5, -raio * 0.5, raio))

	for k in range(rng.randi_range(3, 5)):

		var raio_topo: float = altura * rng.randf_range(0.35, 0.55)
		var x_topo: float = rng.randf_range(-0.55, 0.55) * largura * 0.5
		circulos.append(Vector3(x_topo, -altura * rng.randf_range(0.55, 0.85), raio_topo))

	var minimo: float = INF
	var maximo: float = -INF

	for c in circulos:

		minimo = minf(minimo, c.x - c.z)
		maximo = maxf(maximo, c.x + c.z)

	var topo: Array[Vector2] = []
	var passos: int = 64

	for s in range(passos + 1):

		var x: float = lerpf(minimo, maximo, float(s) / float(passos))
		var y_topo: float = 0.0

		for c in circulos:

			var dx: float = x - c.x

			if absf(dx) < c.z:

				y_topo = minf(y_topo, c.y - sqrt(c.z * c.z - dx * dx))

		if y_topo < -0.5:

			topo.append(Vector2(x, y_topo))

	if topo.size() < 3:

		return PackedVector2Array([Vector2(-largura * 0.3, 0.0), Vector2(0.0, -altura * 0.6), Vector2(largura * 0.3, 0.0)])

	var poligono := PackedVector2Array()

	for ponto in topo:

		poligono.append(ponto)

	poligono.append(Vector2(topo[topo.size() - 1].x, 0.0))
	poligono.append(Vector2(topo[0].x, 0.0))
	return poligono

func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not animado or _nuvens.is_empty():

		return

	_t += delta
	_posicionar()

# Posicionar
# ---------------------
# Laço horizontal; a margem larga mantém a volta fora da tela. Só mexe na posição dos nós.
func _posicionar() -> void:

	for nuvem in _nuvens:

		var no_nuvem: Variant = nuvem["no"]

		if no_nuvem != null and is_instance_valid(no_nuvem):

			var x: float = fposmod(float(nuvem["x"]) + float(nuvem["vel"]) * _t, _periodo) - (_periodo - tela.x) * 0.5
			var y: float = float(nuvem["y"]) + 3.0 * sin(_t * 0.15 + float(nuvem["fase"]))
			(no_nuvem as Node2D).position = Vector2(x, y)

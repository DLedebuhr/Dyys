@tool
class_name NuvensVerao
extends Node2D
## Nuvens do fundo de verão: até 8 texturas fornecidas por você (nenhuma é criada ou copiada aqui),
## distribuídas em 3 camadas de profundidade. Os sprites são criados UMA vez (em reconstruir()) e reutilizados:
## ao sair da área permitida a nuvem reaparece do lado oposto, sempre FORA da tela, sem saltos visíveis.
## O parallax é calculado aqui (coordenadas de tela + deslocamento da câmera x fator da camada).
## Configurado pelo BackgroundVerao.

var texturas: Array[Texture2D] = []
## Uma entrada por camada: nome, visivel, quantidade, escala(Vector2), velocidade(Vector2), opacidade(Vector2),
## parallax(float), tintura(Color), forca_tintura(float), faixa_y(Vector2, fração da altura).
var camadas: Array[Dictionary] = []
var tela: Vector2 = Vector2(1152.0, 648.0)
var direcao: float = 1.0
var margem_horizontal: float = 300.0
var espacamento_minimo: float = 260.0
var limite_vertical: Vector2 = Vector2(0.05, 0.70)
var oscilacao_vertical: float = 6.0
var parallax_vertical_maximo: float = 120.0
var semente: int = 11
var oscilar: bool = true

var _containers: Array[Node2D] = []
var _nuvens: Array[Dictionary] = []
var _periodos: Array[float] = []
var _t: float = 0.0
var _cam_ref: Vector2 = Vector2.ZERO
var _tem_ref: bool = false

# Containers das camadas
# ---------------------
# Cria (uma vez) os três nós de camada, de trás para frente. Não são salvos na cena.
func _garantir_containers() -> void:

	if _containers.size() == 3:

		return

	_containers.clear()

	for nome in ["Distante", "Intermediaria", "Proxima"]:

		var c: Node2D = get_node_or_null(nome) as Node2D

		if c == null:

			c = Node2D.new()
			c.name = nome
			add_child(c)

		_containers.append(c)

# Reconstruir
# ---------------------
# Recria os sprites e sorteia a distribuição inicial (já preenchendo o céu). Sem texturas: não faz nada.
func reconstruir() -> void:

	_garantir_containers()

	for c in _containers:

		for filho in c.get_children():

			filho.queue_free()

	_nuvens.clear()
	_periodos.clear()
	var validas: Array[Texture2D] = []

	for t in texturas:

		if t != null:

			validas.append(t)

	if validas.is_empty():

		return

	var rng := RandomNumberGenerator.new()
	rng.seed = semente

	for i in camadas.size():

		var cfg: Dictionary = camadas[i]
		_containers[i].visible = cfg.get("visivel", true)
		var ymin: float = maxf(cfg["faixa_y"].x, limite_vertical.x)
		var ymax: float = minf(cfg["faixa_y"].y, limite_vertical.y)

		if ymax < ymin:

			ymax = ymin

		# maior meia-largura possível desta camada: define o período do laço e a margem fora da tela
		var maior_meia: float = 0.0

		for t in validas:

			maior_meia = maxf(maior_meia, t.get_width() * cfg["escala"].y * 0.5)

		var fora: float = maior_meia + margem_horizontal
		var periodo: float = tela.x + 2.0 * fora
		_periodos.append(periodo)
		var colocadas: Array[Vector2] = []

		for n in int(cfg["quantidade"]):

			var tex: Texture2D = validas[rng.randi() % validas.size()]
			var esc: float = rng.randf_range(cfg["escala"].x, cfg["escala"].y)
			var bx: float = 0.0
			var by: float = 0.0
			var distancia_min: float = espacamento_minimo * clampf(esc / maxf(cfg["escala"].y, 0.01), 0.35, 1.0)

			for tentativa in 40:

				bx = rng.randf() * periodo
				by = rng.randf_range(ymin, ymax) * tela.y
				var livre: bool = true

				for p in colocadas:

					var dx: float = absf(bx - p.x)
					dx = minf(dx, periodo - dx)

					if Vector2(dx, by - p.y).length() < distancia_min:

						livre = false
						break

				if livre:

					break

			colocadas.append(Vector2(bx, by))
			var sprite := Sprite2D.new()
			sprite.texture = tex
			sprite.scale = Vector2.ONE * esc
			sprite.flip_h = rng.randf() < 0.5
			var alfa: float = rng.randf_range(cfg["opacidade"].x, cfg["opacidade"].y)
			var tinta: Color = Color.WHITE.lerp(cfg["tintura"], cfg["forca_tintura"])
			sprite.modulate = Color(tinta.r, tinta.g, tinta.b, alfa)
			_containers[i].add_child(sprite)
			_nuvens.append({
				"sprite": sprite, "camada": i, "base_x": bx, "y": by, "fora": fora,
				"vel": rng.randf_range(cfg["velocidade"].x, cfg["velocidade"].y),
				"parallax": cfg["parallax"], "fase": rng.randf() * TAU,
			})

	_atualizar_posicoes()

# Atualizar
# ---------------------
# Move todas as nuvens (só em jogo; no editor a distribuição fica estática).
func _process(delta: float) -> void:

	if Engine.is_editor_hint() or _nuvens.is_empty():

		return

	_t += delta
	_atualizar_posicoes()

# Atualizar posições
# ---------------------
# x = (posição inicial + deslocamento próprio - câmera x parallax) em laço dentro do período da camada.
# y = altura base + parallax vertical comprimido (tanh) + oscilação, sempre dentro do limite vertical.
func _atualizar_posicoes() -> void:

	var cam: Vector2 = _deslocamento_camera()
	var y_min: float = limite_vertical.x * tela.y
	var y_max: float = limite_vertical.y * tela.y
	var amp: float = maxf(parallax_vertical_maximo, 1.0)

	for n in _nuvens:

		var periodo: float = _periodos[n["camada"]]
		var x: float = fposmod(n["base_x"] + direcao * n["vel"] * _t - cam.x * n["parallax"], periodo) - n["fora"]
		var deslocamento_y: float = amp * tanh((-cam.y * n["parallax"] * 0.6) / amp)
		var bob: float = oscilacao_vertical * sin(_t * 0.35 + n["fase"]) if oscilar else 0.0
		(n["sprite"] as Sprite2D).position = Vector2(x, clampf(n["y"] + deslocamento_y + bob, y_min, y_max))

# Deslocamento da câmera
# ---------------------
# Quanto a câmera do jogo se moveu desde o primeiro quadro (zero no editor ou sem câmera).
func _deslocamento_camera() -> Vector2:

	if Engine.is_editor_hint():

		return Vector2.ZERO

	var cam: Camera2D = get_viewport().get_camera_2d()

	if cam == null:

		return Vector2.ZERO

	var p: Vector2 = cam.get_screen_center_position()

	if not _tem_ref:

		_cam_ref = p
		_tem_ref = true

	return p - _cam_ref

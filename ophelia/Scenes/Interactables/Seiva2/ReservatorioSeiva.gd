@tool
extends Node2D
## Água calma da bacia. Origem na esquerda da superfície.
## Fica ESCONDIDA dentro do vaso (a fonte é vista de frente, sem profundidade):
## existe só para calcular a superfície/ondas e gerar os respingos quando o
## jogador pula dentro. Não tem relação nenhuma com as quedas de água.
@export var tamanho: Vector2 = Vector2(180, 35)
@export var desnivel: float = 0.0
@export_range(0.0, 1.0) var opacidade: float = 0.46
@export var tom: Color = Color("83dfe9")
@export_group("Cores da paleta")
@export var cor_base_agua: Color = Color(0.61, 0.78, 0.84, 1.0)
@export var cor_reflexo_claro: Color = Color(0.96, 0.95, 1.0, 1.0)
@export var cor_reflexo_escuro: Color = Color(0.81, 0.80, 0.90, 1.0)
@export var cor_linha_superficie: Color = Color(0.83, 0.96, 0.97, 0.55)
@export_range(0.0, 3.0) var ondas: float = 0.7
@export var area_calma: Vector2 = Vector2(-1, 20)

@export_group("Visibilidade")
## Desligado por padrão: a superfície não é desenhada. Ligue só para ajustar a posição.
@export var mostrar_superficie: bool = false:
	set(valor):
		mostrar_superficie = valor
		if is_node_ready():
			queue_redraw()

@export_group("Ondulacao ao tocar a agua")
@export_range(0.0, 25.0, 0.5) var amplitude_impacto: float = 11.0
@export_range(20.0, 250.0, 1.0) var velocidade_ondas: float = 110.0
@export_range(10.0, 70.0, 1.0) var largura_onda: float = 29.0
@export_range(0.4, 5.0, 0.1) var amortecimento_ondas: float = 1.9
@export_range(0.4, 5.0, 0.1) var duracao_impacto: float = 2.1

@export_group("Respingos")
@export var respingos_ativos: bool = true
## Impactos mais fracos que isso (passos, chegada de queda) não respingam.
@export_range(0.0, 1.5, 0.01) var forca_minima_respingo: float = 0.2
@export_range(0.0, 3.0, 0.05) var quantidade_respingos: float = 1.0
@export_range(1.0, 8.0, 0.1) var tamanho_respingo: float = 3.5
@export_range(100.0, 2500.0, 10.0) var gravidade_respingo: float = 1100.0
@export var cor_respingo: Color = Color(0.72, 0.92, 0.97, 1.0)

var volume: Polygon2D
var material_volume: ShaderMaterial
var tempo: float = 0.0
var _impactos: Array[Dictionary] = []
var _gotas: Array[Dictionary] = []


# Criar uma onda bidirecional no ponto onde os pes tocaram a agua.
func gerar_onda(x: float, forca: float = 1.0) -> void:
	if Engine.is_editor_hint():
		return
	var w: float = maxf(tamanho.x, 4.0)
	var valor: float = clampf(forca, 0.0, 1.5)
	if valor <= 0.0:
		return
	_impactos.append({"x": clampf(x, 0.0, w), "t": 0.0, "f": valor})
	if _impactos.size() > 12:
		_impactos.pop_front()
	if respingos_ativos and valor >= forca_minima_respingo:
		_respingar(clampf(x, 0.0, w), valor)


func ondas_ativas() -> bool:
	return not _impactos.is_empty()


# Lançar os respingos
# ---------------------
# Gotas em arco para cima a partir do ponto de impacto; somem ao voltar à superfície.
func _respingar(x: float, forca: float) -> void:

	var quantidade: int = int(round((4.0 + 16.0 * forca) * quantidade_respingos))
	var y0: float = _base_y(x)
	for i in range(quantidade):

		var angulo: float = -PI * 0.5 + randf_range(-0.85, 0.85)
		var velocidade: float = randf_range(0.35, 1.0) * (150.0 + 280.0 * forca)
		_gotas.append({
			"p": Vector2(x + randf_range(-8.0, 8.0), y0),
			"v": Vector2.from_angle(angulo) * velocidade,
			"r": randf_range(0.55, 1.0) * tamanho_respingo * (0.6 + 0.5 * forca),
			"t": 0.0,
		})
	while _gotas.size() > 160:

		_gotas.pop_front()


# Altura da superfície em repouso
# ---------------------
# Linha base (sem ondas) usada para saber quando a gota volta para a água.
func _base_y(x: float) -> float:

	return desnivel * clampf(x / maxf(tamanho.x, 1.0), 0.0, 1.0)


# Preparar o reservatório
# ---------------------
# Cria o preenchimento e o material da superfície (usados só se ela estiver visível).
func _ready() -> void:

	volume = Polygon2D.new()
	volume.antialiased = true
	var branco := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	branco.fill(Color.WHITE)
	volume.texture = ImageTexture.create_from_image(branco)
	material_volume = ShaderMaterial.new()
	material_volume.shader = preload("Bacia.gdshader")
	volume.material = material_volume
	add_child(volume)


# Calcular a superfície
# ---------------------
# Mantém o desnível e a área calma com as ondas configuradas.
func altura(x: float) -> float:

	var u: float = clampf(x / maxf(tamanho.x, 1), 0, 1)
	var peso: float = sin(PI * u)
	if area_calma.x >= 0:

		peso *= smoothstep(area_calma.y, area_calma.y + 20, absf(x - area_calma.x))
	var y: float = desnivel * u + peso * ondas * (sin(x * 0.035 - tempo * 1.5) + 0.2 * sin(x * 0.08 + tempo))
	# Impulso que viaja para as duas laterais, diminui com o tempo
	# e deixa as bordas estaveis.
	for impacto in _impactos:
		var t: float = float(impacto["t"])
		var origem: float = float(impacto["x"])
		var caminho: float = velocidade_ondas * t
		var a: float = (x - origem - caminho) / maxf(largura_onda, 1.0)
		var b: float = (x - origem + caminho) / maxf(largura_onda, 1.0)
		var perfil: float = 0.5 * (exp(-a * a * 0.5) * cos(a * 2.0) + exp(-b * b * 0.5) * cos(b * 2.0))
		y -= perfil * amplitude_impacto * float(impacto["f"]) * exp(-t * amortecimento_ondas) * peso
	return y


# Atualizar a bacia
# ---------------------
# Avança ondas e respingos; só monta a superfície se ela estiver visível.
func _process(delta: float) -> void:

	tempo += delta
	for i in range(_impactos.size() - 1, -1, -1):
		_impactos[i]["t"] = float(_impactos[i]["t"]) + delta
		if float(_impactos[i]["t"]) >= duracao_impacto:
			_impactos.remove_at(i)
	for i in range(_gotas.size() - 1, -1, -1):

		var gota: Dictionary = _gotas[i]
		var velocidade: Vector2 = gota["v"]
		velocidade.y += gravidade_respingo * delta
		var posicao: Vector2 = gota["p"] + velocidade * delta
		gota["v"] = velocidade
		gota["p"] = posicao
		gota["t"] = float(gota["t"]) + delta
		if (velocidade.y > 0.0 and posicao.y >= _base_y(posicao.x)) or float(gota["t"]) > 2.0:

			_gotas.remove_at(i)
	if not is_instance_valid(volume):

		return
	volume.visible = mostrar_superficie
	if mostrar_superficie:

		var w: float = maxf(tamanho.x, 4)
		var h: float = maxf(tamanho.y, 3)
		var pontos := PackedVector2Array()
		var uvs := PackedVector2Array()
		for k in range(97):

			var u: float = float(k) / 96.0
			pontos.append(Vector2(u * w, altura(u * w)))
			uvs.append(Vector2(u, 0))
		pontos.append(Vector2(w, h + desnivel))
		pontos.append(Vector2(0, h))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(0, 1))
		volume.polygon = pontos
		volume.uv = uvs
		material_volume.set_shader_parameter("relogio", tempo)
		material_volume.set_shader_parameter("opacidade", opacidade)
		material_volume.set_shader_parameter("tom", tom)
		material_volume.set_shader_parameter("cor_base_agua", cor_base_agua)
		material_volume.set_shader_parameter("cor_reflexo_claro", cor_reflexo_claro)
		material_volume.set_shader_parameter("cor_reflexo_escuro", cor_reflexo_escuro)
	if mostrar_superficie or not _gotas.is_empty():

		queue_redraw()


# Desenhar respingos e (opcionalmente) a linha da superfície
# ---------------------
# Sem gotas e sem superfície visível, este nó não desenha nada.
func _draw() -> void:

	if mostrar_superficie:

		var linha := PackedVector2Array()
		for k in range(97):

			var x: float = maxf(tamanho.x, 4) * float(k) / 96.0
			linha.append(Vector2(x, altura(x)))
		draw_polyline(linha, cor_linha_superficie, 1.4, true)
	for gota in _gotas:

		var vida: float = clampf(float(gota["t"]) / 1.2, 0.0, 1.0)
		var cor := Color(cor_respingo, cor_respingo.a * (1.0 - vida * vida * 0.6))
		draw_circle(gota["p"], float(gota["r"]), cor)

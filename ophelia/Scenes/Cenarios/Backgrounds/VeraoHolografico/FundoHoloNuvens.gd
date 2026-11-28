@tool
class_name FundoHoloNuvens
extends Node2D
## NUVENS do fundo holográfico, desenhadas com os 6 modelos vetoriais de FundoHoloNuvemModelos (convertidos dos SVGs).
## Cada nuvem é um nó próprio (Node2D com Polygon2D de fundo e de frente), então pode ser ajustada individualmente
## (posição, escala, visibilidade, profundidade, cor). Nenhuma imagem é usada; as cores vêm da paleta escolhida.
## Coordenadas de TELA. Cada nuvem reaparece do lado oposto sempre FORA da tela (mesmo movimento de antes).

var tela: Vector2 = Vector2(1152.0, 648.0)
var quantidade: int = 7
var opacidade: float = 0.9
var velocidade: Vector2 = Vector2(6.0, 14.0)
var escala: Vector2 = Vector2(0.55, 1.1)
var faixa_vertical: Vector2 = Vector2(0.05, 0.65)
var semente: int = 9
var animado: bool = true
var modelos_ativos: Array[bool] = [true, true, true, true, true, true]
var escala_dos_modelos: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## 0 = todas as nuvens iguais; 1 = as "distantes" ficam menores, mais lentas e mais transparentes que as "próximas".
var profundidade: float = 0.5
var cor_frente: Color = Color("FFF0D3")
var cor_fundo: Color = Color("EAA9C6")

## Largura de tela por unidade de desenho do SVG (um modelo largo ocupa ~40% da tela com escala 1).
const UNIDADE: float = 0.00018

var _nuvens: Array[Dictionary] = []
var _t: float = 0.0
var _periodo: float = 2000.0
var _raiz: Node2D

# Reconstruir
# ---------------------
# Sorteia as nuvens (com semente) e recria os nós. Só roda quando algo muda; o movimento não recria nada.
func reconstruir() -> void:

	if _raiz == null:

		_raiz = Node2D.new()
		_raiz.name = "Modelos"
		add_child(_raiz)

	for filho in _raiz.get_children():

		_raiz.remove_child(filho)
		filho.queue_free()

	_nuvens.clear()
	var ativos: Array[int] = []

	for i in FundoHoloNuvemModelos.quantidade():

		if i >= modelos_ativos.size() or modelos_ativos[i]:

			ativos.append(i)

	if ativos.is_empty() or quantidade <= 0:

		return

	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var unidade: float = tela.x * UNIDADE
	var maior: float = 0.0

	for i in ativos:

		var mult: float = escala_dos_modelos[i] if i < escala_dos_modelos.size() else 1.0
		maior = maxf(maior, float(FundoHoloNuvemModelos.MODELOS[i]["largura"]) * unidade * mult * escala.y * (1.0 + 0.15 * profundidade))

	_periodo = tela.x + 2.0 * (maior + 200.0)

	# Sequência embaralhada de modelos: percorre todos antes de repetir (evita cópias quase idênticas)
	var fila: Array[int] = []
	var novas: Array[Dictionary] = []

	for n in quantidade:

		if fila.is_empty():

			fila = ativos.duplicate()
			_embaralhar(fila, rng)

		var modelo: int = fila.pop_back()
		var prof: float = rng.randf()
		var esc: float = rng.randf_range(escala.x, escala.y) * (escala_dos_modelos[modelo] if modelo < escala_dos_modelos.size() else 1.0)
		esc *= lerpf(1.0 - 0.25 * profundidade, 1.0 + 0.15 * profundidade, prof)
		novas.append({
			"modelo": modelo, "prof": prof, "esc": esc, "espelhar": rng.randf() < 0.5,
			"x": rng.randf() * _periodo,
			"y": rng.randf_range(faixa_vertical.x, faixa_vertical.y) * tela.y,
			"vel": rng.randf_range(velocidade.x, velocidade.y) * lerpf(1.0 - 0.4 * profundidade, 1.0 + 0.2 * profundidade, prof),
			"alfa": opacidade * lerpf(1.0 - 0.4 * profundidade, 1.0, prof),
			"fase": rng.randf() * TAU,
		})

	# desenha as distantes primeiro (ficam atrás das próximas)
	novas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["prof"] < b["prof"])

	for item in novas:

		var no := Node2D.new()
		no.name = "Nuvem_%d" % _nuvens.size()
		no.scale = Vector2((-1.0 if item["espelhar"] else 1.0) * item["esc"] * unidade, item["esc"] * unidade)
		no.modulate = Color(1.0, 1.0, 1.0, clampf(item["alfa"], 0.0, 1.0))
		_construir_modelo(no, item["modelo"])
		_raiz.add_child(no)
		item["no"] = no
		_nuvens.append(item)

	_posicionar()

# Construir um modelo
# ---------------------
# Um Polygon2D por polígono, na ordem de desenho do SVG: capa 0 = fundo, capa 1 = frente.
func _construir_modelo(no: Node2D, modelo: int) -> void:

	for camada in FundoHoloNuvemModelos.MODELOS[modelo]["camadas"]:

		for plano in camada["poligonos"]:

			var pg := Polygon2D.new()
			pg.polygon = FundoHoloNuvemModelos.para_pontos(plano)
			pg.color = cor_fundo if int(camada["capa"]) == 0 else cor_frente
			pg.antialiased = true
			no.add_child(pg)

# Embaralhar
# ---------------------
# Fisher-Yates com o gerador da semente (reproduzível).
func _embaralhar(lista: Array[int], rng: RandomNumberGenerator) -> void:

	for i in range(lista.size() - 1, 0, -1):

		var j: int = rng.randi() % (i + 1)
		var tmp: int = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp

# Atualizar
# ---------------------
# Desliza as nuvens (só em jogo).
func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not animado or _nuvens.is_empty():

		return

	_t += delta
	_posicionar()

# Posição de uma nuvem
# ---------------------
# Laço horizontal dentro do período; margem larga mantém a volta fora da tela.
func _posicao(n: Dictionary) -> Vector2:

	var x: float = fposmod(n["x"] + n["vel"] * _t, _periodo) - (_periodo - tela.x) * 0.5
	var y: float = n["y"] + 4.0 * sin(_t * 0.2 + n["fase"])
	return Vector2(x, y)

# Posicionar os nós
# ---------------------
# Só muda a posição: nada é recriado durante o movimento.
func _posicionar() -> void:

	for n in _nuvens:

		if is_instance_valid(n["no"]):

			(n["no"] as Node2D).position = _posicao(n)

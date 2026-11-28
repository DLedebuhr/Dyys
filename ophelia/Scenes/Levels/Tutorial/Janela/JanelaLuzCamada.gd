@tool
extends Node2D
## Camada desenhada da JanelaLuz: poeira flutuando dentro do feixe ou estrelinhas no vidro.
## A estrela é a mesma da arte do portal (EstrelaMascara.png), para manter a identidade visual do jogo.
enum Modo { MOTAS, BRILHOS }

@export var modo: Modo = Modo.MOTAS

const TEXTURA_ESTRELA: Texture2D = preload("res://Assets/Textures/Interativeis/Portal/EstrelaMascara.png")

var _t: float = 0.0
var _motas: Array[Dictionary] = []

# Preparar o nó
# ---------------------
# Material aditivo para a luz somar com o que está atrás.
func _ready() -> void:

	material = OpheliaEfeitosComuns.material_aditivo()
	_criar_motas()

# Criar motas
# ---------------------
# Posições em coordenadas do feixe: s (0 a 1, de cima para baixo) e u (-0.5 a 0.5, através da largura).
func _criar_motas() -> void:

	var janela := get_parent() as JanelaLuz

	if janela == null:

		return

	_motas.clear()

	for i in janela.quantidade_motas:

		_motas.append({"s": randf(), "u": randf_range(-0.5, 0.5), "vel": randf_range(0.012, 0.035), "fase": randf() * TAU, "tam": randf_range(2.5, 7.0), "deriva": randf_range(0.01, 0.04)})

# Atualizar
# ---------------------
# Move a poeira devagar (cai e balança) e redesenha.
func _process(delta: float) -> void:

	_t += delta
	var janela := get_parent() as JanelaLuz

	if janela == null:

		return

	if modo == Modo.MOTAS:

		if _motas.size() != janela.quantidade_motas:

			_criar_motas()

		for m in _motas:

			m["s"] += delta * m["vel"]
			m["u"] += sin(_t * 0.5 + m["fase"]) * delta * m["deriva"]

			if m["s"] > 1.0:

				m["s"] = 0.0
				m["u"] = randf_range(-0.5, 0.5)

	queue_redraw()

# Desenhar
# ---------------------
# Despacha para o modo escolhido.
func _draw() -> void:

	var janela := get_parent() as JanelaLuz

	if janela == null:

		return

	if modo == Modo.MOTAS:

		_desenhar_motas(janela)

	else:

		_desenhar_brilhos(janela)

# Desenhar motas
# ---------------------
# Pontos de luz que só existem dentro do feixe e somem perto das bordas, da janela e do chão.
func _desenhar_motas(janela: JanelaLuz) -> void:

	var comprimento: float = janela.distancia_ate_o_chao + janela.recuo_inicio
	var incl: float = janela.inclinacao()
	var radial: Texture2D = OpheliaEfeitosComuns.textura_radial(32)

	for m in _motas:

		var s: float = m["s"] * comprimento
		var x: float = m["u"] * janela.largura * 0.88 + incl * s
		var y: float = -janela.recuo_inicio + s
		var borda: float = 1.0 - smoothstep(0.38, 0.5, absf(m["u"]))
		var vida: float = smoothstep(0.0, 0.12, m["s"]) * (1.0 - smoothstep(0.82, 1.0, m["s"]))
		var pisca: float = 0.55 + 0.45 * sin(_t * 1.6 + m["fase"])
		var a: float = borda * vida * pisca * janela.intensidade * 1.1
		var r: float = m["tam"]
		draw_texture_rect(radial, Rect2(Vector2(x, y) - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))

# Desenhar brilhos
# ---------------------
# Estrelinhas de 4 pontas nos cruzamentos do vidro, piscando em ondas.
func _desenhar_brilhos(janela: JanelaLuz) -> void:

	if not janela.mostrar_brilhos_no_vidro:

		return

	var radial: Texture2D = OpheliaEfeitosComuns.textura_radial(64)
	var i: int = 0

	for frac in janela.posicoes_brilhos:

		var centro: Vector2 = Vector2(-janela.largura * 0.5 + frac.x * janela.largura, -janela.altura + frac.y * janela.altura)
		var onda: float = 0.5 + 0.5 * sin(_t * 1.3 + float(i) * 1.9)
		var a: float = 0.25 + 0.75 * onda * onda
		var tam: float = janela.tamanho_brilho * (0.75 + 0.35 * onda)
		var halo: float = tam * 1.3
		draw_texture_rect(radial, Rect2(centro - Vector2.ONE * halo, Vector2.ONE * halo * 2.0), false, Color(1.0, 1.0, 1.0, 0.28 * a))
		draw_texture_rect(TEXTURA_ESTRELA, Rect2(centro - Vector2.ONE * tam * 0.5, Vector2.ONE * tam), false, Color(1.0, 1.0, 1.0, a))
		i += 1

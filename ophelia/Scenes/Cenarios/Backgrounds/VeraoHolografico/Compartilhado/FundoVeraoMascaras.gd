class_name FundoVeraoMascaras
extends RefCounted
## Rasteriza (uma única vez por sessão, em memória) os 6 modelos de nuvem em máscaras de 2 canais para o shader NuvemVerao:
##   R = volume de trás (capa 0 dos SVGs), G = volume da frente (capa 1). Nada é salvo em disco e nenhuma imagem é usada.
## As máscaras não têm cor nem estado (só leitura), então podem ser compartilhadas entre as quatro cenas sem acoplá-las:
## cores, desfoque e luz ficam nos materiais e nos ajustes de cada cena.
## Cada textura tem margem transparente (para o desfoque não cortar) e mipmaps (usados pelo desfoque).

const LARGURA_CONTEUDO: float = 480.0     # pixels da máscara ocupados pela largura do modelo
const MARGEM: float = 80.0                # margem transparente em volta
const SUPER: int = 4                      # amostras verticais por pixel (antisserrilhado)

static var _cache: Dictionary = {}

# Obter máscara
# ---------------------
# Textura (com mipmaps) do modelo; criada na primeira vez e reaproveitada.
static func obter(modelo: int) -> ImageTexture:

	modelo = clampi(modelo, 0, FundoHoloNuvemModelos.quantidade() - 1)

	if _cache.has(modelo):

		return _cache[modelo]

	var dados: Dictionary = FundoHoloNuvemModelos.MODELOS[modelo]
	var passo: float = LARGURA_CONTEUDO / float(dados["largura"])
	var largura: int = int(ceil(LARGURA_CONTEUDO + MARGEM * 2.0))
	var altura: int = int(ceil(float(dados["altura"]) * passo + MARGEM * 2.0))
	var cobertura_r := PackedFloat32Array()
	var cobertura_g := PackedFloat32Array()
	cobertura_r.resize(largura * altura)
	cobertura_g.resize(largura * altura)
	var centro := Vector2(float(largura) * 0.5, float(altura) * 0.5)

	for camada in dados["camadas"]:

		var alvo: PackedFloat32Array = cobertura_r if int(camada["capa"]) == 0 else cobertura_g

		for plano in camada["poligonos"]:

			var pts := PackedVector2Array()

			for i in range(0, plano.size() - 1, 2):

				pts.append(Vector2(float(plano[i]), float(plano[i + 1])) * passo + centro)

			_preencher(pts, alvo, largura, altura)

	var img := Image.create(largura, altura, false, Image.FORMAT_RGBA8)

	for y in altura:

		for x in largura:

			var i: int = y * largura + x
			img.set_pixel(x, y, Color(cobertura_r[i], cobertura_g[i], 0.0, 1.0))

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[modelo] = tex
	return tex

# Preencher polígono
# ---------------------
# Varredura com cobertura horizontal exata e SUPER amostras verticais; une com o que já existe (máximo).
static func _preencher(pts: PackedVector2Array, destino: PackedFloat32Array, largura: int, altura: int) -> void:

	var n: int = pts.size()

	if n < 3:

		return

	var y_min: float = pts[0].y
	var y_max: float = pts[0].y

	for p in pts:

		y_min = minf(y_min, p.y)
		y_max = maxf(y_max, p.y)

	var linha := PackedFloat32Array()
	linha.resize(largura)
	var primeira: int = maxi(int(floor(y_min)), 0)
	var ultima: int = mini(int(ceil(y_max)), altura - 1)

	for y in range(primeira, ultima + 1):

		linha.fill(0.0)
		var tem: bool = false

		for sub in SUPER:

			var ys: float = float(y) + (float(sub) + 0.5) / float(SUPER)
			var xs: Array[float] = []

			for i in n:

				var a: Vector2 = pts[i]
				var b: Vector2 = pts[(i + 1) % n]

				if (a.y <= ys and b.y > ys) or (b.y <= ys and a.y > ys):

					xs.append(a.x + (ys - a.y) / (b.y - a.y) * (b.x - a.x))

			xs.sort()

			for k in range(0, xs.size() - 1, 2):

				var x0: float = clampf(xs[k], 0.0, float(largura))
				var x1: float = clampf(xs[k + 1], 0.0, float(largura))

				if x1 <= x0:

					continue

				tem = true
				var i0: int = int(floor(x0))
				var i1: int = mini(int(floor(x1)), largura - 1)

				for xi in range(i0, i1 + 1):

					var esq: float = maxf(x0, float(xi))
					var dir: float = minf(x1, float(xi + 1))
					linha[xi] += maxf(dir - esq, 0.0) / float(SUPER)

		if tem:

			var base: int = y * largura

			for xi in largura:

				destino[base + xi] = maxf(destino[base + xi], minf(linha[xi], 1.0))

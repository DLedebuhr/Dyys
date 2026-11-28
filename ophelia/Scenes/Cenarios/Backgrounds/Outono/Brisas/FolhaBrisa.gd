class_name FolhaBrisa
extends RefCounted
## Uma folha da brisa. Não é um nó: é um dado leve desenhado pela BrisaOutono.
## Fases: CARREGADA (presa ao fluxo) -> CAINDO (gravidade, resistência do ar, balanço)
##        -> POUSADA (no chão real, achatada) -> SUMINDO (desaparece) -> REMOVIDA.
## O chão é encontrado com UM raio por quadro (sem RigidBody2D).

enum Fase { CARREGADA, CAINDO, POUSADA, SUMINDO, REMOVIDA }

static var _contornos: Array[PackedVector2Array] = []
static var _semis: Array[PackedVector2Array] = []

var fase: Fase = Fase.CARREGADA
var posicao: Vector2 = Vector2.ZERO
var velocidade: Vector2 = Vector2.ZERO
var rotacao: float = 0.0
var giro: float = 0.0
var escala: float = 1.0
var cor: Color = Color(0.86, 0.47, 0.25)
var forma: int = 0
var textura: Texture2D = null
var alfa: float = 1.0
var crescimento: float = 1.0
var achatamento: float = 1.0

# Parâmetros enquanto carregada pelo fluxo
var u: float = 0.5
var fase_fluxo: float = 0.0
var freq_fluxo: float = 1.0
var desvio: float = 0.0
var entrada: float = 0.0
var atraso_liberacao: float = 0.0

var _t: float = 0.0
var _t_chao: float = 0.0
var _fase_balanco: float = 0.0
var _deslizado: float = 0.0
var _rotacao_repouso: float = 0.0

# Contorno
# ---------------------
# Oito silhuetas inspiradas na imagem de folhas enviada (comprimento 1 no eixo X, ponta em +X, base em -X):
# 0 bordo vermelho | 1 bétula serrada | 2 carvalho ondulado | 3 gota larga | 4 gota longa amarela
# 5 serrada estreita | 6 gota vermelha | 7 bordo laranja (sete lóbulos)
static func contorno(indice: int) -> PackedVector2Array:

	if _contornos.is_empty():

		_montar_tudo()

	return _contornos[clampi(indice, 0, _contornos.size() - 1)]

static func semi_contorno(indice: int) -> PackedVector2Array:

	if _contornos.is_empty():

		_montar_tudo()

	return _semis[clampi(indice, 0, _semis.size() - 1)]

static func total_formas() -> int:

	return 8

# Início do talo
# ---------------------
# X onde o pecíolo começa: nos bordos fica no vale entre lóbulos; nas demais, na base da folha.
static func inicio_talo(indice: int) -> float:

	return -0.2 if indice == 0 or indice == 7 else -0.5

static func _montar_tudo() -> void:

	_contornos.clear()
	_semis.clear()
	_contornos.append(_bordo(5.0, 0.46))
	_contornos.append(_alongada(0.25, 0.8, 0.10, 16.0))
	_contornos.append(_alongada(0.27, 0.8, 0.0, 0.0, 0.2, 3.5))
	_contornos.append(_alongada(0.31, 0.65))
	_contornos.append(_alongada(0.22, 0.85))
	_contornos.append(_alongada(0.18, 0.9, 0.12, 12.0))
	_contornos.append(_alongada(0.25, 0.75))
	_contornos.append(_bordo(7.0, 0.5))
	var metade_inferior := PackedVector2Array([Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)])

	for contorno_atual in _contornos:

		var recortes: Array[PackedVector2Array] = Geometry2D.intersect_polygons(contorno_atual, metade_inferior)
		_semis.append(recortes[0] if not recortes.is_empty() else PackedVector2Array())

# Bordo
# ---------------------
# Estrela de lóbulos pontudos com dentes finos (polígono em estrela: sempre válido).
static func _bordo(lobulos: float, vale: float) -> PackedVector2Array:

	var pontos := PackedVector2Array()
	var total: int = 72

	for i in range(total):

		var angulo: float = TAU * float(i) / float(total)
		var forte: float = pow(absf(cos(lobulos * 0.5 * angulo)), 0.75)
		var dente: float = 1.0 + (0.07 if i % 2 == 0 else -0.04)
		pontos.append(Vector2(cos(angulo), sin(angulo)) * 0.5 * (vale + (1.0 - vale) * forte) * dente)

	return pontos

# Alongada
# ---------------------
# Folha em gota. serra > 0 cria dentes; onda > 0 cria lóbulos arredondados (carvalho).
static func _alongada(meia_largura: float, expoente: float, serra: float = 0.0, dentes: float = 0.0, onda: float = 0.0, ondas: float = 0.0) -> PackedVector2Array:

	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	var passos: int = 28

	for i in range(passos + 1):

		var t: float = float(i) / float(passos)
		var largura: float = meia_largura * pow(maxf(sin(PI * pow(t, expoente)), 0.0), 0.9)
		var fator: float = 1.0

		if serra > 0.0:

			fator += serra * (1.0 if fmod(t * dentes, 1.0) < 0.5 else -0.4)

		if onda > 0.0:

			fator += onda * sin(t * TAU * ondas)

		cima.append(Vector2(-0.5 + t, -largura * fator))
		baixo.append(Vector2(-0.5 + t, largura * fator))

	var final_contorno := PackedVector2Array()
	final_contorno.append_array(cima)

	for i in range(baixo.size() - 2, 0, -1):

		final_contorno.append(baixo[i])

	return final_contorno

# Preparar
# ---------------------
func preparar(rng: RandomNumberGenerator) -> void:

	_fase_balanco = rng.randf() * TAU
	giro = rng.randf_range(2.0, 6.0) * (1.0 if rng.randf() < 0.5 else -1.0)

# Liberar
# ---------------------
# Solta a folha do fluxo conservando a velocidade que ele tinha.
func liberar(velocidade_inicial: Vector2, rng: RandomNumberGenerator) -> void:

	fase = Fase.CAINDO
	velocidade = velocidade_inicial
	giro = rng.randf_range(3.0, 9.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	_t = 0.0

# Esta ativa
# ---------------------
func removida() -> bool:

	return fase == Fase.REMOVIDA

# Atualizar
# ---------------------
# Queda com gravidade, arrasto, balanço lateral e colisão por raio. Só roda após liberar().
func atualizar(dt: float, espaco: PhysicsDirectSpaceState2D, gravidade: float, arrasto: float, velocidade_terminal: float, mascara: int, tempo_no_chao: float, tempo_sumir: float, raio_px: float) -> void:

	_t += dt

	match fase:

		Fase.CAINDO:

			velocidade.y += gravidade * dt
			velocidade *= maxf(0.0, 1.0 - arrasto * dt)
			velocidade.x += cos(_t * 3.2 + _fase_balanco) * 95.0 * dt
			velocidade.y = minf(velocidade.y, velocidade_terminal)
			rotacao += (giro + sin(_t * 3.2 + _fase_balanco) * 2.2) * dt
			giro *= maxf(0.0, 1.0 - 0.5 * dt)
			achatamento = lerpf(achatamento, 1.0, 1.0 - exp(-6.0 * dt))
			var movimento: Vector2 = velocidade * dt

			if movimento.length() < 0.001:

				return

			var consulta := PhysicsRayQueryParameters2D.create(posicao, posicao + movimento + movimento.normalized() * raio_px, mascara)
			var contato: Dictionary = espaco.intersect_ray(consulta)

			if contato.is_empty():

				posicao += movimento
				return

			var normal: Vector2 = contato.get("normal", Vector2.UP)
			var ponto: Vector2 = contato.get("position", posicao)

			if normal.y < -0.45:

				posicao = ponto + normal * 0.5
				velocidade = Vector2(velocidade.x * 0.25, 0.0)
				_rotacao_repouso = roundf(rotacao / PI) * PI + randf_range(-0.2, 0.2)
				_t_chao = 0.0
				_deslizado = 0.0
				fase = Fase.POUSADA

			else:

				posicao = ponto + normal * raio_px
				velocidade = velocidade.bounce(normal) * 0.15

		Fase.POUSADA:

			_t_chao += dt

			if absf(velocidade.x) > 4.0 and _deslizado < 18.0:

				var passo: float = velocidade.x * dt
				_deslizado += absf(passo)
				posicao.x += passo
				velocidade.x *= maxf(0.0, 1.0 - 8.0 * dt)
				var chao := PhysicsRayQueryParameters2D.create(posicao + Vector2(0.0, -2.0), posicao + Vector2(0.0, raio_px + 6.0), mascara)

				if espaco.intersect_ray(chao).is_empty():

					fase = Fase.CAINDO
					return

			achatamento = lerpf(achatamento, 0.38, 1.0 - exp(-8.0 * dt))
			rotacao = lerp_angle(rotacao, _rotacao_repouso, 1.0 - exp(-6.0 * dt))

			if _t_chao >= tempo_no_chao:

				fase = Fase.SUMINDO

		Fase.SUMINDO:

			alfa -= dt / maxf(tempo_sumir, 0.05)

			if alfa <= 0.0:

				alfa = 0.0
				fase = Fase.REMOVIDA

# Desenhar
# ---------------------
# O chamador deve restaurar a transformação do canvas depois do último desenho.
func desenhar(canvas: CanvasItem, tamanho_px: float, intensidade: float) -> void:

	if fase == Fase.REMOVIDA or alfa <= 0.01:

		return

	var opacidade: float = clampf(alfa * intensidade, 0.0, 1.0)
	var lado: float = escala * tamanho_px * crescimento
	canvas.draw_set_transform(posicao, rotacao, Vector2(lado, lado * achatamento))

	if textura != null:

		var largura: float = float(textura.get_width())
		var altura: float = float(textura.get_height())
		var maior: float = maxf(maxf(largura, altura), 1.0)
		var rx: float = largura / maior
		var ry: float = altura / maior
		canvas.draw_texture_rect(textura, Rect2(Vector2(-0.5 * rx, -0.5 * ry), Vector2(rx, ry)), false, Color(1.0, 1.0, 1.0, opacidade))
		return

	var base: Color = Color(cor.r, cor.g, cor.b, opacidade)
	var escuro: Color = cor.darkened(0.3)
	var nervura: Color = Color(escuro.r, escuro.g, escuro.b, opacidade * 0.85)
	var inicio: float = inicio_talo(forma)
	canvas.draw_line(Vector2(inicio, 0.0), Vector2(-0.68, 0.04), nervura, 0.05)
	canvas.draw_colored_polygon(contorno(forma), base)
	var sombra: PackedVector2Array = semi_contorno(forma)

	if sombra.size() >= 3:

		canvas.draw_colored_polygon(sombra, Color(escuro.r, escuro.g, escuro.b, opacidade * 0.28))

	canvas.draw_line(Vector2(inicio, 0.0), Vector2(0.4, 0.0), nervura, 0.045)

	if lado < 30.0:

		return

	if forma == 0 or forma == 7:

		for angulo in [-0.9, -0.45, 0.45, 0.9]:

			canvas.draw_line(Vector2(inicio, 0.0), Vector2(inicio, 0.0) + Vector2.from_angle(angulo) * 0.4, nervura, 0.03)

	else:

		for sentido in [-1.0, 1.0]:

			for posicao_x in [-0.25, -0.02, 0.2]:

				canvas.draw_line(Vector2(posicao_x, 0.0), Vector2(posicao_x + 0.14, sentido * 0.15), nervura, 0.03)

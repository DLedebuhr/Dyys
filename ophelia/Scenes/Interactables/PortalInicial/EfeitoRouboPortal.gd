extends Node2D
## Brilho BRANCO sobre a estrela que já existe nas duas folhas do portal.
## Não desenha outro símbolo: a estrela permanece a da arte original.

@export var cor_luz: Color = Color.WHITE
@export var raio_halo: float = 28.0
@export var largura_raio: float = 3.0
@export var raio_centelha: float = 8.0
@export var quantidade_faiscas: int = 20

var estrela: Marker2D
var personagem: Node2D
var asas: Node2D
var porta_esquerda: Node2D
var porta_direita: Node2D
var _esquerda_inicial: float = 0.0
var _direita_inicial: float = 0.0

var intensidade: float = 0.0
var disparo: float = 0.0
var extracao: float = 0.0
var feixe_residual: float = 0.0
var estrela_dividida: bool = false
var centelha_visivel: bool = false
var centelha_posicao: Vector2 = Vector2.ZERO
var _tempo: float = 0.0
var _faiscas: Array[Dictionary] = []


func preparar(p_estrela: Marker2D, p_personagem: Node2D, p_asas: Node2D, p_porta_esquerda: Node2D, p_porta_direita: Node2D) -> void:
	estrela = p_estrela
	personagem = p_personagem
	asas = p_asas
	porta_esquerda = p_porta_esquerda
	porta_direita = p_porta_direita
	_esquerda_inicial = porta_esquerda.global_position.x if is_instance_valid(porta_esquerda) else 0.0
	_direita_inicial = porta_direita.global_position.x if is_instance_valid(porta_direita) else 0.0
	_recriar_faiscas()
	set_process(true)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func definir_centelha(posicao_global: Vector2) -> void:
	centelha_posicao = posicao_global
	centelha_visivel = true


func esconder_centelha() -> void:
	centelha_visivel = false


func ponto_origem_magia() -> Vector2:
	if is_instance_valid(asas):
		var marcador: Node2D = asas.get_node_or_null("OrigemAsa") as Node2D
		if marcador != null:
			return marcador.global_position
	if is_instance_valid(personagem):
		return personagem.global_position + Vector2(0.0, -110.0)
	return global_position


func _draw() -> void:
	if not is_instance_valid(estrela):
		return
	var centro: Vector2 = to_local(estrela.global_position)
	if intensidade > 0.001:
		if estrela_dividida:
			_desenhar_halo(_estrela_porta(centro, true), intensidade * 0.75)
			_desenhar_halo(_estrela_porta(centro, false), intensidade * 0.75)
		else:
			_desenhar_halo(centro, intensidade)
	if disparo > 0.001 and is_instance_valid(personagem):
		var alvo: Vector2 = to_local(ponto_origem_magia())
		_desenhar_raio(centro, centro.lerp(alvo, disparo), intensidade)
	if extracao > 0.001 and is_instance_valid(asas):
		_desenhar_extracao(extracao)
	if feixe_residual > 0.001 and estrela_dividida:
		_desenhar_luz_portas(centro, feixe_residual)
	if centelha_visivel:
		_desenhar_centelha(to_local(centelha_posicao))


func _estrela_porta(centro: Vector2, esquerda: bool) -> Vector2:
	var offset: float = 0.0
	if esquerda and is_instance_valid(porta_esquerda):
		offset = porta_esquerda.global_position.x - _esquerda_inicial
	elif not esquerda and is_instance_valid(porta_direita):
		offset = porta_direita.global_position.x - _direita_inicial
	return centro + Vector2(offset, 0.0)


func _desenhar_halo(pos: Vector2, forca: float) -> void:
	# O desenho original das duas metades da estrela permanece visível sob este halo.
	var pulso: float = 0.92 + sin(_tempo * 3.1) * 0.08
	for i in range(5, 0, -1):
		var raio: float = raio_halo * pulso * (1.0 + float(i) * 0.66)
		var cor: Color = cor_luz
		cor.a = forca * 0.025 * (6.0 - float(i)) / 5.0
		draw_circle(pos, raio, cor)
	var centro: Color = cor_luz
	centro.a = forca * 0.30
	draw_circle(pos, raio_halo * 0.25, centro)


func _desenhar_raio(inicio: Vector2, fim: Vector2, forca: float) -> void:
	var direcao: Vector2 = (fim - inicio).normalized()
	if direcao.length_squared() < 0.001:
		return
	var perpendicular: Vector2 = direcao.orthogonal()
	var cinza: Color = cor_luz
	cinza.a = 0.10 * forca
	var brilho: PackedVector2Array = PackedVector2Array([
		inicio + perpendicular * largura_raio * 2.0,
		fim + perpendicular * largura_raio * 5.0,
		fim - perpendicular * largura_raio * 5.0,
		inicio - perpendicular * largura_raio * 2.0
	])
	draw_colored_polygon(brilho, cinza)
	var cor_meio: Color = cor_luz
	cor_meio.a = forca * 0.30
	draw_line(inicio, fim, cor_meio, largura_raio * 2.0, true)
	var cor_nucleo: Color = cor_luz
	cor_nucleo.a = forca * 0.88
	draw_line(inicio, fim, cor_nucleo, maxf(1.0, largura_raio * 0.55), true)


func _desenhar_extracao(progresso: float) -> void:
	var origem_no: Marker2D = asas.get_node_or_null("OrigemAsa") as Marker2D
	var ponta_no: Marker2D = asas.get_node_or_null("PontaAsa") as Marker2D
	if origem_no == null or ponta_no == null:
		return
	var origem: Vector2 = to_local(origem_no.global_position)
	var ponta_a: Vector2 = to_local(ponta_no.global_position)
	# Uma ponta da asa está marcada; a outra é seu reflexo ao redor da raiz.
	var ponta_b: Vector2 = origem + Vector2(-(ponta_a.x - origem.x), ponta_a.y - origem.y)
	var t: float = clampf(progresso, 0.0, 1.0)
	for ponta in [ponta_a, ponta_b]:
		var pos: Vector2 = ponta.lerp(origem, t)
		var cor: Color = cor_luz
		cor.a = 0.78 * sin(t * PI) + 0.14
		draw_line(ponta, pos, Color(1.0, 1.0, 1.0, cor.a * 0.15), 8.0, true)
		draw_circle(pos, 12.0, Color(1.0, 1.0, 1.0, cor.a * 0.13))
		draw_circle(pos, 3.8, cor)
	for f in _faiscas:
		if absf(float(f["t"]) - t) > 0.20:
			continue
		var ponta: Vector2 = ponta_a if bool(f["lado"]) else ponta_b
		var p: Vector2 = ponta.lerp(origem, float(f["t"]))
		p += Vector2(sin(_tempo * float(f["velocidade"])) * 7.0, cos(_tempo * float(f["velocidade"])) * 7.0)
		draw_circle(p, float(f["raio"]), Color(1.0, 1.0, 1.0, 0.75))


func _desenhar_centelha(pos: Vector2) -> void:
	# Somente um ponto de luz pulsante: sem asas, losangos ou símbolo novo.
	var pulso: float = 1.0 + 0.14 * sin(_tempo * 6.0)
	for i in range(5, 0, -1):
		var c: Color = cor_luz
		c.a = 0.035 * (6.0 - float(i)) / 5.0
		draw_circle(pos, raio_centelha * pulso * (1.0 + float(i) * 0.80), c)
	draw_circle(pos, raio_centelha * pulso * 0.68, Color.WHITE)
	var cruz: Color = Color(1.0, 1.0, 1.0, 0.78)
	draw_line(pos + Vector2(-15.0, 0), pos + Vector2(15.0, 0), cruz, 1.2, true)
	draw_line(pos + Vector2(0, -15.0), pos + Vector2(0, 15.0), cruz, 1.2, true)


func _desenhar_luz_portas(centro: Vector2, forca: float) -> void:
	# Duas metades independentes: cada uma segue seu lado do portão.
	for esquerda in [true, false]:
		var base: Vector2 = _estrela_porta(centro, esquerda)
		var lado: float = -1.0 if esquerda else 1.0
		var fim: Vector2 = base + Vector2(lado * 22.0, 410.0)
		var cor: Color = cor_luz
		cor.a = forca * 0.19
		var faixa: PackedVector2Array = PackedVector2Array([
			base + Vector2(-7.0, 0.0),
			base + Vector2(7.0, 0.0),
			fim + Vector2(65.0, 0.0),
			fim + Vector2(-65.0, 0.0)
		])
		draw_colored_polygon(faixa, cor)
		var fio: Color = cor_luz
		fio.a = forca * 0.60
		draw_line(base, fim, fio, 1.1, true)


func _recriar_faiscas() -> void:
	_faiscas.clear()
	for i in range(quantidade_faiscas):
		_faiscas.append({
			"t": randf(),
			"lado": i % 2 == 0,
			"velocidade": randf_range(2.0, 7.0),
			"raio": randf_range(1.2, 3.2)
		})

extends Area2D
## Corrente de vento gelado: região ESTÁVEL que ajuda a planar. Não causa dano.
## Diferente das brisas do Outono (pequenas, orgânicas e perseguidoras), esta é uma área fixa.
##
## - A forma é o que você desenhar em CollisionShape2D/CollisionPolygon2D filhos (editáveis).
## - Direção em graus, no espaço LOCAL do nó (0 = direita, -90 = cima). Girar o nó gira a corrente.
## - Aplica força gradual por Ophelia.modificadores: nunca teletransporta e NUNCA liga a planagem;
##   o jogador usa os controles normais (Espaço, soltar, Espaço segurado).
## - Planando: influência cheia (multiplicador_planando). Sem planar: influência menor.
##   Vertical + planando = ganha altitude.

signal jogador_entrou(jogador: Node2D)
signal jogador_saiu(jogador: Node2D)

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")

@export_group("Vento")
@export var ativa: bool = true
@export_range(-360.0, 360.0, 1.0) var direcao_graus: float = -90.0
## Velocidade alvo (px/s) que o vento tenta dar à Ophelia na direção da corrente.
@export_range(0.0, 1500.0, 5.0) var forca: float = 340.0
## Quão rápido o vento acelera a Ophelia (px/s por segundo).
@export_range(10.0, 6000.0, 10.0) var aceleracao: float = 2200.0
@export_group("Duração")
## 0 = permanente. Acima de 0 a corrente some sozinha (usado pelo item de vento).
@export_range(0.0, 60.0, 0.1) var duracao: float = 0.0
@export_group("Planagem")
@export_range(0.0, 3.0, 0.05) var multiplicador_planando: float = 1.0
@export_range(0.0, 3.0, 0.05) var multiplicador_sem_planar: float = 0.3
## false = no chão o vento não empurra (ela só sente no ar).
@export var afeta_no_chao: bool = false
@export_group("Detecção")
@export_flags_2d_physics var mascara_jogador: int = Util.MASCARA_JOGADOR
@export_group("Visual")
@export var mostrar_visual: bool = true
@export_range(2, 60, 1) var quantidade_de_linhas: int = 6
@export_range(0.05, 1.0, 0.01) var comprimento_das_linhas: float = 0.55
@export_range(10.0, 1500.0, 5.0) var velocidade_visual: float = 260.0
@export_range(0.0, 60.0, 1.0) var ondulacao: float = 26.0
@export_range(0, 80, 1) var quantidade_de_cristais: int = 36
@export var cor_linha: Color = Color(0.93, 0.97, 1.0, 0.8)
@export var cor_cristal: Color = Color(1.0, 1.0, 1.0, 0.95)
@export var cor_halo: Color = Color(0.7, 0.88, 1.0, 0.07)

var _tempo: float = 0.0
var _idade: float = 0.0
var _alfa: float = 1.0
var _retangulo: Rect2 = Rect2()
var _fases: PackedFloat32Array = PackedFloat32Array()
var _fases_cristais: PackedFloat32Array = PackedFloat32Array()
var _dentro: Array = []   # WeakRef dos jogadores registrados

# Preparar o nó
# ---------------------
# Configura a detecção e sorteia fases estáveis para a animação.
func _ready() -> void:

	collision_layer = 0
	collision_mask = mascara_jogador
	monitorable = false
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	_retangulo = Util.retangulo_das_colisoes(self)
	var gerador := RandomNumberGenerator.new()
	gerador.seed = hash(str(get_path()))

	for i in range(quantidade_de_linhas):

		_fases.append(gerador.randf())

	for i in range(quantidade_de_cristais * 3):

		_fases_cristais.append(gerador.randf())

# Remover o nó
# ---------------------
# Retira o vento de quem ainda estava dentro.
func _exit_tree() -> void:

	for referencia in _dentro:

		var jogador = (referencia as WeakRef).get_ref()   # sem tipo: acessa .modificadores

		if jogador != null and "modificadores" in jogador:

			jogador.modificadores.remover_vento(self)

	_dentro.clear()

# Atualizar a cada quadro
# ---------------------
# Anima o desenho.
func _process(delta: float) -> void:

	_tempo += delta

	if duracao > 0.0:

		_idade += delta
		_alfa = clampf(minf(_idade / 0.25, (duracao - _idade) / 0.5), 0.0, 1.0)

		if _idade >= duracao:

			ativa = false
			queue_free()
			return

	if mostrar_visual and ativa and is_visible_in_tree():

		queue_redraw()

# Direção no mundo
# ---------------------
# Vetor unitário da corrente, já considerando a rotação do nó.
func direcao_mundo() -> Vector2:

	return global_transform.basis_xform(Vector2.RIGHT.rotated(deg_to_rad(direcao_graus))).normalized()

# Vento para
# ---------------------
# Chamado por Ophelia.modificadores: velocidade alvo (px/s) que esta corrente dá ao corpo agora.
func vento_para(corpo: Node) -> Vector2:

	if not ativa:

		return Vector2.ZERO

	if not afeta_no_chao and corpo is CharacterBody2D and (corpo as CharacterBody2D).is_on_floor():

		return Vector2.ZERO

	return direcao_mundo() * forca * _influencia(corpo)

# Aceleração para
# ---------------------
# Quão rápido o vento acelera o corpo (também menor sem planar).
func aceleracao_para(corpo: Node) -> float:

	if not ativa:

		return 0.0

	return aceleracao * _influencia(corpo)

# Influência
# ---------------------
# Planando = cheia; sem planar = reduzida. Só lê o estado de planar, nunca o altera.
func _influencia(corpo: Node) -> float:

	var planando: bool = "planando" in corpo and bool(corpo.get("planando"))
	return multiplicador_planando if planando else multiplicador_sem_planar

# Ao entrar
# ---------------------
# Registra a corrente na Ophelia.
func _ao_entrar(corpo: Node2D) -> void:

	if not Util.eh_jogador(corpo) or not ("modificadores" in corpo):

		return

	corpo.get("modificadores").registrar_vento(self)
	_dentro.append(weakref(corpo))
	jogador_entrou.emit(corpo)

# Ao sair
# ---------------------
# Retira a corrente da Ophelia.
func _ao_sair(corpo: Node2D) -> void:

	if not Util.eh_jogador(corpo) or not ("modificadores" in corpo):

		return

	corpo.get("modificadores").remover_vento(self)

	for i in range(_dentro.size() - 1, -1, -1):

		if (_dentro[i] as WeakRef).get_ref() == corpo:

			_dentro.remove_at(i)

	jogador_saiu.emit(corpo)

# Ponto da fita
# ---------------------
# Ponto (local) da fita i no parâmetro f (0 a 1) e sua posição relativa ao longo da área (x = ponto, g = 0..1).
# A fita é uma curva em S que avança no sentido do vento, com a posição e a fase fixas por fita.
func _ponto_fita(i: int, f: float, centro: Vector2, u: Vector2, v: Vector2, comprimento: float, meio_v: float) -> Vector3:

	var fase: float = _fases[i]
	var lateral: float = lerpf(-meio_v * 0.75, meio_v * 0.75, (float(i) + 0.5) / float(_fases.size()))
	var t: float = fposmod(_tempo * velocidade_visual / maxf(comprimento, 1.0) * (0.55 + fase * 0.45) + fase, 1.0)
	var tamanho: float = comprimento * comprimento_das_linhas * (0.75 + fase * 0.5)
	var s: float = (t - 0.5) * (comprimento + tamanho) + (f - 0.5) * tamanho
	var curva: float = sin(f * PI * 1.7 + fase * TAU + _tempo * 0.8) * ondulacao + sin(f * PI * 0.9 + fase * 7.0) * ondulacao * 0.5
	var ponto: Vector2 = centro + u * s + v * (lateral + curva)
	return Vector3(ponto.x, ponto.y, s / maxf(comprimento, 1.0) + 0.5)

# Desenhar fita macia
# ---------------------
# Faixa de névoa: transparente nas bordas, mais densa no centro e afinada nas pontas.
func _faixa_macia(pontos: PackedVector2Array, alfas: PackedFloat32Array, largura: float, cor: Color) -> void:

	var n: int = pontos.size()
	var esq := PackedVector2Array()
	var dir := PackedVector2Array()

	for k in range(n):

		var f: float = float(k) / float(n - 1)
		var d: Vector2 = (pontos[mini(k + 1, n - 1)] - pontos[maxi(k - 1, 0)]).normalized()
		var normal: Vector2 = d.orthogonal()
		var w: float = maxf(largura * pow(maxf(sin(f * PI), 0.0), 1.1), 0.4)
		esq.append(pontos[k] + normal * w)
		dir.append(pontos[k] - normal * w)

	for k in range(n - 1):

		if alfas[k] < 0.01 and alfas[k + 1] < 0.01:

			continue

		var c0: Color = Color(cor.r, cor.g, cor.b, cor.a * alfas[k])
		var c1: Color = Color(cor.r, cor.g, cor.b, cor.a * alfas[k + 1])
		var b0: Color = Color(cor.r, cor.g, cor.b, 0.0)
		draw_polygon(PackedVector2Array([esq[k], pontos[k], pontos[k + 1], esq[k + 1]]), PackedColorArray([b0, c0, c1, b0]))
		draw_polygon(PackedVector2Array([pontos[k], dir[k], dir[k + 1], pontos[k + 1]]), PackedColorArray([c0, b0, b0, c1]))

# Desenhar bolinha de neve
# ---------------------
# Bolinha macia: halo suave e núcleo branco.
func _bolinha(pos: Vector2, raio: float, alfa: float) -> void:

	draw_circle(pos, raio * 2.2, Color(cor_cristal.r, cor_cristal.g, cor_cristal.b, alfa * 0.12))
	draw_circle(pos, raio * 1.4, Color(cor_cristal.r, cor_cristal.g, cor_cristal.b, alfa * 0.3))
	draw_circle(pos, raio, Color(1.0, 1.0, 1.0, alfa * 0.95))

# Desenhar floco de neve
# ---------------------
# Usa um recorte do atlas SVG de flocos (girando devagar). Sem o SVG importado, desenha seis traços finos.
func _floco(pos: Vector2, tamanho: float, alfa: float, indice: int, giro: float) -> void:

	var textura: Texture2D = Util.textura_flocos()

	if textura != null:

		var regiao: Rect2 = Util.REGIOES_FLOCOS[indice % Util.REGIOES_FLOCOS.size()]
		var escala: float = tamanho / maxf(regiao.size.x, regiao.size.y)
		var caixa := Rect2(-regiao.size * escala * 0.5, regiao.size * escala)
		draw_set_transform(pos, giro, Vector2.ONE)
		draw_texture_rect_region(textura, caixa, regiao, Color(1.0, 1.0, 1.0, alfa * 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	for k in range(3):

		var d: Vector2 = Vector2.from_angle(giro + float(k) * PI / 3.0) * tamanho * 0.5
		draw_line(pos - d, pos + d, Color(1.0, 1.0, 1.0, alfa * 0.9), 1.2, true)

# Desenhar
# ---------------------
# Fitas de névoa translúcidas em S, com fios finos brilhantes dentro e bolinhas e flocos de neve que acompanham
# cada fita. Tudo corre no sentido do vento; a corrente é estável e o desenho nunca persegue ninguém.
func _draw() -> void:

	if not mostrar_visual or not ativa or _alfa <= 0.0 or _fases.is_empty():

		return

	var u: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(direcao_graus))
	var v: Vector2 = u.orthogonal()
	var centro: Vector2 = _retangulo.get_center()
	var cantos: Array[Vector2] = [_retangulo.position, Vector2(_retangulo.end.x, _retangulo.position.y), _retangulo.end, Vector2(_retangulo.position.x, _retangulo.end.y)]
	var meio_u: float = 1.0
	var meio_v: float = 1.0

	for c in cantos:

		meio_u = maxf(meio_u, absf((c - centro).dot(u)))
		meio_v = maxf(meio_v, absf((c - centro).dot(v)))

	var comprimento: float = meio_u * 2.0
	var passos: int = 14

	for i in range(_fases.size()):

		var pontos := PackedVector2Array()
		var alfas := PackedFloat32Array()

		for k in range(passos + 1):

			var f: float = float(k) / float(passos)
			var dado: Vector3 = _ponto_fita(i, f, centro, u, v, comprimento, meio_v)
			pontos.append(Vector2(dado.x, dado.y))
			var na_area: float = pow(maxf(sin(clampf(dado.z, 0.0, 1.0) * PI), 0.0), 0.6)
			alfas.append(pow(maxf(sin(f * PI), 0.0), 1.3) * na_area * _alfa)

		var largura: float = 14.0 + _fases[i] * 16.0
		_faixa_macia(pontos, alfas, largura, Color(cor_linha.r, cor_linha.g, cor_linha.b, cor_linha.a * 0.35))
		_faixa_macia(pontos, alfas, largura * 0.45, Color(cor_linha.r, cor_linha.g, cor_linha.b, cor_linha.a * 0.5))

		for fio in range(2):

			var fios := PackedVector2Array()
			var cores := PackedColorArray()

			for k in range(pontos.size()):

				var anterior: Vector2 = pontos[maxi(k - 1, 0)]
				var seguinte: Vector2 = pontos[mini(k + 1, pontos.size() - 1)]
				var normal: Vector2 = (seguinte - anterior).normalized().orthogonal()
				var desloc: float = (float(fio) - 0.5) * largura * 0.7 * pow(maxf(sin(float(k) / float(passos) * PI), 0.0), 1.1)
				fios.append(pontos[k] + normal * desloc)
				cores.append(Color(1.0, 1.0, 1.0, 0.55 * alfas[k]))

			draw_polyline_colors(fios, cores, 1.2, true)

		# Poeira e brilhos que acompanham esta fita.
		if _fases_cristais.size() < 6:

			continue

		var por_fita: int = maxi(quantidade_de_cristais / _fases.size(), 1)

		for j in range(por_fita):

			var idx: int = (i * por_fita + j) * 3 % maxi(_fases_cristais.size() - 3, 1)
			var f_s: float = fposmod(_fases_cristais[idx] + _tempo * 0.05 * (0.5 + _fases_cristais[idx + 1]), 1.0)
			var dado_s: Vector3 = _ponto_fita(i, f_s, centro, u, v, comprimento, meio_v)
			var espalha: float = (_fases_cristais[idx + 2] - 0.5) * largura * 3.0
			var pos: Vector2 = Vector2(dado_s.x, dado_s.y) + v * espalha
			var cintila: float = 0.55 + 0.45 * sin(_tempo * (3.0 + _fases_cristais[idx + 1] * 5.0) + _fases_cristais[idx] * 30.0)
			var alfa_s: float = pow(maxf(sin(f_s * PI), 0.0), 0.8) * pow(maxf(sin(clampf(dado_s.z, 0.0, 1.0) * PI), 0.0), 0.6) * _alfa * cintila
			var eh_floco: bool = _fases_cristais[idx + 1] > 0.72

			if eh_floco:

				var tamanho_f: float = 14.0 + _fases_cristais[idx + 2] * 14.0
				var giro_f: float = _fases_cristais[idx] * TAU + _tempo * (0.3 + _fases_cristais[idx + 2] * 0.5)
				_floco(pos, tamanho_f, alfa_s, idx / 3 + i, giro_f)

			else:

				_bolinha(pos, 1.6 + _fases_cristais[idx + 1] * 3.2, alfa_s)

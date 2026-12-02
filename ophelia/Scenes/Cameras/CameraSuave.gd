class_name CameraSuave
extends Camera2D
## Camera de acompanhamento suave; fisica sincronizada para evitar tremor.
## Ophelia parada fica no enquadramento neutro; andando, a camera
## se antecipa discretamente para a direcao do movimento.
## Limites por poligono: TODO o retangulo visivel deve caber na regiao, inclusive nos buracos.

@export_group("Jogador e enquadramento")
@export var jogador: Node2D
@export var grupo_jogador: StringName = &"jogador"
## Posicao neutra de Ophelia na tela (0.5, 0.5 = centro).
@export var posicao_jogador_na_tela: Vector2 = Vector2(0.5, 0.5)
## Deslocamento adicional do enquadramento, em unidades do mundo.
@export var deslocamento_base: Vector2 = Vector2.ZERO
@export_range(0.1, 4.0, 0.01) var escala: float = 0.8

@export_group("Movimento suave")
@export_range(0.1, 25.0, 0.1) var suavidade_horizontal: float = 5.0
@export_range(0.1, 25.0, 0.1) var suavidade_vertical: float = 4.0
## Deslocamento antecipado na direcao do movimento, em pixels do mundo.
@export_range(0.0, 400.0, 1.0) var antecipacao_lateral: float = 65.0
@export_range(0.1, 20.0, 0.1) var suavidade_antecipacao: float = 2.6
## Ignora pequenas variacoes de velocidade horizontal para nao oscilar.
@export_range(0.0, 200.0, 1.0) var velocidade_minima_antecipacao: float = 18.0

@export_group("Olhar para cima e baixo")
@export var acao_olhar_cima: StringName = &"ControleOlharCima"
@export var acao_olhar_baixo: StringName = &"ControleOlharBaixo"
@export_range(0.0, 500.0, 1.0) var deslocamento_olhar_cima: float = 130.0
@export_range(0.0, 500.0, 1.0) var deslocamento_olhar_baixo: float = 105.0
@export_range(0.1, 20.0, 0.1) var suavidade_olhar: float = 5.0

@export_group("Limites do enquadramento")
## Poligono de BORDAS VISIVEIS: desenhe a area completa do cenario que a camera pode mostrar.
## Diferentemente da versao antiga, NAO e a linha permitida para o centro da camera.
## O calculo leva em conta zoom e tamanho real da viewport, como os limites nativos do Camera2D.
@export var regiao_camera: Polygon2D
## Folga INTERNA, em pixels do mundo, para a borda visivel nao encostar no contorno.
@export_range(0.0, 100.0, 1.0) var margem_poligono: float = 0.0

var _areas: Array[AreaDestaque] = []
var _conhecidas: Array[AreaDestaque] = []
var _area_atual: AreaDestaque
var _peso_destaque: float = 0.0
var _centro_destaque: Vector2 = Vector2.ZERO
var _log_zoom_destaque: float = 0.0
var _antecipacao_atual: float = 0.0
var _olhar_atual: float = 0.0
var _zoom_atual: float = 0.8
var _avisou_regiao_invalida: bool = false

func _ready() -> void:
	add_to_group("camera_dinamica") # Compatibilidade com AreaDestaque, sem altera-la.
	# Camera e jogador sao atualizados no mesmo relogio de fisica.
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_priority = 100 # Executar depois da movimentacao da personagem.
	position_smoothing_enabled = false # Nao somar dois sistemas de suavizacao.
	set_physics_process(false)
	for item in get_tree().get_nodes_in_group("areas_destaque"):
		if item is AreaDestaque:
			registrar_area(item as AreaDestaque)
	call_deferred("_encontrar_jogador")

func registrar_area(area: AreaDestaque) -> void:
	if not is_instance_valid(area) or area in _conhecidas:
		return
	_conhecidas.append(area)
	area.jogador_entrou.connect(_ao_entrar_area)
	area.jogador_saiu.connect(_ao_sair_area)

func _ao_entrar_area(area: AreaDestaque) -> void:
	if area not in _areas:
		_areas.append(area)

func _ao_sair_area(area: AreaDestaque) -> void:
	_areas.erase(area)

func _encontrar_jogador() -> void:
	if not is_instance_valid(jogador):
		jogador = get_tree().get_first_node_in_group(grupo_jogador) as Node2D
	if not is_instance_valid(jogador):
		push_warning("CameraSuave: indique o jogador ou confira o grupo '%s'." % grupo_jogador)
		return
	_zoom_atual = maxf(escala, 0.01)
	zoom = Vector2.ONE * _zoom_atual
	global_position = _restringir(jogador.global_position + _offset_base(_zoom_atual), _zoom_atual)
	make_current()
	reset_smoothing()
	force_update_scroll()
	set_physics_process(true)

func _offset_base(z: float) -> Vector2:
	var tela: Vector2 = get_viewport_rect().size
	return Vector2((0.5 - posicao_jogador_na_tela.x) * tela.x / maxf(z, 0.01), (0.5 - posicao_jogador_na_tela.y) * tela.y / maxf(z, 0.01)) + deslocamento_base

func _physics_process(delta: float) -> void:
	if not is_instance_valid(jogador):
		set_physics_process(false)
		return
	var vel_x: float = 0.0
	var pode_olhar: bool = not get_tree().paused
	if jogador is CharacterBody2D:
		var corpo: CharacterBody2D = jogador as CharacterBody2D
		vel_x = corpo.velocity.x
		pode_olhar = pode_olhar and corpo.is_on_floor() and absf(vel_x) < 12.0
		if corpo.has_method("_reacao_trava"):
			pode_olhar = pode_olhar and not bool(corpo.call("_reacao_trava"))
	# Ao parar, alvo = 0: camera volta suavemente ao centro.
	# A direcao vem da velocidade REAL, sem inverter na oscilacao proxima a zero.
	var frente: float = 0.0
	if absf(vel_x) > velocidade_minima_antecipacao:
		frente = signf(vel_x) * antecipacao_lateral
	_antecipacao_atual = lerpf(_antecipacao_atual, frente, 1.0 - exp(-suavidade_antecipacao * delta))
	var olhar_alvo: float = 0.0
	if pode_olhar:
		if InputMap.has_action(acao_olhar_cima) and Input.is_action_pressed(acao_olhar_cima):
			olhar_alvo = -deslocamento_olhar_cima
		elif InputMap.has_action(acao_olhar_baixo) and Input.is_action_pressed(acao_olhar_baixo):
			olhar_alvo = deslocamento_olhar_baixo
	_olhar_atual = lerpf(_olhar_atual, olhar_alvo, 1.0 - exp(-suavidade_olhar * delta))
	var peso: float = _atualizar_destaque(delta)
	var zoom_final: float = maxf(escala, 0.01)
	if peso > 0.0 and is_instance_valid(_area_atual):
		var e: float = smoothstep(0.0, 1.0, peso)
		zoom_final = exp(lerpf(log(zoom_final), _log_zoom_destaque, e))
	_zoom_atual = lerpf(_zoom_atual, zoom_final, 1.0 - exp(-4.0 * delta))
	zoom = Vector2.ONE * _zoom_atual
	var alvo: Vector2 = jogador.global_position + _offset_base(_zoom_atual) + Vector2(_antecipacao_atual, _olhar_atual)
	if peso > 0.0 and is_instance_valid(_area_atual):
		var mistura: float = smoothstep(0.0, 1.0, peso)
		if _area_atual is AreaDestaqueEnquadramento:
			var especial: AreaDestaqueEnquadramento = _area_atual as AreaDestaqueEnquadramento
			match especial.enquadrar:
				AreaDestaqueEnquadramento.Eixos.HORIZONTAL:
					alvo.x = lerpf(alvo.x, _centro_destaque.x, mistura)
				AreaDestaqueEnquadramento.Eixos.VERTICAL:
					alvo.y = lerpf(alvo.y, _centro_destaque.y, mistura)
				AreaDestaqueEnquadramento.Eixos.AMBOS:
					alvo = alvo.lerp(_centro_destaque, mistura)
		elif _area_atual.centralizar_na_area:
			alvo = alvo.lerp(_centro_destaque, mistura)
	var nova: Vector2 = global_position
	nova.x = lerpf(nova.x, alvo.x, 1.0 - exp(-suavidade_horizontal * delta))
	nova.y = lerpf(nova.y, alvo.y, 1.0 - exp(-suavidade_vertical * delta))
	global_position = _restringir(nova, _zoom_atual)

func _atualizar_destaque(delta: float) -> float:
	var dominante: AreaDestaque = null
	for area in _areas:
		if is_instance_valid(area) and area.ativa and (dominante == null or area.prioridade >= dominante.prioridade):
			dominante = area
	if dominante != null:
		var primeiro: bool = _peso_destaque <= 0.001 or not is_instance_valid(_area_atual)
		_area_atual = dominante
		var rect: Rect2 = dominante.retangulo_global()
		var centro: Vector2 = rect.get_center()
		var zoom_area: float = _zoom_para_cobrir(rect, dominante)
		if dominante is AreaDestaqueEnquadramento:
			var especial: AreaDestaqueEnquadramento = dominante as AreaDestaqueEnquadramento
			centro = especial.obter_centro_enquadramento()
			zoom_area = especial.calcular_zoom(get_viewport_rect().size, escala)
		if primeiro:
			_centro_destaque = centro
			_log_zoom_destaque = log(zoom_area)
		else:
			var k: float = 1.0 - exp(-dominante.suavidade * delta)
			_centro_destaque = _centro_destaque.lerp(centro, k)
			_log_zoom_destaque = lerpf(_log_zoom_destaque, log(zoom_area), k)
	if not is_instance_valid(_area_atual):
		return 0.0
	var rapidez: float = _area_atual.suavidade
	var peso_alvo: float = 1.0 if dominante != null else 0.0
	_peso_destaque = lerpf(_peso_destaque, peso_alvo, 1.0 - exp(-rapidez * delta))
	if absf(_peso_destaque - peso_alvo) < 0.001:
		_peso_destaque = peso_alvo
	if _peso_destaque == 0.0 and dominante == null:
		_area_atual = null
	return _peso_destaque

func _zoom_para_cobrir(rect: Rect2, area: AreaDestaque) -> float:
	var tela: Vector2 = get_viewport_rect().size
	var w: float = maxf(rect.size.x + area.margem * 2.0, 1.0)
	var h: float = maxf(rect.size.y + area.margem * 2.0, 1.0)
	var z: float = minf(tela.x / w, tela.y / h)
	if not area.permitir_aproximar:
		z = minf(z, escala)
	if not area.permitir_afastar:
		z = maxf(z, escala)
	return clampf(z, area.zoom_minimo, area.zoom_maximo)

# Limites poligonais: a camera nao deve mostrar nada FORA do contorno desenhado.
# Usamos intersecoes verticais do poligono, incluindo todas as quinas que caem
# dentro da largura da viewport. Isso funciona tambem com poligonos concavos,
# inclusive corredores que se abrem para um buraco.
# O centro e calculado de forma independente do acompanhamento de Ophelia.
func _restringir(pos: Vector2, z: float) -> Vector2:
	if is_instance_valid(regiao_camera) and regiao_camera.polygon.size() >= 3:
		var pontos: PackedVector2Array = PackedVector2Array()
		for ponto_local in regiao_camera.polygon:
			pontos.append(regiao_camera.global_transform * ponto_local)
		var metade: Vector2 = get_viewport_rect().size / (2.0 * maxf(z, 0.01))
		metade += Vector2.ONE * maxf(margem_poligono, 0.0)
		var permitido: Vector2 = _centro_dentro_do_poligono(pos, pontos, metade)
		if permitido.x < INF and permitido.y < INF:
			_avisou_regiao_invalida = false
			return permitido
		if not _avisou_regiao_invalida:
			_avisou_regiao_invalida = true
			push_warning("CameraSuave: o poligono nao comporta a viewport neste zoom. Amplie o contorno (tela inteira), especialmente a altura do corredor.")
		return pos # Sem solucao matematica: nao deslocar a camera para um lugar aleatorio.
	return _restringir_retangulo(pos, z)

# Para a largura visivel em torno de X, encontra os intervalos de Y em que
# todo o retangulo da tela permanece dentro do poligono. O teste inclui cada
# quina do poligono dentro da faixa, evitando atravessar entradas concavas.
func _faixas_y_validas(pontos: PackedVector2Array, x: float, metade: Vector2) -> Array[Vector2]:
	var esquerda: float = x - metade.x
	var direita: float = x + metade.x
	var eps: float = 0.04
	var amostras: Array[float] = [esquerda + eps, direita - eps]
	for ponto in pontos:
		if ponto.x > esquerda + eps and ponto.x < direita - eps:
			amostras.append(ponto.x)
			amostras.append(maxf(esquerda + eps, ponto.x - eps))
			amostras.append(minf(direita - eps, ponto.x + eps))
	var faixas: Array[Vector2] = [Vector2(-INF, INF)]
	for amostra in amostras:
		var cruza: Array[float] = []
		for i in range(pontos.size()):
			var a: Vector2 = pontos[i]
			var b: Vector2 = pontos[(i + 1) % pontos.size()]
			if (a.x <= amostra and amostra < b.x) or (b.x <= amostra and amostra < a.x):
				cruza.append(lerpf(a.y, b.y, (amostra - a.x) / (b.x - a.x)))
		cruza.sort()
		var secao: Array[Vector2] = []
		for i in range(0, cruza.size() - 1, 2):
			var min_y: float = cruza[i] + metade.y
			var max_y: float = cruza[i + 1] - metade.y
			if min_y <= max_y:
				secao.append(Vector2(min_y, max_y))
		var intersecao: Array[Vector2] = []
		for anterior in faixas:
			for atual in secao:
				var inicio: float = maxf(anterior.x, atual.x)
				var fim: float = minf(anterior.y, atual.y)
				if inicio <= fim:
					intersecao.append(Vector2(inicio, fim))
		faixas = intersecao
		if faixas.is_empty():
			return faixas
	return faixas

# Prefere manter o X desejado, sem puxar Ophelia lateralmente para o buraco.
# Somente se o X nao couber, procura a coluna valida mais proxima.
func _centro_dentro_do_poligono(alvo: Vector2, pontos: PackedVector2Array, metade: Vector2) -> Vector2:
	var minimo: float = INF
	var maximo: float = -INF
	for ponto in pontos:
		minimo = minf(minimo, ponto.x)
		maximo = maxf(maximo, ponto.x)
	var x_min: float = minimo + metade.x + 0.1
	var x_max: float = maximo - metade.x - 0.1
	if x_min > x_max:
		return Vector2(INF, INF)
	var x_preferido: float = clampf(alvo.x, x_min, x_max)
	var faixas: Array[Vector2] = _faixas_y_validas(pontos, x_preferido, metade)
	if not faixas.is_empty():
		return Vector2(x_preferido, _y_mais_proximo(alvo.y, faixas))

	# Uma faixa vertical pode ser estreita demais para comportar toda a tela.
	# Procuramos X onde a tela caiba, usando as quinas do contorno como limites.
	var candidatos: Array[float] = [x_min, x_max]
	for ponto in pontos:
		for delta_x in [-metade.x, metade.x]:
			var candidato: float = ponto.x + delta_x
			if candidato >= x_min and candidato <= x_max:
				candidatos.append(candidato)
				candidatos.append(clampf(candidato - 0.1, x_min, x_max))
				candidatos.append(clampf(candidato + 0.1, x_min, x_max))
	candidatos.sort()
	var dist_melhor: float = INF
	var resultado: Vector2 = Vector2(INF, INF)
	for i in range(candidatos.size()):
		var x: float = candidatos[i]
		var validos: Array[Vector2] = _faixas_y_validas(pontos, x, metade)
		if not validos.is_empty() and absf(x - x_preferido) < dist_melhor:
			dist_melhor = absf(x - x_preferido)
			resultado = Vector2(x, _y_mais_proximo(alvo.y, validos))
		if i > 0:
			var meio: float = (candidatos[i - 1] + x) * 0.5
			validos = _faixas_y_validas(pontos, meio, metade)
			if not validos.is_empty() and absf(meio - x_preferido) < dist_melhor:
				dist_melhor = absf(meio - x_preferido)
				resultado = Vector2(meio, _y_mais_proximo(alvo.y, validos))
	return resultado

func _y_mais_proximo(y: float, faixas: Array[Vector2]) -> float:
	var melhor: float = y
	var menor_distancia: float = INF
	for intervalo in faixas:
		var candidato: float = clampf(y, intervalo.x, intervalo.y)
		var distancia: float = absf(candidato - y)
		if distancia < menor_distancia:
			menor_distancia = distancia
			melhor = candidato
	return melhor

# Sem poligono, manter o comportamento retangular nativo.
func _restringir_retangulo(pos: Vector2, z: float) -> Vector2:
	var meia: Vector2 = get_viewport_rect().size / (2.0 * maxf(z, 0.01))
	var esquerda: float = float(limit_left)
	var direita: float = float(limit_right)
	var alto: float = float(limit_top)
	var baixo: float = float(limit_bottom)
	if direita - esquerda <= meia.x * 2.0:
		pos.x = (esquerda + direita) * 0.5
	else:
		pos.x = clampf(pos.x, esquerda + meia.x, direita - meia.x)
	if baixo - alto <= meia.y * 2.0:
		pos.y = (alto + baixo) * 0.5
	else:
		pos.y = clampf(pos.y, alto + meia.y, baixo - meia.y)
	return pos

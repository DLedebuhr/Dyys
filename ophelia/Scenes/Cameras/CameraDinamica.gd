class_name CameraDinamica
extends Camera2D
## Câmera única com 3 tipos (escolha em "tipo" no Inspetor) + áreas de destaque + delimitação.
##
##  PADRAO        : igual à CameraJogador (Ophelia no centro; olhar para cima/baixo).
##  AJUSTAVEL     : de pé a câmera fica mais alta (Ophelia mais embaixo); ao pular/cair/usar o lenço centraliza.
##  POSICAO_FIXA  : Ophelia fica SEMPRE na mesma posição da tela (padrão: centro, mais para baixo), sem mudar ao pular.
##
## Todos os tipos: transições suaves, olhar para cima/baixo, zoom próprio por tipo, respeito à delimitação
## (limit_* da própria Camera2D e/ou um nó "delimitacao") e resposta às AreaDestaque (zoom suave para cobrir uma área).
enum Tipo { PADRAO, AJUSTAVEL, POSICAO_FIXA }

@export var tipo: Tipo = Tipo.AJUSTAVEL
@export var jogador: Node2D
@export var grupo_jogador: StringName = &"jogador"
@export_group("Zoom por tipo")
@export_range(0.1, 4.0, 0.01) var zoom_padrao: float = 1.0
@export_range(0.1, 4.0, 0.01) var zoom_ajustavel: float = 0.8
@export_range(0.1, 4.0, 0.01) var zoom_posicao_fixa: float = 1.0
## Velocidade da mudança de zoom/enquadramento ao trocar de tipo.
@export_range(0.1, 20.0, 0.1) var suavidade_troca: float = 3.0
@export_group("Tipo Ajustável")
## Quanto a câmera sobe (px do mundo) com Ophelia de pé.
@export_range(0.0, 600.0, 1.0) var deslocamento_em_pe: float = 150.0
@export var centralizar_no_ar: bool = true
@export var centralizar_com_lenco: bool = true
@export_range(0.1, 20.0, 0.1) var suavidade_voltar_em_pe: float = 2.5
@export_range(0.1, 20.0, 0.1) var suavidade_centralizar: float = 6.0
@export_range(0.0, 2.0, 0.01) var tempo_para_estabilizar: float = 0.2
@export_group("Tipo Posição fixa")
## Onde Ophelia fica na tela (0 a 1, da esquerda/cima): (0.5, 0.8) = centralizada, bem embaixo.
@export var posicao_na_tela: Vector2 = Vector2(0.5, 0.8)
## 0 = rígido; maior = segue mais rápido (suave).
@export_range(0.0, 40.0, 0.5) var suavidade_posicao_fixa: float = 0.0
@export_group("Olhar para cima / baixo")
@export var acao_olhar_cima: StringName = &"ControleOlharCima"
@export var acao_olhar_baixo: StringName = &"ControleOlharBaixo"
@export_range(0.0, 500.0, 1.0) var deslocamento_olhar_cima: float = 130.0
@export_range(0.0, 500.0, 1.0) var deslocamento_olhar_baixo: float = 105.0
@export_range(0.1, 20.0, 0.1) var suavidade_olhar: float = 5.0
@export_group("Delimitação")
## Opcional: ReferenceRect/Control ou Area2D (com CollisionShape2D retangular) que define a região permitida.
## Se vazio, vale o que estiver em Limit (Left/Top/Right/Bottom) desta câmera. A câmera nunca mostra fora disso.
@export var delimitacao: Node

var deslocamento_vertical_atual: float = 0.0   # olhar para cima/baixo
var _offset_atual: Vector2 = Vector2.ZERO      # câmera relativa ao jogador (enquadramento do tipo)
var _zoom_base_atual: float = 1.0
var _tempo_firme: float = 0.0
var _areas: Array[AreaDestaque] = []           # áreas em que o jogador está agora
var _conhecidas: Array[AreaDestaque] = []
var _area_atual: AreaDestaque                  # última área dominante (continua valendo durante o fade-out)
var _peso: float = 0.0
var _centro_destaque: Vector2 = Vector2.ZERO
var _log_zoom_destaque: float = 0.0

# Preparar o nó
# ---------------------
# Configura referências, grupos e estado inicial.
func _ready() -> void:

	add_to_group("camera_dinamica")
	set_process(false)

	for a in get_tree().get_nodes_in_group("areas_destaque"):

		registrar_area(a as AreaDestaque)

	call_deferred("_encontrar_jogador")

# Registrar área
# ---------------------
# Conecta uma AreaDestaque (chamado por ela mesma ou na partida).
func registrar_area(area: AreaDestaque) -> void:

	if area == null or area in _conhecidas:

		return

	_conhecidas.append(area)
	area.jogador_entrou.connect(_ao_entrar_area)
	area.jogador_saiu.connect(_ao_sair_area)

# Ao entrar/sair de uma área
# ---------------------
# Mantém a lista de áreas em que Ophelia está.
func _ao_entrar_area(area: AreaDestaque) -> void:

	if area not in _areas:

		_areas.append(area)

func _ao_sair_area(area: AreaDestaque) -> void:

	_areas.erase(area)

# Trocar de tipo
# ---------------------
# Troca o tipo em tempo de execução (transição suave).
func definir_tipo(novo: Tipo) -> void:

	tipo = novo
	_tempo_firme = 0.0

# Encontrar jogador
# ---------------------
# Procura o jogador e começa já no enquadramento do tipo, sem salto na tela.
func _encontrar_jogador() -> void:

	if not is_instance_valid(jogador):

		jogador = get_tree().get_first_node_in_group(grupo_jogador) as Node2D

	if not is_instance_valid(jogador):

		push_warning("CameraDinamica: arraste a OPHELIA para Jogador no Inspetor ou confirme o grupo '%s'." % grupo_jogador)
		return

	_aplicar_delimitacao()
	_zoom_base_atual = _zoom_do_tipo()
	zoom = Vector2.ONE * _zoom_base_atual
	deslocamento_vertical_atual = 0.0
	_offset_atual = _offset_alvo(true)
	_tempo_firme = tempo_para_estabilizar
	global_position = _prender_nos_limites(jogador.global_position + _offset_atual, _zoom_base_atual)
	make_current()
	reset_smoothing()
	force_update_scroll()
	set_process(true)

# Zoom do tipo
# ---------------------
# Zoom normal do tipo escolhido.
func _zoom_do_tipo() -> float:

	match tipo:

		Tipo.AJUSTAVEL:

			return zoom_ajustavel

		Tipo.POSICAO_FIXA:

			return zoom_posicao_fixa

	return zoom_padrao

# Ela está firme de pé?
# ---------------------
# true quando está no chão e sem usar o lenço.
func _esta_de_pe() -> bool:

	if jogador is CharacterBody2D:

		if centralizar_no_ar and not (jogador as CharacterBody2D).is_on_floor():

			return false

	if centralizar_com_lenco:

		var lenco: Node = jogador.get_node_or_null("Lenco")

		if lenco != null and int(lenco.get("estado_atual")) != 0:

			return false

	return true

# Offset alvo
# ---------------------
# Posição da câmera relativa a Ophelia, conforme o tipo.
func _offset_alvo(inicial: bool = false) -> Vector2:

	match tipo:

		Tipo.AJUSTAVEL:

			if inicial or _tempo_firme >= tempo_para_estabilizar:

				return Vector2(0.0, -deslocamento_em_pe)

			return Vector2.ZERO

		Tipo.POSICAO_FIXA:

			var tela: Vector2 = get_viewport_rect().size
			var z: float = maxf(zoom.x, 0.01)
			return Vector2(-(posicao_na_tela.x - 0.5) * tela.x / z, -(posicao_na_tela.y - 0.5) * tela.y / z)

	return Vector2.ZERO

# Velocidade do offset
# ---------------------
# 0 = sem suavização (acompanha rígido).
func _velocidade_offset(alvo: Vector2) -> float:

	match tipo:

		Tipo.AJUSTAVEL:

			return suavidade_voltar_em_pe if alvo.y < 0.0 else suavidade_centralizar

		Tipo.POSICAO_FIXA:

			return suavidade_posicao_fixa

	return suavidade_troca

# Atualizar a cada quadro
# ---------------------
# Calcula o enquadramento do tipo, o olhar, as áreas de destaque e prende nos limites.
func _process(delta: float) -> void:

	if not is_instance_valid(jogador):

		set_process(false)
		return

	if tipo == Tipo.AJUSTAVEL:

		_tempo_firme = _tempo_firme + delta if _esta_de_pe() else 0.0

	# Zoom base do tipo (suave ao trocar de tipo)
	_zoom_base_atual = _suavizar_log(_zoom_base_atual, _zoom_do_tipo(), suavidade_troca, delta)

	# Enquadramento do tipo
	var alvo_offset: Vector2 = _offset_alvo()
	var vel: float = _velocidade_offset(alvo_offset)
	_offset_atual = alvo_offset if vel <= 0.0 else _offset_atual.lerp(alvo_offset, 1.0 - exp(-vel * delta))

	# Olhar para cima / baixo
	var alvo_olhar: float = 0.0
	var pode_olhar: bool = not get_tree().paused

	if jogador is CharacterBody2D:

		var personagem: CharacterBody2D = jogador as CharacterBody2D
		pode_olhar = pode_olhar and personagem.is_on_floor() and absf(personagem.velocity.x) < 12.0

		if personagem.has_method("_reacao_trava"):

			pode_olhar = pode_olhar and not bool(personagem.call("_reacao_trava"))

	if pode_olhar:

		if InputMap.has_action(acao_olhar_cima) and Input.is_action_pressed(acao_olhar_cima):

			alvo_olhar = -deslocamento_olhar_cima

		elif InputMap.has_action(acao_olhar_baixo) and Input.is_action_pressed(acao_olhar_baixo):

			alvo_olhar = deslocamento_olhar_baixo

	deslocamento_vertical_atual = lerpf(deslocamento_vertical_atual, alvo_olhar, 1.0 - exp(-suavidade_olhar * delta))
	var posicao: Vector2 = jogador.global_position + _offset_atual + Vector2(0.0, deslocamento_vertical_atual)
	var zoom_final: float = _zoom_base_atual

	# Áreas de destaque
	var peso: float = _atualizar_destaque(delta)

	if peso > 0.0 and is_instance_valid(_area_atual):

		var e: float = smoothstep(0.0, 1.0, peso)
		zoom_final = exp(lerpf(log(_zoom_base_atual), _log_zoom_destaque, e))

		if _area_atual.centralizar_na_area:

			posicao = posicao.lerp(_centro_destaque, e)

	zoom = Vector2.ONE * zoom_final
	global_position = _prender_nos_limites(posicao, zoom_final)

# Atualizar destaque
# ---------------------
# Escolhe a área dominante, move o peso (0 a 1) e suaviza centro e zoom da área. Retorna o peso.
func _atualizar_destaque(delta: float) -> float:

	var dominante: AreaDestaque = null

	for a in _areas:

		if is_instance_valid(a) and a.ativa and (dominante == null or a.prioridade >= dominante.prioridade):

			dominante = a

	if dominante != null:

		var primeira_vez: bool = _peso <= 0.001 or _area_atual == null
		_area_atual = dominante
		var rect: Rect2 = dominante.retangulo_global()
		var alvo_centro: Vector2 = rect.get_center()
		var alvo_log: float = log(_zoom_para_cobrir(rect, dominante))

		if primeira_vez:

			_centro_destaque = alvo_centro
			_log_zoom_destaque = alvo_log

		else:

			var k: float = 1.0 - exp(-dominante.suavidade * delta)
			_centro_destaque = _centro_destaque.lerp(alvo_centro, k)
			_log_zoom_destaque = lerpf(_log_zoom_destaque, alvo_log, k)

	if _area_atual == null:

		return 0.0

	var velocidade: float = _area_atual.suavidade if is_instance_valid(_area_atual) else 2.0
	var alvo_peso: float = 1.0 if dominante != null else 0.0
	_peso = lerpf(_peso, alvo_peso, 1.0 - exp(-velocidade * delta))

	if absf(_peso - alvo_peso) < 0.001:

		_peso = alvo_peso

	if _peso <= 0.0 and dominante == null:

		_area_atual = null

	return _peso

# Zoom para cobrir
# ---------------------
# Zoom que mostra o retângulo inteiro (com margem), respeitando as opções da área e os limites da câmera.
func _zoom_para_cobrir(rect: Rect2, area: AreaDestaque) -> float:

	var tela: Vector2 = get_viewport_rect().size
	var largura: float = maxf(rect.size.x + area.margem * 2.0, 1.0)
	var altura: float = maxf(rect.size.y + area.margem * 2.0, 1.0)
	var z: float = minf(tela.x / largura, tela.y / altura)

	if not area.permitir_aproximar:

		z = minf(z, _zoom_base_atual)

	if not area.permitir_afastar:

		z = maxf(z, _zoom_base_atual)

	z = clampf(z, area.zoom_minimo, area.zoom_maximo)
	# Nunca afasta a ponto de mostrar fora da delimitação
	var lim: Rect2 = _limites()

	if lim.size.x > 1.0 and lim.size.y > 1.0:

		z = maxf(z, maxf(tela.x / lim.size.x, tela.y / lim.size.y))

	return z

# Limites
# ---------------------
# Região permitida (Limit da câmera, ou o nó de delimitação).
func _limites() -> Rect2:

	return Rect2(limit_left, limit_top, float(limit_right - limit_left), float(limit_bottom - limit_top))

# Aplicar delimitação
# ---------------------
# Copia a região do nó "delimitacao" (ReferenceRect/Control/Area2D) para os Limit da câmera.
func _aplicar_delimitacao() -> void:

	if delimitacao == null:

		return

	var rect: Rect2 = Rect2()

	if delimitacao is Control:

		rect = (delimitacao as Control).get_global_rect()

	else:

		rect = AreaDestaque.retangulo_de_colisao(delimitacao)

	if rect.size.x <= 0.0 or rect.size.y <= 0.0:

		push_warning("CameraDinamica: a delimitação não tem tamanho (use ReferenceRect ou Area2D com CollisionShape2D).")
		return

	limit_left = int(floor(rect.position.x))
	limit_top = int(floor(rect.position.y))
	limit_right = int(ceil(rect.end.x))
	limit_bottom = int(ceil(rect.end.y))

# Prender nos limites
# ---------------------
# Mantém a tela inteira dentro da região permitida (se ela for menor que a tela, centraliza).
func _prender_nos_limites(pos: Vector2, z: float) -> Vector2:

	var lim: Rect2 = _limites()
	var meia: Vector2 = get_viewport_rect().size / (2.0 * maxf(z, 0.01))
	var x: float = pos.x
	var y: float = pos.y

	if lim.size.x <= meia.x * 2.0:

		x = lim.position.x + lim.size.x * 0.5

	else:

		x = clampf(pos.x, lim.position.x + meia.x, lim.end.x - meia.x)

	if lim.size.y <= meia.y * 2.0:

		y = lim.position.y + lim.size.y * 0.5

	else:

		y = clampf(pos.y, lim.position.y + meia.y, lim.end.y - meia.y)

	return Vector2(x, y)

# Suavizar em escala logarítmica
# ---------------------
# Zoom varia de forma uniforme (aproximar e afastar com a mesma sensação).
func _suavizar_log(atual: float, alvo: float, velocidade: float, delta: float) -> float:

	return exp(lerpf(log(maxf(atual, 0.001)), log(maxf(alvo, 0.001)), 1.0 - exp(-velocidade * delta)))

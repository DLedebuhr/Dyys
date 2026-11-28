class_name BrisaOutono
extends Node2D
## Brisa mágica do Outono: uma pequena corrente de ar que nasce, serpenteia, carrega folhas e se dissolve.
##
## Dois elementos visuais independentes e sincronizados:
##   A. Fluxo de ar : fios finos e translúcidos desenhados sobre a trajetória REAL da cabeça da corrente.
##   B. Folhas      : presas ao fluxo; ao dissipar, soltam-se, caem pelo chão real e somem.
## Plano FUNDO  : decorativa (sem sensor, dano ou colisão com o escudo).
## Plano FRENTE : interativa. Calma até Ophelia entrar no sensor; então vira rajada (PERSEGUINDO).
## A cabeça segue uma direção suavizada com curvatura e aceleração limitadas: parece vento, não projétil.
## O escudo é o REAL: a brisa expõe bloquear_pelo_escudo(), chamado pela AreaDefesa do lenço.

signal estado_alterado(novo_estado: int)
signal perseguicao_iniciada()
signal acertou_jogador(valor_dano: int)
signal bloqueada_pelo_escudo()
signal finalizada()

enum EstadoBrisa { SURGINDO, FLUTUANDO, PERSEGUINDO, DISSIPANDO, FINALIZADA }
enum Plano { FUNDO, FRENTE }
enum Motivo { NATURAL, ACERTOU, ESCUDO, PAREDE, PERSEGUICAO_ENCERRADA }

@export_group("Plano e início")
@export var plano: Plano = Plano.FUNDO
@export var pode_atacar: bool = true
## Se true, a brisa nasce sozinha ao entrar na cena (uso avulso, sem GerenciadorBrisas).
@export var iniciar_automaticamente: bool = false
@export_range(-180.0, 180.0, 1.0) var direcao_inicial_graus: float = 0.0
@export_group("Movimento atmosférico")
@export_range(40.0, 600.0, 5.0) var velocidade_atmosferica: float = 120.0
@export_range(0.0, 3.0, 0.05) var intensidade_curvas: float = 1.0
@export_range(0.0, 1.0, 0.05) var probabilidade_volta: float = 0.45
@export_range(4.0, 90.0, 0.5) var duracao: float = 16.0
@export_range(0.5, 20.0, 0.1) var tempo_surgimento: float = 4.5
@export_group("Ataque")
@export_range(60.0, 1500.0, 5.0) var distancia_ativacao: float = 340.0
@export_range(100.0, 2000.0, 10.0) var velocidade_maxima_ataque: float = 520.0
@export_range(50.0, 3000.0, 10.0) var aceleracao: float = 650.0
@export_range(0.5, 8.0, 0.1) var curvatura_maxima_ataque: float = 3.0
## Em curvas fechadas a rajada desacelera (evita ficar orbitando o alvo). 0 = não desacelera.
@export_range(0.0, 0.9, 0.05) var reducao_velocidade_em_curvas: float = 0.35
@export_range(0.5, 10.0, 0.1) var duracao_maxima_perseguicao: float = 3.2
@export_range(100.0, 4000.0, 10.0) var distancia_maxima_perseguicao: float = 1100.0
@export_range(0.1, 3.0, 0.05) var tempo_transicao_ataque: float = 0.8
@export_range(0, 20, 1) var dano: int = 1
@export_range(4.0, 120.0, 1.0) var raio_ataque: float = 26.0
@export_group("Aparência do fluxo")
@export_range(60.0, 900.0, 5.0) var comprimento_fluxo: float = 300.0
@export_range(4.0, 120.0, 1.0) var largura_fluxo: float = 26.0
@export_range(1, 6, 1) var quantidade_fios: int = 4
@export var cor_vento: Color = Color("FFE8CE", 0.8)
@export_range(0.0, 2.0, 0.05) var intensidade_visual: float = 1.0
@export_group("Folhas")
@export_range(0, 40, 1) var quantidade_folhas: int = 9
@export_range(0.3, 3.0, 0.05) var escala_folhas: float = 1.0
@export_range(6.0, 80.0, 1.0) var tamanho_folha_px: float = 22.0
## Texturas próprias (opcional). Vazio = silhuetas vetoriais provisórias.
@export var texturas_folhas: Array[Texture2D] = []
## Amarelo (FAC01B, da imagem das folhas), laranja (FFB564, DF5B21), vermelho (C33917, AA3014) e ocre (99380E): paleta enviada.
@export var cores_folhas: Array[Color] = [Color("FAC01B"), Color("FFB564"), Color("DF5B21"), Color("C33917"), Color("AA3014"), Color("99380E")]
@export_range(50.0, 2000.0, 10.0) var gravidade_folhas: float = 520.0
@export_range(0.0, 5.0, 0.05) var arrasto_folhas: float = 0.9
@export_range(40.0, 800.0, 5.0) var velocidade_terminal_folhas: float = 230.0
@export_range(0.5, 30.0, 0.5) var tempo_no_chao: float = 4.0
@export_range(0.1, 6.0, 0.1) var tempo_desaparecer: float = 1.2
@export_group("Dissipação")
@export_range(0.3, 10.0, 0.1) var tempo_dissipacao: float = 2.6
@export_range(0.0, 3.0, 0.05) var forca_dispersao: float = 1.0
@export_group("Colisões")
@export_flags_2d_physics var mascara_sensor: int = CamadasFisica.JOGADOR
@export_flags_2d_physics var mascara_paredes: int = CamadasFisica.CENARIO_SOLIDO
@export_flags_2d_physics var mascara_chao: int = CamadasFisica.CENARIO_SOLIDO | CamadasFisica.OBJETOS_MOVEIS
@export var colidir_paredes_no_fundo: bool = false
@export_range(0.0, 40.0, 1.0) var margem_parede: float = 10.0
@export_group("Ordem de desenho")
@export var indice_z_fundo: int = -2
@export var indice_z_frente: int = 6

const PASSO_AMOSTRA: float = 7.0

var estado: EstadoBrisa = EstadoBrisa.SURGINDO

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _cabeca: Vector2 = Vector2.ZERO
var _ang: float = 0.0
var _ang_base: float = 0.0
var _omega: float = 0.0
var _vel_esc: float = 0.0
var _trilha: PackedVector2Array = PackedVector2Array()
var _t: float = 0.0
var _t_estado: float = 0.0
var _f1: float = 0.7
var _f2: float = 1.3
var _p1: float = 0.0
var _p2: float = 0.0
var _fase_vel: float = 0.0
var _eventos: Array[Dictionary] = []
var _folhas: Array[FolhaBrisa] = []
var _fios: Array[Dictionary] = []
var _motivo: Motivo = Motivo.NATURAL
var _origem_burst: Vector2 = Vector2.ZERO
var _normal_impacto: Vector2 = Vector2.ZERO
var _centro_escudo: Vector2 = Vector2.ZERO
var _t_perseg: float = 0.0
var _dist_perseg: float = 0.0
var _dano_causado: bool = false
var _amostras: PackedVector2Array = PackedVector2Array()
var _comp_atual: float = 0.0
var _forma_ataque: float = 0.0
var _iniciada: bool = false

@onready var sensor: Area2D = $Sensor
@onready var area_ataque: Area2D = $AreaAtaque

func _ready() -> void:

	var origem: Vector2 = global_position
	top_level = true
	global_position = Vector2.ZERO
	z_as_relative = false
	_rng.randomize()
	set_process(false)
	sensor.collision_mask = mascara_sensor
	area_ataque.collision_mask = mascara_sensor
	sensor.monitoring = false
	area_ataque.monitoring = false
	area_ataque.monitorable = false

	if iniciar_automaticamente:

		iniciar(origem, deg_to_rad(direcao_inicial_graus))

# Iniciar
# ---------------------
# Começa a vida da brisa em posicao_inicial (coordenadas globais) com a direção predominante angulo.
func iniciar(posicao_inicial: Vector2, angulo: float) -> void:

	if _iniciada:

		return

	_iniciada = true
	_cabeca = posicao_inicial
	_ang = angulo
	_ang_base = angulo
	_omega = 0.0
	_vel_esc = velocidade_atmosferica * 0.4
	_trilha.clear()
	_trilha.append(posicao_inicial)
	_t = 0.0
	_f1 = _rng.randf_range(0.45, 0.85)
	_f2 = _rng.randf_range(1.0, 1.7)
	_p1 = _rng.randf() * TAU
	_p2 = _rng.randf() * TAU
	_fase_vel = _rng.randf() * TAU
	z_index = indice_z_frente if plano == Plano.FRENTE else indice_z_fundo
	_planejar_eventos()
	_criar_fios()
	_criar_folhas()
	_configurar_areas()
	_mudar_estado(EstadoBrisa.SURGINDO)
	set_process(true)

func esta_ativa() -> bool:

	return estado == EstadoBrisa.SURGINDO or estado == EstadoBrisa.FLUTUANDO or estado == EstadoBrisa.PERSEGUINDO

func eh_interativa() -> bool:

	return plano == Plano.FRENTE and pode_atacar

# Planejar eventos
# ---------------------
# Algumas brisas só fazem curvas suaves; outras fazem uma (ou duas) voltas mais pronunciadas.
func _planejar_eventos() -> void:

	_eventos.clear()
	var voltas: int = 0

	if _rng.randf() < probabilidade_volta:

		voltas = 1 + (1 if _rng.randf() < 0.3 else 0)

	var inicio_min: float = 1.2
	var inicio_max: float = maxf(inicio_min + 0.5, duracao * 0.6)
	var faixa: float = (inicio_max - inicio_min) / float(voltas + 1)

	for i in range(voltas):

		var dur: float = _rng.randf_range(3.2, 4.2)
		_eventos.append({
			"inicio": inicio_min + faixa * float(i) + _rng.randf() * faixa * 0.8,
			"dur": dur,
			"ang": _rng.randf_range(4.2, 5.6) * (1.0 if _rng.randf() < 0.5 else -1.0),
		})

	var curvas: int = 1 + (1 if _rng.randf() < 0.5 else 0)

	for i in range(curvas):

		_eventos.append({
			"inicio": _rng.randf_range(0.8, maxf(1.0, duracao * 0.7)),
			"dur": _rng.randf_range(1.4, 2.2),
			"ang": _rng.randf_range(0.7, 1.4) * (1.0 if _rng.randf() < 0.5 else -1.0),
		})

# Criar fios
# ---------------------
# Cada fio tem espessura, opacidade, frequência e fase próprias (nada de linhas idênticas).
func _criar_fios() -> void:

	_fios.clear()

	for k in range(maxi(quantidade_fios, 1)):

		_fios.append({
			"largura": maxf(0.8, 2.3 - 0.45 * float(k)) * _rng.randf_range(0.85, 1.15),
			"peso": maxf(0.25, 1.0 - 0.2 * float(k)),
			"amp": 0.0 if k == 0 else _rng.randf_range(0.45, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0),
			"freq": _rng.randf_range(0.9, 1.8),
			"fase": _rng.randf() * TAU,
		})

# Criar folhas
# ---------------------
func _criar_folhas() -> void:

	_folhas.clear()
	var texturas: Array[Texture2D] = []

	for tex in texturas_folhas:

		if tex != null:

			texturas.append(tex)

	for i in range(quantidade_folhas):

		var folha := FolhaBrisa.new()
		folha.preparar(_rng)
		folha.u = _rng.randf_range(0.1, 0.95)
		folha.fase_fluxo = _rng.randf() * TAU
		folha.freq_fluxo = _rng.randf_range(1.2, 2.4)
		folha.desvio = _rng.randf_range(-1.0, 1.0)
		folha.entrada = _rng.randf_range(0.55, 1.25)
		folha.escala = escala_folhas * _rng.randf_range(0.75, 1.25)
		folha.forma = _rng.randi() % FolhaBrisa.total_formas()
		folha.rotacao = _rng.randf() * TAU

		if not cores_folhas.is_empty():

			folha.cor = cores_folhas[_rng.randi() % cores_folhas.size()]

		if not texturas.is_empty():

			folha.textura = texturas[_rng.randi() % texturas.size()]

		_folhas.append(folha)

# Configurar áreas
# ---------------------
# O sensor e a área de ataque só existem para brisas interativas. Formas novas por instância.
func _configurar_areas() -> void:

	var forma_sensor := CircleShape2D.new()
	forma_sensor.radius = distancia_ativacao
	($Sensor/Forma as CollisionShape2D).shape = forma_sensor
	var forma_ataque := CircleShape2D.new()
	forma_ataque.radius = raio_ataque
	($AreaAtaque/Forma as CollisionShape2D).shape = forma_ataque
	sensor.monitoring = eh_interativa()
	area_ataque.monitoring = false
	area_ataque.monitorable = false
	_posicionar_areas()

func _posicionar_areas() -> void:

	sensor.position = _cabeca
	area_ataque.position = _cabeca

func _mudar_estado(novo: EstadoBrisa) -> void:

	estado = novo
	_t_estado = 0.0
	estado_alterado.emit(int(novo))

func _process(delta: float) -> void:

	var dt: float = minf(delta, 0.05)
	_t += dt
	_t_estado += dt
	var anterior: Vector2 = _cabeca

	match estado:

		EstadoBrisa.SURGINDO:

			_passo_vento(dt)

			if _t_estado >= tempo_surgimento:

				_mudar_estado(EstadoBrisa.FLUTUANDO)

		EstadoBrisa.FLUTUANDO:

			_passo_vento(dt)
			_verificar_sensor()

			if estado == EstadoBrisa.FLUTUANDO and _t >= duracao:

				_dissipar(Motivo.NATURAL)

		EstadoBrisa.PERSEGUINDO:

			_passo_perseguicao(dt)

		EstadoBrisa.DISSIPANDO:

			_passo_dissipacao(dt)

	if estado == EstadoBrisa.SURGINDO or estado == EstadoBrisa.FLUTUANDO or estado == EstadoBrisa.PERSEGUINDO:

		_colidir_com_paredes(anterior)

	_registrar_trilha(dt)
	_reamostrar()
	_posicionar_areas()
	_atualizar_folhas(dt)
	queue_redraw()

	if estado == EstadoBrisa.DISSIPANDO:

		_verificar_fim()

# Curvatura atmosférica
# ---------------------
# Duas ondas lentas + eventos suaves (curvas e voltas). Sem alterações bruscas.
func _curvatura_atmosferica() -> float:

	var curvatura: float = intensidade_curvas * (0.55 * sin(_t * _f1 + _p1) + 0.45 * sin(_t * _f2 + _p2)) * 0.8
	var em_evento: bool = false

	for evento in _eventos:

		var tau: float = _t - float(evento["inicio"])
		var dur: float = float(evento["dur"])

		if tau >= 0.0 and tau <= dur:

			em_evento = true
			curvatura += float(evento["ang"]) * (1.0 - cos(TAU * tau / dur)) / dur

	if not em_evento:

		curvatura += 0.35 * angle_difference(_ang, _ang_base)

	return curvatura

# Passo do vento
# ---------------------
func _passo_vento(dt: float) -> void:

	var vida: float = clampf(_t / maxf(duracao, 0.1), 0.0, 1.0)
	var variacao: float = 0.6 + 0.4 * sin(_t * 0.9 + _fase_vel)
	var final: float = 1.0 - smoothstep(0.7, 1.0, vida) * 0.65
	var surgir: float = 0.45 + 0.55 * smoothstep(0.0, 1.0, _t / maxf(tempo_surgimento, 0.1))
	var alvo: float = velocidade_atmosferica * variacao * final * surgir
	_vel_esc = lerpf(_vel_esc, alvo, 1.0 - exp(-2.5 * dt))
	_omega = lerpf(_omega, clampf(_curvatura_atmosferica(), -5.0, 5.0), 1.0 - exp(-6.0 * dt))
	_ang += _omega * dt
	_cabeca += Vector2.from_angle(_ang) * _vel_esc * dt

# Verificar sensor
# ---------------------
# Brisas interativas percebem Ophelia pela área do sensor (máscara editável).
func _verificar_sensor() -> void:

	if not eh_interativa():

		return

	for corpo in sensor.get_overlapping_bodies():

		if AuxiliaresBrisa.eh_jogador(corpo):

			_iniciar_perseguicao()
			return

# Iniciar perseguição
# ---------------------
# O ataque é uma transformação do vento: a curva se fecha e a velocidade sobe aos poucos.
func _iniciar_perseguicao() -> void:

	_t_perseg = 0.0
	_dist_perseg = 0.0
	_dano_causado = false
	_mudar_estado(EstadoBrisa.PERSEGUINDO)
	area_ataque.set_deferred("monitoring", true)
	area_ataque.set_deferred("monitorable", true)
	perseguicao_iniciada.emit()

# Passo da perseguição
# ---------------------
# Direção suavizada: erro angular -> velocidade angular alvo (limitada) -> aceleração angular limitada.
func _passo_perseguicao(dt: float) -> void:

	_t_perseg += dt
	var k: float = smoothstep(0.0, 1.0, _t_perseg / maxf(tempo_transicao_ataque, 0.05))
	_forma_ataque = k
	var jogador: Node2D = AuxiliaresBrisa.encontrar_jogador(get_tree())
	var omega_alvo: float = _curvatura_atmosferica() * (1.0 - k) * 0.6
	var alinhamento: float = 1.0

	if is_instance_valid(jogador):

		var desejado: float = (AuxiliaresBrisa.centro_jogador(jogador) - _cabeca).angle()
		var erro: float = angle_difference(_ang, desejado)
		alinhamento = 0.5 + 0.5 * cos(erro)
		omega_alvo += clampf(erro * 3.0, -curvatura_maxima_ataque, curvatura_maxima_ataque) * k
		omega_alvo += sin(_t * 5.0 + _p1) * 0.35 * k

	_omega = move_toward(_omega, omega_alvo, curvatura_maxima_ataque * 6.0 * dt)
	var velocidade_alvo: float = lerpf(velocidade_atmosferica, velocidade_maxima_ataque, k)
	velocidade_alvo *= 1.0 - reducao_velocidade_em_curvas * (1.0 - pow(alinhamento, 1.5))
	_vel_esc = move_toward(_vel_esc, velocidade_alvo, aceleracao * dt)
	_ang += _omega * dt
	_cabeca += Vector2.from_angle(_ang) * _vel_esc * dt
	_dist_perseg += _vel_esc * dt
	_verificar_contato(jogador)

	if estado == EstadoBrisa.PERSEGUINDO and (_t_perseg >= duracao_maxima_perseguicao or _dist_perseg >= distancia_maxima_perseguicao):

		_dissipar(Motivo.PERSEGUICAO_ENCERRADA)

# Verificar contato
# ---------------------
# Contato real com o corpo de Ophelia; se a defesa do lenço está ativa, vira bloqueio.
func _verificar_contato(jogador: Node2D) -> void:

	if _dano_causado or not is_instance_valid(jogador):

		return

	for corpo in area_ataque.get_overlapping_bodies():

		if not AuxiliaresBrisa.eh_jogador(corpo):

			continue

		if AuxiliaresBrisa.defendendo(corpo):

			bloquear_pelo_escudo()

		else:

			_dano_causado = true
			AuxiliaresBrisa.aplicar_dano(corpo, dano, _cabeca)
			acertou_jogador.emit(dano)
			_dissipar(Motivo.ACERTOU)

		return

# Bloquear pelo escudo
# ---------------------
# Gancho chamado pela AreaDefesa do lenço (camada PROJETEIS_HOSTIS). Nenhum dano passa.
func bloquear_pelo_escudo() -> void:

	if estado != EstadoBrisa.PERSEGUINDO or _dano_causado:

		return

	_dano_causado = true
	var jogador: Node2D = AuxiliaresBrisa.encontrar_jogador(get_tree())
	_centro_escudo = AuxiliaresBrisa.centro_escudo(jogador) if jogador != null else _cabeca
	_vel_esc *= 0.15
	bloqueada_pelo_escudo.emit()
	_dissipar(Motivo.ESCUDO)

# Colidir com paredes
# ---------------------
# Brisas interativas (e as decorativas, se configurado) se dissipam no ponto de contato.
func _colidir_com_paredes(anterior: Vector2) -> void:

	if plano == Plano.FUNDO and not colidir_paredes_no_fundo:

		return

	var passo: Vector2 = _cabeca - anterior

	if passo.length() < 0.01:

		return

	var consulta := PhysicsRayQueryParameters2D.create(anterior, _cabeca + passo.normalized() * margem_parede, mascara_paredes)
	var contato: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)

	if contato.is_empty():

		return

	var normal: Vector2 = contato.get("normal", -passo.normalized())
	_cabeca = (contato.get("position", _cabeca) as Vector2) + normal * 1.0
	_normal_impacto = normal
	_dissipar(Motivo.PAREDE)

# Dissipar
# ---------------------
# Inicia a animação de dissolução (nunca remove instantaneamente).
func _dissipar(motivo: Motivo) -> void:

	if estado == EstadoBrisa.DISSIPANDO or estado == EstadoBrisa.FINALIZADA:

		return

	_motivo = motivo
	_origem_burst = _cabeca
	area_ataque.set_deferred("monitoring", false)
	area_ataque.set_deferred("monitorable", false)
	sensor.set_deferred("monitoring", false)
	var brusco: bool = motivo == Motivo.ACERTOU or motivo == Motivo.ESCUDO or motivo == Motivo.PAREDE

	for folha in _folhas:

		folha.atraso_liberacao = _rng.randf_range(0.0, 0.15 if brusco else 0.6)

	if motivo == Motivo.PAREDE:

		_vel_esc = 0.0

	_mudar_estado(EstadoBrisa.DISSIPANDO)

# Passo da dissipação
# ---------------------
# A corrente desacelera e perde a forma; a cauda recua e os fios se abrem.
func _passo_dissipacao(dt: float) -> void:

	_vel_esc = lerpf(_vel_esc, 0.0, 1.0 - exp(-2.2 * dt))
	_omega = lerpf(_omega, _rng.randf_range(-1.0, 1.0), 1.0 - exp(-1.5 * dt))
	_ang += _omega * dt * 0.5
	_cabeca += Vector2.from_angle(_ang) * _vel_esc * dt

# Registrar trilha
# ---------------------
# A trilha é o histórico real da cabeça: os fios desenham exatamente o caminho percorrido.
func _registrar_trilha(_dt: float) -> void:

	var espacamento: float = 6.0
	var maximo: int = maxi(int(comprimento_fluxo / espacamento) + 8, 12)

	if _trilha.is_empty() or _cabeca.distance_to(_trilha[_trilha.size() - 1]) >= espacamento:

		_trilha.append(_cabeca)

	while _trilha.size() > maximo:

		_trilha.remove_at(0)


# Comprimento visível
# ---------------------
# Cresce suavemente ao surgir e encolhe suavemente ao dissipar (sem remover pontos aos saltos).
func _comprimento_visivel() -> float:

	match estado:

		EstadoBrisa.SURGINDO:

			return comprimento_fluxo * smoothstep(0.0, 1.0, _t_estado / maxf(tempo_surgimento, 0.1))

		EstadoBrisa.DISSIPANDO:

			return comprimento_fluxo * (1.0 - 0.6 * smoothstep(0.0, 1.0, _t_estado / maxf(tempo_dissipacao, 0.1)))

	return comprimento_fluxo

# Reamostrar
# ---------------------
# Reconstrói o fluxo em pontos igualmente espaçados A PARTIR DA CABEÇA REAL. Assim a ponta, a cauda
# e as folhas se movem continuamente, quadro a quadro, em vez de pular a cada ponto novo da trilha.
func _reamostrar() -> void:

	_amostras.clear()
	var historico := PackedVector2Array()
	historico.append(_cabeca)

	for i in range(_trilha.size() - 1, -1, -1):

		if historico[historico.size() - 1].distance_to(_trilha[i]) > 0.5:

			historico.append(_trilha[i])

	_amostras.append(historico[0])
	_comp_atual = 0.0

	if historico.size() < 2:

		return

	var alvo_total: float = _comprimento_visivel()
	var passo: float = PASSO_AMOSTRA
	var segmento: int = 0
	var inicio_segmento: float = 0.0
	var tamanho_segmento: float = historico[0].distance_to(historico[1])
	var distancia: float = passo
	var acabou: bool = false

	while distancia <= alvo_total and not acabou:

		while inicio_segmento + tamanho_segmento < distancia:

			inicio_segmento += tamanho_segmento
			segmento += 1

			if segmento >= historico.size() - 1:

				acabou = true
				break

			tamanho_segmento = historico[segmento].distance_to(historico[segmento + 1])

		if acabou:

			break

		var fracao: float = clampf((distancia - inicio_segmento) / maxf(tamanho_segmento, 0.0001), 0.0, 1.0)
		_amostras.append(historico[segmento].lerp(historico[segmento + 1], fracao))
		distancia += passo

	_comp_atual = float(_amostras.size() - 1) * passo

# Atualizar folhas
# ---------------------
func _atualizar_folhas(dt: float) -> void:

	var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state

	for folha in _folhas:

		match folha.fase:

			FolhaBrisa.Fase.CARREGADA:

				_posicionar_folha_carregada(folha, dt)

				if estado == EstadoBrisa.DISSIPANDO and _t_estado >= folha.atraso_liberacao:

					folha.liberar(_velocidade_de_liberacao(folha), _rng)

			FolhaBrisa.Fase.REMOVIDA:

				continue

			_:

				folha.atualizar(dt, espaco, gravidade_folhas, arrasto_folhas, velocidade_terminal_folhas, mascara_chao, tempo_no_chao, tempo_desaparecer, tamanho_folha_px * folha.escala * 0.5)

# Posicionar folha carregada
# ---------------------
# Cada folha viaja numa posição própria do fluxo, com oscilação lateral e giro individuais.
func _posicionar_folha_carregada(folha: FolhaBrisa, dt: float) -> void:

	var n: int = _amostras.size()
	var u: float = clampf(folha.u + 0.05 * sin(_t * 0.7 + folha.fase_fluxo), 0.02, 0.98)

	if n < 3:

		folha.posicao = _cabeca
		folha.alfa = 0.0
		return

	# distância atrás da cabeça: posição contínua (a cabeça real é a amostra 0)
	var indice: float = clampf((1.0 - u) * _comp_atual / PASSO_AMOSTRA, 0.0, float(n - 1))
	var i: int = mini(int(floor(indice)), n - 2)
	var ponto: Vector2 = _amostras[i].lerp(_amostras[i + 1], indice - float(i))
	var tangente: Vector2 = _amostras[maxi(i - 1, 0)] - _amostras[mini(i + 2, n - 1)]
	var normal: Vector2 = tangente.normalized().orthogonal() if tangente.length() > 0.001 else Vector2.UP
	var fator_cauda: float = 0.25 + 0.75 * (1.0 - u)
	var lateral: float = folha.desvio * largura_fluxo * 0.9 * sin(_t * folha.freq_fluxo + folha.fase_fluxo) * fator_cauda
	var solto: float = 0.0

	if estado == EstadoBrisa.DISSIPANDO:

		solto = clampf(_t_estado / maxf(tempo_dissipacao, 0.1), 0.0, 1.0) * 14.0 * sin(_t * 6.0 + folha.fase_fluxo)

	folha.posicao = ponto + normal * (lateral + solto)
	folha.rotacao += folha.giro * dt * (0.6 + _vel_esc / maxf(velocidade_atmosferica, 1.0) * 0.4)

	# as folhas só aparecem depois que o fluxo já ganhou forma, uma a uma e com delicadeza
	var surgir: float = _t / maxf(tempo_surgimento, 0.1)
	var progresso: float = smoothstep(0.0, 1.0, clampf((surgir - folha.entrada) / 0.5, 0.0, 1.0))
	folha.alfa = progresso
	folha.crescimento = lerpf(0.35, 1.0, progresso)

# Velocidade de liberação
# ---------------------
# A folha conserva parte da velocidade da corrente; ataques e escudo a projetam para fora.
func _velocidade_de_liberacao(folha: FolhaBrisa) -> Vector2:

	var fluxo: Vector2 = Vector2.from_angle(_ang) * _vel_esc
	var ruido := Vector2(_rng.randf_range(-50.0, 50.0), _rng.randf_range(-70.0, 30.0))

	match _motivo:

		Motivo.ACERTOU:

			var fora: Vector2 = folha.posicao - _origem_burst
			fora = Vector2.RIGHT.rotated(_rng.randf() * TAU) if fora.length() < 1.0 else fora.normalized()
			return fora * _rng.randf_range(140.0, 300.0) * forca_dispersao + fluxo * 0.35 + Vector2(0.0, -60.0)

		Motivo.ESCUDO:

			var longe: Vector2 = folha.posicao - _centro_escudo
			longe = Vector2.RIGHT.rotated(_rng.randf() * TAU) if longe.length() < 1.0 else longe.normalized()
			return longe * _rng.randf_range(220.0, 420.0) * forca_dispersao + Vector2(0.0, -80.0) + ruido * 0.5

		Motivo.PAREDE:

			var normal: Vector2 = _normal_impacto if _normal_impacto.length() > 0.1 else -Vector2.from_angle(_ang)
			return normal * _rng.randf_range(120.0, 260.0) * forca_dispersao + normal.orthogonal() * _rng.randf_range(-80.0, 80.0) + fluxo * 0.15

	return fluxo * _rng.randf_range(0.6, 1.0) + ruido

# Verificar fim
# ---------------------
# Só finaliza depois da animação e quando todas as folhas desapareceram.
func _verificar_fim() -> void:

	var limite: float = tempo_dissipacao + tempo_no_chao * 1.5 + tempo_desaparecer + 14.0

	if _t_estado < tempo_dissipacao:

		return

	for folha in _folhas:

		if not folha.removida() and _t_estado < limite:

			return

	_finalizar()

# Finalizar
# ---------------------
func _finalizar() -> void:

	if estado == EstadoBrisa.FINALIZADA:

		return

	_mudar_estado(EstadoBrisa.FINALIZADA)
	set_process(false)
	_folhas.clear()
	_trilha.clear()
	finalizada.emit()
	queue_free()

# Desenho
# ---------------------
func _alfa_fluxo() -> float:

	match estado:

		EstadoBrisa.SURGINDO:

			return smoothstep(0.0, 1.0, _t_estado / maxf(tempo_surgimento, 0.1))

		EstadoBrisa.DISSIPANDO:

			return pow(maxf(0.0, 1.0 - _t_estado / maxf(tempo_dissipacao, 0.1)), 1.3)

	return 1.0

func _draw() -> void:

	if estado == EstadoBrisa.FINALIZADA or not _iniciada:

		return

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_desenhar_fluxo()

	for folha in _folhas:

		folha.desenhar(self, tamanho_folha_px, intensidade_visual)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Desenhar fluxo
# ---------------------
# Fios curvos acompanhando a trilha real: espessura variável, convergem na cabeça e abrem na cauda.
func _desenhar_fluxo() -> void:

	var alfa_global: float = _alfa_fluxo() * intensidade_visual
	var m: int = _amostras.size()

	if alfa_global <= 0.01 or m < 4:

		return

	# amostra 0 = cabeça, última = cauda; os arrays abaixo vão da cauda (u = 0) à cabeça (u = 1)
	var normais := PackedVector2Array()
	normais.resize(m)

	for j in range(m):

		var tangente: Vector2 = _amostras[maxi(j - 1, 0)] - _amostras[mini(j + 1, m - 1)]
		normais[j] = tangente.normalized().orthogonal() if tangente.length() > 0.001 else Vector2.UP

	var abertura: float = 1.0
	var espalhar: float = 0.0

	if estado == EstadoBrisa.DISSIPANDO:

		espalhar = smoothstep(0.0, 1.0, clampf(_t_estado / maxf(tempo_dissipacao, 0.1), 0.0, 1.0))
		abertura = 1.0 + 2.2 * espalhar

	elif estado == EstadoBrisa.PERSEGUINDO:

		abertura = lerpf(1.0, 0.55, _forma_ataque)

	var reforco: float = 1.0 + 0.25 * _forma_ataque if estado == EstadoBrisa.PERSEGUINDO else 1.0

	for fio in _fios:

		var deslocados := PackedVector2Array()
		var cores := PackedColorArray()
		deslocados.resize(m)
		cores.resize(m)
		var fase_fio: float = float(fio["fase"])
		var amplitude: float = float(fio["amp"]) * largura_fluxo * abertura
		var frequencia: float = float(fio["freq"])
		var peso: float = float(fio["peso"])

		for k in range(m):

			var idx: int = m - 1 - k
			var u: float = float(k) / float(m - 1)
			var onda: float = sin(frequencia * (1.0 - u) * TAU + fase_fio + _t * 0.6)
			var desloc: float = amplitude * onda * (0.15 + 0.85 * (1.0 - u))
			desloc += espalhar * 9.0 * sin(float(idx) * 0.9 + _t * 4.0 + fase_fio)
			deslocados[k] = _amostras[idx] + normais[idx] * desloc
			var perfil: float = smoothstep(0.0, 0.4, u) * (1.0 - smoothstep(0.85, 1.0, u) * 0.4)
			cores[k] = Color(cor_vento.r, cor_vento.g, cor_vento.b, clampf(cor_vento.a * peso * perfil * alfa_global * reforco, 0.0, 1.0))

		var largura: float = float(fio["largura"]) * (0.85 + 0.2 * sin(_t * 0.8 + fase_fio))
		draw_polyline_colors(deslocados, cores, largura, true)

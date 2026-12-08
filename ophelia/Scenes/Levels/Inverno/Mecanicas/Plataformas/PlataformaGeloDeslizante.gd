extends "res://Scenes/Levels/Inverno/Plataformas/Compartilhado/PlataformaComPecas.gd"
## Plataforma de gelo que ESCORREGA: acelera, percorre o trajeto, freia ou para ao bater numa parede.
## Reaproveita a base PlataformaComPecas (sensor de pouso, "Artes", polígonos do corpo).
## NUNCA altera artes nem polígonos desenhados no editor.
##
## - Ativação (flags): ao pisar, ao receber ataque do lenço, automática. Por gatilho externo: chame ativar().
## - Respeita paredes: cada passo é testado com move_and_collide(test_only) usando a máscara de obstáculos.
##   A Ophelia NÃO entra nessa máscara (ela só viaja em cima, levada pelo AnimatableBody2D).
## - O movimento é uma integração de velocidade (aceleração, freio, atrito), nunca uma interpolação rígida.

signal iniciou_deslize()
signal chegou_ao_fim()
signal retornou_ao_inicio()
signal bloqueada(normal: Vector2)

enum Estado { PARADA, ESPERANDO, MOVENDO, AGUARDANDO_RETORNO }
enum ComportamentoParede { PARAR, RETORNAR, QUICAR }

const VELOCIDADE_MINIMA: float = 14.0

@export_group("Ativação")
## Gatilho externo: chame ativar() por código ou sinal, qualquer que seja esta máscara.
@export_flags("Ao pisar:1", "Ao receber ataque:2", "Automaticamente:4") var ativacao: int = 1
@export_range(0.0, 20.0, 0.05) var tempo_de_espera: float = 0.35
@export_group("Trajeto")
@export var direcao: Vector2 = Vector2.RIGHT
@export_range(10.0, 6000.0, 1.0) var distancia: float = 500.0
@export_group("Deslize")
@export_range(0.0, 2000.0, 1.0) var velocidade_inicial: float = 30.0
@export_range(1.0, 5000.0, 1.0) var aceleracao: float = 380.0
@export_range(10.0, 3000.0, 1.0) var velocidade_maxima: float = 520.0
@export_range(1.0, 5000.0, 1.0) var desaceleracao: float = 520.0
## Perda de velocidade proporcional (0 = gelo perfeito). Nunca para a plataforma antes do fim.
@export_range(0.0, 3.0, 0.01) var atrito_simulado: float = 0.0
## true = começa a frear a tempo de parar exatamente no fim do trajeto.
@export var frear_antes_do_fim: bool = true
@export_group("Fim do trajeto")
@export var retorno_automatico: bool = false
@export_range(0.0, 30.0, 0.1) var tempo_antes_de_retornar: float = 2.0
@export_range(10.0, 3000.0, 1.0) var velocidade_retorno: float = 160.0
## true = desliza uma vez só e fica na nova posição para sempre.
@export var movimento_unico: bool = false
## Permite nova ativação depois de parar (alterna ida e volta).
@export var permitir_reativacao: bool = true
@export_group("Parede")
@export var ao_encontrar_parede: ComportamentoParede = ComportamentoParede.PARAR
@export_range(0.0, 1.0, 0.05) var fracao_do_quique: float = 0.3
## O que o trajeto considera obstáculo. Não inclua a camada da Ophelia (2).
@export_flags_2d_physics var mascara_obstaculos: int = CamadasFisica.CENARIO_SOLIDO | CamadasFisica.OBJETOS_MOVEIS
@export_group("Superfície")
## true = a Ophelia também escorrega em cima (inércia), além de a plataforma deslizar.
@export var superficie_escorregadia: bool = false
@export_range(50.0, 5000.0, 10.0) var aceleracao_na_superficie: float = 1100.0
@export_range(0.0, 3000.0, 10.0) var atrito_na_superficie: float = 260.0
@export_group("Feedback")
@export_range(0.0, 20.0, 0.1) var tremor_na_espera: float = 2.5

var _estado: Estado = Estado.PARADA
var _origem: Vector2 = Vector2.ZERO
var _dir: Vector2 = Vector2.RIGHT
var _percorrido: float = 0.0        # distância já andada a partir da origem (0 a distancia)
var _velocidade: float = 0.0
var _sentido: float = 1.0           # +1 rumo ao destino, -1 rumo à origem
var _tempo: float = 0.0
var _retornando: bool = false
var _bloqueou_na_ida: bool = false
var _ja_deslizou: bool = false
var _posicao_arte: Vector2 = Vector2.ZERO
@onready var _rastro: CPUParticles2D = get_node_or_null("Rastro") as CPUParticles2D

# Preparar o nó
# ---------------------
# Guarda a origem e configura a máscara de obstáculos.
func _ready() -> void:

	super._ready()
	collision_mask = mascara_obstaculos
	_origem = global_position
	_dir = direcao.normalized() if direcao.length() > 0.001 else Vector2.RIGHT
	_posicao_arte = artes.position

	if _rastro != null:

		_rastro.emitting = false

	if ativacao & 4:

		ativar()

# Atualizar a física
# ---------------------
# Estados: parada, espera, movimento e espera de retorno.
func _physics_process(delta: float) -> void:

	super._physics_process(delta)

	match _estado:

		Estado.ESPERANDO:

			_tempo -= delta
			artes.position = _posicao_arte + Vector2(sin(_tempo * 70.0) * tremor_na_espera, 0.0)

			if _tempo <= 0.0:

				artes.position = _posicao_arte
				_comecar_a_mover()

		Estado.MOVENDO:

			_passo(delta)

		Estado.AGUARDANDO_RETORNO:

			_tempo -= delta

			if _tempo <= 0.0:

				_retornando = true
				_sentido = -1.0
				_velocidade = 0.0
				_estado = Estado.MOVENDO

# Parâmetros do gelo
# ---------------------
# Lido por Ophelia.modificadores. Vazio = piso comum.
func parametros_gelo() -> Dictionary:

	if not superficie_escorregadia:

		return {}

	return {"aceleracao": aceleracao_na_superficie, "atrito": atrito_na_superficie}

# Ao pousar
# ---------------------
# Chamado pela base quando a personagem pisa na plataforma.
func _ao_pousar(_corpo: CharacterBody2D, _velocidade_vertical: float) -> void:

	if ativacao & 1:

		ativar()

# Receber dano
# ---------------------
# O ataque do lenço chama este método (via OpheliaDano). true = o golpe ativou a plataforma.
func receber_dano(_quantidade: int = 1) -> bool:

	if (ativacao & 2) and _estado == Estado.PARADA:

		return ativar()

	return false

# Receber golpe
# ---------------------
# Variante usada quando o lenço informa o trajeto do golpe.
func receber_golpe(quantidade: int, _inicio: Vector2, _fim: Vector2) -> bool:

	return receber_dano(quantidade)

# Ativar
# ---------------------
# Gatilho externo e interno. Retorna false se a plataforma não pode começar agora.
func ativar() -> bool:

	if _estado != Estado.PARADA:

		return false

	if movimento_unico and _ja_deslizou:

		return false

	if _ja_deslizou and not permitir_reativacao:

		return false

	_retornando = false

	if _percorrido >= distancia - 0.5 or _bloqueou_na_ida:

		_sentido = -1.0
		_retornando = true

	else:

		_sentido = 1.0

	_bloqueou_na_ida = false
	_estado = Estado.ESPERANDO
	_tempo = tempo_de_espera
	return true

# Parar
# ---------------------
# Para onde estiver (útil para eventos externos).
func parar() -> void:

	_estado = Estado.PARADA
	_velocidade = 0.0
	artes.position = _posicao_arte

	if _rastro != null:

		_rastro.emitting = false

# Reiniciar posição
# ---------------------
# Volta à origem e ao estado inicial, sem atravessar paredes: só use em eventos controlados.
func reiniciar_posicao() -> void:

	parar()
	global_position = _origem
	_percorrido = 0.0
	_ja_deslizou = false
	_retornando = false
	_bloqueou_na_ida = false

# Começar a mover
# ---------------------
# Sai da espera e inicia o deslize com a velocidade inicial.
func _comecar_a_mover() -> void:

	_estado = Estado.MOVENDO
	_velocidade = velocidade_retorno if _retornando else velocidade_inicial
	_ja_deslizou = true
	iniciou_deslize.emit()

	if _rastro != null:

		_rastro.emitting = true

# Passo do movimento
# ---------------------
# Integra aceleração/freio/atrito e testa colisões antes de se mover.
func _passo(delta: float) -> void:

	var alvo: float = distancia if _sentido > 0.0 else 0.0
	var restante: float = absf(alvo - _percorrido)

	if _retornando:

		_velocidade = move_toward(_velocidade, velocidade_retorno, aceleracao * delta)

	else:

		var distancia_de_freio: float = (_velocidade * _velocidade) / (2.0 * desaceleracao) if frear_antes_do_fim else 0.0

		if restante <= distancia_de_freio:

			_velocidade = maxf(_velocidade - desaceleracao * delta, VELOCIDADE_MINIMA)

		else:

			_velocidade = minf(_velocidade + aceleracao * delta, velocidade_maxima)

		if atrito_simulado > 0.0:

			_velocidade = maxf(_velocidade * (1.0 - clampf(atrito_simulado * delta, 0.0, 1.0)), VELOCIDADE_MINIMA)

	var passo: float = minf(_velocidade * delta, restante)
	var movimento: Vector2 = _dir * _sentido * passo
	# Obstáculo: testa o passo com os próprios polígonos da plataforma.
	# test_move (e não move_and_collide) porque o corpo usa sync_to_physics.
	var colisao := KinematicCollision2D.new()

	if test_move(global_transform, movimento, colisao):

		var livre: Vector2 = colisao.get_travel()
		_aplicar_deslocamento(livre)
		_ao_bater(colisao.get_normal())
		return

	_aplicar_deslocamento(movimento)

	if restante - passo <= 0.01:

		_chegou(alvo)

# Aplicar deslocamento
# ---------------------
# Move a plataforma e atualiza a distância percorrida.
func _aplicar_deslocamento(deslocamento: Vector2) -> void:

	global_position += deslocamento
	_percorrido = clampf(_percorrido + deslocamento.dot(_dir), 0.0, distancia)

# Ao bater
# ---------------------
# Reação configurável ao encontrar uma parede.
func _ao_bater(normal: Vector2) -> void:

	bloqueada.emit(normal)

	match ao_encontrar_parede:

		ComportamentoParede.PARAR:

			if _sentido > 0.0:

				_bloqueou_na_ida = true

			_terminar_movimento()

		ComportamentoParede.RETORNAR:

			if _sentido > 0.0:

				_retornando = true
				_sentido = -1.0
				_velocidade = minf(_velocidade, velocidade_retorno)

			else:

				_terminar_movimento()

		ComportamentoParede.QUICAR:

			_sentido = -_sentido
			_retornando = _sentido < 0.0
			_velocidade *= fracao_do_quique

			if _velocidade < VELOCIDADE_MINIMA * 2.0:

				_terminar_movimento()

# Chegou
# ---------------------
# Fim do trecho (destino ou origem).
func _chegou(alvo: float) -> void:

	global_position = _origem + _dir * alvo
	_percorrido = alvo
	_velocidade = 0.0

	if _sentido > 0.0:

		chegou_ao_fim.emit()

		if retorno_automatico and not movimento_unico:

			_estado = Estado.AGUARDANDO_RETORNO
			_tempo = tempo_antes_de_retornar

			if _rastro != null:

				_rastro.emitting = false

			return

		_terminar_movimento()

	else:

		retornou_ao_inicio.emit()
		_retornando = false
		_terminar_movimento()

		if (ativacao & 4) and not movimento_unico and permitir_reativacao and retorno_automatico:

			ativar()   # modo automático em vai-e-volta

# Terminar movimento
# ---------------------
# Fica parada na posição atual, pronta para nova ativação (se permitido).
func _terminar_movimento() -> void:

	_estado = Estado.PARADA
	_velocidade = 0.0

	if _rastro != null:

		_rastro.emitting = false

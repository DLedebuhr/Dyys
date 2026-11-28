extends Area2D
## Cápsula-bumerangue: desce, desacelera, espera, e SEMPRE volta ao marcador de onde saiu.
## Se o escudo a rebater, ela voa na direção do rebatimento e depois procura a origem de novo
## (não repete a trajetória anterior). Se o marcador/mecanismo deixar de existir, ela some com segurança.

signal rebatida(velocidade_nova: Vector2)
signal acertou_jogador(dano: int)
signal destruida()
signal recolhida()

const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")
const REBATIMENTO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/RebatimentoOutono.gd")

enum Estado { IDA, FREANDO, ESPERA, VOLTA, REBATIDA, RECOLHIDA }
enum ReacaoAtaque { DESTRUIR, DESVIAR, RETORNO_ANTECIPADO }

@export_group("Trajeto")
@export_range(50.0, 4000.0, 10.0) var velocidade_ida: float = 650.0
@export_range(50.0, 4000.0, 10.0) var velocidade_retorno: float = 900.0
@export_range(20.0, 5000.0, 10.0) var distancia_maxima: float = 520.0
@export_range(0.05, 3.0, 0.05) var tempo_desaceleracao: float = 0.3
@export_range(0.0, 10.0, 0.05) var tempo_espera: float = 0.25
@export_range(200.0, 20000.0, 50.0) var aceleracao_retorno: float = 3200.0
@export_range(4.0, 100.0, 1.0) var raio_chegada: float = 18.0
@export_range(2.0, 120.0, 1.0) var tempo_vida_maximo: float = 30.0
@export_group("Rebatimento")
@export_enum("Orientação da Ophelia", "Mira do lenço", "Normal do escudo", "Direção fixa") var modo_rebatimento: int = 0
@export_range(50.0, 4000.0, 10.0) var forca_rebatimento: float = 750.0
@export_range(-85.0, 85.0, 1.0) var angulo_rebatimento: float = 25.0
@export var direcao_rebatimento: Vector2 = Vector2(1.0, -0.5)
@export_range(0.05, 5.0, 0.05) var tempo_voo_rebatimento: float = 0.5
@export_range(0.0, 2.0, 0.05) var tempo_ignorar_escudo: float = 0.4
@export_group("Ataque do lenço")
@export var reacao_ataque: ReacaoAtaque = ReacaoAtaque.DESTRUIR
@export_group("Dano")
@export_range(0, 20, 1) var dano: int = 1
@export_range(0.0, 3.0, 0.05) var tempo_ignorar_jogador_apos_contato: float = 0.6
@export_group("Colisão")
@export_flags_2d_physics var mascara_colisao: int = CamadasFisica.SOLIDOS | CamadasFisica.JOGADOR

var estado: Estado = Estado.IDA
var velocidade: Vector2 = Vector2.ZERO
## Corpos ignorados na varredura (o mecanismo que a lançou).
var excluir: Array[RID] = []

var _ref_ponto: WeakRef = null
var _distancia: float = 0.0
var _tempo: float = 0.0
var _idade: float = 0.0
var _velocidade_inicial_freio: float = 0.0
var _ignorar_jogador: float = 0.0
var _ignorar_escudo: float = 0.0
var _ignorar_golpe: float = 0.0
var _tempo_volta: float = 0.0
var _raio: float = 16.0
var _visual: Node2D = null

func _ready() -> void:

	add_to_group("projeteis_hostis")
	add_to_group(DANO.GRUPO_ARMADILHAS)
	top_level = true
	_visual = get_node_or_null("Visual") as Node2D
	_raio = DANO.raio_da_forma(get_node_or_null("Forma") as CollisionShape2D, 16.0)

# Definir origem
# ---------------------
# Guarda uma referência FRACA ao marcador de lançamento e ignora o corpo do mecanismo.
func definir_origem(ponto: Node2D, corpo_mecanismo: CollisionObject2D) -> void:

	_ref_ponto = weakref(ponto)
	excluir.clear()

	if is_instance_valid(corpo_mecanismo):

		excluir.append(corpo_mecanismo.get_rid())

# Configurar visual
# ---------------------
func configurar_visual(textura: Texture2D, escala_visual: Vector2, deslocamento: Vector2, cor_visual: Color) -> void:

	var sprite: Sprite2D = get_node_or_null("Visual/Sprite2D") as Sprite2D

	if sprite == null:

		return

	sprite.texture = textura
	sprite.scale = escala_visual
	sprite.position = deslocamento
	sprite.modulate = cor_visual
	var provisorio: CanvasItem = get_node_or_null("Visual/Provisorio") as CanvasItem

	if provisorio != null:

		provisorio.visible = false

# Lançar
# ---------------------
func lancar(direcao: Vector2 = Vector2.DOWN) -> void:

	estado = Estado.IDA
	_distancia = 0.0
	velocidade = direcao.normalized() * velocidade_ida

# Origem global
# ---------------------
# Retorna a posição atual do marcador ou null se ele não existe mais.
func _origem() -> Variant:

	if _ref_ponto == null:

		return null

	var ponto: Node2D = _ref_ponto.get_ref() as Node2D

	if is_instance_valid(ponto) and ponto.is_inside_tree():

		return ponto.global_position

	return null

func _physics_process(delta: float) -> void:

	if estado == Estado.RECOLHIDA:

		return

	_idade += delta
	_ignorar_jogador = maxf(0.0, _ignorar_jogador - delta)
	_ignorar_escudo = maxf(0.0, _ignorar_escudo - delta)
	_ignorar_golpe = maxf(0.0, _ignorar_golpe - delta)
	var origem: Variant = _origem()

	if _idade > tempo_vida_maximo or not (origem is Vector2):

		_finalizar()
		return

	if _visual != null:

		_visual.rotation += 7.0 * delta

	match estado:

		Estado.IDA:

			_mover(delta)

			if estado == Estado.IDA and _distancia >= distancia_maxima:

				_velocidade_inicial_freio = velocidade.length()
				estado = Estado.FREANDO

		Estado.FREANDO:

			var freio: float = _velocidade_inicial_freio / maxf(tempo_desaceleracao, 0.01)
			velocidade = velocidade.move_toward(Vector2.ZERO, freio * delta)
			_mover(delta)

			if estado == Estado.FREANDO and velocidade.length() < 8.0:

				_iniciar_espera()

		Estado.ESPERA:

			_tempo -= delta

			if _tempo <= 0.0:

				_iniciar_volta()

		Estado.REBATIDA:

			velocidade *= maxf(0.0, 1.0 - 1.2 * delta)
			_tempo -= delta
			_mover(delta)

			if estado == Estado.REBATIDA and _tempo <= 0.0:

				_iniciar_volta()

		Estado.VOLTA:

			_passo_volta(delta, origem as Vector2)

# Mover
# ---------------------
# Varre o trajeto com um círculo (cast_motion): sem atravessar Ophelia nem paredes em alta velocidade.
func _mover(delta: float) -> void:

	var passo: Vector2 = velocidade * delta

	if passo.length() < 0.001:

		return

	var ignorados: Array[RID] = []
	ignorados.append_array(excluir)

	if _ignorar_jogador > 0.0:

		var jogador: Node2D = DANO.encontrar_jogador(get_tree())

		if jogador is CollisionObject2D:

			ignorados.append((jogador as CollisionObject2D).get_rid())

	var impacto: Dictionary = ColisaoLenco.varrer(self, global_position, passo, _raio, mascara_colisao, ignorados)

	if impacto.is_empty():

		global_position += passo
		_distancia += passo.length()
		return

	var alvo: Object = impacto.get("collider") as Object

	if DANO.eh_jogador(alvo):

		if DANO.defendendo(alvo as Node):

			_rebater(alvo as Node2D)

		else:

			_ferir(alvo as Node2D)

		return

	global_position = impacto.get("posicao", global_position)

	match estado:

		Estado.IDA, Estado.FREANDO, Estado.REBATIDA:

			_iniciar_espera()

		Estado.VOLTA:

			_deslizar(passo)

# Passo da volta
# ---------------------
# Curva suave: a velocidade é puxada em direção à origem atual do marcador.
func _passo_volta(delta: float, origem: Vector2) -> void:

	_tempo_volta += delta
	var ate_origem: Vector2 = origem - global_position

	if ate_origem.length() <= maxf(raio_chegada, velocidade.length() * delta * 1.5):

		recolhida.emit()
		_finalizar()
		return

	if _tempo_volta > 15.0:

		_finalizar()
		return

	velocidade = velocidade.move_toward(ate_origem.normalized() * velocidade_retorno, aceleracao_retorno * delta)
	_mover(delta)

# Deslizar
# ---------------------
# Bateu em um sólido durante a volta: contorna a superfície em vez de ficar presa.
func _deslizar(passo: Vector2) -> void:

	var direcao: Vector2 = passo.normalized()
	var consulta := PhysicsRayQueryParameters2D.create(global_position, global_position + direcao * (_raio + 10.0), mascara_colisao & ~CamadasFisica.JOGADOR)
	consulta.exclude = excluir
	var contato: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)
	var normal: Vector2 = contato.get("normal", -direcao)
	velocidade = velocidade.slide(normal)

	if velocidade.length() < 60.0:

		var lateral: Vector2 = normal.orthogonal()
		var origem: Variant = _origem()

		if origem is Vector2 and lateral.dot((origem as Vector2) - global_position) < 0.0:

			lateral = -lateral

		velocidade = lateral * velocidade_retorno * 0.5

	global_position += normal * 1.5

func _iniciar_espera() -> void:

	estado = Estado.ESPERA
	velocidade = Vector2.ZERO
	_tempo = tempo_espera

func _iniciar_volta() -> void:

	estado = Estado.VOLTA
	_tempo_volta = 0.0

# Ferir
# ---------------------
# Um único dano por contato: depois do golpe a cápsula ignora Ophelia por um instante e já volta.
func _ferir(jogador: Node2D) -> void:

	if DANO.aplicar_no_jogador(jogador, dano, global_position):

		acertou_jogador.emit(dano)

	_ignorar_jogador = tempo_ignorar_jogador_apos_contato
	_iniciar_volta()

# Bloquear pelo escudo
# ---------------------
# Gancho chamado pelo escudo da Ophelia (camada PROJETEIS_HOSTIS).
func bloquear_pelo_escudo() -> void:

	if estado == Estado.RECOLHIDA or _ignorar_escudo > 0.0:

		return

	var jogador: Node2D = DANO.encontrar_jogador(get_tree())

	if jogador != null:

		_rebater(jogador)

func _rebater(jogador: Node2D) -> void:

	var direcao: Vector2 = REBATIMENTO.direcao(modo_rebatimento, jogador, global_position, angulo_rebatimento, direcao_rebatimento)
	_aplicar_desvio(direcao)
	_ignorar_escudo = tempo_ignorar_escudo
	_ignorar_jogador = maxf(_ignorar_jogador, tempo_ignorar_escudo)

func _aplicar_desvio(direcao: Vector2) -> void:

	velocidade = direcao.normalized() * forca_rebatimento
	estado = Estado.REBATIDA
	_tempo = tempo_voo_rebatimento
	rebatida.emit(velocidade)

# Ataque do lenço
# ---------------------
# O lenço encontra receber_dano()/receber_golpe() por esta Area2D (camada RECEBE_DANO).
func receber_dano(_quantidade: int = 1) -> bool:

	return _reagir_ao_ataque(Vector2.ZERO)

func receber_golpe(_quantidade: int, inicio: Vector2, fim: Vector2) -> bool:

	return _reagir_ao_ataque(fim - inicio)

func _reagir_ao_ataque(trajeto: Vector2) -> bool:

	if estado == Estado.RECOLHIDA or _ignorar_golpe > 0.0:

		return false

	_ignorar_golpe = 0.25

	match reacao_ataque:

		ReacaoAtaque.DESTRUIR:

			destruida.emit()
			_finalizar()

		ReacaoAtaque.DESVIAR:

			var direcao: Vector2 = trajeto.normalized()

			if trajeto.length() < 1.0:

				direcao = REBATIMENTO.direcao(REBATIMENTO.Modo.ORIENTACAO_OPHELIA, DANO.encontrar_jogador(get_tree()), global_position, angulo_rebatimento, direcao_rebatimento)

			_aplicar_desvio(direcao)

		ReacaoAtaque.RETORNO_ANTECIPADO:

			_iniciar_volta()

	return true

# Finalizar
# ---------------------
# Remoção segura: desliga física e detecção antes de liberar o nó.
func _finalizar() -> void:

	if estado == Estado.RECOLHIDA:

		return

	estado = Estado.RECOLHIDA
	velocidade = Vector2.ZERO
	set_physics_process(false)
	set_deferred("monitorable", false)
	queue_free()

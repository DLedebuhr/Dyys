extends StaticBody2D
## Base dos obstáculos de galhos do Outono. NUNCA altera artes, polígonos ou sensores
## desenhados no editor: só liga/desliga a colisão (disabled) e a visibilidade dos grupos de arte.
##
## Estrutura esperada (tudo opcional, exceto os colisores que você desenhar):
##   Artes/ArtesIntactas, Artes/ArtesDanificadas, Artes/ArtesQuebradas  (Node2D com seus Sprite2D)
##   CollisionPolygon2D / CollisionShape2D como filhos DIRETOS do corpo
##   Efeitos/ParticulasQuebra (CPUParticles2D opcional; se não existir, é criada uma provisória)

signal golpeado(progresso: float)
signal explosao_recebida(progresso: float)
signal golpe_ignorado()
signal quebrou()
signal destruicao_concluida()
signal reconstruiu()

enum Estado { INTEIRO, DANIFICADO, QUEBRANDO, QUEBRADO }

const GRUPO: StringName = &"armadilhas_outono"

@export_group("Animação")
@export_range(0.05, 5.0, 0.05) var tempo_animacao_destruicao: float = 0.5
@export_range(0.0, 30.0, 0.5) var intensidade_tremor: float = 6.0
@export_range(0.05, 1.0, 0.05) var duracao_tremor: float = 0.25
@export_range(0.0, 1.0, 0.05) var limiar_aparencia_danificada: float = 0.5
@export_group("Partículas")
@export var criar_particulas_automaticas: bool = true
@export var cor_fragmentos: Color = Color(0.45, 0.30, 0.14)
@export var cor_folhas: Color = Color(0.85, 0.45, 0.12)
@export_range(1, 200, 1) var quantidade_fragmentos: int = 22
@export_group("Reconstrução")
@export var pode_reconstruir: bool = false
@export_range(0.5, 120.0, 0.5) var tempo_para_reconstruir: float = 8.0

var estado: Estado = Estado.INTEIRO

var _acumulado: float = 0.0
var _necessario: float = 1.0
var _tempo_estado: float = 0.0
var _tempo_tremor: float = 0.0
var _forca_tremor: float = 0.0
var _posicao_artes: Vector2 = Vector2.ZERO
var _colisores: Array[Node] = []
var _desativado_no_editor: Dictionary = {}
var _saindo: Array[CanvasItem] = []
var _ultima_fonte: int = 0

@onready var artes: Node2D = get_node_or_null("Artes") as Node2D

# Preparar o nó
# ---------------------
# Apenas lê o que foi montado no editor.
func _ready() -> void:

	add_to_group(GRUPO)

	if artes != null:

		_posicao_artes = artes.position

	_coletar_colisores()
	_atualizar_visual()

# Coletar colisores
# ---------------------
# Guarda o estado "disabled" original de cada colisor direto para restaurá-lo depois.
func _coletar_colisores() -> void:

	_colisores.clear()
	_desativado_no_editor.clear()

	for filho in get_children():

		if filho is CollisionPolygon2D or filho is CollisionShape2D:

			_colisores.append(filho)
			_desativado_no_editor[filho.get_instance_id()] = bool(filho.get("disabled"))

# API pública
# ---------------------
func quebrar() -> void:

	_iniciar_quebra()

func reconstruir() -> void:

	if estado == Estado.QUEBRADO:

		_tentar_reconstruir()

func esta_quebrado() -> bool:

	return estado == Estado.QUEBRANDO or estado == Estado.QUEBRADO

func progresso_dano() -> float:

	return clampf(_acumulado / maxf(_necessario, 0.0001), 0.0, 1.0)

# Receber unidades
# ---------------------
# Soma progresso de destruição. Retorna false se o obstáculo já está quebrando/quebrado.
func _receber_unidades(unidades: float, necessario: float) -> bool:

	if esta_quebrado():

		return false

	_necessario = necessario
	_acumulado += unidades

	if _acumulado >= necessario:

		_iniciar_quebra()

	else:

		if progresso_dano() >= limiar_aparencia_danificada and estado == Estado.INTEIRO:

			estado = Estado.DANIFICADO
			_atualizar_visual()

		_tremer(intensidade_tremor)

	return true

# Fonte repetida
# ---------------------
# Impede que o MESMO evento de explosão conte duas vezes.
func _fonte_repetida(fonte: Node) -> bool:

	var id: int = fonte.get_instance_id() if is_instance_valid(fonte) else 0

	if id != 0 and id == _ultima_fonte:

		return true

	_ultima_fonte = id
	return false

func _tremer(forca: float) -> void:

	_forca_tremor = forca
	_tempo_tremor = duracao_tremor

# Iniciar quebra
# ---------------------
# A colisão só é desligada aqui, quando a destruição realmente acontece.
func _iniciar_quebra() -> void:

	if esta_quebrado():

		return

	estado = Estado.QUEBRANDO
	_tempo_estado = 0.0
	_saindo = _grupos_visiveis()
	var quebrado: CanvasItem = _grupo("ArtesQuebradas")

	if quebrado != null:

		quebrado.modulate.a = 0.0
		quebrado.visible = true

	_desativar_colisoes()
	_emitir_particulas()
	quebrou.emit()

func _desativar_colisoes() -> void:

	for colisor in _colisores:

		if is_instance_valid(colisor):

			colisor.set_deferred("disabled", true)

func _reativar_colisoes() -> void:

	for colisor in _colisores:

		if is_instance_valid(colisor) and not bool(_desativado_no_editor.get(colisor.get_instance_id(), false)):

			colisor.set_deferred("disabled", false)

func _process(delta: float) -> void:

	_atualizar_tremor(delta)

	match estado:

		Estado.QUEBRANDO:

			_tempo_estado += delta
			var progresso: float = clampf(_tempo_estado / maxf(tempo_animacao_destruicao, 0.01), 0.0, 1.0)

			for item in _saindo:

				if is_instance_valid(item):

					item.modulate.a = 1.0 - progresso

			var quebrado: CanvasItem = _grupo("ArtesQuebradas")

			if quebrado != null:

				quebrado.modulate.a = progresso

			if progresso >= 1.0:

				_concluir_quebra()

		Estado.QUEBRADO:

			if pode_reconstruir:

				_tempo_estado += delta

				if _tempo_estado >= tempo_para_reconstruir:

					_tentar_reconstruir()

func _concluir_quebra() -> void:

	for item in _saindo:

		if is_instance_valid(item):

			item.visible = false
			item.modulate.a = 1.0

	_saindo.clear()
	estado = Estado.QUEBRADO
	_tempo_estado = 0.0
	_atualizar_visual()
	destruicao_concluida.emit()

func _atualizar_tremor(delta: float) -> void:

	if artes == null or _tempo_tremor <= 0.0:

		return

	_tempo_tremor -= delta
	var fator: float = maxf(_tempo_tremor, 0.0) / maxf(duracao_tremor, 0.01)
	var desvio := Vector2(sin(_tempo_tremor * 90.0) * _forca_tremor * fator, cos(_tempo_tremor * 70.0) * _forca_tremor * 0.35 * fator)
	artes.position = _posicao_artes + (desvio if _tempo_tremor > 0.0 else Vector2.ZERO)

# Tentar reconstruir
# ---------------------
# Não reconstrói em cima de Ophelia ou de objetos móveis.
func _tentar_reconstruir() -> void:

	if _ocupado_por_corpos():

		_tempo_estado = maxf(0.0, tempo_para_reconstruir - 0.25)
		return

	_reativar_colisoes()
	estado = Estado.INTEIRO
	_acumulado = 0.0
	_ultima_fonte = 0
	_tempo_estado = 0.0

	for nome in ["ArtesIntactas", "ArtesDanificadas", "ArtesQuebradas"]:

		var grupo: CanvasItem = _grupo(nome)

		if grupo != null:

			grupo.modulate.a = 1.0

	if artes != null:

		artes.visible = true

	_atualizar_visual()
	reconstruiu.emit()

func _ocupado_por_corpos() -> bool:

	var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state

	for colisor in _colisores:

		if not is_instance_valid(colisor) or bool(_desativado_no_editor.get(colisor.get_instance_id(), false)):

			continue

		var formas: Array[Shape2D] = []
		var transformacao: Transform2D = Transform2D.IDENTITY

		if colisor is CollisionPolygon2D:

			var cp: CollisionPolygon2D = colisor as CollisionPolygon2D
			var global_t: Transform2D = cp.global_transform

			for peca in Geometry2D.decompose_polygon_in_convex(cp.polygon):

				var convexa := ConvexPolygonShape2D.new()
				var pontos := PackedVector2Array()

				for ponto in peca:

					pontos.append(global_t * ponto)

				convexa.points = pontos
				formas.append(convexa)

		elif colisor is CollisionShape2D and (colisor as CollisionShape2D).shape != null:

			formas.append((colisor as CollisionShape2D).shape)
			transformacao = (colisor as CollisionShape2D).global_transform

		for forma in formas:

			var consulta := PhysicsShapeQueryParameters2D.new()
			consulta.shape = forma
			consulta.transform = transformacao
			consulta.collision_mask = CamadasFisica.JOGADOR | CamadasFisica.OBJETOS_MOVEIS | CamadasFisica.INIMIGOS
			consulta.exclude = [get_rid()]

			if not espaco.intersect_shape(consulta, 1).is_empty():

				return true

	return false

# Visual
# ---------------------
func _grupo(nome: String) -> CanvasItem:

	if artes == null:

		return null

	return artes.get_node_or_null(nome) as CanvasItem

func _grupos_visiveis() -> Array[CanvasItem]:

	var lista: Array[CanvasItem] = []

	for nome in ["ArtesIntactas", "ArtesDanificadas"]:

		var grupo: CanvasItem = _grupo(nome)

		if grupo != null and grupo.visible:

			lista.append(grupo)

	if lista.is_empty() and artes != null and _grupo("ArtesIntactas") == null and _grupo("ArtesDanificadas") == null:

		lista.append(artes)

	return lista

func _atualizar_visual() -> void:

	if artes == null:

		return

	var intacto: CanvasItem = _grupo("ArtesIntactas")
	var danificado: CanvasItem = _grupo("ArtesDanificadas")
	var quebrado: CanvasItem = _grupo("ArtesQuebradas")
	var sem_grupos: bool = intacto == null and danificado == null and quebrado == null

	match estado:

		Estado.INTEIRO:

			artes.visible = true

			if intacto != null:

				intacto.visible = true

			if danificado != null:

				danificado.visible = false

			if quebrado != null:

				quebrado.visible = false

		Estado.DANIFICADO:

			if danificado != null:

				if intacto != null:

					intacto.visible = false

				danificado.visible = true

			if quebrado != null:

				quebrado.visible = false

		Estado.QUEBRADO:

			if intacto != null:

				intacto.visible = false

			if danificado != null:

				danificado.visible = false

			if quebrado != null:

				quebrado.visible = true
				quebrado.modulate.a = 1.0

			if sem_grupos:

				artes.visible = false

# Partículas
# ---------------------
func _limites_locais() -> Rect2:

	var limites := Rect2()
	var primeiro: bool = true

	for colisor in _colisores:

		if colisor is CollisionPolygon2D:

			var cp: CollisionPolygon2D = colisor as CollisionPolygon2D

			for ponto in cp.polygon:

				var p: Vector2 = cp.transform * ponto

				if primeiro:

					limites = Rect2(p, Vector2.ZERO)
					primeiro = false

				else:

					limites = limites.expand(p)

	if primeiro:

		return Rect2(-40.0, -40.0, 80.0, 80.0)

	return limites

func _emitir_particulas() -> void:

	var existente: CPUParticles2D = get_node_or_null("Efeitos/ParticulasQuebra") as CPUParticles2D

	if existente != null:

		existente.restart()
		existente.emitting = true
		return

	if not criar_particulas_automaticas:

		return

	var limites: Rect2 = _limites_locais()
	var particulas := CPUParticles2D.new()
	var cores := Gradient.new()
	cores.colors = PackedColorArray([cor_fragmentos, cor_folhas])
	cores.offsets = PackedFloat32Array([0.0, 1.0])
	particulas.one_shot = true
	particulas.amount = quantidade_fragmentos
	particulas.lifetime = 0.9
	particulas.explosiveness = 1.0
	particulas.direction = Vector2.UP
	particulas.spread = 120.0
	particulas.initial_velocity_min = 90.0
	particulas.initial_velocity_max = 320.0
	particulas.gravity = Vector2(0.0, 900.0)
	particulas.angular_velocity_min = -360.0
	particulas.angular_velocity_max = 360.0
	particulas.scale_amount_min = 3.0
	particulas.scale_amount_max = 7.0
	particulas.color_initial_ramp = cores
	particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas.emission_rect_extents = limites.size * 0.5
	particulas.position = limites.get_center()
	particulas.z_index = 5
	add_child(particulas)
	particulas.emitting = true
	particulas.finished.connect(particulas.queue_free)

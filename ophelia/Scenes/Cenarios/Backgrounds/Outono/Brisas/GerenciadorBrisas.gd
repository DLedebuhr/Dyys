class_name GerenciadorBrisas
extends Node2D
## Faz as brisas surgirem aos poucos, em intervalos variáveis, e limita quantas existem ao mesmo tempo.
## Brisas de FUNDO são decorativas; as de FRENTE são interativas (viram rajada quando Ophelia chega perto).
## Regiões de surgimento: Area2D com CollisionShape2D retangular dentro de "RegioesSurgimento" (edite no editor).
## Sem regiões, as brisas nascem dentro da área visível da câmera atual (útil em fases extensas).
## Só trabalha em jogo e não depende de caminhos do nível.

const BRISA_PADRAO: PackedScene = preload("res://Scenes/Cenarios/Backgrounds/Outono/Brisas/BrisaOutono.tscn")

@export_group("Geral")
@export var ativo: bool = true
@export var ativar_decorativas: bool = true
@export var ativar_ofensivas: bool = true
## Cena usada para criar cada brisa. Duplique BrisaOutono.tscn para ter outro conjunto de parâmetros.
@export var cena_brisa: PackedScene = null
@export_range(0.0, 2.0, 0.05) var intensidade_visual: float = 1.0
@export_group("Frequência")
@export_range(0.2, 60.0, 0.1) var intervalo_minimo: float = 3.5
@export_range(0.2, 60.0, 0.1) var intervalo_maximo: float = 8.0
@export_range(1, 20, 1) var maximo_simultaneas: int = 5
@export_range(0, 20, 1) var maximo_frontais: int = 2
## Chance de cada nova brisa nascer à frente de Ophelia (interativa). O resto nasce ao fundo.
@export_range(0.0, 1.0, 0.05) var chance_frontal: float = 0.3
@export_group("Direção")
@export_range(-180.0, 180.0, 1.0) var direcao_predominante_graus: float = -10.0
@export_range(0.0, 90.0, 1.0) var variacao_direcao_graus: float = 25.0
@export var inverter_aleatoriamente: bool = true
@export_group("Surgimento")
@export var margem_camera: float = -120.0
@export_flags_2d_physics var mascara_paredes: int = CamadasFisica.CENARIO_SOLIDO
@export_group("Folhas (todas as brisas)")
## Se preenchido, substitui as texturas de folha da cena da brisa.
@export var texturas_folhas: Array[Texture2D] = []
@export var cores_folhas: Array[Color] = []
@export_group("Ordem de desenho")
@export var indice_z_fundo: int = -2
@export var indice_z_frente: int = 6

var _tempo: float = 1.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _brisas: Array[BrisaOutono] = []

func _ready() -> void:

	# pré-aquece as silhuetas das folhas para não haver engasgo quando a primeira brisa surgir
	FolhaBrisa.contorno(0)
	_rng.randomize()
	_tempo = _rng.randf_range(0.3, maxf(0.4, intervalo_minimo))

func _process(delta: float) -> void:

	if not ativo:

		return

	_tempo -= delta

	if _tempo > 0.0:

		return

	_tempo = _rng.randf_range(minf(intervalo_minimo, intervalo_maximo), maxf(intervalo_minimo, intervalo_maximo))
	_criar_brisa()

# Podar
# ---------------------
func _podar() -> void:

	var vivas: Array[BrisaOutono] = []

	for existente in _brisas:

		if is_instance_valid(existente) and existente.esta_ativa():

			vivas.append(existente)

	_brisas = vivas

# Criar brisa
# ---------------------
func _criar_brisa() -> void:

	_podar()

	if _brisas.size() >= maximo_simultaneas:

		return

	var frontais: int = 0

	for outra in _brisas:

		if outra.plano == BrisaOutono.Plano.FRENTE:

			frontais += 1

	var quer_frente: bool = ativar_ofensivas and _rng.randf() < chance_frontal
	var plano: BrisaOutono.Plano = BrisaOutono.Plano.FRENTE if quer_frente else BrisaOutono.Plano.FUNDO

	if plano == BrisaOutono.Plano.FRENTE and frontais >= maximo_frontais:

		plano = BrisaOutono.Plano.FUNDO

	if plano == BrisaOutono.Plano.FUNDO and not ativar_decorativas:

		return

	var posicao: Variant = _sortear_posicao()

	if not (posicao is Vector2):

		return

	var angulo: float = deg_to_rad(direcao_predominante_graus + _rng.randf_range(-variacao_direcao_graus, variacao_direcao_graus))

	if inverter_aleatoriamente and _rng.randf() < 0.5:

		angulo = PI - angulo

	var modelo: PackedScene = cena_brisa if cena_brisa != null else BRISA_PADRAO
	var brisa: BrisaOutono = modelo.instantiate() as BrisaOutono

	if brisa == null:

		return

	brisa.plano = plano
	brisa.intensidade_visual = intensidade_visual
	brisa.indice_z_fundo = indice_z_fundo
	brisa.indice_z_frente = indice_z_frente

	if not texturas_folhas.is_empty():

		brisa.texturas_folhas = texturas_folhas

	if not cores_folhas.is_empty():

		brisa.cores_folhas = cores_folhas

	add_child(brisa)
	brisa.iniciar(posicao as Vector2, angulo)
	_brisas.append(brisa)

# Sortear posição
# ---------------------
# Usa as regiões do editor; sem regiões, a área visível da câmera. Evita nascer dentro de paredes.
func _sortear_posicao() -> Variant:

	var retangulos: Array[Rect2] = _retangulos_de_surgimento()

	if retangulos.is_empty():

		var viewport: Viewport = get_viewport()
		var visivel: Rect2 = viewport.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, viewport.get_visible_rect().size)
		retangulos.append(visivel.grow(margem_camera))

	var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state

	for tentativa in range(6):

		var area: Rect2 = retangulos[_rng.randi() % retangulos.size()]
		var ponto := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		var consulta := PhysicsPointQueryParameters2D.new()
		consulta.position = ponto
		consulta.collision_mask = mascara_paredes

		if espaco.intersect_point(consulta, 1).is_empty():

			return ponto

	return null

# Retângulos de surgimento
# ---------------------
func _retangulos_de_surgimento() -> Array[Rect2]:

	var lista: Array[Rect2] = []
	var regioes: Node = get_node_or_null("RegioesSurgimento")

	if regioes == null:

		return lista

	for filho in regioes.get_children():

		for forma in filho.get_children():

			if forma is CollisionShape2D and (forma as CollisionShape2D).shape is RectangleShape2D:

				var colisao: CollisionShape2D = forma as CollisionShape2D
				var tamanho: Vector2 = (colisao.shape as RectangleShape2D).size
				var caixa: Rect2 = colisao.global_transform * Rect2(-tamanho * 0.5, tamanho)
				lista.append(caixa)

	return lista

@tool
class_name FundoOutono
extends Node2D
## Fundo de OUTONO: céu calmo em degradê (até 4 cores), luz difusa dissolvida no gradiente, nuvens estilizadas
## em camadas e o sistema de brisas mágicas (nó "Brisas"). Sem holografia, sem aberração, sem prisma.
## Mesma arquitetura do fundo holográfico de Verão: CanvasLayer de tela (sem câmera própria e sem parallax de câmera),
## cobre qualquer resolução. Tudo por código; nenhuma imagem é necessária. Instancie em qualquer nível.
##
## Duas paletas (somente cores extraídas das referências; hexadecimais no LEIA-ME.md):
##   QUENTE          : F77D4B -> FFB564 -> FFD19D            (paleta outonal enviada)
##   QUENTE_COM_AZUL : 85C9E8 -> FFD19D -> FFB564 -> F77D4B  (azul da referência da floresta + paleta enviada)
## Trocar a paleta atualiza o fundo na hora, inclusive no editor. As nuvens e a luz são as mesmas nas duas.

enum PaletaOutono { QUENTE, QUENTE_COM_AZUL }

const CORES_QUENTE: Array[String] = ["F77D4B", "FFB564", "FFD19D", "FFD19D"]
const CORES_AZUL: Array[String] = ["85C9E8", "FFD19D", "FFB564", "F77D4B"]
const POSICOES_QUENTE: Array[float] = [0.0, 0.42, 0.80, 1.0]
const POSICOES_AZUL: Array[float] = [0.0, 0.46, 0.76, 1.0]

@export_group("Paleta")
@export var paleta: PaletaOutono = PaletaOutono.QUENTE:
	set(v):
		paleta = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var suavidade_do_degrade: float = 0.85:
	set(v):
		suavidade_do_degrade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var textura_pictorica: float = 0.3:
	set(v):
		textura_pictorica = v
		_sujo()

@export_group("Iluminação")
@export_range(0.0, 1.5, 0.01) var luz_intensidade: float = 0.9:
	set(v):
		luz_intensidade = v
		_sujo()

## Posição da região luminosa em fração da tela (0..1). O sol quase não se move.
@export var luz_posicao: Vector2 = Vector2(0.22, 0.14):
	set(v):
		luz_posicao = v
		_sujo()

@export_range(0.1, 3.0, 0.01) var luz_tamanho: float = 0.9:
	set(v):
		luz_tamanho = v
		_sujo()

@export_range(0.1, 2.0, 0.01) var luz_difusao: float = 0.75:
	set(v):
		luz_difusao = v
		_sujo()

@export_group("Nuvens")
@export_range(0, 40, 1) var nuvens_quantidade: int = 14:
	set(v):
		nuvens_quantidade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var nuvens_opacidade: float = 0.85:
	set(v):
		nuvens_opacidade = v
		_sujo()

@export_range(1, 6, 1) var nuvens_camadas: int = 4:
	set(v):
		nuvens_camadas = v
		_sujo()

@export var nuvens_velocidade: Vector2 = Vector2(4.0, 10.0):
	set(v):
		nuvens_velocidade = v
		_sujo()

@export var nuvens_escala: Vector2 = Vector2(0.8, 1.5):
	set(v):
		nuvens_escala = v
		_sujo()

@export var nuvens_faixa_vertical: Vector2 = Vector2(0.02, 0.62):
	set(v):
		nuvens_faixa_vertical = v
		_sujo()

@export var nuvens_semente: int = 21:
	set(v):
		nuvens_semente = v
		_sujo()

## Texturas próprias (opcional). Mantêm a cor original; só a opacidade é aplicada.
@export var nuvens_texturas: Array[Texture2D] = []:
	set(v):
		nuvens_texturas = v
		_sujo()

@export_group("Raios de luz")
## Feixes largos e suaves que passam ENTRE as nuvens (atrás das da frente, diante das de trás).
@export var raios_ativos: bool = true:
	set(v):
		raios_ativos = v
		_sujo()

@export_range(0.0, 2.0, 0.01) var raios_intensidade: float = 0.5:
	set(v):
		raios_intensidade = v
		_sujo()

@export_range(2, 30, 1) var raios_quantidade: int = 9:
	set(v):
		raios_quantidade = v
		_sujo()

@export_range(0.3, 3.0, 0.01) var raios_alcance: float = 1.6:
	set(v):
		raios_alcance = v
		_sujo()

@export_range(0.05, 1.0, 0.01) var raios_largura: float = 0.45:
	set(v):
		raios_largura = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var raios_velocidade: float = 0.06:
	set(v):
		raios_velocidade = v
		_sujo()

@export_group("Partículas de luz")
@export var particulas_ativas: bool = true:
	set(v):
		particulas_ativas = v
		_sujo()

@export_range(0, 120, 1) var particulas_quantidade: int = 26:
	set(v):
		particulas_quantidade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var particulas_intensidade: float = 0.7:
	set(v):
		particulas_intensidade = v
		_sujo()

@export_group("Névoa e profundidade")
@export_range(0.0, 1.0, 0.01) var nevoa_intensidade: float = 0.3:
	set(v):
		nevoa_intensidade = v
		_sujo()

@export_range(0.0, 0.5, 0.01) var vinheta: float = 0.12:
	set(v):
		vinheta = v
		_sujo()

@export_group("Camadas")
@export var mostrar_ceu: bool = true:
	set(v):
		mostrar_ceu = v
		_sujo()

@export var mostrar_nuvens: bool = true:
	set(v):
		mostrar_nuvens = v
		_sujo()

@export var mostrar_brisas: bool = true:
	set(v):
		mostrar_brisas = v
		_sujo()

@export var camada_canvas: int = -100:
	set(v):
		camada_canvas = v
		_sujo()

@export_group("Movimento e desempenho")
@export var animado: bool = true:
	set(v):
		animado = v
		_sujo()

@onready var _camada: CanvasLayer = $Camada
@onready var _ceu: ColorRect = $Camada/Ceu
@onready var _nuvens_fundo: NuvensOutono = $Camada/NuvensFundo
@onready var _raios: ColorRect = $Camada/Raios
@onready var _nuvens_frente: NuvensOutono = $Camada/NuvensFrente
@onready var _particulas: CPUParticles2D = $Camada/Particulas
@onready var _brisas: Node2D = get_node_or_null("Brisas") as Node2D

var _pronto: bool = false
var _particulas_configuradas: int = -1
var _pendente: bool = false

func _ready() -> void:

	_pronto = true
	_aplicar()

	if not get_viewport().size_changed.is_connected(_sujo):

		get_viewport().size_changed.connect(_sujo)

# Marcar como sujo
# ---------------------
# Agrupa várias mudanças numa única atualização no fim do quadro.
func _sujo() -> void:

	if not _pronto or _pendente:

		return

	_pendente = true
	_aplicar_adiado.call_deferred()

func _aplicar_adiado() -> void:

	_pendente = false
	_aplicar()

# Tamanho da tela
# ---------------------
# Em jogo: janela visível. No editor: tamanho de projeto (pré-visualização).
func _tamanho_tela() -> Vector2:

	if Engine.is_editor_hint():

		return Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1152)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 648)))

	return get_viewport().get_visible_rect().size

# Aplicar
# ---------------------
# Envia os parâmetros ao shader e às nuvens. Só roda quando algo mudou.
func _aplicar() -> void:

	if not _pronto or not is_inside_tree():

		return

	var tela: Vector2 = _tamanho_tela()
	var azul: bool = paleta == PaletaOutono.QUENTE_COM_AZUL
	var codigos: Array[String] = CORES_AZUL if azul else CORES_QUENTE
	var posicoes: Array[float] = POSICOES_AZUL if azul else POSICOES_QUENTE
	_camada.layer = camada_canvas
	_ceu.position = Vector2.ZERO
	_ceu.size = tela
	_ceu.visible = mostrar_ceu
	_nuvens_fundo.visible = mostrar_nuvens
	_nuvens_frente.visible = mostrar_nuvens

	var material_ceu: ShaderMaterial = _ceu.material as ShaderMaterial

	for i in range(4):

		material_ceu.set_shader_parameter("c%d" % i, Color(codigos[i]))
		material_ceu.set_shader_parameter("p%d" % i, posicoes[i])

	material_ceu.set_shader_parameter("suavidade", suavidade_do_degrade)
	material_ceu.set_shader_parameter("pinceladas", textura_pictorica)
	material_ceu.set_shader_parameter("velocidade", 0.02 if animado else 0.0)
	material_ceu.set_shader_parameter("luz_uv", luz_posicao)
	material_ceu.set_shader_parameter("luz_tamanho", luz_tamanho)
	material_ceu.set_shader_parameter("luz_difusao", luz_difusao)
	material_ceu.set_shader_parameter("luz_intensidade", luz_intensidade)
	material_ceu.set_shader_parameter("cor_luz", Color("FFE8CE"))

	material_ceu.set_shader_parameter("nevoa", nevoa_intensidade)
	material_ceu.set_shader_parameter("vinheta", vinheta)
	_configurar_raios(tela, azul)
	_configurar_nuvens(_nuvens_fundo, tela, azul, Vector2(0.0, 0.5))
	_configurar_nuvens(_nuvens_frente, tela, azul, Vector2(0.51, 1.0))
	_configurar_particulas(tela, azul)

	if _brisas != null and not Engine.is_editor_hint():

		_brisas.process_mode = Node.PROCESS_MODE_INHERIT if mostrar_brisas else Node.PROCESS_MODE_DISABLED
		_brisas.set("visible", mostrar_brisas)

# Configurar raios
# ---------------------
# Camada entre as nuvens de trás e as da frente: os feixes parecem atravessar as nuvens.
func _configurar_raios(tela: Vector2, azul: bool) -> void:

	_raios.position = Vector2.ZERO
	_raios.size = tela
	_raios.visible = raios_ativos
	var mat: ShaderMaterial = _raios.material as ShaderMaterial
	mat.set_shader_parameter("luz_uv", luz_posicao)
	mat.set_shader_parameter("intensidade", raios_intensidade)
	mat.set_shader_parameter("quantidade", float(raios_quantidade))
	mat.set_shader_parameter("alcance", raios_alcance)
	mat.set_shader_parameter("largura", raios_largura)
	mat.set_shader_parameter("velocidade", raios_velocidade if animado else 0.0)
	mat.set_shader_parameter("cor", Color("FFE8CE"))

# Configurar nuvens
# ---------------------
# Os dois nós usam a mesma semente e filtros de profundidade complementares.
func _configurar_nuvens(nuvens: NuvensOutono, tela: Vector2, azul: bool, filtro: Vector2) -> void:

	nuvens.tela = tela
	nuvens.quantidade = nuvens_quantidade
	nuvens.opacidade = nuvens_opacidade
	nuvens.camadas = nuvens_camadas
	nuvens.velocidade = nuvens_velocidade
	nuvens.escala = nuvens_escala
	nuvens.faixa_vertical = nuvens_faixa_vertical
	nuvens.semente = nuvens_semente
	nuvens.animado = animado
	nuvens.texturas = nuvens_texturas
	nuvens.luz_posicao = luz_posicao
	nuvens.filtro_profundidade = filtro

	if azul:

		# branco azulado, creme e sombras discretamente azuladas
		nuvens.cor_luz = Color("E1F1F9")
		nuvens.cor_sombra = Color("B0DCF0")
		nuvens.cores_corpo = [Color("E1F1F9"), Color("FFE8CE"), Color("E1F1F9")]

	else:

		# creme, pêssego e laranja muito claro
		nuvens.cor_luz = Color("FFE8CE")
		nuvens.cor_sombra = Color("FFB564")
		nuvens.cores_corpo = [Color("FFE8CE"), Color("FFD19D"), Color("FFE8CE")]

	nuvens.reconstruir()

# Configurar partículas
# ---------------------
# Poeirinhas de luz flutuando devagar (aditivas); CPUParticles2D, sem custo por quadro no script.
func _configurar_particulas(tela: Vector2, azul: bool) -> void:

	_particulas.visible = particulas_ativas
	_particulas.emitting = particulas_ativas and particulas_quantidade > 0

	if _particulas_configuradas != particulas_quantidade or _particulas.texture == null:

		var gradiente := Gradient.new()
		gradiente.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		gradiente.offsets = PackedFloat32Array([0.0, 1.0])
		var textura := GradientTexture2D.new()
		textura.gradient = gradiente
		textura.fill = GradientTexture2D.FILL_RADIAL
		textura.fill_from = Vector2(0.5, 0.5)
		textura.fill_to = Vector2(1.0, 0.5)
		textura.width = 64
		textura.height = 64
		_particulas.texture = textura
		var material_aditivo := CanvasItemMaterial.new()
		material_aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_particulas.material = material_aditivo
		var vida: Gradient = Gradient.new()
		vida.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
		vida.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		_particulas.color_ramp = vida
		_particulas.amount = maxi(particulas_quantidade, 1)
		_particulas.lifetime = 16.0
		_particulas.preprocess = 16.0
		_particulas.direction = Vector2(0.25, -1.0)
		_particulas.spread = 25.0
		_particulas.initial_velocity_min = 4.0
		_particulas.initial_velocity_max = 12.0
		_particulas.gravity = Vector2.ZERO
		_particulas.scale_amount_min = 0.25
		_particulas.scale_amount_max = 0.7
		_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_particulas_configuradas = particulas_quantidade

	_particulas.position = tela * 0.5
	_particulas.emission_rect_extents = tela * 0.5
	var base: Color = Color("E1F1F9") if azul else Color("FFE8CE")
	_particulas.color = Color(base.r, base.g, base.b, particulas_intensidade)

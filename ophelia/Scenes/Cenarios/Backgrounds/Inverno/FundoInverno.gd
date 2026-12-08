@tool
class_name FundoInverno
extends Node2D
## Fundo de INVERNO com aurora remodelada: direção mais horizontal/suave como a referência,
## mas com o efeito de luz mais natural e mais vivo. A aurora continua 100% por shader.
## Também passa a usar as nuvens do VeraoHolografico, só com paleta adaptada.

enum PaletaFundoInverno { PADRAO, PROFUNDA, CLARA }

const FUNDO_PADRAO: Array[String] = ["121222", "242542", "363761", "5F608C"]
const FUNDO_PROFUNDO: Array[String] = ["121222", "1A2238", "244255", "3D7565"]
const FUNDO_CLARO: Array[String] = ["242542", "3D7565", "4F9682", "ABD3C8"]
const POSICOES_PADRAO: Array[float] = [0.0, 0.40, 0.72, 1.0]
const POSICOES_PROFUNDO: Array[float] = [0.0, 0.38, 0.68, 1.0]
const POSICOES_CLARO: Array[float] = [0.0, 0.35, 0.70, 1.0]
const CORES_AURORA: Array[String] = ["ABD3C8", "68B09C", "4F9682", "3D7565", "2C5348"]

@export_group("Paleta do fundo")
@export var paleta_fundo: PaletaFundoInverno = PaletaFundoInverno.PADRAO:
	set(v):
		paleta_fundo = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var suavidade_do_degrade: float = 0.85:
	set(v):
		suavidade_do_degrade = v
		_sujo()

@export_group("Céu e estrelas")
@export var estrelas_ativas: bool = true:
	set(v):
		estrelas_ativas = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var estrelas_densidade: float = 0.5:
	set(v):
		estrelas_densidade = v
		_sujo()
@export_range(0.0, 2.0, 0.01) var estrelas_brilho: float = 1.0:
	set(v):
		estrelas_brilho = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var nevoa_intensidade: float = 0.35:
	set(v):
		nevoa_intensidade = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var vinheta: float = 0.25:
	set(v):
		vinheta = v
		_sujo()

@export_group("Aurora boreal")
@export var aurora_ativa: bool = true:
	set(v):
		aurora_ativa = v
		_sujo()
@export_range(0.0, 3.0, 0.01) var aurora_intensidade: float = 1.05:
	set(v):
		aurora_intensidade = v
		_sujo()
@export_range(0.1, 0.95, 0.01) var aurora_altura: float = 0.48:
	set(v):
		aurora_altura = v
		_sujo()
@export_range(0.1, 1.0, 0.01) var aurora_alcance: float = 0.72:
	set(v):
		aurora_alcance = v
		_sujo()
@export_range(1, 5, 1) var aurora_cortinas: int = 4:
	set(v):
		aurora_cortinas = v
		_sujo()
@export_range(10.0, 220.0, 1.0) var aurora_raios: float = 110.0:
	set(v):
		aurora_raios = v
		_sujo()
@export_range(0.0, 2.0, 0.01) var aurora_velocidade: float = 0.22:
	set(v):
		aurora_velocidade = v
		_sujo()
@export_range(0.0, 0.8, 0.01) var aurora_profundidade: float = 0.38:
	set(v):
		aurora_profundidade = v
		_sujo()
@export_range(0.0, 2.0, 0.01) var aurora_luz: float = 0.8:
	set(v):
		aurora_luz = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var aurora_cintilacao: float = 0.18:
	set(v):
		aurora_cintilacao = v
		_sujo()

@export_group("Nuvens")
@export var mostrar_nuvens: bool = true:
	set(v):
		mostrar_nuvens = v
		_sujo()
@export_range(0, 30, 1) var nuvens_quantidade: int = 8:
	set(v):
		nuvens_quantidade = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var nuvens_opacidade: float = 0.55:
	set(v):
		nuvens_opacidade = v
		_sujo()
@export var nuvens_velocidade: Vector2 = Vector2(2.0, 6.0):
	set(v):
		nuvens_velocidade = v
		_sujo()
@export var nuvens_escala: Vector2 = Vector2(0.55, 1.0):
	set(v):
		nuvens_escala = v
		_sujo()
@export var nuvens_faixa_vertical: Vector2 = Vector2(0.03, 0.34):
	set(v):
		nuvens_faixa_vertical = v
		_sujo()
@export var nuvens_semente: int = 13:
	set(v):
		nuvens_semente = v
		_sujo()

@export_group("Estrela")
@export var estrela_ativa: bool = true:
	set(v):
		estrela_ativa = v
		_sujo()
@export var estrela_posicao: Vector2 = Vector2(0.9, 0.18):
	set(v):
		estrela_posicao = v
		_sujo()
@export_range(0.02, 0.3, 0.005) var estrela_tamanho: float = 0.085:
	set(v):
		estrela_tamanho = v
		_sujo()
@export_range(0.0, 3.0, 0.01) var estrela_intensidade: float = 1.15:
	set(v):
		estrela_intensidade = v
		_sujo()
@export_range(0.0, 2.0, 0.01) var estrela_raios_intensidade: float = 0.6:
	set(v):
		estrela_raios_intensidade = v
		_sujo()
@export_range(4, 64, 1) var estrela_raios_quantidade: int = 18:
	set(v):
		estrela_raios_quantidade = v
		_sujo()
@export_range(0.2, 4.0, 0.05) var estrela_raios_alcance: float = 1.35:
	set(v):
		estrela_raios_alcance = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var estrela_holografia: float = 0.35:
	set(v):
		estrela_holografia = v
		_sujo()

@export_group("Neve caindo")
@export var neve_ativa: bool = true:
	set(v):
		neve_ativa = v
		_sujo()
@export_range(0, 300, 1) var neve_quantidade_longe: int = 60:
	set(v):
		neve_quantidade_longe = v
		_sujo()
@export_range(0, 300, 1) var neve_quantidade_meio: int = 40:
	set(v):
		neve_quantidade_meio = v
		_sujo()
@export_range(0, 60, 1) var neve_quantidade_perto: int = 9:
	set(v):
		neve_quantidade_perto = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var neve_opacidade_longe: float = 0.55:
	set(v):
		neve_opacidade_longe = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var neve_opacidade_meio: float = 0.85:
	set(v):
		neve_opacidade_meio = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var neve_opacidade_perto: float = 0.4:
	set(v):
		neve_opacidade_perto = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var neve_proporcao_flocos: float = 0.4:
	set(v):
		neve_proporcao_flocos = v
		_sujo()
@export_range(0.0, 1.0, 0.01) var neve_proteger_centro: float = 0.6:
	set(v):
		neve_proteger_centro = v
		_sujo()
@export_range(-120.0, 120.0, 1.0) var neve_vento: float = 10.0:
	set(v):
		neve_vento = v
		_sujo()
@export_range(0.3, 3.0, 0.01) var neve_escala: float = 1.0:
	set(v):
		neve_escala = v
		_sujo()
@export_range(0, 9999, 1) var neve_semente: int = 11:
	set(v):
		neve_semente = v
		_sujo()
@export_range(-50, 100, 1) var neve_camada_perto: int = 1:
	set(v):
		neve_camada_perto = v
		_sujo()

@export_group("Camadas")
@export var mostrar_ceu: bool = true:
	set(v):
		mostrar_ceu = v
		_sujo()
@export_range(-200, 0, 1) var camada_canvas: int = -100:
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
@onready var _nuvens_fundo: FundoHoloNuvens = $Camada/NuvensFundo
@onready var _nuvens_frente: FundoHoloNuvens = $Camada/NuvensFrente
@onready var _neve_longe: NeveInverno = $Camada/NeveLonge
@onready var _neve_meio: NeveInverno = $Camada/NeveMeio
@onready var _camada_perto: CanvasLayer = $CamadaPerto
@onready var _neve_perto: NeveInverno = $CamadaPerto/NevePerto

var _pronto: bool = false
var _pendente: bool = false

func _ready() -> void:
	_pronto = true
	_aplicar()
	if not get_viewport().size_changed.is_connected(_sujo):
		get_viewport().size_changed.connect(_sujo)

func _sujo() -> void:
	if not _pronto or _pendente:
		return
	_pendente = true
	_aplicar_adiado.call_deferred()

func _aplicar_adiado() -> void:
	_pendente = false
	_aplicar()

func _tamanho_tela() -> Vector2:
	if Engine.is_editor_hint():
		return Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1152)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 648)))
	return get_viewport().get_visible_rect().size

func _paleta_atual() -> Array:
	match paleta_fundo:
		PaletaFundoInverno.PROFUNDA:
			return [FUNDO_PROFUNDO, POSICOES_PROFUNDO]
		PaletaFundoInverno.CLARA:
			return [FUNDO_CLARO, POSICOES_CLARO]
		_:
			return [FUNDO_PADRAO, POSICOES_PADRAO]

func _aplicar() -> void:
	if not _pronto or not is_inside_tree():
		return
	var tela: Vector2 = _tamanho_tela()
	var pal: Array = _paleta_atual()
	var codigos: Array[String] = pal[0]
	var posicoes: Array[float] = pal[1]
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
	for i in range(5):
		material_ceu.set_shader_parameter("a%d" % i, Color(CORES_AURORA[i]))
	material_ceu.set_shader_parameter("proporcao", tela.x / maxf(tela.y, 1.0))
	material_ceu.set_shader_parameter("suavidade", suavidade_do_degrade)
	material_ceu.set_shader_parameter("velocidade", aurora_velocidade if animado else 0.0)
	material_ceu.set_shader_parameter("aurora_intensidade", aurora_intensidade if aurora_ativa else 0.0)
	material_ceu.set_shader_parameter("aurora_altura", aurora_altura)
	material_ceu.set_shader_parameter("aurora_alcance", aurora_alcance)
	material_ceu.set_shader_parameter("aurora_cortinas", float(aurora_cortinas))
	material_ceu.set_shader_parameter("aurora_raios", aurora_raios)
	material_ceu.set_shader_parameter("aurora_profundidade", aurora_profundidade)
	material_ceu.set_shader_parameter("aurora_luz", aurora_luz)
	material_ceu.set_shader_parameter("aurora_cintilacao", aurora_cintilacao if animado else 0.0)
	material_ceu.set_shader_parameter("estrela_ativa", 1.0 if estrela_ativa else 0.0)
	material_ceu.set_shader_parameter("estrela_posicao", estrela_posicao)
	material_ceu.set_shader_parameter("estrela_raio", estrela_tamanho)
	material_ceu.set_shader_parameter("estrela_intensidade", estrela_intensidade)
	material_ceu.set_shader_parameter("estrela_raios_intensidade", estrela_raios_intensidade)
	material_ceu.set_shader_parameter("estrela_raios_quantidade", float(estrela_raios_quantidade))
	material_ceu.set_shader_parameter("estrela_raios_alcance", estrela_raios_alcance)
	material_ceu.set_shader_parameter("estrela_holografia", estrela_holografia)
	material_ceu.set_shader_parameter("estrelas_densidade", estrelas_densidade if estrelas_ativas else 0.0)
	material_ceu.set_shader_parameter("estrelas_brilho", estrelas_brilho)
	material_ceu.set_shader_parameter("nevoa", nevoa_intensidade)
	material_ceu.set_shader_parameter("vinheta", vinheta)
	_configurar_nuvens(tela)
	_configurar_neve(tela)

func _configurar_nuvens(tela: Vector2) -> void:
	for idx: FundoHoloNuvens in [_nuvens_fundo, _nuvens_frente]:
		idx.tela = tela
		idx.animado = animado
		idx.modelos_ativos = [true, true, true, true, true, true]
		idx.escala_dos_modelos = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
	var frente: FundoHoloNuvens = _nuvens_frente
	var fundo: FundoHoloNuvens = _nuvens_fundo
	fundo.quantidade = maxi(2, int(round(nuvens_quantidade * 0.6)))
	fundo.opacidade = nuvens_opacidade * 0.62
	fundo.velocidade = Vector2(nuvens_velocidade.x * 0.55, nuvens_velocidade.y * 0.75)
	fundo.escala = Vector2(nuvens_escala.x * 0.72, nuvens_escala.y * 0.92)
	fundo.faixa_vertical = Vector2(nuvens_faixa_vertical.x, minf(nuvens_faixa_vertical.y, 0.25))
	fundo.semente = nuvens_semente
	fundo.profundidade = 0.35
	fundo.cor_frente = Color("ABD3C8")
	fundo.cor_fundo = Color("4F9682")
	fundo.reconstruir()
	frente.quantidade = maxi(1, int(round(nuvens_quantidade * 0.4)))
	frente.opacidade = nuvens_opacidade * 0.42
	frente.velocidade = Vector2(nuvens_velocidade.x * 0.8, nuvens_velocidade.y)
	frente.escala = Vector2(nuvens_escala.x * 0.88, nuvens_escala.y * 1.08)
	frente.faixa_vertical = Vector2(nuvens_faixa_vertical.x + 0.02, minf(nuvens_faixa_vertical.y + 0.08, 0.38))
	frente.semente = nuvens_semente + 19
	frente.profundidade = 0.58
	frente.cor_frente = Color("DDF3EA")
	frente.cor_fundo = Color("68B09C")
	frente.reconstruir()

func _configurar_neve(tela: Vector2) -> void:
	var cor_neve: Color = Color("EAF7F2") if paleta_fundo == PaletaFundoInverno.CLARA else Color("EAF0FF")
	_camada_perto.layer = neve_camada_perto
	_neve_longe.visible = neve_ativa
	_neve_meio.visible = neve_ativa
	_neve_perto.visible = neve_ativa
	var prop: float = neve_proporcao_flocos
	var e: float = neve_escala
	_preparar_camada(_neve_longe, tela, cor_neve, {"quantidade": neve_quantidade_longe, "opacidade": neve_opacidade_longe, "proporcao": clampf(prop * 0.9, 0.0, 1.0),"floco": Vector2(5.0, 9.0) * e, "bolinha": Vector2(1.2, 2.6) * e, "fracao": 0.62, "suavidade": 0.35,"queda": Vector2(14.0, 28.0), "balanco": Vector2(6.0, 14.0), "vento": neve_vento * 0.6, "centro": 0.0, "semente": neve_semente}, "FlocosNeve_Longe.png")
	_preparar_camada(_neve_meio, tela, cor_neve, {"quantidade": neve_quantidade_meio, "opacidade": neve_opacidade_meio, "proporcao": clampf(prop, 0.0, 1.0),"floco": Vector2(9.0, 15.0) * e, "bolinha": Vector2(2.0, 4.0) * e, "fracao": 0.72, "suavidade": 0.25,"queda": Vector2(28.0, 52.0), "balanco": Vector2(10.0, 24.0), "vento": neve_vento, "centro": 0.0, "semente": neve_semente + 1}, "FlocosNeve_Meio.png")
	_preparar_camada(_neve_perto, tela, cor_neve, {"quantidade": neve_quantidade_perto, "opacidade": neve_opacidade_perto, "proporcao": clampf(prop * 0.8, 0.0, 1.0),"floco": Vector2(20.0, 34.0) * e, "bolinha": Vector2(6.0, 11.0) * e, "fracao": 0.50, "suavidade": 0.9,"queda": Vector2(70.0, 120.0), "balanco": Vector2(14.0, 30.0), "vento": neve_vento * 1.8, "centro": neve_proteger_centro, "semente": neve_semente + 2}, "FlocosNeve_Perto.png")

func _preparar_camada(neve: NeveInverno, tela: Vector2, cor_neve: Color, c: Dictionary, atlas: String) -> void:
	neve.tela = tela
	neve.quantidade = int(c["quantidade"])
	neve.opacidade = float(c["opacidade"])
	neve.proporcao_flocos = float(c["proporcao"])
	neve.tamanho_floco = c["floco"] as Vector2
	neve.tamanho_bolinha = c["bolinha"] as Vector2
	neve.fracao_floco = float(c["fracao"])
	neve.suavidade_bolinhas = float(c["suavidade"])
	neve.velocidade_queda = c["queda"] as Vector2
	neve.balanco = c["balanco"] as Vector2
	neve.vento = float(c["vento"])
	neve.proteger_centro = float(c["centro"])
	neve.semente = int(c["semente"])
	neve.cor = cor_neve
	neve.animado = animado
	if neve.textura_flocos == null:
		var caminho: String = "res://Scenes/Cenarios/Backgrounds/Inverno/Recursos/Neve/" + atlas
		if ResourceLoader.exists(caminho):
			neve.textura_flocos = load(caminho) as Texture2D
	neve.reconstruir()

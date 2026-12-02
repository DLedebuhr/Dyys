@tool
class_name FundoInverno
extends Node2D
## Fundo de INVERNO À NOITE: céu em degradê (até 4 cores), estrelas discretas, AURORA BOREAL em cortinas e
## NEVE CAINDO em 3 camadas de profundidade (longe, meio e perto; a de perto passa acima da personagem),
## misturando flocos (do SVG enviado) e bolinhas de neve, pequenos e delicados.
## Mesma arquitetura dos fundos de Outono e Verão holográfico: CanvasLayer de tela (sem câmera própria e sem
## parallax de câmera), cobre qualquer resolução. Instancie em qualquer nível.
##
## Duas paletas (hexadecimais no LEIA-ME.md):
##   AZUL           : 121222 -> 242542 -> 363761 -> 5F608C            (azuis da paleta enviada)
##   AZUL_COM_ROXO  : 121222 -> 242542 -> 363761 -> 5C1B3B            (azuis + o roxo da primeira paleta)
## A aurora usa os verdes da paleta enviada nas duas: ABD3C8, 68B09C, 4F9682, 3D7565, 2C5348.
## Nesta revisão a aurora foi achatada no espaço: continua ondulando e em camadas, mas NÃO curva em direção à câmera.
## A antiga lua foi substituída por uma ESTRELA maior com raios sutis e brilho vítreo/holográfico.

enum PaletaInverno { AZUL, AZUL_COM_ROXO }

const CORES_AZUL: Array[String] = ["121222", "242542", "363761", "5F608C"]
const CORES_ROXO: Array[String] = ["121222", "242542", "363761", "5C1B3B"]
const POSICOES_AZUL: Array[float] = [0.0, 0.40, 0.72, 1.0]
const POSICOES_ROXO: Array[float] = [0.0, 0.38, 0.64, 1.0]
const CORES_AURORA: Array[String] = ["ABD3C8", "68B09C", "4F9682", "3D7565", "2C5348"]

@export_group("Paleta")
## AZUL ou AZUL_COM_ROXO. Trocar atualiza o fundo na hora, inclusive no editor.
@export var paleta: PaletaInverno = PaletaInverno.AZUL:
	set(v):
		paleta = v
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

## Névoa clara e baixa no horizonte (reflexo da neve).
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

## Brilho das cortinas. As cores são os verdes da paleta enviada.
@export_range(0.0, 3.0, 0.01) var aurora_intensidade: float = 0.95:
	set(v):
		aurora_intensidade = v
		_sujo()

## Altura da borda inferior das cortinas (0 = topo da tela, 1 = base).
@export_range(0.1, 0.95, 0.01) var aurora_altura: float = 0.52:
	set(v):
		aurora_altura = v
		_sujo()

## Quanto as cortinas sobem a partir da borda inferior.
@export_range(0.1, 1.0, 0.01) var aurora_alcance: float = 0.65:
	set(v):
		aurora_alcance = v
		_sujo()

## Cortinas sobrepostas.
@export_range(1, 4, 1) var aurora_cortinas: int = 3:
	set(v):
		aurora_cortinas = v
		_sujo()

## Densidade dos raios verticais finos.
@export_range(10.0, 200.0, 1.0) var aurora_raios: float = 80.0:
	set(v):
		aurora_raios = v
		_sujo()

## Velocidade da ondulação.
@export_range(0.0, 2.0, 0.01) var aurora_velocidade: float = 0.5:
	set(v):
		aurora_velocidade = v
		_sujo()

## Quanto a aurora ocupa do céu na vertical. Mantém a sensação de camadas, mas sem dobrar para frente.
@export_range(0.0, 0.8, 0.01) var aurora_profundidade: float = 0.34:
	set(v):
		aurora_profundidade = v
		_sujo()

## Mantido por compatibilidade: agora controla apenas o sentido da deriva horizontal das fases da aurora.
@export var aurora_vem_para_frente: bool = true:
	set(v):
		aurora_vem_para_frente = v
		_sujo()

@export_group("Estrela (substitui a lua)")
## Liga a estrela principal do céu. Ela substitui a lua antiga por um brilho em forma de estrela,
## com raios delicados e um leve toque prismático inspirado no verão holográfico.
@export var estrela_ativa: bool = true:
	set(v):
		estrela_ativa = v
		_sujo()

## Posição na tela (0 a 1; y = 0 no topo).
@export var estrela_posicao: Vector2 = Vector2(0.9, 0.18):
	set(v):
		estrela_posicao = v
		_sujo()

## Tamanho da estrela como fração da altura da tela.
@export_range(0.02, 0.3, 0.005) var estrela_tamanho: float = 0.085:
	set(v):
		estrela_tamanho = v
		_sujo()

## Intensidade do brilho central.
@export_range(0.0, 3.0, 0.01) var estrela_intensidade: float = 1.15:
	set(v):
		estrela_intensidade = v
		_sujo()

## Intensidade dos raios da estrela.
@export_range(0.0, 2.0, 0.01) var estrela_raios_intensidade: float = 0.6:
	set(v):
		estrela_raios_intensidade = v
		_sujo()

## Quantidade de raios finos secundários.
@export_range(4, 64, 1) var estrela_raios_quantidade: int = 18:
	set(v):
		estrela_raios_quantidade = v
		_sujo()

## Alcance geral dos raios.
@export_range(0.2, 4.0, 0.05) var estrela_raios_alcance: float = 1.35:
	set(v):
		estrela_raios_alcance = v
		_sujo()

## Quanto os raios recebem uma tinta prismática / holográfica.
@export_range(0.0, 1.0, 0.01) var estrela_holografia: float = 0.35:
	set(v):
		estrela_holografia = v
		_sujo()

@export_group("Neve caindo")
## Três camadas: LONGE e MEIO atrás do jogo; PERTO acima da personagem.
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

## Camada que passa ACIMA da personagem: mantenha baixa para não atrapalhar a leitura do jogo.
@export_range(0.0, 1.0, 0.01) var neve_opacidade_perto: float = 0.4:
	set(v):
		neve_opacidade_perto = v
		_sujo()

## 0 = só bolinhas de neve; 1 = só flocos (a camada longe usa um pouco mais, a perto um pouco menos).
@export_range(0.0, 1.0, 0.01) var neve_proporcao_flocos: float = 0.4:
	set(v):
		neve_proporcao_flocos = v
		_sujo()

## Quanto a neve de perto some ao passar pelo centro da tela (onde costuma estar a personagem).
@export_range(0.0, 1.0, 0.01) var neve_proteger_centro: float = 0.6:
	set(v):
		neve_proteger_centro = v
		_sujo()

## Vento horizontal em px/s (positivo = para a direita), com rajadas lentas por cima.
@export_range(-120.0, 120.0, 1.0) var neve_vento: float = 10.0:
	set(v):
		neve_vento = v
		_sujo()

## Tamanho geral dos flocos e bolinhas (eles são pequenos de propósito).
@export_range(0.3, 3.0, 0.01) var neve_escala: float = 1.0:
	set(v):
		neve_escala = v
		_sujo()

@export_range(0, 9999, 1) var neve_semente: int = 11:
	set(v):
		neve_semente = v
		_sujo()

## Camada de desenho (CanvasLayer) da neve de PERTO. Deve ser maior que a do jogo (0) e, se possível, menor que a da sua interface.
@export_range(-50, 100, 1) var neve_camada_perto: int = 1:
	set(v):
		neve_camada_perto = v
		_sujo()

@export_group("Camadas")
@export var mostrar_ceu: bool = true:
	set(v):
		mostrar_ceu = v
		_sujo()

## Camada de desenho do céu e das camadas de neve de trás.
@export_range(-200, 0, 1) var camada_canvas: int = -100:
	set(v):
		camada_canvas = v
		_sujo()

@export_group("Movimento e desempenho")
## Desligue para um fundo estático (também congela as estrelas e a aurora).
@export var animado: bool = true:
	set(v):
		animado = v
		_sujo()

@onready var _camada: CanvasLayer = $Camada
@onready var _ceu: ColorRect = $Camada/Ceu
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
# Envia os parâmetros ao shader e às camadas de neve. Só roda quando algo mudou.
func _aplicar() -> void:

	if not _pronto or not is_inside_tree():

		return

	var tela: Vector2 = _tamanho_tela()
	var roxo: bool = paleta == PaletaInverno.AZUL_COM_ROXO
	var codigos: Array[String] = CORES_ROXO if roxo else CORES_AZUL
	var posicoes: Array[float] = POSICOES_ROXO if roxo else POSICOES_AZUL
	_camada.layer = camada_canvas
	_ceu.position = Vector2.ZERO
	_ceu.size = tela
	_ceu.visible = mostrar_ceu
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
	material_ceu.set_shader_parameter("aurora_sentido", 1.0 if aurora_vem_para_frente else -1.0)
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
	_configurar_neve(tela, roxo)

# Configurar neve
# ---------------------
# Três camadas independentes, em coordenadas de tela. A nitidez segue a profundidade de campo de uma foto:
# o MEIO é o plano de foco (mais nítido), o LONGE é pequeno e levemente suave, o PERTO é grande, bem
# suave e transparente (uma mancha de luz que passa pela frente sem competir com a personagem).
func _configurar_neve(tela: Vector2, roxo: bool) -> void:

	var cor_neve: Color = Color("F2EAF8") if roxo else Color("EAF0FF")
	_camada_perto.layer = neve_camada_perto
	_neve_longe.visible = neve_ativa
	_neve_meio.visible = neve_ativa
	_neve_perto.visible = neve_ativa
	var prop: float = neve_proporcao_flocos
	var e: float = neve_escala

	_preparar_camada(_neve_longe, tela, cor_neve, {
		"quantidade": neve_quantidade_longe, "opacidade": neve_opacidade_longe, "proporcao": clampf(prop * 0.9, 0.0, 1.0),
		"floco": Vector2(5.0, 9.0) * e, "bolinha": Vector2(1.2, 2.6) * e, "fracao": 0.62, "suavidade": 0.35,
		"queda": Vector2(14.0, 28.0), "balanco": Vector2(6.0, 14.0), "vento": neve_vento * 0.6, "centro": 0.0, "semente": neve_semente,
	}, "FlocosNeve_Longe.png")

	_preparar_camada(_neve_meio, tela, cor_neve, {
		"quantidade": neve_quantidade_meio, "opacidade": neve_opacidade_meio, "proporcao": clampf(prop, 0.0, 1.0),
		"floco": Vector2(9.0, 15.0) * e, "bolinha": Vector2(2.0, 4.0) * e, "fracao": 0.72, "suavidade": 0.25,
		"queda": Vector2(28.0, 52.0), "balanco": Vector2(10.0, 24.0), "vento": neve_vento, "centro": 0.0, "semente": neve_semente + 1,
	}, "FlocosNeve_Meio.png")

	_preparar_camada(_neve_perto, tela, cor_neve, {
		"quantidade": neve_quantidade_perto, "opacidade": neve_opacidade_perto, "proporcao": clampf(prop * 0.8, 0.0, 1.0),
		"floco": Vector2(20.0, 34.0) * e, "bolinha": Vector2(6.0, 11.0) * e, "fracao": 0.50, "suavidade": 0.9,
		"queda": Vector2(70.0, 120.0), "balanco": Vector2(14.0, 30.0), "vento": neve_vento * 1.8, "centro": neve_proteger_centro, "semente": neve_semente + 2,
	}, "FlocosNeve_Perto.png")

# Preparar camada
# ---------------------
# Aplica a configuração a uma camada e a reconstrói. Se o nó não tiver atlas, carrega o padrão do projeto.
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

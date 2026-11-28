@tool
class_name FundoVeraoHolografico
extends Node2D
## Fundo de VERÃO HOLOGRÁFICO: roxo, laranja e amarelo (SOMENTE a paleta do Ophelia + branco), luz difusa, película iridescente, facetas de cristal,
## brilhos delicados e nuvens em pinceladas. Tudo por código (shaders + desenho 2D + polígonos); nenhuma imagem é necessária.
##
## Módulos (cada um com o seu grupo no Inspector e liga/desliga em "Camadas"):
##   Base               : degradê roxo rosado -> malva -> rosa -> coral -> laranja -> amarelo suave + pinceladas de cor
##   Reflexos prismáticos: facetas radiais de vidro que partem da luz
##   Camadas holográficas: faixas translúcidas iridescentes (película de vidro / arco-íris suave)
##   Nuvens             : 6 modelos vetoriais (dos SVGs), um nó por nuvem, cores da paleta
##   Luz principal difusa: brilho espalhado (sem disco de sol) com raios finos
##   Brilhos delicados  : cristais de 4 pontas, poucos e discretos
## Sem câmera e sem parallax: é um fundo de TELA (CanvasLayer), cobre qualquer resolução e proporção.
## Instancie em qualquer nível. Não interfere em colisão, câmera ou controles.

## Paletas de cor (ver FundoHoloPaletas): ORIGINAL, VERAO_ROXO_LARANJA, AZUL_ROXO, AZUL.
enum PaletaCeu { ORIGINAL, VERAO_ROXO_LARANJA, AZUL_ROXO, AZUL }

@export_group("Paleta")
## ORIGINAL usa as cores dos grupos abaixo (padrão aprovado, nada muda). As outras três trocam de uma vez as cores do céu, luz,
## película holográfica, brilhos e nuvens (definidas em FundoHoloPaletas.gd), sem alterar nenhum valor salvo nos grupos.
@export var paleta: PaletaCeu = PaletaCeu.ORIGINAL:
	set(v):
		paleta = v
		_sujo()

@export_group("Base (cor e gradiente)")
@export var cor_roxo: Color = Color("A33079"):
	set(v):
		cor_roxo = v
		_sujo()

@export var cor_malva: Color = Color("B94D92"):
	set(v):
		cor_malva = v
		_sujo()

@export var cor_rosa: Color = Color("D34D8C"):
	set(v):
		cor_rosa = v
		_sujo()

@export var cor_coral: Color = Color("FA7959"):
	set(v):
		cor_coral = v
		_sujo()

@export var cor_laranja: Color = Color("FC973B"):
	set(v):
		cor_laranja = v
		_sujo()

@export var cor_amarelo_suave: Color = Color("FED48A"):
	set(v):
		cor_amarelo_suave = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_1: float = 0.0:
	set(v):
		posicao_1 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_2: float = 0.30:
	set(v):
		posicao_2 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_3: float = 0.52:
	set(v):
		posicao_3 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_4: float = 0.67:
	set(v):
		posicao_4 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_5: float = 0.82:
	set(v):
		posicao_5 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_6: float = 0.97:
	set(v):
		posicao_6 = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var base_suavidade: float = 0.7:
	set(v):
		base_suavidade = v
		_sujo()

@export_range(0.0, 0.1, 0.001) var base_ondulacao: float = 0.02:
	set(v):
		base_ondulacao = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var base_velocidade: float = 0.05:
	set(v):
		base_velocidade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var base_pinceladas: float = 0.55:
	set(v):
		base_pinceladas = v
		_sujo()

@export var cor_pincelada_rosa: Color = Color("D34D8C"):
	set(v):
		cor_pincelada_rosa = v
		_sujo()

@export var cor_pincelada_amarela: Color = Color("FFC661"):
	set(v):
		cor_pincelada_amarela = v
		_sujo()

@export_range(0.5, 1.5, 0.01) var base_luminosidade: float = 1.0:
	set(v):
		base_luminosidade = v
		_sujo()

@export_range(0.0, 1.5, 0.01) var base_saturacao: float = 1.0:
	set(v):
		base_saturacao = v
		_sujo()

@export_group("Luz principal difusa")
@export var luz_posicao: Vector2 = Vector2(0.5, 0.4):
	set(v):
		luz_posicao = v
		_sujo()

@export_range(0.1, 3.0, 0.01) var luz_tamanho: float = 0.9:
	set(v):
		luz_tamanho = v
		_sujo()

@export_range(0.1, 2.0, 0.01) var luz_difusao: float = 0.65:
	set(v):
		luz_difusao = v
		_sujo()

@export_range(0.0, 2.0, 0.01) var luz_intensidade: float = 1.6:
	set(v):
		luz_intensidade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var luz_nucleo_visivel: float = 0.25:
	set(v):
		luz_nucleo_visivel = v
		_sujo()

@export var luz_cor_nucleo: Color = Color("FFFFFF"):
	set(v):
		luz_cor_nucleo = v
		_sujo()

@export var luz_cor_halo: Color = Color("FED48A"):
	set(v):
		luz_cor_halo = v
		_sujo()

@export var luz_cor_borda: Color = Color("FEA666"):
	set(v):
		luz_cor_borda = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var luz_raios_intensidade: float = 0.35:
	set(v):
		luz_raios_intensidade = v
		_sujo()

@export_range(8, 120, 1) var luz_raios_quantidade: int = 48:
	set(v):
		luz_raios_quantidade = v
		_sujo()

@export_range(0.2, 3.0, 0.05) var luz_raios_alcance: float = 1.4:
	set(v):
		luz_raios_alcance = v
		_sujo()

@export_range(0.0, 0.2, 0.005) var luz_pulsacao: float = 0.03:
	set(v):
		luz_pulsacao = v
		_sujo()

@export_range(0.0, 2.0, 0.05) var luz_velocidade: float = 0.35:
	set(v):
		luz_velocidade = v
		_sujo()

@export_group("Camadas holográficas")
@export_range(0.0, 2.0, 0.01) var holo_intensidade: float = 0.95:
	set(v):
		holo_intensidade = v
		_sujo()

@export_range(1, 4, 1) var holo_camadas: int = 3:
	set(v):
		holo_camadas = v
		_sujo()

@export_range(-90.0, 90.0, 1.0) var holo_angulo: float = -28.0:
	set(v):
		holo_angulo = v
		_sujo()

@export_range(0.05, 1.0, 0.01) var holo_largura: float = 0.22:
	set(v):
		holo_largura = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var holo_arco_iris: float = 0.65:
	set(v):
		holo_arco_iris = v
		_sujo()

@export_range(0.0, 0.3, 0.005) var holo_velocidade: float = 0.02:
	set(v):
		holo_velocidade = v
		_sujo()

@export_range(0.0, 2.0, 0.01) var holo_brilho_das_bordas: float = 1.0:
	set(v):
		holo_brilho_das_bordas = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var holo_cobertura: float = 0.72:
	set(v):
		holo_cobertura = v
		_sujo()

@export var holo_cor_a: Color = Color("D34D8C"):
	set(v):
		holo_cor_a = v
		_sujo()

@export var holo_cor_b: Color = Color("B94D92"):
	set(v):
		holo_cor_b = v
		_sujo()

@export var holo_cor_c: Color = Color("FFC661"):
	set(v):
		holo_cor_c = v
		_sujo()

@export var holo_cor_d: Color = Color("FC973B"):
	set(v):
		holo_cor_d = v
		_sujo()

@export_group("Reflexos prismáticos")
@export_range(0.0, 1.5, 0.01) var prisma_intensidade: float = 0.65:
	set(v):
		prisma_intensidade = v
		_sujo()

@export_range(6.0, 48.0, 1.0) var prisma_setores: float = 18.0:
	set(v):
		prisma_setores = v
		_sujo()

@export_range(0.02, 1.0, 0.01) var prisma_suavidade: float = 0.35:
	set(v):
		prisma_suavidade = v
		_sujo()

@export_range(0.3, 3.0, 0.05) var prisma_alcance: float = 1.4:
	set(v):
		prisma_alcance = v
		_sujo()

@export_range(-0.1, 0.1, 0.001) var prisma_rotacao: float = 0.006:
	set(v):
		prisma_rotacao = v
		_sujo()

@export_group("Brilhos delicados")
@export_range(0, 60, 1) var brilhos_quantidade: int = 16:
	set(v):
		brilhos_quantidade = v
		_sujo()

@export_range(0.3, 3.0, 0.05) var brilhos_tamanho: float = 1.0:
	set(v):
		brilhos_tamanho = v
		_sujo()

@export_range(0.0, 1.5, 0.01) var brilhos_intensidade: float = 0.8:
	set(v):
		brilhos_intensidade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var brilhos_concentracao: float = 0.6:
	set(v):
		brilhos_concentracao = v
		_sujo()

@export var brilhos_semente: int = 5:
	set(v):
		brilhos_semente = v
		_sujo()

@export var brilhos_cores: Array[Color] = [Color("FFFFFF"), Color("FED48A"), Color("FFC661"), Color("FEA666")]:
	set(v):
		brilhos_cores = v
		_sujo()

@export_group("Nuvens")
@export_range(0, 30, 1) var nuvens_quantidade: int = 7:
	set(v):
		nuvens_quantidade = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var nuvens_opacidade: float = 0.9:
	set(v):
		nuvens_opacidade = v
		_sujo()

@export var nuvens_velocidade: Vector2 = Vector2(6.0, 14.0):
	set(v):
		nuvens_velocidade = v
		_sujo()

@export var nuvens_escala: Vector2 = Vector2(0.55, 1.1):
	set(v):
		nuvens_escala = v
		_sujo()

@export var nuvens_faixa_vertical: Vector2 = Vector2(0.05, 0.65):
	set(v):
		nuvens_faixa_vertical = v
		_sujo()

@export var nuvens_semente: int = 9:
	set(v):
		nuvens_semente = v
		_sujo()

## 0 = todas iguais; 1 = distantes menores, mais lentas e mais transparentes que as próximas.
@export_range(0.0, 1.0, 0.01) var nuvens_profundidade: float = 0.5:
	set(v):
		nuvens_profundidade = v
		_sujo()

## Quais dos 6 modelos de nuvem (SVGs) podem aparecer, na ordem: 1 larga, 2 média baixa, 3 comprida, 4 média, 5 pequena alta, 6 pequena compacta.
@export var nuvens_modelos_ativos: Array[bool] = [true, true, true, true, true, true]:
	set(v):
		nuvens_modelos_ativos = v
		_sujo()

## Multiplicador de tamanho de cada modelo (mesma ordem acima).
@export var nuvens_escala_dos_modelos: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]:
	set(v):
		nuvens_escala_dos_modelos = v
		_sujo()

## Cores das nuvens na paleta ORIGINAL (frente = volume claro; fundo = volume de trás). Nas outras paletas só valem se "personalizadas" estiver ligado.
@export var nuvens_cor_frente: Color = Color("FFEFD3"):
	set(v):
		nuvens_cor_frente = v
		_sujo()

@export var nuvens_cor_fundo: Color = Color("F09E99"):
	set(v):
		nuvens_cor_fundo = v
		_sujo()

@export var nuvens_cores_personalizadas: bool = false:
	set(v):
		nuvens_cores_personalizadas = v
		_sujo()

@export_group("Camadas")
@export var mostrar_base: bool = true:
	set(v):
		mostrar_base = v
		_sujo()

@export var mostrar_prisma: bool = true:
	set(v):
		mostrar_prisma = v
		_sujo()

@export var mostrar_camadas_holograficas: bool = true:
	set(v):
		mostrar_camadas_holograficas = v
		_sujo()

@export var mostrar_nuvens: bool = true:
	set(v):
		mostrar_nuvens = v
		_sujo()

@export var mostrar_luz: bool = true:
	set(v):
		mostrar_luz = v
		_sujo()

@export var mostrar_brilhos: bool = true:
	set(v):
		mostrar_brilhos = v
		_sujo()

@export var camada_canvas: int = -100:
	set(v):
		camada_canvas = v
		_sujo()

@export_group("Desempenho")
@export_enum("Baixa", "Média", "Alta") var qualidade: int = 2:
	set(v):
		qualidade = v
		_sujo()

@export var animado: bool = true:
	set(v):
		animado = v
		_sujo()

@onready var _camada: CanvasLayer = $Camada
@onready var _base: ColorRect = $Camada/Base
@onready var _prisma: ColorRect = $Camada/Prisma
@onready var _holo: ColorRect = $Camada/Camadas
@onready var _nuvens: FundoHoloNuvens = $Camada/Nuvens
@onready var _luz: ColorRect = $Camada/Luz
@onready var _brilhos: FundoHoloBrilhos = $Camada/Brilhos

var _pronto: bool = false
var _pendente: bool = false
var _tela: Vector2 = Vector2.ZERO

# Preparar o nó
# ---------------------
# Aplica tudo uma vez e acompanha mudanças de resolução.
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
# Em jogo: tamanho visível da janela. No editor: tamanho de projeto (pré-visualização).
func _tamanho_tela() -> Vector2:

	if Engine.is_editor_hint():

		return Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1152)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 648)))

	return get_viewport().get_visible_rect().size

# Fator de qualidade
# ---------------------
# Reduz camadas, raios e brilhos em qualidades menores.
func _fator_qualidade() -> float:

	match qualidade:

		0:

			return 0.5

		1:

			return 0.8

	return 1.0

# Aplicar
# ---------------------
# Envia os parâmetros aos módulos. Só roda quando algo mudou.
func _aplicar() -> void:

	if not _pronto or not is_inside_tree():

		return

	_tela = _tamanho_tela()
	var fq: float = _fator_qualidade()
	_camada.layer = camada_canvas

	for r in [_base, _prisma, _holo, _luz]:

		(r as ColorRect).position = Vector2.ZERO
		(r as ColorRect).size = _tela

	_base.visible = mostrar_base
	_prisma.visible = mostrar_prisma
	_holo.visible = mostrar_camadas_holograficas
	_nuvens.visible = mostrar_nuvens
	_luz.visible = mostrar_luz
	_brilhos.visible = mostrar_brilhos

	# Paleta escolhida: dicionário vazio (ORIGINAL) = usa as cores dos grupos do Inspector
	var pal: Dictionary = FundoHoloPaletas.obter(paleta)

	# --- base ---
	var m: ShaderMaterial = _base.material as ShaderMaterial
	var cores: Array = pal.get("base", [cor_roxo, cor_malva, cor_rosa, cor_coral, cor_laranja, cor_amarelo_suave])
	var pos: Array[float] = [posicao_1, posicao_2, posicao_3, posicao_4, posicao_5, posicao_6]

	for i in 6:

		m.set_shader_parameter("c%d" % i, cores[i])
		m.set_shader_parameter("p%d" % i, pos[i])

	m.set_shader_parameter("suavidade", base_suavidade)
	m.set_shader_parameter("ondulacao", base_ondulacao)
	m.set_shader_parameter("velocidade", base_velocidade if animado else 0.0)
	m.set_shader_parameter("pinceladas", base_pinceladas)
	m.set_shader_parameter("cor_pincelada_a", pal.get("pincelada_a", cor_pincelada_rosa))
	m.set_shader_parameter("cor_pincelada_b", pal.get("pincelada_b", cor_pincelada_amarela))
	m.set_shader_parameter("luminosidade", base_luminosidade)
	m.set_shader_parameter("saturacao", base_saturacao)

	# --- luz difusa ---
	var l: ShaderMaterial = _luz.material as ShaderMaterial
	l.set_shader_parameter("luz_uv", luz_posicao)
	l.set_shader_parameter("tamanho", luz_tamanho)
	l.set_shader_parameter("difusao", luz_difusao)
	l.set_shader_parameter("intensidade", luz_intensidade)
	l.set_shader_parameter("nucleo_visivel", luz_nucleo_visivel)
	l.set_shader_parameter("cor_nucleo", pal.get("luz_nucleo", luz_cor_nucleo))
	l.set_shader_parameter("cor_halo", pal.get("luz_halo", luz_cor_halo))
	l.set_shader_parameter("cor_borda", pal.get("luz_borda", luz_cor_borda))
	l.set_shader_parameter("raios_intensidade", luz_raios_intensidade)
	l.set_shader_parameter("raios_quantidade", float(maxi(int(round(luz_raios_quantidade * fq)), 4)))
	l.set_shader_parameter("raios_alcance", luz_raios_alcance)
	l.set_shader_parameter("pulsacao", luz_pulsacao if animado else 0.0)
	l.set_shader_parameter("velocidade", luz_velocidade if animado else 0.0)

	# --- camadas holográficas ---
	var h: ShaderMaterial = _holo.material as ShaderMaterial
	h.set_shader_parameter("intensidade", holo_intensidade)
	h.set_shader_parameter("camadas", clampi(int(round(holo_camadas * fq)), 1, 4))
	h.set_shader_parameter("angulo_graus", holo_angulo)
	h.set_shader_parameter("largura", holo_largura)
	h.set_shader_parameter("arco_iris", holo_arco_iris)
	h.set_shader_parameter("velocidade", holo_velocidade if animado else 0.0)
	h.set_shader_parameter("brilho_bordas", holo_brilho_das_bordas)
	h.set_shader_parameter("cobertura", holo_cobertura)
	var cores_holo: Array = pal.get("holo", [holo_cor_a, holo_cor_b, holo_cor_c, holo_cor_d])
	h.set_shader_parameter("ca", cores_holo[0])
	h.set_shader_parameter("cb", cores_holo[1])
	h.set_shader_parameter("cc", cores_holo[2])
	h.set_shader_parameter("cd", cores_holo[3])

	# --- prisma ---
	var p: ShaderMaterial = _prisma.material as ShaderMaterial
	p.set_shader_parameter("luz_uv", luz_posicao)
	p.set_shader_parameter("intensidade", prisma_intensidade)
	p.set_shader_parameter("setores", float(maxi(int(round(prisma_setores * lerpf(0.6, 1.0, fq))), 6)))
	p.set_shader_parameter("suavidade", prisma_suavidade)
	p.set_shader_parameter("alcance", prisma_alcance)
	p.set_shader_parameter("rotacao", prisma_rotacao if animado else 0.0)
	p.set_shader_parameter("ca", cores_holo[0])
	p.set_shader_parameter("cb", cores_holo[1])
	p.set_shader_parameter("cc", cores_holo[2])

	# --- nuvens ---
	_nuvens.tela = _tela
	_nuvens.quantidade = int(round(nuvens_quantidade * lerpf(0.6, 1.0, fq)))
	_nuvens.opacidade = nuvens_opacidade
	_nuvens.velocidade = nuvens_velocidade
	_nuvens.escala = nuvens_escala
	_nuvens.faixa_vertical = nuvens_faixa_vertical
	_nuvens.semente = nuvens_semente
	_nuvens.animado = animado
	_nuvens.profundidade = nuvens_profundidade
	_nuvens.modelos_ativos.assign(nuvens_modelos_ativos)
	_nuvens.escala_dos_modelos.assign(nuvens_escala_dos_modelos)
	_nuvens.cor_frente = nuvens_cor_frente if nuvens_cores_personalizadas else pal.get("nuvem_frente", nuvens_cor_frente)
	_nuvens.cor_fundo = nuvens_cor_fundo if nuvens_cores_personalizadas else pal.get("nuvem_fundo", nuvens_cor_fundo)
	_nuvens.reconstruir()

	# --- brilhos ---
	_brilhos.tela = _tela
	_brilhos.luz_px = luz_posicao * _tela
	_brilhos.quantidade = int(round(brilhos_quantidade * fq))
	_brilhos.tamanho = brilhos_tamanho
	_brilhos.intensidade = brilhos_intensidade
	_brilhos.concentracao = brilhos_concentracao
	_brilhos.animado = animado
	_brilhos.semente = brilhos_semente
	var cores_brilho: Array[Color] = []
	cores_brilho.assign(pal.get("brilhos", brilhos_cores))
	_brilhos.cores = cores_brilho
	_brilhos.reconstruir()

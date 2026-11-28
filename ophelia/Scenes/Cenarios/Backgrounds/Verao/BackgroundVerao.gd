@tool
class_name BackgroundVerao
extends Node2D
## Background do nível Verão: céu em faixas, sol, raios, nuvens em 3 camadas e efeitos de lente.
## Esta é a ÚNICA cena que você precisa ajustar: todos os parâmetros estão aqui, organizados por categoria.
## Os subsistemas (SolVerao, RaiosSolares, NuvensVerao, EfeitoLente) são só executores.
##
## Coordenadas: céu, sol, raios e lente usam coordenadas de TELA (CanvasLayer, fixos na imagem).
## Só as nuvens têm parallax: posição na tela = posição própria - deslocamento da câmera x fator da camada.
## O sol tem parallax mínimo (sol_parallax) e fica sempre dentro da composição.
##
## Instancie em qualquer nível: ele cobre a tela inteira e não interfere em colisão, câmera ou controles.
enum OndeDesenhar { ATRAS_DO_CENARIO, ATRAS_DA_PERSONAGEM, SOBRE_A_TELA }

@export_group("Céu")
@export var cor_faixa_1: Color = Color("A33079"):
	set(v):
		cor_faixa_1 = v
		_sujo(false)

@export var cor_faixa_2: Color = Color("AD2062"):
	set(v):
		cor_faixa_2 = v
		_sujo(false)

@export var cor_faixa_3: Color = Color("D34D8C"):
	set(v):
		cor_faixa_3 = v
		_sujo(false)

@export var cor_faixa_4: Color = Color("FA7959"):
	set(v):
		cor_faixa_4 = v
		_sujo(false)

@export var cor_faixa_5: Color = Color("FC973B"):
	set(v):
		cor_faixa_5 = v
		_sujo(false)

@export var cor_faixa_6: Color = Color("FFC661"):
	set(v):
		cor_faixa_6 = v
		_sujo(false)

@export var cor_faixa_7: Color = Color("FED48A"):
	set(v):
		cor_faixa_7 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_1: float = 0.0:
	set(v):
		posicao_faixa_1 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_2: float = 0.14:
	set(v):
		posicao_faixa_2 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_3: float = 0.29:
	set(v):
		posicao_faixa_3 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_4: float = 0.45:
	set(v):
		posicao_faixa_4 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_5: float = 0.6:
	set(v):
		posicao_faixa_5 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_6: float = 0.74:
	set(v):
		posicao_faixa_6 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.005) var posicao_faixa_7: float = 0.88:
	set(v):
		posicao_faixa_7 = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var contraste_das_faixas: float = 0.75:
	set(v):
		contraste_das_faixas = v
		_sujo(false)

@export_range(0.002, 0.2, 0.001) var suavidade_da_transicao: float = 0.035:
	set(v):
		suavidade_da_transicao = v
		_sujo(false)

@export_range(0.0, 2.0, 0.01) var saturacao: float = 1.0:
	set(v):
		saturacao = v
		_sujo(false)

@export_range(0.3, 1.6, 0.01) var luminosidade: float = 1.0:
	set(v):
		luminosidade = v
		_sujo(false)

@export var ondulacao_ativa: bool = true:
	set(v):
		ondulacao_ativa = v
		_sujo(false)

@export_range(0.0, 0.08, 0.001) var ondulacao_amplitude: float = 0.012:
	set(v):
		ondulacao_amplitude = v
		_sujo(false)

@export_range(0.1, 6.0, 0.05) var ondulacao_frequencia: float = 1.6:
	set(v):
		ondulacao_frequencia = v
		_sujo(false)

@export_range(0.0, 0.5, 0.005) var ondulacao_velocidade: float = 0.05:
	set(v):
		ondulacao_velocidade = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var brilho_ao_redor_do_sol: float = 0.28:
	set(v):
		brilho_ao_redor_do_sol = v
		_sujo(false)

@export_range(0.05, 2.0, 0.01) var raio_do_brilho_do_sol: float = 0.55:
	set(v):
		raio_do_brilho_do_sol = v
		_sujo(false)

@export_group("Sol")
@export var sol_posicao: Vector2 = Vector2(0.5, 0.42):
	set(v):
		sol_posicao = v
		_sujo(false)

@export_range(0.02, 0.4, 0.005) var sol_raio: float = 0.11:
	set(v):
		sol_raio = v
		_sujo(false)

@export var sol_cor_central: Color = Color("FFEEC4"):
	set(v):
		sol_cor_central = v
		_sujo(false)

@export var sol_cor_externa: Color = Color("FFC661"):
	set(v):
		sol_cor_externa = v
		_sujo(false)

@export_range(0.0, 2.0, 0.01) var sol_intensidade: float = 1.0:
	set(v):
		sol_intensidade = v
		_sujo(false)

@export_range(1.2, 6.0, 0.05) var sol_tamanho_do_halo: float = 2.6:
	set(v):
		sol_tamanho_do_halo = v
		_sujo(false)

@export_range(0.0, 1.5, 0.01) var sol_intensidade_do_halo: float = 0.55:
	set(v):
		sol_intensidade_do_halo = v
		_sujo(false)

@export var sol_pulsacao_ativa: bool = true:
	set(v):
		sol_pulsacao_ativa = v
		_sujo(false)

@export_range(0.0, 0.06, 0.001) var sol_pulsacao_amplitude: float = 0.015:
	set(v):
		sol_pulsacao_amplitude = v
		_sujo(false)

@export_range(0.05, 3.0, 0.05) var sol_pulsacao_velocidade: float = 0.6:
	set(v):
		sol_pulsacao_velocidade = v
		_sujo(false)

@export_range(0.0, 0.1, 0.001) var sol_parallax: float = 0.01:
	set(v):
		sol_parallax = v
		_sujo(false)

@export_range(0.0, 300.0, 1.0) var sol_deriva_maxima: float = 40.0:
	set(v):
		sol_deriva_maxima = v
		_sujo(false)

@export_group("Raios")
@export_range(0, 120, 1) var raios_quantidade: int = 36:
	set(v):
		raios_quantidade = v
		_sujo(false)

@export_range(-360.0, 360.0, 1.0) var raios_angulo_inicial: float = -175.0:
	set(v):
		raios_angulo_inicial = v
		_sujo(false)

@export_range(-360.0, 360.0, 1.0) var raios_angulo_final: float = -5.0:
	set(v):
		raios_angulo_final = v
		_sujo(false)

@export_range(0.05, 2.0, 0.01) var raios_comprimento_min: float = 0.35:
	set(v):
		raios_comprimento_min = v
		_sujo(false)

@export_range(0.05, 2.0, 0.01) var raios_comprimento_max: float = 1.1:
	set(v):
		raios_comprimento_max = v
		_sujo(false)

@export_range(0.05, 10.0, 0.05) var raios_largura_min: float = 0.35:
	set(v):
		raios_largura_min = v
		_sujo(false)

@export_range(0.05, 10.0, 0.05) var raios_largura_max: float = 2.4:
	set(v):
		raios_largura_max = v
		_sujo(false)

@export_range(0.0, 2.0, 0.01) var raios_intensidade: float = 1.0:
	set(v):
		raios_intensidade = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var raios_opacidade: float = 0.3:
	set(v):
		raios_opacidade = v
		_sujo(false)

@export var raios_animados: bool = true:
	set(v):
		raios_animados = v
		_sujo(false)

@export_range(0.0, 4.0, 0.05) var raios_velocidade: float = 1.0:
	set(v):
		raios_velocidade = v
		_sujo(false)

@export_range(0.0, 3.0, 0.05) var raios_oscilacao_angular: float = 0.4:
	set(v):
		raios_oscilacao_angular = v
		_sujo(false)

@export var raios_semente: int = 7:
	set(v):
		raios_semente = v
		_sujo(false)

@export var raios_cor_a: Color = Color("FFC661"):
	set(v):
		raios_cor_a = v
		_sujo(false)

@export var raios_cor_b: Color = Color("FEA666"):
	set(v):
		raios_cor_b = v
		_sujo(false)

@export_group("Nuvens")
@export var nuvem_01: Texture2D = null:
	set(v):
		nuvem_01 = v
		_sujo(true)

@export var nuvem_02: Texture2D = null:
	set(v):
		nuvem_02 = v
		_sujo(true)

@export var nuvem_03: Texture2D = null:
	set(v):
		nuvem_03 = v
		_sujo(true)

@export var nuvem_04: Texture2D = null:
	set(v):
		nuvem_04 = v
		_sujo(true)

@export var nuvem_05: Texture2D = null:
	set(v):
		nuvem_05 = v
		_sujo(true)

@export var nuvem_06: Texture2D = null:
	set(v):
		nuvem_06 = v
		_sujo(true)

@export var nuvem_07: Texture2D = null:
	set(v):
		nuvem_07 = v
		_sujo(true)

@export var nuvem_08: Texture2D = null:
	set(v):
		nuvem_08 = v
		_sujo(true)

@export_range(0, 40, 1) var quantidade_distante: int = 7:
	set(v):
		quantidade_distante = v
		_sujo(true)

@export_range(0, 40, 1) var quantidade_intermediaria: int = 5:
	set(v):
		quantidade_intermediaria = v
		_sujo(true)

@export_range(0, 40, 1) var quantidade_proxima: int = 3:
	set(v):
		quantidade_proxima = v
		_sujo(true)

@export var escala_distante: Vector2 = Vector2(0.25, 0.45):
	set(v):
		escala_distante = v
		_sujo(true)

@export var escala_intermediaria: Vector2 = Vector2(0.5, 0.8):
	set(v):
		escala_intermediaria = v
		_sujo(true)

@export var escala_proxima: Vector2 = Vector2(0.9, 1.4):
	set(v):
		escala_proxima = v
		_sujo(true)

@export var velocidade_distante: Vector2 = Vector2(3.0, 6.0):
	set(v):
		velocidade_distante = v
		_sujo(true)

@export var velocidade_intermediaria: Vector2 = Vector2(8.0, 14.0):
	set(v):
		velocidade_intermediaria = v
		_sujo(true)

@export var velocidade_proxima: Vector2 = Vector2(16.0, 26.0):
	set(v):
		velocidade_proxima = v
		_sujo(true)

@export var opacidade_distante: Vector2 = Vector2(0.25, 0.45):
	set(v):
		opacidade_distante = v
		_sujo(true)

@export var opacidade_intermediaria: Vector2 = Vector2(0.5, 0.75):
	set(v):
		opacidade_intermediaria = v
		_sujo(true)

@export var opacidade_proxima: Vector2 = Vector2(0.8, 1.0):
	set(v):
		opacidade_proxima = v
		_sujo(true)

@export_range(0.0, 1.0, 0.005) var parallax_distante: float = 0.03:
	set(v):
		parallax_distante = v
		_sujo(true)

@export_range(0.0, 1.0, 0.005) var parallax_intermediario: float = 0.08:
	set(v):
		parallax_intermediario = v
		_sujo(true)

@export_range(0.0, 1.0, 0.005) var parallax_proximo: float = 0.16:
	set(v):
		parallax_proximo = v
		_sujo(true)

@export var tintura_distante: Color = Color("D34D8C"):
	set(v):
		tintura_distante = v
		_sujo(true)

@export var tintura_intermediaria: Color = Color("FEA666"):
	set(v):
		tintura_intermediaria = v
		_sujo(true)

@export var tintura_proxima: Color = Color("FED48A"):
	set(v):
		tintura_proxima = v
		_sujo(true)

@export_range(0.0, 1.0, 0.01) var forca_tintura_distante: float = 0.4:
	set(v):
		forca_tintura_distante = v
		_sujo(true)

@export_range(0.0, 1.0, 0.01) var forca_tintura_intermediaria: float = 0.2:
	set(v):
		forca_tintura_intermediaria = v
		_sujo(true)

@export_range(0.0, 1.0, 0.01) var forca_tintura_proxima: float = 0.1:
	set(v):
		forca_tintura_proxima = v
		_sujo(true)

@export var faixa_vertical_distante: Vector2 = Vector2(0.05, 0.45):
	set(v):
		faixa_vertical_distante = v
		_sujo(true)

@export var faixa_vertical_intermediaria: Vector2 = Vector2(0.15, 0.6):
	set(v):
		faixa_vertical_intermediaria = v
		_sujo(true)

@export var faixa_vertical_proxima: Vector2 = Vector2(0.25, 0.7):
	set(v):
		faixa_vertical_proxima = v
		_sujo(true)

@export_range(-1.0, 1.0, 0.05) var direcao_das_nuvens: float = 1.0:
	set(v):
		direcao_das_nuvens = v
		_sujo(true)

@export var limite_vertical: Vector2 = Vector2(0.05, 0.7):
	set(v):
		limite_vertical = v
		_sujo(true)

@export_range(0.0, 2000.0, 10.0) var margem_horizontal: float = 300.0:
	set(v):
		margem_horizontal = v
		_sujo(true)

@export_range(0.0, 1500.0, 10.0) var espacamento_minimo: float = 260.0:
	set(v):
		espacamento_minimo = v
		_sujo(true)

@export var nuvens_semente: int = 11:
	set(v):
		nuvens_semente = v
		_sujo(true)

@export_range(0.0, 40.0, 0.5) var oscilacao_vertical: float = 6.0:
	set(v):
		oscilacao_vertical = v
		_sujo(true)

@export_range(0.0, 400.0, 1.0) var parallax_vertical_maximo: float = 120.0:
	set(v):
		parallax_vertical_maximo = v
		_sujo(true)

## Marque para sortear a distribuição das nuvens de novo (volta a desmarcar sozinho).
@export var atualizar_distribuicao: bool = false:
	set(v):
		atualizar_distribuicao = false
		_sujo(true)

@export_group("Efeitos de lente")
@export_range(0, 24, 1) var lente_quantidade: int = 6:
	set(v):
		lente_quantidade = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var lente_intensidade_min: float = 0.15:
	set(v):
		lente_intensidade_min = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var lente_intensidade_max: float = 0.7:
	set(v):
		lente_intensidade_max = v
		_sujo(false)

@export_range(0.3, 3.0, 0.05) var lente_tamanho: float = 1.0:
	set(v):
		lente_tamanho = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var lente_opacidade: float = 0.5:
	set(v):
		lente_opacidade = v
		_sujo(false)

@export_range(0.1, 10.0, 0.1) var lente_velocidade_de_transicao: float = 1.5:
	set(v):
		lente_velocidade_de_transicao = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var lente_sensibilidade_ao_sol: float = 1.0:
	set(v):
		lente_sensibilidade_ao_sol = v
		_sujo(false)

@export var lente_aparece_ocasionalmente: bool = true:
	set(v):
		lente_aparece_ocasionalmente = v
		_sujo(false)

@export var lente_cores: Array[Color] = [Color("FED48A"), Color("FEA666"), Color("D34D8C"), Color("B94D92"), Color("FFC661")]:
	set(v):
		lente_cores = v
		_sujo(false)

@export_group("Camadas")
@export var mostrar_ceu: bool = true:
	set(v):
		mostrar_ceu = v
		_sujo(false)

@export var mostrar_sol: bool = true:
	set(v):
		mostrar_sol = v
		_sujo(false)

@export var mostrar_raios: bool = true:
	set(v):
		mostrar_raios = v
		_sujo(false)

@export var mostrar_nuvens_distantes: bool = true:
	set(v):
		mostrar_nuvens_distantes = v
		_sujo(false)

@export var mostrar_nuvens_intermediarias: bool = true:
	set(v):
		mostrar_nuvens_intermediarias = v
		_sujo(false)

@export var mostrar_nuvens_proximas: bool = true:
	set(v):
		mostrar_nuvens_proximas = v
		_sujo(false)

@export var mostrar_flare: bool = true:
	set(v):
		mostrar_flare = v
		_sujo(false)

@export var mostrar_manchas_de_luz: bool = true:
	set(v):
		mostrar_manchas_de_luz = v
		_sujo(false)

@export var mostrar_raios_na_frente: bool = true:
	set(v):
		mostrar_raios_na_frente = v
		_sujo(false)

@export var mostrar_brilhos_atmosfericos: bool = true:
	set(v):
		mostrar_brilhos_atmosfericos = v
		_sujo(false)

@export_range(0.0, 1.0, 0.01) var intensidade_efeitos_em_primeiro_plano: float = 0.6:
	set(v):
		intensidade_efeitos_em_primeiro_plano = v
		_sujo(false)

@export_enum("Atrás do cenário", "Atrás da personagem", "Sobre a imagem final") var onde_desenhar_os_efeitos: int = 2:
	set(v):
		onde_desenhar_os_efeitos = v
		_sujo(false)

@export var z_dos_efeitos_atras_da_personagem: int = 1:
	set(v):
		z_dos_efeitos_atras_da_personagem = v
		_sujo(false)

@export var camada_do_ceu: int = -100:
	set(v):
		camada_do_ceu = v
		_sujo(false)

@export var camada_do_sol_e_raios: int = -99:
	set(v):
		camada_do_sol_e_raios = v
		_sujo(false)

@export var camada_das_nuvens: int = -98:
	set(v):
		camada_das_nuvens = v
		_sujo(false)

@export var camada_efeitos_atras_do_cenario: int = -97:
	set(v):
		camada_efeitos_atras_do_cenario = v
		_sujo(false)

@export var camada_efeitos_sobre_a_tela: int = 10:
	set(v):
		camada_efeitos_sobre_a_tela = v
		_sujo(false)

@export_group("Desempenho")
@export_enum("Baixa", "Média", "Alta") var qualidade: int = 2:
	set(v):
		qualidade = v
		_sujo(false)

@export_range(8, 400, 1) var maximo_de_elementos: int = 160:
	set(v):
		maximo_de_elementos = v
		_sujo(false)

@export var animacoes_secundarias: bool = true:
	set(v):
		animacoes_secundarias = v
		_sujo(false)

@onready var _camada_ceu: CanvasLayer = $CamadaCeu
@onready var _camada_sol: CanvasLayer = $CamadaSol
@onready var _camada_nuvens: CanvasLayer = $CamadaNuvens
@onready var _camada_efeitos_atras: CanvasLayer = $CamadaEfeitosAtras
@onready var _camada_efeitos_tela: CanvasLayer = $CamadaEfeitosTela
@onready var _ceu: ColorRect = $CamadaCeu/Ceu
@onready var _raios: RaiosSolares = $CamadaSol/Raios
@onready var _sol: SolVerao = $CamadaSol/Sol
@onready var _nuvens: NuvensVerao = $CamadaNuvens/Nuvens
@onready var _lente: EfeitoLente = $CamadaEfeitosTela/Lente

var _tela: Vector2 = Vector2.ZERO
var _sujo_pendente: bool = false
var _reconstruir_nuvens_pendente: bool = false
var _pronto: bool = false
var _sol_px: Vector2 = Vector2.ZERO
var _cam_ref: Vector2 = Vector2.ZERO
var _tem_ref_cam: bool = false
var _lente_no_mundo: bool = false
var _modo_acoplado: int = -1

# Preparar o nó
# ---------------------
# Aplica tudo uma vez e acompanha mudanças de resolução.
func _ready() -> void:

	# Depois da câmera, para os efeitos "no mundo" não atrasarem um quadro
	process_priority = 200
	_pronto = true
	_aplicar_tudo(true)

	if not get_viewport().size_changed.is_connected(_ao_mudar_tamanho):

		get_viewport().size_changed.connect(_ao_mudar_tamanho)

# Ao mudar o tamanho da janela
# ---------------------
# Recalcula tudo que depende da tela.
func _ao_mudar_tamanho() -> void:

	_sujo(true)

# Marcar como sujo
# ---------------------
# Agrupa várias mudanças de propriedade numa única atualização (no fim do quadro).
func _sujo(reconstruir_nuvens: bool = false) -> void:

	if reconstruir_nuvens:

		_reconstruir_nuvens_pendente = true

	if not _pronto or _sujo_pendente:

		return

	_sujo_pendente = true
	_aplicar_depois.call_deferred()

func _aplicar_depois() -> void:

	_sujo_pendente = false
	_aplicar_tudo(_reconstruir_nuvens_pendente)
	_reconstruir_nuvens_pendente = false

# Tamanho da tela
# ---------------------
# Em jogo: o tamanho visível da janela. No editor: o tamanho de projeto (pré-visualização).
func _tamanho_tela() -> Vector2:

	if Engine.is_editor_hint():

		return Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width", 1152)), float(ProjectSettings.get_setting("display/window/size/viewport_height", 648)))

	return get_viewport().get_visible_rect().size

# Fator de qualidade
# ---------------------
# Reduz raios, elementos de lente e anéis em qualidades menores.
func _fator_qualidade() -> float:

	match qualidade:

		0:

			return 0.5

		1:

			return 0.8

	return 1.0

# Aplicar tudo
# ---------------------
# Envia todos os parâmetros aos subsistemas. Só roda quando algo mudou.
func _aplicar_tudo(reconstruir_nuvens: bool) -> void:

	if not _pronto or not is_inside_tree():

		return

	_tela = _tamanho_tela()
	var fq: float = _fator_qualidade()

	# --- camadas: ordem e visibilidade ---
	_camada_ceu.layer = camada_do_ceu
	_camada_sol.layer = camada_do_sol_e_raios
	_camada_nuvens.layer = camada_das_nuvens
	_camada_efeitos_atras.layer = camada_efeitos_atras_do_cenario
	_camada_efeitos_tela.layer = camada_efeitos_sobre_a_tela
	_camada_ceu.visible = mostrar_ceu
	_raios.visible = mostrar_raios
	_sol.visible = mostrar_sol

	# --- céu (shader) ---
	_ceu.position = Vector2.ZERO
	_ceu.size = _tela
	var mat: ShaderMaterial = _ceu.material as ShaderMaterial

	if mat != null:

		var cores_ceu: Array[Color] = [cor_faixa_1, cor_faixa_2, cor_faixa_3, cor_faixa_4, cor_faixa_5, cor_faixa_6, cor_faixa_7]
		var pos_ceu: Array[float] = [posicao_faixa_1, posicao_faixa_2, posicao_faixa_3, posicao_faixa_4, posicao_faixa_5, posicao_faixa_6, posicao_faixa_7]

		for i in 7:

			mat.set_shader_parameter("c%d" % i, cores_ceu[i])
			mat.set_shader_parameter("p%d" % i, pos_ceu[i])

		mat.set_shader_parameter("contraste", contraste_das_faixas)
		mat.set_shader_parameter("transicao", suavidade_da_transicao)
		mat.set_shader_parameter("saturacao", saturacao)
		mat.set_shader_parameter("luminosidade", luminosidade)
		mat.set_shader_parameter("ondulacao_ativa", ondulacao_ativa and qualidade > 0)
		mat.set_shader_parameter("onda_amplitude", ondulacao_amplitude)
		mat.set_shader_parameter("onda_frequencia", ondulacao_frequencia)
		mat.set_shader_parameter("onda_velocidade", ondulacao_velocidade)
		mat.set_shader_parameter("sol_brilho", brilho_ao_redor_do_sol)
		mat.set_shader_parameter("sol_raio_brilho", raio_do_brilho_do_sol)
		mat.set_shader_parameter("sol_cor_brilho", sol_cor_externa)

	# --- sol ---
	var raio_px: float = sol_raio * _tela.y
	_sol.raio_px = raio_px
	_sol.cor_central = sol_cor_central
	_sol.cor_externa = sol_cor_externa
	_sol.intensidade = sol_intensidade
	_sol.tamanho_halo = sol_tamanho_do_halo
	_sol.intensidade_halo = sol_intensidade_do_halo
	_sol.pulsacao_ativa = sol_pulsacao_ativa and animacoes_secundarias_ou_principal()
	_sol.pulsacao_amplitude = sol_pulsacao_amplitude
	_sol.pulsacao_velocidade = sol_pulsacao_velocidade
	_sol.qualidade_aneis = [1, 2, 3][clampi(qualidade, 0, 2)]
	_sol.aplicar()

	# --- raios ---
	var maximo_raios: int = int(minf(float(raios_quantidade) * fq, float(maximo_de_elementos) * 0.45))
	_raios.raio_inicio = raio_px * 1.08
	_raios.diagonal_tela = _tela.length()
	_raios.quantidade = maximo_raios
	_raios.angulo_inicial = raios_angulo_inicial
	_raios.angulo_final = raios_angulo_final
	_raios.comprimento_min = minf(raios_comprimento_min, raios_comprimento_max)
	_raios.comprimento_max = maxf(raios_comprimento_min, raios_comprimento_max)
	_raios.largura_min = minf(raios_largura_min, raios_largura_max)
	_raios.largura_max = maxf(raios_largura_min, raios_largura_max)
	_raios.intensidade = raios_intensidade
	_raios.opacidade = raios_opacidade
	_raios.animado = raios_animados and animacoes_secundarias
	_raios.velocidade = raios_velocidade
	_raios.oscilacao_angular = raios_oscilacao_angular
	_raios.semente = raios_semente
	_raios.cor_a = raios_cor_a
	_raios.cor_b = raios_cor_b
	_raios.reconstruir()

	# --- nuvens ---
	if reconstruir_nuvens or _nuvens.camadas.is_empty():

		_configurar_nuvens(fq)
		_nuvens.reconstruir()

	_camada_nuvens.visible = true
	_nuvens.get_node("Distante").visible = mostrar_nuvens_distantes
	_nuvens.get_node("Intermediaria").visible = mostrar_nuvens_intermediarias
	_nuvens.get_node("Proxima").visible = mostrar_nuvens_proximas

	# --- lente ---
	_lente.tela = _tela
	_lente.flare_ativo = mostrar_flare
	_lente.manchas_ativas = mostrar_manchas_de_luz
	_lente.raios_frente_ativos = mostrar_raios_na_frente
	_lente.brilhos_ativos = mostrar_brilhos_atmosfericos
	_lente.quantidade = lente_quantidade
	_lente.intensidade_min = minf(lente_intensidade_min, lente_intensidade_max)
	_lente.intensidade_max = maxf(lente_intensidade_min, lente_intensidade_max)
	_lente.tamanho = lente_tamanho
	_lente.opacidade = lente_opacidade
	_lente.velocidade_transicao = lente_velocidade_de_transicao
	_lente.sensibilidade = lente_sensibilidade_ao_sol
	_lente.ocasional = lente_aparece_ocasionalmente
	_lente.cores = lente_cores
	_lente.intensidade_frente = intensidade_efeitos_em_primeiro_plano
	_lente.fator_qualidade = fq
	_lente.animar_secundarias = animacoes_secundarias
	_lente.reconstruir()
	_acoplar_lente()

	_atualizar_sol(true)

# Animações principais ligadas?
# ---------------------
# A pulsação do sol é principal; só some em qualidade Baixa.
func animacoes_secundarias_ou_principal() -> bool:

	return qualidade > 0

# Configurar nuvens
# ---------------------
# Monta a descrição das três camadas a partir das propriedades e respeita o máximo de elementos.
func _configurar_nuvens(fq: float) -> void:

	var total: float = float(quantidade_distante + quantidade_intermediaria + quantidade_proxima)
	var teto: float = float(maximo_de_elementos) * 0.45
	var k: float = minf(1.0, teto / maxf(total, 1.0)) * minf(1.0, 0.6 + 0.4 * fq)
	_nuvens.texturas = [nuvem_01, nuvem_02, nuvem_03, nuvem_04, nuvem_05, nuvem_06, nuvem_07, nuvem_08]
	_nuvens.tela = _tela
	_nuvens.direcao = direcao_das_nuvens
	_nuvens.margem_horizontal = margem_horizontal
	_nuvens.espacamento_minimo = espacamento_minimo
	_nuvens.limite_vertical = Vector2(minf(limite_vertical.x, limite_vertical.y), maxf(limite_vertical.x, limite_vertical.y))
	_nuvens.oscilacao_vertical = oscilacao_vertical
	_nuvens.parallax_vertical_maximo = parallax_vertical_maximo
	_nuvens.semente = nuvens_semente
	_nuvens.oscilar = animacoes_secundarias
	_nuvens.camadas = [
		{"visivel": mostrar_nuvens_distantes, "quantidade": int(round(quantidade_distante * k)), "escala": escala_distante, "velocidade": velocidade_distante, "opacidade": opacidade_distante, "parallax": parallax_distante, "tintura": tintura_distante, "forca_tintura": forca_tintura_distante, "faixa_y": faixa_vertical_distante},
		{"visivel": mostrar_nuvens_intermediarias, "quantidade": int(round(quantidade_intermediaria * k)), "escala": escala_intermediaria, "velocidade": velocidade_intermediaria, "opacidade": opacidade_intermediaria, "parallax": parallax_intermediario, "tintura": tintura_intermediaria, "forca_tintura": forca_tintura_intermediaria, "faixa_y": faixa_vertical_intermediaria},
		{"visivel": mostrar_nuvens_proximas, "quantidade": int(round(quantidade_proxima * k)), "escala": escala_proxima, "velocidade": velocidade_proxima, "opacidade": opacidade_proxima, "parallax": parallax_proximo, "tintura": tintura_proxima, "forca_tintura": forca_tintura_proxima, "faixa_y": faixa_vertical_proxima},
	]

# Acoplar a lente
# ---------------------
# Em jogo, coloca o efeito de lente onde você escolheu: atrás do cenário, atrás da personagem
# (no mundo, logo abaixo de Ophelia) ou sobre a imagem final. No editor ele fica sempre sobre a tela.
func _acoplar_lente() -> void:

	if Engine.is_editor_hint() or _modo_acoplado == onde_desenhar_os_efeitos:

		return

	_modo_acoplado = onde_desenhar_os_efeitos
	var destino: Node = _camada_efeitos_tela
	_lente_no_mundo = false

	match onde_desenhar_os_efeitos:

		OndeDesenhar.ATRAS_DO_CENARIO:

			destino = _camada_efeitos_atras

		OndeDesenhar.ATRAS_DA_PERSONAGEM:

			destino = self
			_lente_no_mundo = true

	if _lente.get_parent() != destino:

		_lente.get_parent().remove_child(_lente)
		destino.add_child(_lente)

	_lente.top_level = _lente_no_mundo
	_lente.z_index = z_dos_efeitos_atras_da_personagem if _lente_no_mundo else 0

	if not _lente_no_mundo:

		_lente.transform = Transform2D.IDENTITY

# Atualizar a cada quadro
# ---------------------
# Reage à câmera (sol e lente) e detecta mudança de resolução.
func _process(_delta: float) -> void:

	if not _pronto:

		return

	if _tamanho_tela() != _tela:

		_sujo(true)

	_atualizar_sol(false)

	if _lente_no_mundo:

		# desenha em "pixels de tela" dentro do mundo: o nó segue a câmera
		_lente.global_transform = get_viewport().get_canvas_transform().affine_inverse()

# Atualizar o sol
# ---------------------
# Posição do sol na tela = fração configurada + parallax mínimo limitado. Só propaga se mudou.
func _atualizar_sol(forcar: bool) -> void:

	var deslocamento: Vector2 = _deslocamento_camera()
	var deriva: Vector2 = (-deslocamento * sol_parallax).limit_length(sol_deriva_maxima)
	var alvo: Vector2 = _tela * sol_posicao + deriva

	if not forcar and alvo.distance_squared_to(_sol_px) < 0.0025:

		_lente.deslocamento_camera = deslocamento
		return

	_sol_px = alvo
	_sol.centro = alvo
	_raios.origem = alvo
	_lente.sol_px = alvo
	_lente.deslocamento_camera = deslocamento
	var mat: ShaderMaterial = _ceu.material as ShaderMaterial

	if mat != null and _tela.x > 1.0:

		mat.set_shader_parameter("sol_uv", alvo / _tela)

	_sol.queue_redraw()
	_raios.queue_redraw()

# Deslocamento da câmera
# ---------------------
# Quanto a câmera do jogo se moveu desde o primeiro quadro (zero no editor ou sem câmera).
func _deslocamento_camera() -> Vector2:

	if Engine.is_editor_hint():

		return Vector2.ZERO

	var cam: Camera2D = get_viewport().get_camera_2d()

	if cam == null:

		return Vector2.ZERO

	var p: Vector2 = cam.get_screen_center_position()

	if not _tem_ref_cam:

		_cam_ref = p
		_tem_ref_cam = true

	return p - _cam_ref

# Pulso do sol para os raios
# ---------------------
# Mantém os raios pulsando em sincronia com o sol (fator ~1.0).
func _physics_process(_delta: float) -> void:

	if _raios != null and _sol != null:

		_raios.fator_pulso = _sol.fator_pulso

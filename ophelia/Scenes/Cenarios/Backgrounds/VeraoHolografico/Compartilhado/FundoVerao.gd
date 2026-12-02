@tool
class_name FundoVerao
extends Node2D
## FUNDO DE VERÃO (quatro cenas independentes usam este mesmo script: Original, Roxo e Laranja, Azul e Roxo, Azul).
## O script é compartilhado; os DADOS não: cada cena guarda as suas próprias cores, nuvens e valores, e tem os seus próprios
## materiais (resource_local_to_scene). Mudar uma cena nunca altera as outras.
##
## Camadas (de trás para frente): Céu > Reflexos prismáticos > Holografia > Nuvens distantes > Nuvens intermediárias >
## Nuvens próximas > Luz principal e raios > Brilhos  ...  e as NUVENS FRONTAIS, à frente da personagem.
## O sol, os raios, a holografia, o prisma e os brilhos são EXATAMENTE os aprovados (mesmos shaders e valores).
##
## As nuvens são nós NuvemVerao dentro de cada grupo: abra a cena, selecione uma, mova, escale, duplique ou troque as cores.
## Sem câmera e sem demo. Em jogo adapta-se a qualquer resolução; o parallax lê a câmera do nível.

@export_group("Geral")
## Resolução em que as posições e escalas das nuvens foram desenhadas. Em jogo tudo se adapta à resolução real.
@export var tamanho_de_referencia: Vector2 = Vector2(1920.0, 1080.0):
	set(v):
		tamanho_de_referencia = v
		_sujo()

## Desliga todo movimento (céu, luz, brilhos, nuvens).
@export var animado: bool = true:
	set(v):
		animado = v
		_sujo()

## Baixa/Média reduzem raios, camadas holográficas e brilhos (desempenho).
@export_enum("Baixa", "Média", "Alta") var qualidade: int = 2:
	set(v):
		qualidade = v
		_sujo()

## Céu (degradê).
@export var ativar_ceu: bool = true:
	set(v):
		ativar_ceu = v
		_sujo()

## Reflexos prismáticos.
@export var ativar_prisma: bool = true:
	set(v):
		ativar_prisma = v
		_sujo()

## Camadas holográficas.
@export var ativar_holografia: bool = true:
	set(v):
		ativar_holografia = v
		_sujo()

## Luz principal e raios.
@export var ativar_luz: bool = true:
	set(v):
		ativar_luz = v
		_sujo()

## Brilhos delicados.
@export var ativar_brilhos: bool = true:
	set(v):
		ativar_brilhos = v
		_sujo()

## Nuvens distantes.
@export var ativar_nuvens_distantes: bool = true:
	set(v):
		ativar_nuvens_distantes = v
		_sujo()

## Nuvens intermediárias.
@export var ativar_nuvens_intermediarias: bool = true:
	set(v):
		ativar_nuvens_intermediarias = v
		_sujo()

## Nuvens próximas.
@export var ativar_nuvens_proximas: bool = true:
	set(v):
		ativar_nuvens_proximas = v
		_sujo()

## Nuvens frontais (à frente da personagem).
@export var ativar_nuvens_frontais: bool = true:
	set(v):
		ativar_nuvens_frontais = v
		_sujo()

## Camada (CanvasLayer) do fundo: negativa = atrás do jogo.
@export var camada_canvas: int = -100:
	set(v):
		camada_canvas = v
		_sujo()

@export_group("Céu")
## Cores do degradê, de cima para baixo.
@export var cor_faixa_1: Color = Color("A33079"):
	set(v):
		cor_faixa_1 = v
		_sujo()

@export var cor_faixa_2: Color = Color("B94D92"):
	set(v):
		cor_faixa_2 = v
		_sujo()

@export var cor_faixa_3: Color = Color("D34D8C"):
	set(v):
		cor_faixa_3 = v
		_sujo()

@export var cor_faixa_4: Color = Color("FA7959"):
	set(v):
		cor_faixa_4 = v
		_sujo()

@export var cor_faixa_5: Color = Color("FC973B"):
	set(v):
		cor_faixa_5 = v
		_sujo()

@export var cor_faixa_6: Color = Color("FED48A"):
	set(v):
		cor_faixa_6 = v
		_sujo()

## Posição (0 = topo, 1 = base) de cada cor do degradê.
@export_range(0.0, 1.0, 0.005) var posicao_faixa_1: float = 0.0:
	set(v):
		posicao_faixa_1 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_faixa_2: float = 0.30:
	set(v):
		posicao_faixa_2 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_faixa_3: float = 0.52:
	set(v):
		posicao_faixa_3 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_faixa_4: float = 0.67:
	set(v):
		posicao_faixa_4 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_faixa_5: float = 0.82:
	set(v):
		posicao_faixa_5 = v
		_sujo()

@export_range(0.0, 1.0, 0.005) var posicao_faixa_6: float = 0.97:
	set(v):
		posicao_faixa_6 = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var ceu_suavidade: float = 0.7:
	set(v):
		ceu_suavidade = v
		_sujo()

@export_range(0.0, 0.1, 0.001) var ceu_ondulacao: float = 0.02:
	set(v):
		ceu_ondulacao = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var ceu_velocidade_da_ondulacao: float = 0.05:
	set(v):
		ceu_velocidade_da_ondulacao = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var ceu_pinceladas: float = 0.55:
	set(v):
		ceu_pinceladas = v
		_sujo()

@export var cor_pincelada_1: Color = Color("D34D8C"):
	set(v):
		cor_pincelada_1 = v
		_sujo()

@export var cor_pincelada_2: Color = Color("FFC661"):
	set(v):
		cor_pincelada_2 = v
		_sujo()

@export_range(0.5, 1.5, 0.01) var ceu_luminosidade: float = 1.0:
	set(v):
		ceu_luminosidade = v
		_sujo()

@export_range(0.0, 1.5, 0.01) var ceu_saturacao: float = 1.0:
	set(v):
		ceu_saturacao = v
		_sujo()

@export_group("Sol e iluminação")
@export_subgroup("Luz principal e raios")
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

@export_subgroup("Camadas holográficas")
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

@export_subgroup("Reflexos prismáticos")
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

@export_subgroup("Brilhos delicados")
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

@export_subgroup("Luz sobre as nuvens")
## Quanto o sol clareia as bordas/lado voltado para ele e escurece o lado oposto (0 = nuvens ignoram a luz).
@export_range(0.0, 1.0, 0.01) var nuvens_influencia_da_luz: float = 0.6:
	set(v):
		nuvens_influencia_da_luz = v
		_sujo()

## Quanto a cor da luz (quente ou fria) tinge os tons das nuvens.
@export_range(0.0, 1.0, 0.01) var nuvens_calor_da_luz: float = 0.25:
	set(v):
		nuvens_calor_da_luz = v
		_sujo()

## Nuvens perto do sol se misturam ao brilho do céu.
@export_range(0.0, 1.0, 0.01) var nuvens_integracao_com_o_brilho: float = 0.35:
	set(v):
		nuvens_integracao_com_o_brilho = v
		_sujo()

## Intensidade da borda iluminada voltada para o sol (sutil).
@export_range(0.0, 1.0, 0.01) var nuvens_brilho_nas_bordas: float = 0.6:
	set(v):
		nuvens_brilho_nas_bordas = v
		_sujo()

## Alcance (fração da altura da tela) da integração com o brilho do sol.
@export_range(0.1, 2.0, 0.01) var nuvens_raio_de_integracao: float = 0.55:
	set(v):
		nuvens_raio_de_integracao = v
		_sujo()

@export_group("Nuvens distantes")
## 1ª tonalidade: corpo da nuvem.
@export var distantes_cor_corpo: Color = Color("FFD9C4"):
	set(v):
		distantes_cor_corpo = v
		_sujo()

## 2ª tonalidade: volume de trás / sombra.
@export var distantes_cor_sombra: Color = Color("E889A8"):
	set(v):
		distantes_cor_sombra = v
		_sujo()

## 3ª tonalidade: partes iluminadas (borda voltada para o sol).
@export var distantes_cor_luz: Color = Color("FFEFD8"):
	set(v):
		distantes_cor_luz = v
		_sujo()

## Desfoque em pixels de tela (real, por máscara + mipmaps).
@export_range(0.0, 80.0, 0.5) var distantes_desfoque: float = 3.0:
	set(v):
		distantes_desfoque = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var distantes_opacidade: float = 0.75:
	set(v):
		distantes_opacidade = v
		_sujo()

## Faixa de velocidade horizontal (px/s); cada nuvem sorteia um valor fixo dentro dela.
@export var distantes_velocidade: Vector2 = Vector2(3.0, 6.0):
	set(v):
		distantes_velocidade = v
		_sujo()

## Quanto a nuvem acompanha a câmera (0 = fixa na tela).
@export_range(0.0, 1.0, 0.005) var distantes_parallax: float = 0.03:
	set(v):
		distantes_parallax = v
		_sujo()

## Multiplicador da luz sobre este grupo.
@export_range(0.0, 1.5, 0.01) var distantes_influencia_da_luz: float = 1.0:
	set(v):
		distantes_influencia_da_luz = v
		_sujo()

@export_group("Nuvens intermediárias")
## 1ª tonalidade: corpo da nuvem.
@export var intermediarias_cor_corpo: Color = Color("FFE6C9"):
	set(v):
		intermediarias_cor_corpo = v
		_sujo()

## 2ª tonalidade: volume de trás / sombra.
@export var intermediarias_cor_sombra: Color = Color("EE9AA0"):
	set(v):
		intermediarias_cor_sombra = v
		_sujo()

## 3ª tonalidade: partes iluminadas (borda voltada para o sol).
@export var intermediarias_cor_luz: Color = Color("FFF4DE"):
	set(v):
		intermediarias_cor_luz = v
		_sujo()

## Desfoque em pixels de tela (real, por máscara + mipmaps).
@export_range(0.0, 80.0, 0.5) var intermediarias_desfoque: float = 8.0:
	set(v):
		intermediarias_desfoque = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var intermediarias_opacidade: float = 0.85:
	set(v):
		intermediarias_opacidade = v
		_sujo()

## Faixa de velocidade horizontal (px/s); cada nuvem sorteia um valor fixo dentro dela.
@export var intermediarias_velocidade: Vector2 = Vector2(8.0, 14.0):
	set(v):
		intermediarias_velocidade = v
		_sujo()

## Quanto a nuvem acompanha a câmera (0 = fixa na tela).
@export_range(0.0, 1.0, 0.005) var intermediarias_parallax: float = 0.08:
	set(v):
		intermediarias_parallax = v
		_sujo()

## Multiplicador da luz sobre este grupo.
@export_range(0.0, 1.5, 0.01) var intermediarias_influencia_da_luz: float = 1.0:
	set(v):
		intermediarias_influencia_da_luz = v
		_sujo()

@export_group("Nuvens próximas")
## 1ª tonalidade: corpo da nuvem.
@export var proximas_cor_corpo: Color = Color("FFEDD2"):
	set(v):
		proximas_cor_corpo = v
		_sujo()

## 2ª tonalidade: volume de trás / sombra.
@export var proximas_cor_sombra: Color = Color("F0A09C"):
	set(v):
		proximas_cor_sombra = v
		_sujo()

## 3ª tonalidade: partes iluminadas (borda voltada para o sol).
@export var proximas_cor_luz: Color = Color("FFFFFF"):
	set(v):
		proximas_cor_luz = v
		_sujo()

## Desfoque em pixels de tela (real, por máscara + mipmaps).
@export_range(0.0, 80.0, 0.5) var proximas_desfoque: float = 16.0:
	set(v):
		proximas_desfoque = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var proximas_opacidade: float = 0.9:
	set(v):
		proximas_opacidade = v
		_sujo()

## Faixa de velocidade horizontal (px/s); cada nuvem sorteia um valor fixo dentro dela.
@export var proximas_velocidade: Vector2 = Vector2(14.0, 22.0):
	set(v):
		proximas_velocidade = v
		_sujo()

## Quanto a nuvem acompanha a câmera (0 = fixa na tela).
@export_range(0.0, 1.0, 0.005) var proximas_parallax: float = 0.16:
	set(v):
		proximas_parallax = v
		_sujo()

## Multiplicador da luz sobre este grupo.
@export_range(0.0, 1.5, 0.01) var proximas_influencia_da_luz: float = 1.0:
	set(v):
		proximas_influencia_da_luz = v
		_sujo()

@export_group("Nuvens frontais")
## 1ª tonalidade: corpo da nuvem.
@export var frontais_cor_corpo: Color = Color("FFF2DE"):
	set(v):
		frontais_cor_corpo = v
		_sujo()

## 2ª tonalidade: volume de trás / sombra.
@export var frontais_cor_sombra: Color = Color("F4B1B0"):
	set(v):
		frontais_cor_sombra = v
		_sujo()

## 3ª tonalidade: partes iluminadas (borda voltada para o sol).
@export var frontais_cor_luz: Color = Color("FFFFFF"):
	set(v):
		frontais_cor_luz = v
		_sujo()

## Desfoque em pixels de tela (real, por máscara + mipmaps).
@export_range(0.0, 80.0, 0.5) var frontais_desfoque: float = 34.0:
	set(v):
		frontais_desfoque = v
		_sujo()

@export_range(0.0, 1.0, 0.01) var frontais_opacidade: float = 0.55:
	set(v):
		frontais_opacidade = v
		_sujo()

## Faixa de velocidade horizontal (px/s); cada nuvem sorteia um valor fixo dentro dela.
@export var frontais_velocidade: Vector2 = Vector2(26.0, 40.0):
	set(v):
		frontais_velocidade = v
		_sujo()

## Quanto a nuvem acompanha a câmera (0 = fixa na tela).
@export_range(0.0, 1.0, 0.005) var frontais_parallax: float = 0.34:
	set(v):
		frontais_parallax = v
		_sujo()

## Multiplicador da luz sobre este grupo.
@export_range(0.0, 1.5, 0.01) var frontais_influencia_da_luz: float = 0.8:
	set(v):
		frontais_influencia_da_luz = v
		_sujo()

## No mundo: usa z_index no mesmo canvas da Ophelia (fica sempre abaixo da interface). Camada de tela: um CanvasLayer próprio.
@export_enum("No mundo (acima da personagem)", "Camada de tela (CanvasLayer)") var frontais_onde_ficam: int = 0:
	set(v):
		frontais_onde_ficam = v
		_sujo()

## z_index das nuvens frontais no modo 'No mundo'. A Ophelia usa 2; mantenha maior.
@export var frontais_z_index: int = 10:
	set(v):
		frontais_z_index = v
		_sujo()

## Camada do CanvasLayer no modo 'Camada de tela' (deve ser maior que a do jogo e a do que fica por cima).
@export var frontais_camada_canvas: int = 1:
	set(v):
		frontais_camada_canvas = v
		_sujo()

@export_group("Avançado")
## 1 = nuvens andam para a direita; -1 = esquerda.
@export_range(-1.0, 1.0, 0.1) var nuvens_direcao: float = 1.0:
	set(v):
		nuvens_direcao = v
		_sujo()


@onready var _camada: CanvasLayer = $Camada
@onready var _ceu: ColorRect = $Camada/Ceu
@onready var _prisma: ColorRect = $Camada/Prisma
@onready var _holo: ColorRect = $Camada/Holografia
@onready var _distantes: FundoVeraoCamadaNuvens = $Camada/NuvensDistantes
@onready var _intermediarias: FundoVeraoCamadaNuvens = $Camada/NuvensIntermediarias
@onready var _proximas: FundoVeraoCamadaNuvens = $Camada/NuvensProximas
@onready var _luz: ColorRect = $Camada/Luz
@onready var _brilhos: FundoHoloBrilhos = $Camada/Brilhos
@onready var _frontais: FundoVeraoCamadaNuvens = $NuvensFrontais

var _pronto: bool = false
var _pendente: bool = false
var _tela: Vector2 = Vector2.ZERO
var _frontais_no_mundo: bool = false
var _modo_frontais: int = -1
var _camada_frontal: CanvasLayer

# Preparar o nó
# ---------------------
# Aplica tudo uma vez e acompanha mudanças de resolução.
func _ready() -> void:

	process_priority = 200   # depois da câmera: as nuvens frontais não atrasam um quadro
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
# Em jogo: tamanho visível da janela. No editor: o tamanho de referência (você vê a composição como foi desenhada).
func _tamanho_tela() -> Vector2:

	if Engine.is_editor_hint():

		return tamanho_de_referencia

	return get_viewport().get_visible_rect().size

# Fator de qualidade
# ---------------------
# Reduz raios, camadas holográficas e brilhos em qualidades menores.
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

	for r in [_ceu, _prisma, _holo, _luz]:

		(r as ColorRect).position = Vector2.ZERO
		(r as ColorRect).size = _tela

	_ceu.visible = ativar_ceu
	_prisma.visible = ativar_prisma
	_holo.visible = ativar_holografia
	_luz.visible = ativar_luz
	_brilhos.visible = ativar_brilhos
	_distantes.visible = ativar_nuvens_distantes
	_intermediarias.visible = ativar_nuvens_intermediarias
	_proximas.visible = ativar_nuvens_proximas
	_frontais.visible = ativar_nuvens_frontais

	# --- céu ---
	var m: ShaderMaterial = _ceu.material as ShaderMaterial
	var cores: Array[Color] = [cor_faixa_1, cor_faixa_2, cor_faixa_3, cor_faixa_4, cor_faixa_5, cor_faixa_6]
	var pos: Array[float] = [posicao_faixa_1, posicao_faixa_2, posicao_faixa_3, posicao_faixa_4, posicao_faixa_5, posicao_faixa_6]

	for i in 6:

		m.set_shader_parameter("c%d" % i, cores[i])
		m.set_shader_parameter("p%d" % i, pos[i])

	m.set_shader_parameter("suavidade", ceu_suavidade)
	m.set_shader_parameter("ondulacao", ceu_ondulacao)
	m.set_shader_parameter("velocidade", ceu_velocidade_da_ondulacao if animado else 0.0)
	m.set_shader_parameter("pinceladas", ceu_pinceladas)
	m.set_shader_parameter("cor_pincelada_a", cor_pincelada_1)
	m.set_shader_parameter("cor_pincelada_b", cor_pincelada_2)
	m.set_shader_parameter("luminosidade", ceu_luminosidade)
	m.set_shader_parameter("saturacao", ceu_saturacao)

	# --- luz principal e raios ---
	var l: ShaderMaterial = _luz.material as ShaderMaterial
	l.set_shader_parameter("luz_uv", luz_posicao)
	l.set_shader_parameter("tamanho", luz_tamanho)
	l.set_shader_parameter("difusao", luz_difusao)
	l.set_shader_parameter("intensidade", luz_intensidade)
	l.set_shader_parameter("nucleo_visivel", luz_nucleo_visivel)
	l.set_shader_parameter("cor_nucleo", luz_cor_nucleo)
	l.set_shader_parameter("cor_halo", luz_cor_halo)
	l.set_shader_parameter("cor_borda", luz_cor_borda)
	l.set_shader_parameter("raios_intensidade", luz_raios_intensidade)
	l.set_shader_parameter("raios_quantidade", float(maxi(int(round(luz_raios_quantidade * fq)), 4)))
	l.set_shader_parameter("raios_alcance", luz_raios_alcance)
	l.set_shader_parameter("pulsacao", luz_pulsacao if animado else 0.0)
	l.set_shader_parameter("velocidade", luz_velocidade if animado else 0.0)

	# --- holografia ---
	var h: ShaderMaterial = _holo.material as ShaderMaterial
	h.set_shader_parameter("intensidade", holo_intensidade)
	h.set_shader_parameter("camadas", clampi(int(round(holo_camadas * fq)), 1, 4))
	h.set_shader_parameter("angulo_graus", holo_angulo)
	h.set_shader_parameter("largura", holo_largura)
	h.set_shader_parameter("arco_iris", holo_arco_iris)
	h.set_shader_parameter("velocidade", holo_velocidade if animado else 0.0)
	h.set_shader_parameter("brilho_bordas", holo_brilho_das_bordas)
	h.set_shader_parameter("cobertura", holo_cobertura)
	h.set_shader_parameter("ca", holo_cor_a)
	h.set_shader_parameter("cb", holo_cor_b)
	h.set_shader_parameter("cc", holo_cor_c)
	h.set_shader_parameter("cd", holo_cor_d)

	# --- prisma ---
	var p: ShaderMaterial = _prisma.material as ShaderMaterial
	p.set_shader_parameter("luz_uv", luz_posicao)
	p.set_shader_parameter("intensidade", prisma_intensidade)
	p.set_shader_parameter("setores", float(maxi(int(round(prisma_setores * lerpf(0.6, 1.0, fq))), 6)))
	p.set_shader_parameter("suavidade", prisma_suavidade)
	p.set_shader_parameter("alcance", prisma_alcance)
	p.set_shader_parameter("rotacao", prisma_rotacao if animado else 0.0)
	p.set_shader_parameter("ca", holo_cor_a)
	p.set_shader_parameter("cb", holo_cor_b)
	p.set_shader_parameter("cc", holo_cor_c)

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
	cores_brilho.assign(brilhos_cores)
	_brilhos.cores = cores_brilho
	_brilhos.reconstruir()

	# --- nuvens ---
	_aplicar_camada(_distantes, distantes_cor_corpo, distantes_cor_sombra, distantes_cor_luz, distantes_desfoque, distantes_opacidade, distantes_velocidade, distantes_parallax, distantes_influencia_da_luz)
	_aplicar_camada(_intermediarias, intermediarias_cor_corpo, intermediarias_cor_sombra, intermediarias_cor_luz, intermediarias_desfoque, intermediarias_opacidade, intermediarias_velocidade, intermediarias_parallax, intermediarias_influencia_da_luz)
	_aplicar_camada(_proximas, proximas_cor_corpo, proximas_cor_sombra, proximas_cor_luz, proximas_desfoque, proximas_opacidade, proximas_velocidade, proximas_parallax, proximas_influencia_da_luz)
	_aplicar_camada(_frontais, frontais_cor_corpo, frontais_cor_sombra, frontais_cor_luz, frontais_desfoque, frontais_opacidade, frontais_velocidade, frontais_parallax, frontais_influencia_da_luz)
	_acoplar_frontais()

# Aplicar uma camada de nuvens
# ---------------------
# Passa ao material do grupo as 3 tonalidades, o desfoque e a luz do cenário (a mesma do sol aprovado).
func _aplicar_camada(no: FundoVeraoCamadaNuvens, corpo: Color, sombra: Color, luz: Color, desfoque: float, opacidade: float, velocidade: Vector2, parallax: float, influencia: float) -> void:

	var k: float = _tela.y / maxf(tamanho_de_referencia.y, 1.0)
	no.tela = _tela
	no.referencia = tamanho_de_referencia
	no.parallax = parallax
	no.velocidade = velocidade
	no.direcao = nuvens_direcao
	no.animado = animado
	var mat: ShaderMaterial = no.material as ShaderMaterial
	mat.set_shader_parameter("cor_corpo", corpo)
	mat.set_shader_parameter("cor_sombra", sombra)
	mat.set_shader_parameter("cor_luz", luz)
	mat.set_shader_parameter("desfoque_px", desfoque * k)
	mat.set_shader_parameter("opacidade", opacidade)
	mat.set_shader_parameter("influencia_camada", influencia)
	mat.set_shader_parameter("sol_uv", luz_posicao)
	mat.set_shader_parameter("tela", _tela)
	mat.set_shader_parameter("luz_cor", luz_cor_halo)
	mat.set_shader_parameter("luz_forca", luz_intensidade / 1.6)
	mat.set_shader_parameter("influencia_luz", nuvens_influencia_da_luz)
	mat.set_shader_parameter("calor_luz", nuvens_calor_da_luz)
	mat.set_shader_parameter("integracao", nuvens_integracao_com_o_brilho)
	mat.set_shader_parameter("borda_luz", nuvens_brilho_nas_bordas)
	mat.set_shader_parameter("raio_integracao", nuvens_raio_de_integracao)

	for filho in no.get_children():

		if filho is NuvemVerao:

			(filho as NuvemVerao)._atualizar()

# Acoplar as nuvens frontais
# ---------------------
# As frontais precisam ficar ACIMA da personagem. A personagem vive no canvas do mundo (z_index), e uma CanvasLayer negativa
# nunca passaria por cima dela; por isso, por padrão, o grupo frontal fica no próprio canvas do mundo, com z_index alto, preso
# à tela (segue a câmera). Alternativa: uma CanvasLayer própria acima do mundo (modo "Camada de tela").
func _acoplar_frontais() -> void:

	_frontais.z_index = frontais_z_index

	if Engine.is_editor_hint():

		_frontais.top_level = true
		_frontais.global_transform = Transform2D.IDENTITY
		return

	if _modo_frontais != frontais_onde_ficam:

		_modo_frontais = frontais_onde_ficam
		_frontais_no_mundo = frontais_onde_ficam == 0

		if _frontais_no_mundo:

			if _frontais.get_parent() != self:

				_frontais.get_parent().remove_child(_frontais)
				add_child(_frontais)

			_frontais.top_level = true

		else:

			if _camada_frontal == null:

				_camada_frontal = CanvasLayer.new()
				_camada_frontal.name = "CamadaFrontal"
				add_child(_camada_frontal)

			if _frontais.get_parent() != _camada_frontal:

				_frontais.get_parent().remove_child(_frontais)
				_camada_frontal.add_child(_frontais)

			_frontais.top_level = false
			_frontais.transform = Transform2D.IDENTITY

	if _camada_frontal != null:

		_camada_frontal.layer = frontais_camada_canvas

# Atualizar a cada quadro
# ---------------------
# Detecta mudança de resolução e mantém as frontais coladas na tela (modo "No mundo").
func _process(_delta: float) -> void:

	if not _pronto:

		return

	if _tamanho_tela() != _tela:

		_sujo()

	if _frontais_no_mundo and not Engine.is_editor_hint():

		_frontais.global_transform = get_viewport().get_canvas_transform().affine_inverse()

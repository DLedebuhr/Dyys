@tool
class_name JanelaLuz
extends Node2D
## Janela com luz entrando, para o corredor do tutorial. Origem do nó = CENTRO DA BASE da abertura da janela.
##
## Camadas (de trás para frente): Vidro luminoso -> ArteJanela (a SUA arte, com fundo transparente) ->
## Brilhos (estrelinhas no vidro) -> Feixe de luz inclinado -> Motas de poeira.
## O jogo é 2D sem profundidade: o chão é uma linha (distancia_ate_o_chao) e o feixe termina nela com um brilho.
##
## Tudo se vê e se ajusta direto no editor (o nó é @tool). Para usar a sua arte: arraste a textura para
## "Textura" do nó ArteJanela e alinhe a abertura (transparente) da arte com o vidro; depois desligue
## "desenhar_divisorias" (as divisórias de teste ficam por conta da sua arte).
@export_group("Janela")
## Largura e altura da ABERTURA do vidro (px). O topo é um arco semicircular.
@export_range(60.0, 1200.0, 1.0) var largura: float = 300.0:
	set(v):
		largura = v
		_aplicar()
@export_range(120.0, 2000.0, 1.0) var altura: float = 650.0:
	set(v):
		altura = v
		_aplicar()
@export var desenhar_divisorias: bool = true:
	set(v):
		desenhar_divisorias = v
		_aplicar()
@export_range(1, 8, 1) var colunas: int = 4:
	set(v):
		colunas = v
		_aplicar()
@export_range(1.0, 30.0, 0.5) var espessura_barra: float = 6.0:
	set(v):
		espessura_barra = v
		_aplicar()
@export_group("Feixe de luz")
## Inclinação do feixe em graus a partir da vertical.
@export_range(0.0, 70.0, 0.5) var angulo_graus: float = 26.0:
	set(v):
		angulo_graus = v
		_aplicar()
## +1 = a luz cai para a direita, -1 = para a esquerda.
@export_range(-1, 1, 2) var lado: int = 1:
	set(v):
		lado = v
		_aplicar()
## Distância (px) da base da janela até a linha do chão.
@export_range(20.0, 1500.0, 1.0) var distancia_ate_o_chao: float = 260.0:
	set(v):
		distancia_ate_o_chao = v
		_aplicar()
## O feixe começa este tanto (px) acima da base, sobre o vidro, para sair "de dentro" da janela.
@export_range(0.0, 600.0, 1.0) var recuo_inicio: float = 140.0:
	set(v):
		recuo_inicio = v
		_aplicar()
@export_range(0.0, 2.0, 0.01) var intensidade: float = 0.55:
	set(v):
		intensidade = v
		_aplicar()
## Quanto a intensidade "respira" (nuvens passando).
@export_range(0.0, 0.6, 0.01) var respiracao: float = 0.12
@export_range(0.0, 1.0, 0.01) var forca_sombra_caixilhos: float = 0.7:
	set(v):
		forca_sombra_caixilhos = v
		_aplicar()
@export_range(0.0, 2.0, 0.01) var brilho_no_chao: float = 0.9:
	set(v):
		brilho_no_chao = v
		_aplicar()
@export_group("Cor e movimento")
## Cores da luz ao longo da janela (vitral suave). Vazio = paleta pastel padrão.
@export var paleta: GradientTexture1D:
	set(v):
		paleta = v
		_aplicar()
@export_range(0.0, 1.0, 0.01) var saturacao_vidro: float = 0.75:
	set(v):
		saturacao_vidro = v
		_aplicar()
@export_range(0.0, 1.0, 0.01) var saturacao_feixe: float = 0.45:
	set(v):
		saturacao_feixe = v
		_aplicar()
@export_range(0.0, 3.0, 0.01) var velocidade_animacao: float = 1.0:
	set(v):
		velocidade_animacao = v
		_aplicar()
@export_range(0.0, 2.0, 0.01) var intensidade_vidro: float = 1.0:
	set(v):
		intensidade_vidro = v
		_aplicar()
@export_range(0.0, 1.0, 0.01) var brilho_externo: float = 0.35:
	set(v):
		brilho_externo = v
		_aplicar()
@export_group("Poeira e brilhos")
@export_range(0, 120, 1) var quantidade_motas: int = 30
@export var mostrar_brilhos_no_vidro: bool = true
## Posição das estrelinhas no vidro (fração da largura, fração da altura).
@export var posicoes_brilhos: PackedVector2Array = PackedVector2Array([Vector2(0.23, 0.445), Vector2(0.74, 0.445), Vector2(0.23, 0.80), Vector2(0.74, 0.80)])
@export_range(10.0, 200.0, 1.0) var tamanho_brilho: float = 56.0
@export_group("Camadas")
## true = o feixe fica na frente de Ophelia (ela é banhada pela luz ao passar).
@export var feixe_na_frente_do_jogador: bool = true:
	set(v):
		feixe_na_frente_do_jogador = v
		_aplicar()
@export var z_feixe_na_frente: int = 3
@export var z_feixe_atras: int = -1

const PALETA_PADRAO: Array[Color] = [
	Color(1.00, 0.93, 0.80), Color(0.86, 0.80, 1.00), Color(0.78, 1.00, 0.90),
	Color(1.00, 0.82, 0.90), Color(1.00, 0.93, 0.80),
]
const MARGEM: float = 200.0

var _t: float = 0.0

# Preparar o nó
# ---------------------
# Garante a paleta padrão e aplica os parâmetros.
func _ready() -> void:

	if paleta == null:

		paleta = _criar_paleta_padrao()

	_aplicar()

# Criar paleta padrão
# ---------------------
# Pastéis suaves (creme, lilás, menta, rosa) que combinam com o resto do jogo.
func _criar_paleta_padrao() -> GradientTexture1D:

	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray(PALETA_PADRAO)
	var tex := GradientTexture1D.new()
	tex.gradient = g
	tex.width = 256
	return tex

# Intensidade que respira
# ---------------------
# Pequena variação lenta, como nuvens passando na frente do sol.
func _process(delta: float) -> void:

	_t += delta
	var feixe := get_node_or_null("Feixe") as ColorRect

	if feixe != null and feixe.material is ShaderMaterial:

		var vida: float = 1.0 + respiracao * (0.6 * sin(_t * 0.45) + 0.4 * sin(_t * 1.13 + 1.7))
		(feixe.material as ShaderMaterial).set_shader_parameter("intensidade", intensidade * vida)

# Aplicar parâmetros
# ---------------------
# Posiciona as camadas e envia os valores aos shaders.
func _aplicar() -> void:

	if not is_inside_tree():

		return

	var pal: GradientTexture1D = paleta if paleta != null else _criar_paleta_padrao()
	var incl: float = tan(deg_to_rad(angulo_graus)) * float(lado)
	var vidro := get_node_or_null("Vidro") as ColorRect
	var feixe := get_node_or_null("Feixe") as ColorRect

	if vidro != null:

		vidro.position = Vector2(-largura * 0.5 - MARGEM, -altura - MARGEM)
		vidro.size = Vector2(largura + MARGEM * 2.0, altura + MARGEM * 2.0)

		if vidro.material is ShaderMaterial:

			var m := vidro.material as ShaderMaterial
			m.set_shader_parameter("largura", largura)
			m.set_shader_parameter("altura", altura)
			m.set_shader_parameter("margem", MARGEM)
			m.set_shader_parameter("paleta", pal)
			m.set_shader_parameter("intensidade", intensidade_vidro)
			m.set_shader_parameter("saturacao", saturacao_vidro)
			m.set_shader_parameter("velocidade", velocidade_animacao)
			m.set_shader_parameter("brilho_externo", brilho_externo)
			m.set_shader_parameter("desenhar_divisorias", desenhar_divisorias)
			m.set_shader_parameter("colunas", colunas)
			m.set_shader_parameter("espessura_barra", espessura_barra)

	if feixe != null:

		var extensao: float = incl * (distancia_ate_o_chao + recuo_inicio)
		var pad: float = 90.0
		var x0: float = minf(-largura * 0.5, -largura * 0.5 + extensao) - pad
		var x1: float = maxf(largura * 0.5, largura * 0.5 + extensao) + pad
		feixe.position = Vector2(x0, -recuo_inicio)
		feixe.size = Vector2(x1 - x0, distancia_ate_o_chao + recuo_inicio + 24.0)
		feixe.z_index = z_feixe_na_frente if feixe_na_frente_do_jogador else z_feixe_atras

		if feixe.material is ShaderMaterial:

			var f := feixe.material as ShaderMaterial
			f.set_shader_parameter("largura", largura)
			f.set_shader_parameter("recuo", recuo_inicio)
			f.set_shader_parameter("inclinacao", incl)
			f.set_shader_parameter("chao", distancia_ate_o_chao)
			f.set_shader_parameter("origem", feixe.position)
			f.set_shader_parameter("paleta", pal)
			f.set_shader_parameter("saturacao", saturacao_feixe)
			f.set_shader_parameter("velocidade", velocidade_animacao)
			f.set_shader_parameter("colunas", colunas)
			f.set_shader_parameter("sombra_barra", espessura_barra)
			f.set_shader_parameter("forca_sombra", forca_sombra_caixilhos)
			f.set_shader_parameter("brilho_chao", brilho_no_chao)

	for nome in ["Brilhos", "Motas"]:

		var camada := get_node_or_null(nome) as Node2D

		if camada != null:

			camada.z_index = z_feixe_na_frente if (nome == "Motas" and feixe_na_frente_do_jogador) else (0 if nome == "Brilhos" else z_feixe_atras)
			camada.queue_redraw()

# Inclinação (tan)
# ---------------------
# Usada pelas camadas de poeira.
func inclinacao() -> float:

	return tan(deg_to_rad(angulo_graus)) * float(lado)

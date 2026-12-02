@tool
class_name NuvemVerao
extends Node2D
## UMA nuvem do fundo de verão. É um nó comum: duplique (Ctrl+D), mova, escale (o tamanho é a Escala do nó), espelhe,
## mude de modelo ou de cores, sem tocar em script. Fica dentro de um dos 4 grupos de nuvens do fundo (distantes,
## intermediárias, próximas, frontais), que dão a ela o material (desfoque, 3 tonalidades, luz) e o movimento.
##
## Posição e escala são em "pixels de projeto" (tamanho de referência do fundo, 1920x1080 por padrão): em jogo a nuvem
## acompanha qualquer resolução e proporção. No editor você vê exatamente a composição.
## Opacidade = Modulate (alfa) deste nó; visibilidade = Visible; profundidade = ordem na lista e o grupo em que está.
enum Modelo { LARGA, MEDIA_BAIXA, COMPRIDA, MEDIA, PEQUENA_ALTA, PEQUENA_COMPACTA }

@export var modelo: Modelo = Modelo.LARGA:
	set(v):
		modelo = v
		_atualizar()
## Inverte o desenho na horizontal (variedade sem criar outro modelo).
@export var espelhar: bool = false:
	set(v):
		espelhar = v
		_atualizar()
@export_group("Cores próprias (opcional)")
## Ligado: esta nuvem usa as 3 cores abaixo em vez das do grupo dela. Útil para nuvens de destaque.
@export var usar_cores_proprias: bool = false:
	set(v):
		usar_cores_proprias = v
		_atualizar()
@export var cor_corpo: Color = Color("FFF0D3"):
	set(v):
		cor_corpo = v
		_atualizar()
@export var cor_sombra: Color = Color("F09E99"):
	set(v):
		cor_sombra = v
		_atualizar()
@export var cor_luz: Color = Color("FFFFFF"):
	set(v):
		cor_luz = v
		_atualizar()
@export_group("Ajustes desta nuvem")
## Desfoque somado ao do grupo (px de tela). Negativo = mais nítida (até o limite de 0).
@export_range(-40.0, 80.0, 0.5) var desfoque_extra: float = 0.0:
	set(v):
		desfoque_extra = v
		_atualizar()
## Multiplicador da influência da luz (0 = ignora o sol; 1 = igual ao grupo).
@export_range(0.0, 1.5, 0.01) var influencia_da_luz: float = 1.0:
	set(v):
		influencia_da_luz = v
		_atualizar()
## Multiplicadores do movimento: 1 = igual ao grupo. 0 deixa a nuvem parada / sem parallax.
@export_range(0.0, 3.0, 0.05) var velocidade_extra: float = 1.0
@export_range(0.0, 3.0, 0.05) var parallax_extra: float = 1.0

var _pos_base: Vector2
var _escala_base: Vector2
var _pronto: bool = false

# Preparar o nó
# ---------------------
# Usa o material do grupo (use_parent_material) e a máscara do modelo; guarda posição e escala de projeto.
func _ready() -> void:

	use_parent_material = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pos_base = position
	_escala_base = scale
	_pronto = true
	set_notify_transform(true)
	_atualizar()

# Máscara do modelo
# ---------------------
# Textura (só leitura, compartilhada) do modelo escolhido.
func _mascara() -> ImageTexture:

	return FundoVeraoMascaras.obter(int(modelo))

# Atualizar
# ---------------------
# Reenvia ao shader os ajustes desta nuvem e redesenha.
func _atualizar() -> void:

	if not is_inside_tree() or not _pronto:

		return

	var ativa: float = 1.0 if usar_cores_proprias else 0.0
	set_instance_shader_parameter("ov_corpo", Color(cor_corpo.r, cor_corpo.g, cor_corpo.b, ativa))
	set_instance_shader_parameter("ov_sombra", Color(cor_sombra.r, cor_sombra.g, cor_sombra.b, ativa))
	set_instance_shader_parameter("ov_luz", Color(cor_luz.r, cor_luz.g, cor_luz.b, ativa))
	set_instance_shader_parameter("inst_desfoque", desfoque_extra)
	set_instance_shader_parameter("inst_influencia", influencia_da_luz)
	set_instance_shader_parameter("inst_escala", maxf(absf(scale.x), 0.0001))
	queue_redraw()

# Aviso de transformação
# ---------------------
# Se a escala mudar (no editor ou em jogo), o desfoque precisa saber o novo tamanho em pixels de tela.
func _notification(quando: int) -> void:

	if quando == NOTIFICATION_TRANSFORM_CHANGED and _pronto:

		set_instance_shader_parameter("inst_escala", maxf(absf(scale.x), 0.0001))

# Desenhar
# ---------------------
# Um retângulo com a máscara do modelo; toda a aparência vem do shader do grupo.
func _draw() -> void:

	var tex: ImageTexture = _mascara()
	var tam: Vector2 = tex.get_size()
	draw_texture_rect(tex, Rect2(-tam * 0.5, tam), false)

	# Só no editor: moldura fina para você enxergar e achar a nuvem (não aparece em jogo)
	if Engine.is_editor_hint():

		draw_rect(Rect2(-tam * 0.5 + Vector2(FundoVeraoMascaras.MARGEM, FundoVeraoMascaras.MARGEM), tam - Vector2(FundoVeraoMascaras.MARGEM, FundoVeraoMascaras.MARGEM) * 2.0), Color(1, 1, 1, 0.18), false, 2.0)

# Movimento (só em jogo)
# ---------------------
# Posição na tela = posição de projeto escalada para a resolução real + deriva própria - câmera x parallax, com
# laço horizontal sempre FORA da tela. O parallax vertical é comprimido (tanh) para a nuvem não fugir da composição.
func atualizar_movimento(camada: FundoVeraoCamadaNuvens) -> void:

	var fator: Vector2 = camada.tela / camada.referencia
	var k: float = fator.y
	var esc: Vector2 = Vector2(_escala_base.x * (-1.0 if espelhar else 1.0), _escala_base.y) * k
	scale = esc
	var tam: Vector2 = _mascara().get_size()
	var meia: float = tam.x * absf(esc.x) * 0.5 + 120.0
	var periodo: float = camada.tela.x + 2.0 * meia
	var base_x: float = _pos_base.x * fator.x
	var vel: float = lerpf(camada.velocidade.x, camada.velocidade.y, float(absi(hash(name)) % 1000) / 999.0) * velocidade_extra * camada.direcao
	var par: float = camada.parallax * parallax_extra
	var x: float = fposmod(base_x + vel * camada.tempo - camada.deslocamento_camera.x * par + meia, periodo) - meia
	var amp: float = 120.0
	var dy: float = amp * tanh((-camada.deslocamento_camera.y * par * 0.6) / amp)
	var bob: float = 4.0 * sin(camada.tempo * 0.2 + float(absi(hash(name)) % 628) * 0.01)
	position = Vector2(x, _pos_base.y * fator.y + dy + bob * k)

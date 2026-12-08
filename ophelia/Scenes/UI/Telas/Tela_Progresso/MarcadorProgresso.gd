@tool
extends TextureButton
## Cada marcador é uma instância editável: posição, tamanho e 3 ícones independentes.

enum Estado { PENDENTE, ATUAL, CONCLUIDO }

@export_group("Identificação")
@export_range(0, 5, 1) var indice_etapa: int = 0

@export_group("Ícones por estado")
@export var icone_pendente: Texture2D = preload("res://Assets/Textures/UI/Tela_Progresso/IconeMarcoPendente.svg"):
	set(valor):
		icone_pendente = valor
		_aplicar_textura()
@export var icone_atual: Texture2D = preload("res://Assets/Textures/UI/Tela_Progresso/IconeOphelia.svg"):
	set(valor):
		icone_atual = valor
		_aplicar_textura()
@export var icone_concluido: Texture2D = preload("res://Assets/Textures/UI/Tela_Progresso/IconeMarcoConcluido.svg"):
	set(valor):
		icone_concluido = valor
		_aplicar_textura()

@export_group("Prévia no editor")
@export var estado_previa: Estado = Estado.PENDENTE:
	set(valor):
		estado_previa = valor
		if Engine.is_editor_hint():
			_aplicar_textura()

var _estado: Estado = Estado.PENDENTE

func _ready() -> void:
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	focus_mode = Control.FOCUS_NONE
	if Engine.is_editor_hint():
		_estado = estado_previa
	_aplicar_textura()

func definir_estado(novo_estado: Estado) -> void:
	if Engine.is_editor_hint():
		return
	_estado = novo_estado
	_aplicar_textura()

func _aplicar_textura() -> void:
	if not is_inside_tree():
		return
	var tex: Texture2D = icone_pendente
	match _estado:
		Estado.ATUAL:
			tex = icone_atual
		Estado.CONCLUIDO:
			tex = icone_concluido
		_:
			tex = icone_pendente
	texture_normal = tex
	texture_hover = tex
	texture_pressed = tex
	texture_disabled = tex

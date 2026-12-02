@tool
class_name AreaRevelarTextura
extends Area2D
## Revela uma imagem quando Ophelia entra na area e esconde ao sair.
## Cada instancia controla separadamente a area, a imagem e a transicao.

@export_group("Area de ativacao")
@export var area_tamanho: Vector2 = Vector2(400.0, 250.0):
	set(valor):
		area_tamanho = Vector2(maxf(valor.x, 1.0), maxf(valor.y, 1.0))
		_atualizar_editor()

@export var area_deslocamento: Vector2 = Vector2.ZERO:
	set(valor):
		area_deslocamento = valor
		_atualizar_editor()

@export var grupo_jogador: StringName = &"jogador"
@export var ativada: bool = true

@export_group("Imagem")
## Imagem mostrada sobre o mundo, na posicao deste objeto + deslocamento.
@export var textura: Texture2D:
	set(valor):
		textura = valor
		_atualizar_editor()

@export var imagem_deslocamento: Vector2 = Vector2.ZERO:
	set(valor):
		imagem_deslocamento = valor
		_atualizar_editor()

## Tamanho final em pixels do mundo. Se (0, 0), usa o tamanho original da textura.
@export var imagem_tamanho: Vector2 = Vector2.ZERO:
	set(valor):
		imagem_tamanho = valor
		_atualizar_editor()

@export var imagem_centralizada: bool = true:
	set(valor):
		imagem_centralizada = valor
		_atualizar_editor()

@export_range(-100, 100, 1) var imagem_z_index: int = 3:
	set(valor):
		imagem_z_index = valor
		_atualizar_editor()

@export var imagem_cor: Color = Color.WHITE:
	set(valor):
		imagem_cor = valor
		_atualizar_editor()

@export_group("Aparecer e desaparecer")
@export_range(0.0, 5.0, 0.05) var tempo_aparecer: float = 0.6
@export_range(0.0, 5.0, 0.05) var tempo_desaparecer: float = 0.6
@export var transicao: Tween.TransitionType = Tween.TRANS_SINE
@export var suavizacao: Tween.EaseType = Tween.EASE_IN_OUT

@export_group("Visualizacao no editor")
## So afeta o editor, para permitir posicionar a imagem antes de jogar.
@export var mostrar_imagem_no_editor: bool = true:
	set(valor):
		mostrar_imagem_no_editor = valor
		_atualizar_editor()

@onready var _colisao: CollisionShape2D = $Area
@onready var _imagem: Sprite2D = $Imagem
var _animacao: Tween
var _corpos_presentes: Array[Node2D] = []

func _ready() -> void:
	_atualizar_editor()
	if Engine.is_editor_hint():
		return
	monitoring = ativada
	_imagem.modulate.a = 0.0
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)
	# Tambem funciona se a cena for adicionada com Ophelia ja dentro.
	call_deferred("_sincronizar_sobreposicoes")

func _atualizar_editor() -> void:
	if not is_inside_tree():
		return
	var colisao: CollisionShape2D = get_node_or_null("Area") as CollisionShape2D
	var imagem: Sprite2D = get_node_or_null("Imagem") as Sprite2D
	if colisao != null:
		colisao.position = area_deslocamento
		var retangulo: RectangleShape2D = colisao.shape as RectangleShape2D
		if retangulo != null:
			# O recurso pertence a esta instancia de cena (resource_local_to_scene).
			retangulo.size = area_tamanho
	if imagem != null:
		imagem.texture = textura
		imagem.position = imagem_deslocamento
		imagem.centered = imagem_centralizada
		imagem.z_index = imagem_z_index
		imagem.modulate = imagem_cor
		if textura != null and imagem_tamanho.x > 0.0 and imagem_tamanho.y > 0.0:
			var tamanho_original: Vector2 = textura.get_size()
			imagem.scale = Vector2(imagem_tamanho.x / maxf(tamanho_original.x, 1.0), imagem_tamanho.y / maxf(tamanho_original.y, 1.0))
		else:
			imagem.scale = Vector2.ONE
		if Engine.is_editor_hint():
			imagem.visible = mostrar_imagem_no_editor
		else:
			# Nao restaurar alpha durante o jogo: so o fade controla visibilidade.
			imagem.modulate.a = 0.0

func _jogador_valido(corpo: Node2D) -> bool:
	return is_instance_valid(corpo) and corpo.is_in_group(grupo_jogador)

func _entrou(corpo: Node2D) -> void:
	if not ativada or not _jogador_valido(corpo):
		return
	if not _corpos_presentes.has(corpo):
		_corpos_presentes.append(corpo)
	_animar(1.0, tempo_aparecer)

func _saiu(corpo: Node2D) -> void:
	_corpos_presentes.erase(corpo)
	if _corpos_presentes.is_empty():
		_animar(0.0, tempo_desaparecer)

func _sincronizar_sobreposicoes() -> void:
	if not is_inside_tree() or not monitoring:
		return
	for corpo in get_overlapping_bodies():
		if corpo is Node2D:
			_entrou(corpo)

func _animar(alpha_alvo: float, duracao: float) -> void:
	if _animacao != null and _animacao.is_running():
		_animacao.kill()
	if _imagem == null:
		return
	if duracao <= 0.0:
		_imagem.modulate.a = imagem_cor.a * alpha_alvo
		return
	_animacao = create_tween()
	_animacao.set_trans(transicao).set_ease(suavizacao)
	_animacao.tween_property(_imagem, "modulate:a", imagem_cor.a * alpha_alvo, duracao)

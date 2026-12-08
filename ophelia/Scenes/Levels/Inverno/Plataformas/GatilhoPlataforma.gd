@tool
extends Area2D
## O gatilho e independente por estacao (sem class_name global).

enum Acao { ATIVAR, RETORNAR }
@export_group("Gatilho")
@export var plataforma: NodePath
@export var acao: Acao = Acao.ATIVAR
@export var disparo_unico: bool = false
@export var somente_personagem: bool = true
@export_group("Dimensões")
@export var tamanho: Vector2 = Vector2(120, 120)
@export var cor: Color = Color(0.9, 0.8, 0.2, 0.14)
@export_group("Colisão")
@export_flags_2d_physics var mascara_corpos: int = 3
var _usado: bool = false
var _tamanho_editor: Vector2 = Vector2.ZERO

func _ready() -> void:
	if Engine.is_editor_hint():
		_tamanho_editor = tamanho
		_atualizar_forma()
		queue_redraw()
		return
	collision_mask = mascara_corpos
	_atualizar_forma()
	body_entered.connect(_ao_entrar)

func _atualizar_forma() -> void:
	var r: RectangleShape2D = RectangleShape2D.new()
	r.size = tamanho
	$Colisao.shape = r

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-tamanho * 0.5, tamanho), cor)
		draw_rect(Rect2(-tamanho * 0.5, tamanho), cor.darkened(0.45), false, 2)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and _tamanho_editor != tamanho:
		_tamanho_editor = tamanho
		_atualizar_forma()
		queue_redraw()

func _ao_entrar(corpo: Node2D) -> void:
	if _usado and disparo_unico:
		return
	if somente_personagem and not (corpo is CharacterBody2D and (corpo.is_in_group("ophelia") or corpo.is_in_group("jogador") or corpo.is_in_group("personagem_teste") or corpo.has_node("Vitalidade"))):
		return
	var alvo: Node = get_node_or_null(plataforma)
	if alvo == null:
		push_warning("Gatilho: selecione uma plataforma válida no Inspector.")
		return
	if acao == Acao.ATIVAR and alvo.has_method("ativar"):
		alvo.call("ativar")
	elif acao == Acao.RETORNAR and alvo.has_method("retornar"):
		alvo.call("retornar")
	else:
		return
	_usado = true

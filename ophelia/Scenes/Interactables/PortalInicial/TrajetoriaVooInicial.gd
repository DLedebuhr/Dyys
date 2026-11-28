@tool
extends Node2D
## Caminho cinematográfico independente. NÃO faz parte do PortalInicial.gd.
## Ajuste os Marker2D; o portal só reage quando a Ophelia entra na sua área.

signal voo_iniciado
signal pousou
signal chegada_concluida

@export_group("Ativação")
@export var iniciar_automaticamente: bool = true
@export var jogador: Node2D
@export var grupo_jogador: StringName = &"jogador"
@export var desenhar_trajetoria_no_editor: bool = true

@export_group("Tempos")
@export var duracao_voo: float = 5.0
@export var pausa_pouso: float = 0.45
@export var duracao_passos: float = 1.05

@export_group("Animações")
@export var animacao_voo: StringName = &"Voo"
@export var animacao_pular_alternativa: StringName = &"Pular"
@export var animacao_andar: StringName = &"Andar"
@export var animacao_parada: StringName = &"Parado"

@onready var inicio: Marker2D = $PontosVoo/Inicio
@onready var volta_um: Marker2D = $PontosVoo/VoltaUm
@onready var volta_dois: Marker2D = $PontosVoo/VoltaDois
@onready var pouso: Marker2D = $PontosVoo/Pouso
@onready var fim_passos: Marker2D = $PontosVoo/FimPassos

var _personagem: Node2D
var _sprite: AnimatedSprite2D
var _asas: Node2D
var _curva: Curve2D = Curve2D.new()
var _em_voo: bool = false
var _fisica_original: bool = true
var _input_original: bool = true
var _comprimento_curva: float = 0.0


func _ready() -> void:
	_atualizar_curva()
	if Engine.is_editor_hint():
		set_process(true)
		return
	set_process(false)
	if iniciar_automaticamente:
		call_deferred("iniciar_voo")


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and desenhar_trajetoria_no_editor:
		_atualizar_curva()
		queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint() or not desenhar_trajetoria_no_editor:
		return
	if _curva.point_count < 2:
		return
	draw_polyline(_curva.get_baked_points(), Color(0.88, 0.96, 1.0, 0.7), 4.0, true)


func iniciar_voo() -> void:
	if Engine.is_editor_hint() or _em_voo:
		return
	_personagem = jogador if is_instance_valid(jogador) else get_tree().get_first_node_in_group(grupo_jogador) as Node2D
	if _personagem == null:
		push_warning("TrajetoriaVooInicial: Ophelia não encontrada. Use o campo Jogador ou o grupo jogador.")
		return
	_em_voo = true
	_personagem.set_meta("voo_inicial_em_andamento", true)
	_fisica_original = _personagem.is_physics_processing()
	_input_original = _personagem.is_processing_unhandled_input()
	_personagem.set_physics_process(false)
	_personagem.set_process_unhandled_input(false)
	if _personagem is CharacterBody2D:
		(_personagem as CharacterBody2D).velocity = Vector2.ZERO
	_sprite = _personagem.find_child("SpritePersonagem", true, false) as AnimatedSprite2D
	_asas = _personagem.find_child("Asas", true, false) as Node2D
	if _asas != null and _asas.has_method("definir_asas_cinematica"):
		_asas.call("definir_asas_cinematica", true)
	_atualizar_curva()
	_personagem.global_position = to_global(inicio.position)
	_tocar_pose(animacao_voo, animacao_pular_alternativa)
	voo_iniciado.emit()

	_comprimento_curva = _curva.get_baked_length()
	var curva_tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	curva_tween.tween_method(_atualizar_posicao_voo, 0.0, 1.0, maxf(0.1, duracao_voo))
	await curva_tween.finished
	_personagem.global_position = pouso.global_position
	_tocar_pose(animacao_parada, animacao_parada)
	pousou.emit()
	await get_tree().create_timer(pausa_pouso).timeout

	_tocar_pose(animacao_andar, animacao_parada)
	var passos: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	passos.tween_property(_personagem, "global_position", fim_passos.global_position, maxf(0.1, duracao_passos))
	await passos.finished
	_tocar_pose(animacao_parada, animacao_parada)
	_personagem.set_physics_process(_fisica_original)
	_personagem.set_process_unhandled_input(_input_original)
	_personagem.set_meta("voo_inicial_em_andamento", false)
	_em_voo = false
	chegada_concluida.emit()


func _atualizar_posicao_voo(progresso: float) -> void:
	var ponto_local: Vector2 = _curva.sample_baked(_comprimento_curva * progresso, true)
	_personagem.global_position = to_global(ponto_local)


func _tocar_pose(nome: StringName, alternativa: StringName) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var sufixo: String = "Chapeu" if bool(_personagem.get("usando_chapeu")) else "Base"
	var primeira: StringName = StringName(String(nome) + sufixo)
	var segunda: StringName = StringName(String(alternativa) + sufixo)
	if _sprite.sprite_frames.has_animation(primeira):
		_sprite.play(primeira)
	elif _sprite.sprite_frames.has_animation(segunda):
		_sprite.play(segunda)


func _atualizar_curva() -> void:
	if inicio == null or volta_um == null or volta_dois == null or pouso == null:
		return
	_curva = Curve2D.new()
	# Três arcos largos e uma volta antes do pouso, inspirados na linha de referência.
	_curva.add_point(inicio.position, Vector2.ZERO, Vector2(350.0, 120.0))
	_curva.add_point(volta_um.position, Vector2(-260.0, 130.0), Vector2(260.0, -260.0))
	_curva.add_point(volta_dois.position, Vector2(-110.0, -200.0), Vector2(220.0, 270.0))
	_curva.add_point(pouso.position, Vector2(-190.0, -210.0), Vector2.ZERO)
	_curva.bake_interval = 6.0

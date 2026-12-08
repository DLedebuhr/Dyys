@tool
extends Node2D
## A plataforma foge quando Ophelia se aproxima.
## O corpo e StaticBody2D (nao AnimatableBody2D): nao transfere
## velocidade de plataforma ao personagem como transportador.
## O Marker2D fica estacionario; so o corpo visual/fisico se move.

signal ativada()
signal chegou()
signal retornou()

@export_group("Gatilho")
@export var ativar_ao_aproximar: bool = true
@export var grupo_jogador: StringName = &"jogador"
@export_range(0.1, 20.0, 0.1) var atraso_antes_de_fugir: float = 0.12

@export_group("Deslocamento")
@export_range(10.0, 1800.0, 10.0) var velocidade: float = 450.0
@export_range(0.0, 2.0, 0.05) var tempo_aceleracao: float = 0.20
@export var retornar_automaticamente: bool = false
@export_range(0.0, 30.0, 0.1) var esperar_no_destino: float = 2.0

@export_group("Visualizacao no editor")
@export var desenhar_linha_no_editor: bool = true:
	set(valor):
		desenhar_linha_no_editor = valor
		queue_redraw()

@onready var _corpo: StaticBody2D = $Corpo
@onready var _sensor: Area2D = $SensorProximidade
@onready var _destino: Marker2D = $Destino

var _inicio: Vector2 = Vector2.ZERO
var _estado: int = 0 # 0 parada, 1 esperando ativacao, 2 indo, 3 no destino, 4 voltando
var _relogio: float = 0.0
var _progresso: float = 0.0
var _duracao: float = 1.0

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_inicio = _corpo.position
	_duracao = maxf(_inicio.distance_to(_destino.position) / maxf(velocidade, 1.0), 0.01)
	_sensor.body_entered.connect(_ao_entrar)
	if ativar_ao_aproximar:
		for corpo in _sensor.get_overlapping_bodies():
			_ao_entrar(corpo)

func _draw() -> void:
	if not Engine.is_editor_hint() or not desenhar_linha_no_editor:
		return
	if not has_node("Destino") or not has_node("Corpo"):
		return
	var origem: Vector2 = get_node("Corpo").position
	var fim: Vector2 = get_node("Destino").position
	draw_line(origem, fim, Color(0.5, 0.95, 1.0, 0.95), 3.0, true)
	draw_circle(fim, 11.0, Color(0.5, 0.95, 1.0, 0.9))
	draw_circle(origem, 7.0, Color(1.0, 0.78, 0.56, 0.95))

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		return
	match _estado:
		1:
			_relogio -= delta
			if _relogio <= 0.0:
				_estado = 2
				_progresso = 0.0
		2:
			_progresso = minf(_progresso + delta / _duracao, 1.0)
			_mover_para(_progresso)
			if _progresso >= 1.0:
				_estado = 3
				_relogio = esperar_no_destino
				chegou.emit()
		3:
			if retornar_automaticamente:
				_relogio -= delta
				if _relogio <= 0.0:
					_estado = 4
		4:
			_progresso = maxf(_progresso - delta / _duracao, 0.0)
			_mover_para(_progresso)
			if _progresso <= 0.0:
				_estado = 0
				retornou.emit()

func _mover_para(fracao: float) -> void:
	var u := clampf(fracao, 0.0, 1.0)
	# Pequena aceleracao e desaceleracao, sem movimento instantaneo.
	var suavizacao := clampf(tempo_aceleracao / maxf(_duracao, 0.01), 0.0, 0.45)
	var t := u
	if suavizacao > 0.0:
		var s := suavizacao
		if u < s:
			t = u * u / (2.0 * s * (1.0 - s))
		elif u > 1.0 - s:
			var restante := 1.0 - u
			t = 1.0 - restante * restante / (2.0 * s * (1.0 - s))
		else:
			t = (u - s * 0.5) / (1.0 - s)
	_corpo.position = _inicio.lerp(_destino.position, t)

func _ao_entrar(corpo: Node2D) -> void:
	if not Engine.is_editor_hint() and corpo.is_in_group(grupo_jogador):
		ativar()

func ativar() -> void:
	if _estado != 0:
		return
	_estado = 1
	_relogio = atraso_antes_de_fugir
	ativada.emit()

func reiniciar() -> void:
	if Engine.is_editor_hint():
		return
	_estado = 0
	_progresso = 0.0
	_corpo.position = _inicio

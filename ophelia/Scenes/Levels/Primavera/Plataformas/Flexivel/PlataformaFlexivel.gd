extends "res://Scenes/Levels/Primavera/Plataformas/Compartilhado/PlataformaComPecas.gd"
## A intensidade depende da velocidade vertical de aterrissagem.

@export_group("Flexão por impacto")
@export_range(0.0, 120.0, 0.5) var afundamento_maximo: float = 24.0
@export_range(0.0, 1500.0, 10.0) var impacto_leve: float = 90.0
@export_range(100.0, 3000.0, 10.0) var impacto_forte: float = 1000.0
@export_range(0.0, 1.0, 0.05) var proporcao_minima: float = 0.12
@export_range(0.05, 3.0, 0.05) var duracao_descida: float = 0.22
@export_range(0.05, 5.0, 0.05) var duracao_recuperacao: float = 0.8
@export_range(0.0, 1.0, 0.05) var forca_mola: float = 0.3

var _origem: Vector2
var _fase: int = 0
var _tempo: float = 0.0
var _afundamento_atual: float = 0.0
var _mola_atual: float = 0.0

func _ready() -> void:
	super._ready()
	_origem = position

func _ao_pousar(_corpo: CharacterBody2D, velocidade_vertical: float) -> void:
	if _fase != 0:
		return
	var faixa: float = maxf(1.0, impacto_forte - impacto_leve)
	var proporcao: float = clampf((velocidade_vertical - impacto_leve) / faixa, 0.0, 1.0)
	var intensidade: float = lerpf(proporcao_minima, 1.0, proporcao)
	_afundamento_atual = afundamento_maximo * intensidade
	_mola_atual = forca_mola * intensidade
	_fase = 1
	_tempo = 0.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _fase == 0:
		return
	_tempo += delta
	if _fase == 1:
		var t: float = minf(1.0, _tempo / maxf(0.01, duracao_descida))
		var suave: float = t * t * (3.0 - 2.0 * t)
		position = _origem + Vector2(0.0, _afundamento_atual * suave)
		if t >= 1.0:
			_fase = 2
			_tempo = 0.0
	else:
		var t: float = minf(1.0, _tempo / maxf(0.01, duracao_recuperacao))
		var envelope: float = (1.0 - t) * (1.0 - t)
		var oscilacao: float = sin(t * TAU * 1.75) * _mola_atual * _afundamento_atual * envelope
		position = _origem + Vector2(0.0, _afundamento_atual * envelope + oscilacao)
		if t >= 1.0:
			position = _origem
			_fase = 0

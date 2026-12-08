extends "res://Scenes/Levels/Primavera/Plataformas/Compartilhado/PlataformaComPecas.gd"
## Movimenta o AnimatableBody2D inteiro, levando artes e colisões junto.

signal ativada()
signal retornou()
signal chegou_ao_destino()

@export_group("Movimento")
@export var deslocamento: Vector2 = Vector2(250.0, 0.0)
@export_range(0.05, 30.0, 0.05) var duracao: float = 2.0
@export var iniciar_automaticamente: bool = true
@export var ir_e_voltar: bool = true
@export_range(0.0, 20.0, 0.05) var espera: float = 0.5

var _origem: Vector2 = Vector2.ZERO
var _progresso: float = 0.0
var _alvo: float = 0.0
var _pausa: float = 0.0
var _ligada: bool = false

func _ready() -> void:
	super._ready()
	_origem = position
	if iniciar_automaticamente:
		ativar()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _ligada:
		return
	if _pausa > 0.0:
		_pausa = maxf(0.0, _pausa - delta)
		return
	var anterior: float = _progresso
	_progresso = move_toward(_progresso, _alvo, delta / maxf(0.01, duracao))
	var suavizado: float = _progresso * _progresso * (3.0 - 2.0 * _progresso)
	position = _origem + deslocamento * suavizado
	if not is_equal_approx(anterior, _progresso) and is_equal_approx(_progresso, _alvo):
		_pausa = espera
		if _alvo > 0.5:
			chegou_ao_destino.emit()
			if ir_e_voltar:
				_alvo = 0.0
			else:
				_ligada = false
		else:
			retornou.emit()
			if ir_e_voltar:
				_alvo = 1.0
			else:
				_ligada = false

func ativar() -> void:
	_ligada = true
	_alvo = 1.0
	_pausa = 0.0
	ativada.emit()

func retornar() -> void:
	_ligada = true
	_alvo = 0.0
	_pausa = 0.0

extends "res://Scenes/Levels/Primavera/Plataformas/Compartilhado/PlataformaComPecas.gd"
## Quebra após o impacto; desenhos de fragmentos podem ser adicionados em Artes.

signal quebrou()
signal reconstruiu()

@export_group("Quebra")
@export_range(0.0, 20.0, 0.05) var atraso_para_quebrar: float = 0.65
@export var reconstruir_automaticamente: bool = true
@export_range(0.05, 30.0, 0.05) var tempo_para_reconstruir: float = 3.5
@export_range(0.0, 35.0, 0.5) var intensidade_tremor: float = 4.0

var _estado: int = 0
var _tempo: float = 0.0
var _posicao_arte: Vector2 = Vector2.ZERO

func _ready() -> void:
	super._ready()
	_posicao_arte = artes.position

func _ao_pousar(_corpo: CharacterBody2D, _velocidade_vertical: float) -> void:
	if _estado == 0:
		_estado = 1
		_tempo = atraso_para_quebrar

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _estado == 0:
		return
	_tempo -= delta
	if _estado == 1:
		if _tempo > 0.0:
			artes.position = _posicao_arte + Vector2(sin(_tempo * 76.0) * intensidade_tremor, 0.0)
		else:
			_quebrar()
	elif _tempo <= 0.0 and reconstruir_automaticamente:
		_tentar_reconstruir()

func _quebrar() -> void:
	_estado = 2
	_tempo = tempo_para_reconstruir
	artes.position = _posicao_arte
	artes.visible = false
	_ativar_poligonos(false)
	quebrou.emit()

func _tentar_reconstruir() -> void:
	if not _pode_restaurar_colisoes():
		_tempo = 0.15
		return
	_estado = 0
	artes.visible = true
	_ativar_poligonos(true)
	reconstruiu.emit()

func ativar() -> void:
	if _estado == 2:
		_tentar_reconstruir()

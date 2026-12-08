extends "res://Scenes/Levels/Primavera/Plataformas/Compartilhado/PlataformaComPecas.gd"
## Desaparece após pouso, podendo reaparecer sem prender a personagem.

signal desapareceu()
signal reapareceu()

@export_group("Temporária")
@export_range(0.05, 30.0, 0.05) var atraso_para_sumir: float = 1.5
@export_range(0.0, 1.0, 0.05) var transparencia_aviso: float = 0.45
@export var reaparecimento_automatico: bool = true
@export_range(0.05, 30.0, 0.05) var tempo_ausente: float = 3.0

var _estado: int = 0 # 0 normal, 1 avisando, 2 ausente
var _relogio: float = 0.0

func _ao_pousar(_corpo: CharacterBody2D, _velocidade_vertical: float) -> void:
	if _estado == 0:
		_estado = 1
		_relogio = atraso_para_sumir

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _estado == 0:
		return
	_relogio -= delta
	if _estado == 1:
		var restante: float = clampf(_relogio / maxf(0.01, atraso_para_sumir), 0.0, 1.0)
		artes.modulate.a = lerpf(transparencia_aviso, 1.0, restante)
		if _relogio <= 0.0:
			_sumir()
	elif _relogio <= 0.0 and reaparecimento_automatico:
		_tentar_reaparecer()

func _sumir() -> void:
	_estado = 2
	_relogio = tempo_ausente
	artes.visible = false
	_ativar_poligonos(false)
	desapareceu.emit()

func _tentar_reaparecer() -> void:
	if not _pode_restaurar_colisoes():
		_relogio = 0.15
		return
	_estado = 0
	artes.visible = true
	artes.modulate.a = 1.0
	_ativar_poligonos(true)
	reapareceu.emit()

func ativar() -> void:
	if _estado == 2:
		_tentar_reaparecer()

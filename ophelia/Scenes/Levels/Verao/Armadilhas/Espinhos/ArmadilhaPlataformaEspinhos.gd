extends StaticBody2D

signal espinhos_ativados()
signal espinhos_recolhidos()
signal atingiu(corpo: Node2D, dano: int)

const APLICADOR := preload("res://Scenes/Levels/Verao/Armadilhas/Compartilhado/AplicadorDanoArmadilhas.gd")

enum Estado { OCIOSO, ERGUENDO, ATIVO, RECOLHENDO }

@export_group("Tempos")
@export var atraso_ativacao: float = 0.08
@export var tempo_subida: float = 0.18
@export var tempo_ativo: float = 1.1
@export var tempo_descida: float = 0.18
@export_group("Dano")
@export var dano: int = 1
@export var aplicar_dano_automaticamente: bool = true
@export var intervalo_dano: float = 0.8
@export_flags_2d_physics var mascara_dano: int = 3
@export_flags_2d_physics var mascara_ativacao: int = 3
@export_group("Movimento visual")
@export var deslocamento_espinhos_recolhidos: Vector2 = Vector2(0, 14)
@export var deslocamento_espinhos_ativos: Vector2 = Vector2.ZERO

var _estado: Estado = Estado.OCIOSO
var _temporizador: float = 0.0
var _progresso_visual: float = 0.0
var _ultimo_dano: Dictionary = {}

@onready var sensor_ativacao: Area2D = $SensorAtivacao
@onready var area_dano: Area2D = $AreaDano
@onready var espinhos_pivot: Node2D = $Artes/EspinhosPivot
@onready var sprite_espinhos_recolhidos: Sprite2D = $Artes/EspinhosPivot/EspinhosRecolhidos
@onready var espinhos_ativos: Sprite2D = $Artes/EspinhosPivot/EspinhosAtivos

func _ready() -> void:
	sensor_ativacao.collision_mask = mascara_ativacao
	sensor_ativacao.monitoring = true
	sensor_ativacao.body_entered.connect(_ao_pisar)
	area_dano.body_entered.connect(_ao_encostar)
	area_dano.collision_mask = mascara_dano
	_progresso_visual = 0.0
	_atualizar_visual()
	area_dano.monitoring = false

func _physics_process(delta: float) -> void:
	# Também verifica quem já está sobre o sensor, mesmo sem novo body_entered.
	if _estado == Estado.OCIOSO:
		for corpo in sensor_ativacao.get_overlapping_bodies():
			if _corpo_valido(corpo):
				ativar()
				break
	match _estado:
		Estado.OCIOSO:
			pass
		Estado.ERGUENDO:
			if _temporizador > 0.0:
				_temporizador -= delta
				return
			_progresso_visual += delta / maxf(tempo_subida, 0.0001)
			if _progresso_visual >= 1.0:
				_progresso_visual = 1.0
				_estado = Estado.ATIVO
				_temporizador = tempo_ativo
				area_dano.monitoring = true
				_ferir_corpos_presentes()
				espinhos_ativados.emit()
			_atualizar_visual()
		Estado.ATIVO:
			_temporizador -= delta
			_ferir_corpos_presentes()
			if _temporizador <= 0.0:
				_estado = Estado.RECOLHENDO
		Estado.RECOLHENDO:
			_progresso_visual -= delta / maxf(tempo_descida, 0.0001)
			if _progresso_visual <= 0.0:
				_progresso_visual = 0.0
				_estado = Estado.OCIOSO
				area_dano.monitoring = false
				espinhos_recolhidos.emit()
			_atualizar_visual()

func ativar() -> void:
	if _estado != Estado.OCIOSO:
		return
	_estado = Estado.ERGUENDO
	_temporizador = atraso_ativacao

func _ao_pisar(corpo: Node2D) -> void:
	if _corpo_valido(corpo):
		ativar()

func _ao_encostar(corpo: Node2D) -> void:
	if _estado == Estado.ATIVO:
		_tentar_causar_dano(corpo)

func _ferir_corpos_presentes() -> void:
	for corpo in area_dano.get_overlapping_bodies():
		_tentar_causar_dano(corpo)

func _tentar_causar_dano(corpo: Node2D) -> void:
	if not _corpo_valido(corpo):
		return
	var id: int = corpo.get_instance_id()
	var agora: float = Time.get_ticks_msec() / 1000.0
	if agora - float(_ultimo_dano.get(id, -9999.0)) < intervalo_dano:
		return
	_ultimo_dano[id] = agora
	atingiu.emit(corpo, dano)
	if aplicar_dano_automaticamente:
		APLICADOR.tentar_aplicar(corpo, dano, global_position)

func _corpo_valido(corpo: Node2D) -> bool:
	return is_instance_valid(corpo) and (corpo is CharacterBody2D or corpo.has_node("Vitalidade") or corpo.is_in_group("ophelia") or corpo.is_in_group("jogador") or corpo.is_in_group("personagem_teste"))

func _atualizar_visual() -> void:
	espinhos_pivot.position = deslocamento_espinhos_recolhidos.lerp(deslocamento_espinhos_ativos, _progresso_visual)
	sprite_espinhos_recolhidos.visible = _progresso_visual < 0.98
	sprite_espinhos_recolhidos.modulate.a = 1.0 - _progresso_visual
	espinhos_ativos.visible = _progresso_visual > 0.02
	espinhos_ativos.modulate.a = _progresso_visual

extends StaticBody2D
## Armadilha de disparo vertical: respeita sprites, poligonos e sensor da cena.

signal disparou_flecha()
signal atingiu(corpo: Node2D, dano: int)

const CENA_FLECHA: PackedScene = preload("res://Scenes/Levels/Verao/Armadilhas/Compartilhado/FlechaArmadilha.tscn")

@export_group("Disparo")
@export_range(1, 32, 1) var quantidade_flechas: int = 3
@export_range(0.01, 10.0, 0.01) var intervalo_disparos: float = 0.2
@export_range(0.01, 60.0, 0.01) var tempo_recarga: float = 1.3
@export_range(10.0, 4000.0, 10.0) var velocidade_flecha: float = 950.0
@export_range(10.0, 10000.0, 10.0) var alcance_flecha: float = 1500.0
@export var rotacao_visual_flecha: float = 180.0
@export var repetir_enquanto_presente: bool = true

@export_group("Deteccao")
@export_flags_2d_physics var mascara_sensor: int = 3

@export_group("Dano")
@export_range(1, 20, 1) var dano: int = 1
@export var aplicar_dano_automaticamente: bool = true
@export_flags_2d_physics var mascara_flecha: int = 3

var _restantes: int = 0
var _tempo: float = 0.0
var _atirando: bool = false
var _recarregando: bool = false
var _ocupantes: Dictionary = {}
var _disparo_da_direita: bool = false

@onready var sensor_inferior: Area2D = $SensorInferior
@onready var pontos_disparo: Node2D = $PontosDisparo
@onready var sprite_flecha: Sprite2D = $Recursos/FlechaModelo
@onready var entrada_esquerda: Marker2D = $MarcadoresEntrada/EntradaEsquerda
@onready var entrada_direita: Marker2D = $MarcadoresEntrada/EntradaDireita

func _ready() -> void:
	sensor_inferior.collision_mask = mascara_sensor
	sensor_inferior.monitoring = true
	sensor_inferior.body_entered.connect(_ao_passar_embaixo)
	sensor_inferior.body_exited.connect(_ao_sair)

func _physics_process(delta: float) -> void:
	if _atirando:
		_tempo -= delta
		if _tempo <= 0.0:
			_disparar_proxima()
	elif _recarregando:
		_tempo -= delta
		if _tempo <= 0.0:
			_recarregando = false
	elif repetir_enquanto_presente:
		# Detecta a presenca apos recarga e usa o lado atual como referencia.
		for alvo in sensor_inferior.get_overlapping_bodies():
			if _corpo_valido(alvo):
				_definir_lado_entrada(alvo)
				ativar()
				break

func ativar() -> void:
	if _atirando or _recarregando:
		return
	_restantes = maxi(1, quantidade_flechas)
	_atirando = true
	_tempo = 0.0

func _ao_passar_embaixo(corpo: Node2D) -> void:
	if _corpo_valido(corpo):
		_ocupantes[corpo.get_instance_id()] = weakref(corpo)
		if not _atirando and not _recarregando:
			_definir_lado_entrada(corpo)
		ativar()

func _ao_sair(corpo: Node2D) -> void:
	_ocupantes.erase(corpo.get_instance_id())

func _definir_lado_entrada(corpo: Node2D) -> void:
	# Dois marcadores editaveis marcam as extremidades do sensor.
	# A origem do jogador pode nao coincidir com os pes; usamos apenas X.
	var x_corpo: float = corpo.global_position.x
	var distancia_esquerda: float = absf(x_corpo - entrada_esquerda.global_position.x)
	var distancia_direita: float = absf(x_corpo - entrada_direita.global_position.x)
	if is_equal_approx(distancia_esquerda, distancia_direita):
		# Empate no centro: a direcao horizontal resolve.
		if corpo is CharacterBody2D:
			_disparo_da_direita = corpo.velocity.x < 0.0
	else:
		_disparo_da_direita = distancia_direita < distancia_esquerda

func _disparar_proxima() -> void:
	if _restantes <= 0:
		_atirando = false
		_recarregando = true
		_tempo = tempo_recarga
		return

	var indice: int = maxi(0, quantidade_flechas - _restantes)
	var ponto: Node2D = _obter_ponto_disparo(indice)
	var flecha: Node2D = CENA_FLECHA.instantiate()
	flecha.velocidade = velocidade_flecha
	flecha.alcance_maximo = alcance_flecha
	flecha.dano = dano
	flecha.aplicar_dano_automaticamente = aplicar_dano_automaticamente
	flecha.mascara_colisao = mascara_flecha
	flecha.direcao = Vector2.DOWN
	flecha.atingiu.connect(_repassar_atingido)

	var destino: Node = get_tree().current_scene
	if destino == null:
		destino = get_tree().root
	destino.add_child(flecha)
	flecha.global_position = ponto.global_position
	if sprite_flecha.texture != null:
		flecha.configurar(
			sprite_flecha.texture,
			rotacao_visual_flecha,
			sprite_flecha.scale,
			sprite_flecha.position,
			sprite_flecha.modulate
		)

	disparou_flecha.emit()
	_restantes -= 1
	if _restantes <= 0:
		_atirando = false
		_recarregando = true
		_tempo = tempo_recarga
	else:
		_tempo = maxf(0.01, intervalo_disparos)

func _repassar_atingido(corpo: Node2D, valor: int) -> void:
	atingiu.emit(corpo, valor)

func _obter_ponto_disparo(indice: int) -> Node2D:
	var marcadores: Array[Marker2D] = []
	for filho in pontos_disparo.get_children():
		if filho is Marker2D:
			marcadores.append(filho)
	if marcadores.is_empty():
		return pontos_disparo
	# A ordem depende das coordenadas horizontais reais, nao do nome.
	marcadores.sort_custom(func(a: Marker2D, b: Marker2D) -> bool:
		return a.position.x < b.position.x
	)
	var posicao: int = indice % marcadores.size()
	if _disparo_da_direita:
		posicao = marcadores.size() - 1 - posicao
	return marcadores[posicao]

func _corpo_valido(corpo: Node2D) -> bool:
	return is_instance_valid(corpo) and (corpo is CharacterBody2D or corpo.has_node("Vitalidade") or corpo.is_in_group("ophelia") or corpo.is_in_group("jogador") or corpo.is_in_group("personagem_teste"))

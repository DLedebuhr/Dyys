extends StaticBody2D
## Armadilha de bolotas: cada marcador em PontosBolota segura uma bolota pendurada.
## Quando Ophelia entra no Sensor (ou ativar() é chamado) as bolotas tremem e caem.
## Respeita artes, polígonos, sensor e marcadores editados na cena; nada é redimensionado por código.

signal bolota_solta(ponto: Marker2D)
signal bolota_rebatida(velocidade_nova: Vector2)
signal bolota_explodiu(posicao: Vector2)

const CENA_BOLOTA: PackedScene = preload("res://Scenes/Cenarios/Armadilhas/Outono/Bolotas/BolotaExplosiva.tscn")
const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")

enum Slot { PRESA, EM_QUEDA, RECARGA }

@export_group("Ativação")
@export_flags_2d_physics var mascara_sensor: int = CamadasFisica.JOGADOR
## Se true, bolotas que reaparecem caem de novo enquanto Ophelia continuar no sensor.
@export var repetir_enquanto_presente: bool = true
@export var bolotas_presas_ao_iniciar: bool = true
@export_group("Queda")
@export_range(0.05, 5.0, 0.05) var tempo_aviso: float = 0.8
@export_range(0.0, 3.0, 0.05) var intervalo_entre_bolotas: float = 0.25
@export_range(0.0, 6000.0, 10.0) var gravidade: float = 1500.0
@export_range(50.0, 6000.0, 10.0) var velocidade_maxima_queda: float = 1100.0
@export_range(1, 16, 1) var maximo_bolotas_simultaneas: int = 2
@export_range(0.1, 60.0, 0.1) var tempo_para_reaparecer: float = 3.0
@export_group("Rebatimento")
@export_enum("Orientação da Ophelia", "Mira do lenço", "Normal do escudo", "Direção fixa") var modo_rebatimento: int = 0
@export_range(100.0, 4000.0, 10.0) var intensidade_rebatimento: float = 950.0
@export_range(-85.0, 85.0, 1.0) var angulo_rebatimento: float = 35.0
@export var direcao_rebatimento: Vector2 = Vector2(1.0, -0.5)
@export_group("Explosão")
@export_range(10.0, 1500.0, 5.0) var raio_explosao: float = 220.0
@export_range(0, 20, 1) var dano_explosao: int = 1
@export_range(0, 20, 1) var dano_obstaculos: int = 1
@export_range(0.0, 3000.0, 10.0) var forca_empurrao: float = 520.0
@export_group("Colisão das bolotas")
@export_flags_2d_physics var mascara_bolota: int = CamadasFisica.SOLIDOS | CamadasFisica.JOGADOR

# Cada slot: {"marcador": Marker2D, "estado": int, "bolota": Node, "tempo": float}
var _slots: Array[Dictionary] = []
var _ocupantes: Dictionary = {}

@onready var sensor: Area2D = $Sensor
@onready var pontos: Node2D = $PontosBolota
@onready var modelo: Sprite2D = get_node_or_null("Recursos/BolotaModelo") as Sprite2D

func _ready() -> void:

	sensor.collision_mask = mascara_sensor
	sensor.monitoring = true
	sensor.body_entered.connect(_ao_entrar)
	sensor.body_exited.connect(_ao_sair)
	atualizar_pontos()

	for slot in _slots:

		if bolotas_presas_ao_iniciar:

			_pendurar(slot)

		else:

			slot["tempo"] = tempo_para_reaparecer

# Atualizar pontos
# ---------------------
# Lê os Marker2D de PontosBolota (chame de novo se adicionar marcadores em tempo de execução).
func atualizar_pontos() -> void:

	for filho in pontos.get_children():

		if filho is Marker2D and not _tem_slot(filho):

			_slots.append({"marcador": filho, "estado": Slot.RECARGA, "bolota": null, "tempo": 0.0})

func _tem_slot(marcador: Node) -> bool:

	for slot in _slots:

		if slot["marcador"] == marcador:

			return true

	return false

# Ativar
# ---------------------
# Solta as bolotas penduradas respeitando o máximo de bolotas simultâneas.
func ativar() -> void:

	var em_queda: int = 0

	for slot in _slots:

		if slot["estado"] == Slot.EM_QUEDA:

			em_queda += 1

	var livres: int = maximo_bolotas_simultaneas - em_queda
	var ordem: int = 0

	for slot in _slots:

		if livres <= 0:

			break

		if slot["estado"] != Slot.PRESA or not _bolota_viva(slot):

			continue

		var bolota: Node = slot["bolota"] as Node
		bolota.call("iniciar_aviso", tempo_aviso + intervalo_entre_bolotas * float(ordem))
		slot["estado"] = Slot.EM_QUEDA
		ordem += 1
		livres -= 1

func _physics_process(delta: float) -> void:

	for slot in _slots:

		match slot["estado"]:

			Slot.EM_QUEDA, Slot.PRESA:

				if not _bolota_viva(slot):

					slot["estado"] = Slot.RECARGA
					slot["tempo"] = tempo_para_reaparecer

			Slot.RECARGA:

				slot["tempo"] = float(slot["tempo"]) - delta

				if float(slot["tempo"]) <= 0.0:

					_pendurar(slot)

	if repetir_enquanto_presente and _ha_presas() and _tem_ocupante():

		ativar()

func _ha_presas() -> bool:

	for slot in _slots:

		if slot["estado"] == Slot.PRESA:

			return true

	return false

func _bolota_viva(slot: Dictionary) -> bool:

	return is_instance_valid(slot["bolota"])

func _tem_ocupante() -> bool:

	for id in _ocupantes.keys():

		var corpo: Node = (_ocupantes[id] as WeakRef).get_ref() as Node

		if not is_instance_valid(corpo):

			_ocupantes.erase(id)

		else:

			return true

	return false

func _corpo_valido(corpo: Node) -> bool:

	return is_instance_valid(corpo) and (DANO.eh_jogador(corpo) or corpo is CharacterBody2D)

func _ao_entrar(corpo: Node2D) -> void:

	if _corpo_valido(corpo):

		_ocupantes[corpo.get_instance_id()] = weakref(corpo)
		ativar()

func _ao_sair(corpo: Node2D) -> void:

	_ocupantes.erase(corpo.get_instance_id())

# Pendurar
# ---------------------
# Cria uma bolota nova presa ao marcador do slot.
func _pendurar(slot: Dictionary) -> void:

	var marcador: Marker2D = slot["marcador"] as Marker2D

	if not is_instance_valid(marcador):

		return

	var bolota = CENA_BOLOTA.instantiate()
	var ignorados: Array[RID] = [get_rid()]
	bolota.ancora = marcador
	bolota.excluir = ignorados
	bolota.gravidade = gravidade
	bolota.velocidade_maxima_queda = velocidade_maxima_queda
	bolota.modo_rebatimento = modo_rebatimento
	bolota.intensidade_rebatimento = intensidade_rebatimento
	bolota.angulo_rebatimento = angulo_rebatimento
	bolota.direcao_rebatimento = direcao_rebatimento
	bolota.raio_explosao = raio_explosao
	bolota.dano_explosao = dano_explosao
	bolota.dano_obstaculos = dano_obstaculos
	bolota.forca_empurrao = forca_empurrao
	bolota.mascara_colisao = mascara_bolota
	add_child(bolota)
	bolota.global_position = marcador.global_position

	if modelo != null and modelo.texture != null:

		bolota.configurar_visual(modelo.texture, modelo.scale, modelo.position, modelo.modulate)

	bolota.solta.connect(_repassar_solta.bind(marcador))
	bolota.rebatida.connect(_repassar_rebatida)
	bolota.explodiu.connect(_repassar_explosao)
	slot["bolota"] = bolota
	slot["estado"] = Slot.PRESA

func _repassar_solta(marcador: Marker2D) -> void:

	bolota_solta.emit(marcador)

func _repassar_rebatida(velocidade_nova: Vector2) -> void:

	bolota_rebatida.emit(velocidade_nova)

func _repassar_explosao(posicao: Vector2) -> void:

	bolota_explodiu.emit(posicao)

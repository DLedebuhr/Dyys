extends AnimatableBody2D
## Comportamento comum. NUNCA altera as artes nem os poligonos desenhados no editor.
## Adicione CollisionPolygon2D diretamente ao corpo (raiz) e sprites em Artes.
## Nada aqui altera a geometria, escala ou textura de cada instancia.

signal pisou(corpo: CharacterBody2D, velocidade_vertical: float)

@export_group("Detecção")
@export_flags_2d_physics var mascara_personagem: int = 3
@export var exigir_grupo_personagem: bool = false
@export var grupo_personagem: StringName = &"ophelia"

@onready var artes: Node2D = get_node("Artes") as Node2D
@onready var sensor_pouso: Area2D = get_node("SensorPouso") as Area2D

var _proximos: Dictionary = {} # id -> WeakRef
var _quedas: Dictionary = {} # id -> maior velocidade de queda observada
var _no_piso: Dictionary = {} # id -> já processou o pouso atual
var _ultima_queda: Dictionary = {} # ultima velocidade observada antes da colisao

func _ready() -> void:
	sync_to_physics = true
	sensor_pouso.collision_layer = 0
	sensor_pouso.collision_mask = mascara_personagem
	sensor_pouso.body_entered.connect(_entrou_no_sensor)
	sensor_pouso.body_exited.connect(_saiu_do_sensor)

func _physics_process(_delta: float) -> void:
	_verificar_pousos()

func _personagem_valida(corpo: Node2D) -> bool:
	if not corpo is CharacterBody2D:
		return false
	if exigir_grupo_personagem:
		return corpo.is_in_group(grupo_personagem)
	return true

func _entrou_no_sensor(corpo: Node2D) -> void:
	if not _personagem_valida(corpo):
		return
	var id: int = corpo.get_instance_id()
	_proximos[id] = weakref(corpo)
	_quedas[id] = maxf(0.0, (corpo as CharacterBody2D).velocity.y)
	_no_piso[id] = false
	_ultima_queda[id] = 0.0

func _saiu_do_sensor(corpo: Node2D) -> void:
	var id: int = corpo.get_instance_id()
	_proximos.erase(id)
	_quedas.erase(id)
	_no_piso.erase(id)
	_ultima_queda.erase(id)

func _verificar_pousos() -> void:
	for id in _proximos.keys():
		var referencia: WeakRef = _proximos[id] as WeakRef
		var corpo: CharacterBody2D = referencia.get_ref() as CharacterBody2D
		if not is_instance_valid(corpo):
			_proximos.erase(id)
			_quedas.erase(id)
			_no_piso.erase(id)
			_ultima_queda.erase(id)
			continue

		var velocidade: float = corpo.velocity.y
		if velocidade > 0.0:
			_quedas[id] = maxf(float(_quedas.get(id, 0.0)), velocidade)
			_ultima_queda[id] = velocidade

		var sobre_esta: bool = _colidiu_com_esta_plataforma(corpo)
		if not sobre_esta and corpo.is_on_floor():
			# Fallback para quem ja esta parado: a colisao pode nao aparecer
			# no ultimo move_and_slide().
			sobre_esta = _raio_confirma_plataforma(corpo)

		if sobre_esta and not bool(_no_piso.get(id, false)):
			_no_piso[id] = true
			var impacto: float = maxf(float(_quedas.get(id, 0.0)), float(_ultima_queda.get(id, 0.0)))
			pisou.emit(corpo, impacto)
			_ao_pousar(corpo, impacto)
		elif not sobre_esta and velocidade < -3.0:
			_no_piso[id] = false
			_quedas[id] = 0.0
			_ultima_queda[id] = 0.0

func _colidiu_com_esta_plataforma(corpo: CharacterBody2D) -> bool:
	for i in range(corpo.get_slide_collision_count()):
		var contato: KinematicCollision2D = corpo.get_slide_collision(i)
		if contato != null and contato.get_collider() == self and contato.get_normal().y < -0.45:
			return true
	return false

func _raio_confirma_plataforma(corpo: CharacterBody2D) -> bool:
	# Varredura vertical curta passando pela personagem. Funciona com
	# plataformas de silhuetas diferentes, sem supor retangulo fixo.
	var inicio: Vector2 = corpo.global_position + Vector2(0.0, -80.0)
	var fim: Vector2 = corpo.global_position + Vector2(0.0, 115.0)
	var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(inicio, fim)
	consulta.collision_mask = collision_layer
	consulta.exclude = [corpo.get_rid()]
	var resultado: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)
	return resultado.get("collider") == self and corpo.get_floor_normal().y < -0.45

func _ao_pousar(_corpo: CharacterBody2D, _velocidade_vertical: float) -> void:
	# Ponto de extensao das cinco plataformas.
	return

func _poligonos_do_corpo() -> Array[CollisionPolygon2D]:
	var lista: Array[CollisionPolygon2D] = []
	for filho in get_children():
		if filho is CollisionPolygon2D:
			lista.append(filho as CollisionPolygon2D)
	return lista

func _ativar_poligonos(ativar_colisao: bool) -> void:
	for poligono in _poligonos_do_corpo():
		poligono.set_deferred("disabled", not ativar_colisao)

func _pode_restaurar_colisoes() -> bool:
	# Verifica cada poligono de cada instancia, inclusive os formatos concavos.
	# Evita recriar a plataforma dentro de Ophelia.
	var mundo: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for poligono in _poligonos_do_corpo():
		if poligono.polygon.size() < 3:
			continue
		var partes: Array[PackedVector2Array] = Geometry2D.decompose_polygon_in_convex(poligono.polygon)
		for vertices in partes:
			var forma: ConvexPolygonShape2D = ConvexPolygonShape2D.new()
			forma.points = vertices
			var consulta: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
			consulta.shape = forma
			consulta.transform = poligono.global_transform
			consulta.collision_mask = mascara_personagem
			consulta.exclude = [get_rid()]
			var encontrados: Array[Dictionary] = mundo.intersect_shape(consulta, 16)
			for encontrado in encontrados:
				var corpo: Object = encontrado.get("collider")
				if corpo is Node2D and _personagem_valida(corpo as Node2D):
					return false
	return true

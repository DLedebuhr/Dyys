extends Node2D
## Explosão instantânea das armadilhas do Outono.
## O dano é aplicado UMA vez, dentro de detonar(); depois só resta o efeito visual.
## Distâncias consideram a geometria real dos colisores (não o centro das cenas).

signal detonou(posicao: Vector2)

const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")

@export_group("Alcance e dano")
@export_range(10.0, 1500.0, 5.0) var raio: float = 220.0
@export_range(0, 20, 1) var dano_jogador: int = 1
@export_range(0, 20, 1) var dano_obstaculos: int = 1
@export_group("Empurrão")
@export_range(0.0, 3000.0, 10.0) var forca_empurrao: float = 520.0
@export_range(0.0, 1.0, 0.05) var fator_empurrao_defendendo: float = 0.0
@export_group("Visual")
@export_range(0.05, 3.0, 0.05) var duracao_visual: float = 0.45
@export var cor: Color = Color(1.0, 0.55, 0.15)
@export_group("Detecção")
@export_flags_2d_physics var mascara_alvos: int = CamadasFisica.RECEBE_DANO | CamadasFisica.CENARIO_SOLIDO | CamadasFisica.JOGADOR | CamadasFisica.OBJETOS_MOVEIS | CamadasFisica.INIMIGOS

var _detonada: bool = false
var _tempo: float = 0.0
var _atingidos: Dictionary = {}

func _ready() -> void:

	z_index = 50
	set_process(false)

# Detonar
# ---------------------
# Aplica o dano uma única vez e inicia o efeito visual.
func detonar(fonte: Node = null) -> void:

	if _detonada:

		return

	_detonada = true
	var consulta := PhysicsShapeQueryParameters2D.new()
	var forma := CircleShape2D.new()
	forma.radius = raio
	consulta.shape = forma
	consulta.transform = Transform2D(0.0, global_position)
	consulta.collision_mask = mascara_alvos
	consulta.collide_with_bodies = true
	consulta.collide_with_areas = true

	if is_instance_valid(fonte) and fonte is CollisionObject2D:

		consulta.exclude = [(fonte as CollisionObject2D).get_rid()]

	var contatos: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(consulta, 64)

	for contato in contatos:

		var colisor: Object = contato.get("collider") as Object

		if colisor is Node:

			_processar(colisor as Node)

	detonou.emit(global_position)
	set_process(true)
	queue_redraw()

func _processar(colisor: Node) -> void:

	if DANO.eh_jogador(colisor):

		_atingir_jogador(colisor)
		return

	var receptor: Node = DANO.encontrar_receptor_explosao(colisor)

	if receptor != null:

		if _registrar(receptor):

			receptor.call(DANO.METODO_EXPLOSAO, dano_obstaculos, global_position, self)

		return

	# Alvos comuns (ex.: inimigos) que só conhecem receber_dano; as armadilhas ficam de fora.
	var alvo: Node = OpheliaDano.encontrar_receptor(colisor)

	if alvo != null and not alvo.is_in_group(DANO.GRUPO_ARMADILHAS) and not DANO.eh_jogador(alvo) and _registrar(alvo):

		OpheliaDano.aplicar(alvo, dano_obstaculos)

func _atingir_jogador(jogador: Node) -> void:

	if not _registrar(jogador):

		return

	var aplicou: bool = DANO.aplicar_no_jogador(jogador, dano_jogador, global_position)
	var fator: float = 1.0

	if not aplicou:

		fator = fator_empurrao_defendendo if DANO.defendendo(jogador) else 0.0

	if forca_empurrao > 0.0 and fator > 0.0 and jogador is Node2D:

		var direcao: Vector2 = (jogador as Node2D).global_position - global_position

		if direcao.length() < 1.0:

			direcao = Vector2.UP

		direcao = Vector2(direcao.x, direcao.y - raio * 0.5).normalized()
		DANO.impulsionar_jogador(jogador, direcao * forca_empurrao * fator)

# Registrar
# ---------------------
# Garante um único dano por alvo neste evento.
func _registrar(alvo: Node) -> bool:

	var id: int = alvo.get_instance_id()

	if _atingidos.has(id):

		return false

	_atingidos[id] = true
	return true

func _process(delta: float) -> void:

	_tempo += delta
	queue_redraw()

	if _tempo >= duracao_visual:

		queue_free()

func _draw() -> void:

	if not _detonada:

		return

	var t: float = clampf(_tempo / maxf(duracao_visual, 0.01), 0.0, 1.0)
	var r: float = raio * (1.0 - pow(1.0 - t, 3.0))
	var a: float = 1.0 - t
	draw_circle(Vector2.ZERO, r, Color(cor.r, cor.g, cor.b, 0.32 * a))
	draw_arc(Vector2.ZERO, maxf(r, 1.0), 0.0, TAU, 64, Color(1.0, 0.92, 0.6, a), 2.0 + 8.0 * a, true)
	draw_circle(Vector2.ZERO, maxf(r * 0.45 * a, 0.5), Color(1.0, 1.0, 0.85, 0.85 * a))

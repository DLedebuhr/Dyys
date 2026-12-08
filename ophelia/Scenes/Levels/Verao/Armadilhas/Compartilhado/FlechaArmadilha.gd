extends Node2D

signal atingiu(corpo: Node2D, dano: int)

const APLICADOR := preload("res://Scenes/Levels/Verao/Armadilhas/Compartilhado/AplicadorDanoArmadilhas.gd")

@export_group("Movimento")
@export var velocidade: float = 950.0
@export var alcance_maximo: float = 1200.0
@export var direcao: Vector2 = Vector2.DOWN
@export_group("Dano")
@export var dano: int = 1
@export var aplicar_dano_automaticamente: bool = true
@export_flags_2d_physics var mascara_colisao: int = 3

var _percurso: float = 0.0

@onready var sprite: Sprite2D = $Visual/Sprite2D

## Copia arte e dimensoes do modelo que foi configurado na cena da armadilha.
func configurar(textura: Texture2D, rotacao_graus: float = 0.0, escala_visual: Vector2 = Vector2(0.4, 0.4), deslocamento_visual: Vector2 = Vector2.ZERO, cor_visual: Color = Color.WHITE) -> void:
	sprite.texture = textura
	sprite.scale = escala_visual
	sprite.position = deslocamento_visual
	sprite.modulate = cor_visual
	rotation_degrees = rotacao_graus

func _physics_process(delta: float) -> void:
	var passo: Vector2 = direcao.normalized() * velocidade * delta
	var origem: Vector2 = global_position
	var destino: Vector2 = origem + passo

	var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(origem, destino, mascara_colisao)
	consulta.collide_with_bodies = true
	consulta.collide_with_areas = false
	var colisao: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)

	if not colisao.is_empty():
		var corpo: Object = colisao.get("collider")
		if corpo is Node2D:
			if corpo is CharacterBody2D or corpo.has_node("Vitalidade") or corpo.is_in_group("ophelia") or corpo.is_in_group("jogador"):
				atingiu.emit(corpo, dano)
				if aplicar_dano_automaticamente:
					APLICADOR.tentar_aplicar(corpo, dano, global_position)
		queue_free()
		return

	global_position = destino
	_percurso += passo.length()
	if _percurso >= alcance_maximo:
		queue_free()

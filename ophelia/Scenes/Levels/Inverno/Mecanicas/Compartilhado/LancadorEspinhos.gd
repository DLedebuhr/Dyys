extends RefCounted
## Lança um espinho de gelo por direção. Estático: use LancadorEspinhos.lancar(...).
## Cada espinho é adicionado à cena no fim do quadro (seguro dentro de callbacks de física).

const CENA_ESPINHO: PackedScene = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/EspinhoGelo.tscn")

# Lançar
# ---------------------
# origem: centro da armadilha; direcoes: vetores unitários; distancia_de_saida: onde nasce o espinho.
static func lancar(dono: Node2D, direcoes: Array[Vector2], distancia_de_saida: float, velocidade: float, alcance: float, dano: int) -> void:

	var pai: Node = dono.get_parent()

	if pai == null:

		return

	for direcao in direcoes:

		var espinho: Area2D = CENA_ESPINHO.instantiate() as Area2D
		espinho.call("configurar", dono.global_position + direcao * distancia_de_saida, direcao, velocidade, alcance, dano, dono)
		pai.call_deferred("add_child", espinho)

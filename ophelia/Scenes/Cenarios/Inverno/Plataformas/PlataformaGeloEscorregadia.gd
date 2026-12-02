extends StaticBody2D
## Superfície de gelo ESCORREGADIA: a plataforma fica parada e é a OPHELIA que desliza em cima.
## Ao andar ela acelera devagar; ao soltar a tecla continua deslizando e só para aos poucos (inércia).
## A física é feita por Ophelia.modificadores, que pergunta ao piso (parametros_gelo) como ele se comporta.
## Colisão: CollisionPolygon2D editáveis no editor; este script nunca altera polígonos nem artes.
## Dica: serve também em chão grande; desenhe o polígono do tamanho que quiser.

@export_group("Gelo")
## Quão rápido ela ganha velocidade ao andar (px/s²). Menor = mais difícil de acelerar.
@export_range(50.0, 5000.0, 10.0) var aceleracao: float = 1100.0
## Quão rápido ela perde velocidade ao soltar a tecla (px/s²). Menor = desliza mais longe.
@export_range(0.0, 3000.0, 10.0) var atrito: float = 260.0
@export_group("Visual provisório")
@export var desenhar_provisorio: bool = true
@export var cor_gelo: Color = Color(0.7, 0.9, 1.0, 1.0)
@export var cor_brilho: Color = Color(1.0, 1.0, 1.0, 0.8)

# Preparar o nó
# ---------------------
# Entra no grupo das superfícies de gelo e garante a camada sólida do cenário.
func _ready() -> void:

	add_to_group(&"superficie_gelo")
	collision_layer = CamadasFisica.CENARIO_SOLIDO

# Parâmetros do gelo
# ---------------------
# Lido por Ophelia.modificadores enquanto ela pisa aqui.
func parametros_gelo() -> Dictionary:

	return {"aceleracao": aceleracao, "atrito": atrito}

# Desenhar
# ---------------------
# Gelo provisório (só aparece se não houver nenhuma textura em Artes).
func _draw() -> void:

	if not desenhar_provisorio:

		return

	var artes: Node = get_node_or_null("Artes")

	if artes != null:

		for filho in artes.get_children():

			if filho is Sprite2D and (filho as Sprite2D).texture != null:

				return

	for filho in get_children():

		if filho is CollisionPolygon2D:

			var pontos: PackedVector2Array = (filho as CollisionPolygon2D).polygon
			draw_colored_polygon(pontos, cor_gelo)
			draw_polyline(pontos + PackedVector2Array([pontos[0]]), cor_brilho, 2.0)

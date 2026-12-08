extends RefCounted
## Funções estáticas sem estado usadas por todas as mecânicas do Inverno.
## Usa apenas a API pública da Ophelia; nada aqui altera scripts dela.
## Use com:  const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")

## Sensores precisam enxergar a Ophelia (camada 2, JOGADOR). 3 = JOGADOR + CENARIO_SOLIDO,
## o mesmo padrão das plataformas existentes. Nunca configure só a camada 1.
const MASCARA_JOGADOR: int = CamadasFisica.JOGADOR | CamadasFisica.CENARIO_SOLIDO

## Atlas de flocos de neve (SVG 3x3 enviado pelo projeto, sem fundo). Cada Rect2 é um floco.
const CAMINHO_FLOCOS: String = "res://Scenes/Levels/Inverno/Mecanicas/Congelamento/Flocos/FlocosNeve.svg"
const REGIOES_FLOCOS: Array = [
	Rect2(180, 166, 332, 377), Rect2(631, 159, 343, 390), Rect2(1083, 154, 350, 401),
	Rect2(182, 622, 330, 376), Rect2(636, 646, 331, 338), Rect2(1094, 623, 328, 375),
	Rect2(167, 1086, 360, 360), Rect2(647, 1089, 311, 355), Rect2(1104, 1089, 311, 353),
]

static var _textura_flocos: Texture2D = null
static var _tentou_carregar: bool = false

# Textura dos flocos
# ---------------------
# Carrega o atlas uma vez. Retorna null se o SVG ainda não foi importado (abra o projeto no editor uma vez).
static func textura_flocos() -> Texture2D:

	if not _tentou_carregar:

		_tentou_carregar = true

		if ResourceLoader.exists(CAMINHO_FLOCOS):

			_textura_flocos = load(CAMINHO_FLOCOS) as Texture2D

	return _textura_flocos

# Eh jogador
# ---------------------
# Reconhece a Ophelia (grupo "jogador") e o boneco de testes das plataformas.
static func eh_jogador(no: Object) -> bool:

	if not is_instance_valid(no) or not (no is CharacterBody2D):

		return false

	var n: Node = no as Node
	return n.is_in_group("jogador") or n.is_in_group("ophelia") or n.is_in_group("personagem_teste")

# Encontrar jogador
# ---------------------
# Procura a Ophelia na árvore sem depender de caminhos do nível.
static func encontrar_jogador(arvore: SceneTree) -> CharacterBody2D:

	if arvore == null:

		return null

	var no: Node = arvore.get_first_node_in_group("jogador")

	if no == null:

		no = arvore.get_first_node_in_group("personagem_teste")

	return no as CharacterBody2D

# Lenço do jogador
# ---------------------
# Nó "Lenco" da Ophelia (ou null).
static func lenco_do(jogador: Node) -> Node:

	if not is_instance_valid(jogador):

		return null

	return jogador.get_node_or_null("Lenco")

# Aplicar dano no jogador
# ---------------------
# Usa Ophelia.receber_dano(), que já consulta escudo e invulnerabilidade.
# Retorna true somente se o dano foi realmente aplicado.
static func aplicar_dano(jogador: Node, dano: int, origem: Vector2) -> bool:

	if not is_instance_valid(jogador) or dano <= 0:

		return false

	var retorno: Variant = true

	if jogador.has_method("receber_dano"):

		if jogador.get_method_argument_count("receber_dano") >= 2:

			retorno = jogador.call("receber_dano", dano, origem)

		else:

			retorno = jogador.call("receber_dano", dano)

	elif jogador.has_method("tomar_dano"):

		retorno = jogador.call("tomar_dano", dano)

	else:

		return false

	if retorno is bool:

		return retorno

	return true

# Polígonos do corpo
# ---------------------
# Todos os CollisionPolygon2D filhos diretos (os desenhados no editor).
static func poligonos_do(corpo: Node) -> Array[CollisionPolygon2D]:

	var lista: Array[CollisionPolygon2D] = []

	for filho in corpo.get_children():

		if filho is CollisionPolygon2D:

			lista.append(filho as CollisionPolygon2D)

	return lista

# Ativar polígonos
# ---------------------
# Liga/desliga a colisão SEM mexer na forma nem no tamanho dos polígonos.
static func ativar_poligonos(corpo: Node, ativar: bool) -> void:

	for poligono in poligonos_do(corpo):

		poligono.set_deferred("disabled", not ativar)

# Poligonos livres
# ---------------------
# true se nenhum personagem está dentro dos polígonos do corpo (evita reconstruir
# colisão dentro da Ophelia). Serve para pontes, flores-plataforma etc.
static func poligonos_livres(corpo: CollisionObject2D, mascara: int = MASCARA_JOGADOR) -> bool:

	var mundo: PhysicsDirectSpaceState2D = corpo.get_world_2d().direct_space_state

	for poligono in poligonos_do(corpo):

		if poligono.polygon.size() < 3:

			continue

		var partes: Array[PackedVector2Array] = Geometry2D.decompose_polygon_in_convex(poligono.polygon)

		for vertices in partes:

			var forma := ConvexPolygonShape2D.new()
			forma.points = vertices
			var consulta := PhysicsShapeQueryParameters2D.new()
			consulta.shape = forma
			consulta.transform = poligono.global_transform
			consulta.collision_mask = mascara
			consulta.exclude = [corpo.get_rid()]
			var encontrados: Array[Dictionary] = mundo.intersect_shape(consulta, 16)

			for encontrado in encontrados:

				if eh_jogador(encontrado.get("collider")):

					return false

	return true

# Limite de rect dos filhos de colisão
# ---------------------
# Retângulo (no espaço local de "no") que envolve todos os CollisionShape2D/CollisionPolygon2D filhos.
static func retangulo_das_colisoes(no: Node2D) -> Rect2:

	var possui: bool = false
	var retangulo: Rect2 = Rect2()

	for filho in no.get_children():

		var pontos: PackedVector2Array = PackedVector2Array()

		if filho is CollisionShape2D and (filho as CollisionShape2D).shape != null:

			var forma: Shape2D = (filho as CollisionShape2D).shape
			var caixa: Rect2 = forma.get_rect()

			for canto in [caixa.position, Vector2(caixa.end.x, caixa.position.y), caixa.end, Vector2(caixa.position.x, caixa.end.y)]:

				pontos.append((filho as CollisionShape2D).transform * canto)

		elif filho is CollisionPolygon2D:

			for ponto in (filho as CollisionPolygon2D).polygon:

				pontos.append((filho as CollisionPolygon2D).transform * ponto)

		for ponto in pontos:

			if not possui:

				retangulo = Rect2(ponto, Vector2.ZERO)
				possui = true

			else:

				retangulo = retangulo.expand(ponto)

	if not possui:

		return Rect2(Vector2(-100, -100), Vector2(200, 200))

	return retangulo

# Interpolação suave
# ---------------------
# 0 a 1 com início e fim suaves.
static func suave(t: float) -> float:

	var x: float = clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

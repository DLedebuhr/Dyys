class_name AuxiliaresBrisa
extends RefCounted
## Utilitários sem estado das brisas. Só usa a API pública que a Ophelia já expõe.

# Eh jogador
# ---------------------
# Reconhece Ophelia (grupo "jogador") ou qualquer corpo marcado como jogador.
static func eh_jogador(no: Object) -> bool:

	if not is_instance_valid(no) or not (no is Node):

		return false

	var n: Node = no as Node
	return n.is_in_group("jogador") or n.is_in_group("ophelia") or n.is_in_group("personagem_teste")

# Encontrar jogador
# ---------------------
static func encontrar_jogador(arvore: SceneTree) -> Node2D:

	if arvore == null:

		return null

	var no: Node2D = arvore.get_first_node_in_group("jogador") as Node2D

	if no == null:

		no = arvore.get_first_node_in_group("personagem_teste") as Node2D

	return no

# Lenço
# ---------------------
static func lenco_do(jogador: Node) -> Node:

	if not is_instance_valid(jogador):

		return null

	return jogador.get_node_or_null("Lenco")

# Defendendo
# ---------------------
# Pergunta ao lenço se a defesa REAL está ativa (nunca lê teclas).
static func defendendo(jogador: Node) -> bool:

	var lenco: Node = lenco_do(jogador)
	return lenco != null and lenco.has_method("defesa_ativa") and bool(lenco.call("defesa_ativa"))

# Centro do jogador
# ---------------------
# Usa o centro do corpo calculado pelo lenço; senão, um ponto acima dos pés.
static func centro_jogador(jogador: Node2D) -> Vector2:

	var lenco: Node = lenco_do(jogador)

	if lenco != null and lenco.has_method("_centro_corpo"):

		var centro: Variant = lenco.call("_centro_corpo")

		if centro is Vector2:

			return centro

	return jogador.global_position + Vector2(0.0, -40.0)

# Centro do escudo
# ---------------------
static func centro_escudo(jogador: Node2D) -> Vector2:

	var lenco: Node = lenco_do(jogador)

	if lenco != null:

		var area: Variant = lenco.get("area_defesa")

		if area is Node2D and is_instance_valid(area):

			return (area as Node2D).global_position

	return centro_jogador(jogador)

# Aplicar dano
# ---------------------
# Usa Ophelia.receber_dano(), que já respeita escudo e invulnerabilidade. true = dano aplicado.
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

	return retorno if retorno is bool else true

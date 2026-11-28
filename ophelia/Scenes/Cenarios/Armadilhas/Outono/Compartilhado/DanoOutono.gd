extends RefCounted
## Utilitários compartilhados pelas armadilhas do Outono (sem estado).
## Usa apenas a API pública que a Ophelia já expõe; nenhum script dela é alterado.

const METODO_EXPLOSAO: StringName = &"receber_dano_explosao"
const GRUPO_ARMADILHAS: StringName = &"armadilhas_outono"

# Eh jogador
# ---------------------
# Reconhece Ophelia (grupo "jogador") e o boneco de testes das plataformas.
static func eh_jogador(no: Object) -> bool:

	if not is_instance_valid(no) or not (no is Node):

		return false

	var n: Node = no as Node
	return n.is_in_group("jogador") or n.is_in_group("ophelia") or n.is_in_group("personagem_teste")

# Encontrar jogador
# ---------------------
# Procura a Ophelia na árvore sem depender de caminhos do nível.
static func encontrar_jogador(arvore: SceneTree) -> Node2D:

	if arvore == null:

		return null

	var no: Node2D = arvore.get_first_node_in_group("jogador") as Node2D

	if no == null:

		no = arvore.get_first_node_in_group("personagem_teste") as Node2D

	return no

# Lenço do jogador
# ---------------------
# Retorna o nó "Lenco" da Ophelia (ou null).
static func lenco_do(jogador: Node) -> Node:

	if not is_instance_valid(jogador):

		return null

	return jogador.get_node_or_null("Lenco")

# Defendendo
# ---------------------
# Pergunta ao próprio lenço se a defesa real está ativa (não lê teclas).
static func defendendo(jogador: Node) -> bool:

	var lenco: Node = lenco_do(jogador)
	return lenco != null and lenco.has_method("defesa_ativa") and bool(lenco.call("defesa_ativa"))

# Aplicar no jogador
# ---------------------
# Usa Ophelia.receber_dano(), que já consulta o escudo e a invulnerabilidade.
# Retorna true somente se o dano foi realmente aplicado.
static func aplicar_no_jogador(jogador: Node, dano: int, origem: Vector2) -> bool:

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

# Impulsionar jogador
# ---------------------
# Empurra usando o método público da Ophelia; cai para velocity em outros corpos.
static func impulsionar_jogador(jogador: Node, impulso: Vector2, embalo: float = 0.12) -> void:

	if not is_instance_valid(jogador):

		return

	if jogador.has_method("aplicar_impulso"):

		jogador.call("aplicar_impulso", impulso, embalo, 0.0)

	elif jogador is CharacterBody2D:

		(jogador as CharacterBody2D).velocity += impulso

# Encontrar receptor de explosão
# ---------------------
# Sobe pelos pais até achar quem declara receber_dano_explosao().
static func encontrar_receptor_explosao(contato: Node) -> Node:

	var alvo: Node = contato

	while is_instance_valid(alvo):

		if alvo.has_method(METODO_EXPLOSAO):

			return alvo

		alvo = alvo.get_parent()

	return null

# Raio da forma
# ---------------------
# Lê o tamanho da CollisionShape2D editada na cena, sem alterá-la.
static func raio_da_forma(forma: CollisionShape2D, padrao: float) -> float:

	if forma == null or forma.shape == null:

		return padrao

	var escala: float = maxf(absf(forma.global_scale.x), absf(forma.global_scale.y))

	if forma.shape is CircleShape2D:

		return (forma.shape as CircleShape2D).radius * escala

	if forma.shape is RectangleShape2D:

		var tamanho: Vector2 = (forma.shape as RectangleShape2D).size
		return minf(tamanho.x, tamanho.y) * 0.5 * escala

	if forma.shape is CapsuleShape2D:

		return (forma.shape as CapsuleShape2D).radius * escala

	return padrao

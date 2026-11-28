extends RefCounted
## Calcula a direção em que um projétil hostil é rebatido pelo escudo da Ophelia.
## Só LÊ o estado do lenço (frente_defesa, dir_acao, area_defesa); não muda o escudo.

enum Modo { ORIENTACAO_OPHELIA, MIRA_DO_LENCO, NORMAL_DO_ESCUDO, DIRECAO_FIXA }

const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")

# Direção
# ---------------------
# ORIENTACAO_OPHELIA: para o lado em que ela olhava ao abrir o escudo, subindo "angulo" graus.
# MIRA_DO_LENCO: na direção do mouse travada no início da defesa.
# NORMAL_DO_ESCUDO: reflexo na superfície da redoma.
# DIRECAO_FIXA: o vetor configurado.
static func direcao(modo: int, jogador: Node2D, posicao: Vector2, angulo_graus: float, fixa: Vector2) -> Vector2:

	var lenco: Node = DANO.lenco_do(jogador)

	match modo:

		Modo.MIRA_DO_LENCO:

			if lenco != null:

				var mira: Variant = lenco.get("dir_acao")

				if mira is Vector2 and (mira as Vector2).length() > 0.1:

					return (mira as Vector2).normalized()

		Modo.NORMAL_DO_ESCUDO:

			var normal: Vector2 = posicao - _centro_escudo(jogador, lenco)

			if normal.length() > 0.5:

				return normal.normalized()

		Modo.DIRECAO_FIXA:

			if fixa.length() > 0.01:

				return fixa.normalized()

	return _por_orientacao(jogador, lenco, angulo_graus)

static func _por_orientacao(jogador: Node2D, lenco: Node, angulo_graus: float) -> Vector2:

	var lado: float = 0.0

	if lenco != null:

		var frente: Variant = lenco.get("frente_defesa")

		if frente is float or frente is int:

			lado = signf(float(frente))

	if is_zero_approx(lado) and is_instance_valid(jogador):

		var esquerda: Variant = jogador.get("olhando_esquerda")
		lado = -1.0 if (esquerda is bool and esquerda) else 1.0

	if is_zero_approx(lado):

		lado = 1.0

	var angulo: float = deg_to_rad(clampf(angulo_graus, -85.0, 85.0))
	return Vector2(lado * cos(angulo), -sin(angulo)).normalized()

static func _centro_escudo(jogador: Node2D, lenco: Node) -> Vector2:

	if lenco != null:

		var area: Variant = lenco.get("area_defesa")

		if area is Node2D and is_instance_valid(area):

			return (area as Node2D).global_position

	if is_instance_valid(jogador):

		return jogador.global_position + Vector2(0.0, -60.0)

	return Vector2.ZERO

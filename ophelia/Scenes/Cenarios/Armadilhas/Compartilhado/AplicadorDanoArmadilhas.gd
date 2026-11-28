extends RefCounted

## Adaptador local para aplicar dano sem depender de mudanças em Ophelia.
static func tentar_aplicar(corpo: Node2D, dano: int, origem: Vector2) -> bool:
	if not is_instance_valid(corpo) or dano <= 0:
		return false

	var receptor: Node = corpo.get_node_or_null("Vitalidade")
	if receptor != null and receptor.has_method("receber_dano"):
		return bool(receptor.call("receber_dano", float(dano), origem))

	if corpo.has_method("receber_dano"):
		var resultado: Variant = corpo.call("receber_dano", dano)
		return resultado != false

	if corpo.has_method("tomar_dano"):
		var retorno: Variant = corpo.call("tomar_dano", dano)
		return retorno != false

	return false

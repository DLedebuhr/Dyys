extends Node2D
## Percurso de testes das armadilhas do Outono. Usa a Ophelia real (ataque, escudo e vida existentes);
## o modo debug só libera as habilidades neste cenário, sem alterar desbloqueios reais.

@onready var personagem: Node = get_node_or_null("OPHELIA")
@onready var estado: Label = get_node_or_null("Interface/Estado") as Label

func _ready() -> void:

	if personagem != null and personagem.get("habilidades") != null:

		personagem.habilidades.definir_modo_debug(true)

func _process(_delta: float) -> void:

	if estado == null or personagem == null:

		return

	var vida: String = "?"
	var defesa: String = "inativa"

	if personagem.get("vitalidade") != null:

		vida = "%s/%s" % [str(personagem.vitalidade.vida_atual), str(personagem.vitalidade.vida_maxima)]

	var lenco: Node = personagem.get_node_or_null("Lenco")

	if lenco != null and lenco.has_method("defesa_ativa") and lenco.defesa_ativa():

		defesa = "ATIVA"

	estado.text = "Vida: %s   |   Escudo: %s\nÁreas (esq. para dir.): 1 galhos comuns - 2 bolotas - 3 rebater bolota nos galhos reforçados - 4 redemoinho - 5 cápsulas" % [vida, defesa]

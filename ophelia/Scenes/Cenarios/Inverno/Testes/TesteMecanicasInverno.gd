extends Node2D
## Percurso de testes das mecânicas do Inverno. Usa a Ophelia REAL (movimento, planagem, lenço, vida, morte).
## O modo debug só libera as habilidades neste cenário (como no teste do Outono); nada é gravado.
## No teste o frio é mais rápido que o padrão para você ver a morte e a recuperação em poucos segundos.

@onready var personagem: Node = get_node_or_null("OPHELIA")
@onready var estado: Label = get_node_or_null("Interface/Estado") as Label
@onready var controlador: Node = get_node_or_null("ControladorCongelamento")

func _ready() -> void:

	if personagem != null and personagem.get("habilidades") != null:

		personagem.habilidades.definir_modo_debug(true)

func _process(_delta: float) -> void:

	if estado == null or personagem == null:

		return

	var vida: String = "?"
	var multiplicador: float = 1.0

	if personagem.get("vitalidade") != null:

		vida = "%s/%s" % [str(personagem.vitalidade.vida_atual), str(personagem.vitalidade.vida_maxima)]

	if personagem.get("modificadores") != null:

		multiplicador = personagem.modificadores.multiplicador_velocidade()

	var frio: String = "?"

	if controlador != null:

		frio = "%d%%" % int(round(controlador.porcentagem()))

	estado.text = "Vida: %s   |   Congelamento: %s   |   Velocidade x%.2f\nPercurso (esq. para dir.): 1 frio sem tocha - 2 tocha - 3 frio de novo - 4 plataforma deslizante - 5 flor de gelo - 6 cristal enganoso - 7 ponte que quebra ao pisar - 8 ponte que quebra ao prender o lenço - 9 vento vertical - 10 vento diagonal" % [vida, frio, multiplicador]

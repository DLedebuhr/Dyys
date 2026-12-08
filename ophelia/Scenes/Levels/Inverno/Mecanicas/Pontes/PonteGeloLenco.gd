extends "res://Scenes/Levels/Inverno/Mecanicas/Pontes/PonteGeloBase.gd"
## Versão B: ponte MAIS FRÁGIL, feita para ser usada como âncora do lenço.
## Quando a ponta do lenço prende nela, o gelo racha rápido (tempo_para_quebrar, padrão 0.55 s)
## e o ponto de sustentação quebra. O lenço é solto com a API pública (soltar_gancho) ANTES da colisão
## sumir, e a velocidade da Ophelia é limitada para não ser lançada.
## Não cria um segundo sistema de gancho: ela é um AnimatableBody2D na camada CenarioSolido, que o
## lenço já sabe prender (e o ponto de ancoragem acompanha o corpo).

@export_group("Lenço")
## true = continua rachando mesmo que a Ophelia solte o lenço antes.
@export var quebrar_mesmo_se_soltar: bool = true
## Limite da velocidade da Ophelia no instante da soltura (evita lançamentos absurdos).
@export_range(100.0, 2000.0, 10.0) var velocidade_maxima_ao_soltar: float = 700.0

var _lenco_preso: bool = false

# Atualizar a física
# ---------------------
# Observa o lenço da Ophelia.
func _physics_process(delta: float) -> void:

	super._physics_process(delta)
	_observar_lenco()

# Observar lenço
# ---------------------
# Detecta quando o gancho está preso nesta ponte.
func _observar_lenco() -> void:

	var jogador: CharacterBody2D = Util.encontrar_jogador(get_tree())
	var lenco = Util.lenco_do(jogador)   # sem tipo: lê as variáveis públicas do ControladorLenco

	if lenco == null or not ("alvo_gancho" in lenco):

		return

	var preso: bool = int(lenco.estado_atual) == int(lenco.EstadoLenco.GANCHO) and lenco.alvo_gancho == self

	if preso:

		_lenco_preso = true
		_iniciar_rachadura()

	elif _lenco_preso:

		_lenco_preso = false

		if not quebrar_mesmo_se_soltar:

			_cancelar_rachadura()

# Antes de quebrar
# ---------------------
# Solta o lenço de forma segura se ele ainda estiver preso aqui.
func _antes_de_quebrar() -> void:

	var jogador: CharacterBody2D = Util.encontrar_jogador(get_tree())
	var lenco = Util.lenco_do(jogador)

	if lenco == null or not ("alvo_gancho" in lenco):

		return

	if lenco.alvo_gancho == self:

		lenco.call("soltar_gancho")
		jogador.velocity = jogador.velocity.limit_length(velocidade_maxima_ao_soltar)

	_lenco_preso = false

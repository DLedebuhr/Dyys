extends Node
# Apenas ações do Input Map. Teclas físicas são configuradas no projeto Godot.
const ACOES: Array[StringName] = [
 &"ControlePular", &"ControlePropulsor", &"ControleAcaoLenco",
 &"ControleAtaqueLenco", &"ControleDefesaLenco",
 &"ControleSelecionarAtaqueAnterior", &"ControleSelecionarAtaqueProximo",
]
# O clique esquerdo pertence apenas ao gancho; ataques usam o direito.
var habilitada: bool = true
var _pedidos: Array[Dictionary] = []
var _pressionadas: Dictionary = {}
var _soltas: Dictionary = {}

# Preparar o nó
# ---------------------
# Configura referências, sinais e estado inicial.
func _ready() -> void:

	# O ZIP da personagem não inclui project.godot. Ajustar a ação em execução
	# preserva o Input Map do projeto e impede S de acionar o propulsor.
	if InputMap.has_action(&"ControlePropulsor"):
		for tecla in InputMap.action_get_events(&"ControlePropulsor"):
			if tecla is InputEventKey and (tecla.keycode == KEY_S or tecla.physical_keycode == KEY_S):
				InputMap.action_erase_event(&"ControlePropulsor", tecla)
		var tem_shift: bool = false
		for tecla in InputMap.action_get_events(&"ControlePropulsor"):
			if tecla is InputEventKey and (tecla.keycode == KEY_SHIFT or tecla.physical_keycode == KEY_SHIFT):
				tem_shift = true
		if not tem_shift:
			var tecla_shift := InputEventKey.new()
			tecla_shift.keycode = KEY_SHIFT
			InputMap.action_add_event(&"ControlePropulsor", tecla_shift)

	for acao in ACOES + [&"ControleAndarEsquerda", &"ControleAndarDireita", &"ControleVooSubir", &"ControleVooDescer"]:

		if not InputMap.has_action(acao):

			push_error("OPHELIA: falta a ação '%s' no InputMap. Configure essa ação no Mapa de Entrada do projeto." % acao)

# Receber comandos disponíveis
# ---------------------
# Trata os comandos que a interface ainda não consumiu.
func _unhandled_input(event: InputEvent) -> void:

	if not habilitada:

		return

	if event is InputEventKey and event.echo:

		return

	for acao in ACOES + [&"ControleAndarEsquerda", &"ControleAndarDireita"]:

		if not InputMap.has_action(acao):

			continue

		if event.is_action_pressed(acao):

			_pressionadas[acao] = true

			if acao in ACOES:
				_pedidos.append({"acao": acao, "mouse": get_parent().get_global_mouse_position()})

		elif event.is_action_released(acao):

			_soltas[acao] = true

			if acao == &"ControleAcaoLenco":

				_pedidos.append({"acao": &"ControleSoltarGancho", "mouse": Vector2.ZERO})

# Injetar pedido
# ---------------------
# Usado pelas cinemáticas: registra uma ação do Input Map existente como se o jogador a tivesse
# pressionado, sem criar ações novas. Funciona mesmo com a entrada real desabilitada.
func injetar_pedido(acao: StringName, mouse: Vector2 = Vector2.ZERO) -> void:

	_pressionadas[acao] = true

	if acao in ACOES:

		_pedidos.append({"acao": acao, "mouse": mouse})

# Pressionou
# ---------------------
# Processa pressionou.
func pressionou(acao: StringName) -> bool:

	return _pressionadas.has(acao)

# Soltou
# ---------------------
# Processa soltou.
func soltou(acao: StringName) -> bool:

	return _soltas.has(acao)

# Retirar pedidos
# ---------------------
# Retira pedidos.
func retirar_pedidos() -> Array[Dictionary]:

	var resultado: Array[Dictionary] = _pedidos.duplicate()
	_pedidos.clear()
	return resultado

# Limpar quadro
# ---------------------
# Limpa quadro.
func limpar_quadro() -> void:

	_pressionadas.clear()
	_soltas.clear()

extends CanvasLayer

@export_group("Mensagens por tipo")
@export var mensagem_fruta: String = "COLETAR"
@export var mensagem_vida: String = "COLETAR"
@export var mensagem_habilidade: String = "APRENDER"
@export var intervalo_consulta: float = 0.1

@onready var texto: Label = $Margem/Texto

var _jogador: CharacterBody2D
var _alvo: Node2D
var _espera: float = 0.0

# Mensagem de conclusao da demo, no mesmo lugar dos avisos de interacao.
@export_group("Demo")
@export_range(1.0, 120.0, 0.5, "suffix:s") var espera_demo: float = 15.0
@export_range(1.0, 30.0, 0.5, "suffix:s") var duracao_mensagem_demo: float = 6.0
var _timer_demo: Timer
var _timer_aviso: Timer
var _aviso_demo_ativo: bool = false
var _demo_ja_agendada: bool = false

# Preparar o indicador
# ---------------------
# Mantém a mensagem independente da câmera e oculta ao iniciar.
func _ready() -> void:

	texto.hide()
	add_to_group("indicador_mensagens_hub")
	_timer_demo = Timer.new()
	_timer_demo.one_shot = true
	add_child(_timer_demo)
	_timer_demo.timeout.connect(_exibir_demo_concluida)
	_timer_aviso = Timer.new()
	_timer_aviso.one_shot = true
	add_child(_timer_aviso)
	_timer_aviso.timeout.connect(_encerrar_aviso_demo)

# Consultar os interativos próximos
# ---------------------
# Centraliza a busca em dez consultas por segundo, em vez de uma busca por fruta.
func _process(delta: float) -> void:

	if get_tree().paused:

		texto.hide()
		return

	_espera -= delta

	if _espera > 0.0:

		return

	_espera = maxf(intervalo_consulta, 0.02)
	_atualizar_alvo()

# Escolher a mensagem disponível
# ---------------------
# Usa o mesmo alvo para o texto e para o próximo comando de interação.
func _atualizar_alvo() -> void:

	if not is_instance_valid(_jogador):

		_jogador = get_tree().get_first_node_in_group("jogador") as CharacterBody2D

	# O aviso de demo tem prioridade visual, sem interromper as interacoes.
	if _aviso_demo_ativo:
		texto.text = "Demo concluída!"
		texto.show()
		return

	_alvo = InteracaoProxima.escolher(_jogador)
	texto.visible = is_instance_valid(_alvo) and not get_tree().paused

	if not texto.visible:

		return

	var mensagem: String = mensagem_fruta

	if _alvo.has_signal("vida_maxima_aumentada"):

		mensagem = mensagem_vida

	elif _alvo.has_signal("habilidade_habilitada"):

		mensagem = mensagem_habilidade

	if _alvo.has_method("obter_mensagem_interacao"):

		mensagem = str(_alvo.call("obter_mensagem_interacao"))

	var acao: StringName = StringName(_alvo.get("acao_interagir"))
	texto.text = "%s [ %s ]" % [mensagem, _nome_tecla(acao)]

# Identificar a tecla configurada
# ---------------------
# Lê o Mapa de Entrada sem criar nem alterar ações.
func _nome_tecla(acao: StringName) -> String:

	if not InputMap.has_action(acao):

		return "SEM TECLA"

	for evento in InputMap.action_get_events(acao):

		if evento is InputEventKey:

			var tecla: int = evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode
			return OS.get_keycode_string(tecla)

		if evento is InputEventMouseButton:

			return "MOUSE %d" % evento.button_index

		if evento is InputEventJoypadButton:

			return evento.as_text()

	return "SEM TECLA"

# Acionar somente o objeto indicado
# ---------------------
# Ignora repetição e revalida alcance e disponibilidade antes de interagir.
func _unhandled_input(event: InputEvent) -> void:

	if get_tree().paused or not is_instance_valid(_alvo) or not is_instance_valid(_jogador):

		return

	if event is InputEventKey and event.echo:

		return

	var acao: StringName = StringName(_alvo.get("acao_interagir"))

	if not InputMap.has_action(acao) or not event.is_action_pressed(acao):

		return

	if bool(_alvo.call("pode_interagir", _jogador)) and bool(_alvo.call("interagir", _jogador)):

		get_viewport().set_input_as_handled()

	_atualizar_alvo()

# Dispara uma unica vez apos a primeira encapsulacao bem-sucedida.
func agendar_demo_concluida() -> void:
	if _timer_demo == null or _demo_ja_agendada:
		return
	_demo_ja_agendada = true
	_timer_demo.start(espera_demo)

func _exibir_demo_concluida() -> void:
	_aviso_demo_ativo = true
	texto.text = "Demo concluída!"
	texto.show()
	_timer_aviso.start(duracao_mensagem_demo)

func _encerrar_aviso_demo() -> void:
	_aviso_demo_ativo = false
	_atualizar_alvo()

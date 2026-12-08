@tool
extends Node2D

signal capsula_preenchida(jogador: CharacterBody2D)

@export_group("Interação")
@export var acao_interagir: StringName = &"ControleInteragir"
@export_range(10.0, 500.0, 1.0) var distancia_coleta: float = 100.0
@export var acompanhar_bacias: bool = true
@export var mensagem_encher: String = "ENCHER CÁPSULA"
@export var mensagem_sem_capsulas: String = "SEM CÁPSULAS DISPONÍVEIS"

@export_group("Paleta da água")
## Desligada inicialmente para preservar as cores individuais já editadas na cena.
## Ligue para aplicar uma única paleta às quatro quedas, às bacias e à espuma.
@export var usar_paleta_global: bool = false
@export var cor_agua: Color = Color("83dfe9")
@export var cor_base_agua: Color = Color(0.61, 0.78, 0.84, 1.0)
@export var cor_reflexo_claro: Color = Color(0.96, 0.95, 1.0, 1.0)
@export var cor_reflexo_escuro: Color = Color(0.81, 0.80, 0.90, 1.0)
@export var cor_reflexo_suave: Color = Color(0.96, 1.0, 1.0, 1.0)
@export var cor_luz_chegada: Color = Color(0.91, 1.0, 0.94, 1.0)
@export var cor_espuma: Color = Color(0.93, 0.93, 0.93, 1.0)
@export var cor_espuma_clara: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var cor_respingo: Color = Color(0.72, 0.92, 0.97, 1.0)
@export var cor_linha_superficie: Color = Color(0.83, 0.96, 0.97, 0.55)

var _assinatura_paleta: Array = []
var _paleta_estava_ativa: bool = false
var _cores_individuais_originais: Dictionary = {}

@export_group("Som ao encher")
@export var som_encher: AudioStream
@export var barramento_som: StringName = &"Master"
@export var volume_encher_db: float = 0.0

var _avisou_integracao: bool = false


# Preparar a fonte e acompanhar os pontos de coleta.
# A profundidade visual da personagem não é controlada pela Seiva.
func _ready() -> void:
	_atualizar_pontos()
	_atualizar_paleta()


func _process(_delta: float) -> void:
	_atualizar_pontos()
	_atualizar_paleta()


# Aplicar a paleta global somente quando os valores mudam.
# Não altera posições, física, tempos, som ou parâmetros das animações.
func _atualizar_paleta() -> void:
	if not is_node_ready():
		return
	if not usar_paleta_global:
		if _paleta_estava_ativa:
			_restaurar_cores_individuais()
		_assinatura_paleta.clear()
		_paleta_estava_ativa = false
		return
	var assinatura: Array = [cor_agua, cor_base_agua, cor_reflexo_claro,
		cor_reflexo_escuro, cor_reflexo_suave, cor_luz_chegada,
		cor_espuma, cor_espuma_clara, cor_respingo, cor_linha_superficie]
	if _paleta_estava_ativa and assinatura == _assinatura_paleta:
		return
	if not _paleta_estava_ativa:
		_guardar_cores_individuais()
	_paleta_estava_ativa = true
	_assinatura_paleta = assinatura
	for nome in ["Queda12Esquerda", "Queda12Direita", "Queda23Esquerda", "Queda23Direita"]:
		var queda: Node = get_node_or_null("Agua/" + nome)
		if queda == null:
			continue
		queda.set("tom", cor_agua)
		queda.set("cor_base_agua", cor_base_agua)
		queda.set("cor_reflexo_claro", cor_reflexo_claro)
		queda.set("cor_reflexo_escuro", cor_reflexo_escuro)
		queda.set("cor_reflexo_suave", cor_reflexo_suave)
		queda.set("cor_luz_chegada", cor_luz_chegada)
	for i in range(1, 4):
		var reservatorio: Node = get_node_or_null("Agua/Ponto%d/Agua" % i)
		if reservatorio == null:
			continue
		reservatorio.set("tom", cor_agua)
		reservatorio.set("cor_base_agua", cor_base_agua)
		reservatorio.set("cor_reflexo_claro", cor_reflexo_claro)
		reservatorio.set("cor_reflexo_escuro", cor_reflexo_escuro)
		reservatorio.set("cor_respingo", cor_respingo)
		reservatorio.set("cor_linha_superficie", cor_linha_superficie)
	for espuma in ["Bacia2", "Bacia3", "Bacia4", "Bacia5"]:
		var no_espuma: Node = get_node_or_null("Espuma/" + espuma)
		if no_espuma == null:
			continue
		no_espuma.set("cor_espuma", cor_espuma)
		no_espuma.set("cor_espuma_clara", cor_espuma_clara)
		no_espuma.queue_redraw()


# Salvar as cores preexistentes antes de aplicar a paleta.
func _guardar_cores_individuais() -> void:
	_cores_individuais_originais.clear()
	for caminho in _caminhos_elementos_paleta():
		var no: Node = get_node_or_null(caminho)
		if no == null:
			continue
		var nomes: Array[String] = ["tom", "cor_base_agua", "cor_reflexo_claro", "cor_reflexo_escuro"]
		if caminho.begins_with("Agua/Queda"):
			nomes.append_array(["cor_reflexo_suave", "cor_luz_chegada"])
		elif caminho.begins_with("Agua/Ponto"):
			nomes.append_array(["cor_respingo", "cor_linha_superficie"])
		else:
			nomes = ["cor_espuma", "cor_espuma_clara"]
		var cores: Dictionary = {}
		for nome in nomes:
			cores[nome] = no.get(nome)
		_cores_individuais_originais[caminho] = cores


func _restaurar_cores_individuais() -> void:
	for caminho in _cores_individuais_originais:
		var no: Node = get_node_or_null(caminho)
		if no == null:
			continue
		var cores: Dictionary = _cores_individuais_originais[caminho]
		for nome in cores:
			no.set(nome, cores[nome])
	_cores_individuais_originais.clear()


func _caminhos_elementos_paleta() -> Array[String]:
	return [
		"Agua/Queda12Esquerda", "Agua/Queda12Direita",
		"Agua/Queda23Esquerda", "Agua/Queda23Direita",
		"Agua/Ponto1/Agua", "Agua/Ponto2/Agua", "Agua/Ponto3/Agua",
		"Espuma/Bacia2", "Espuma/Bacia3", "Espuma/Bacia4", "Espuma/Bacia5"
	]


# Atualizar os pontos de coleta
# ---------------------
# Usa o centro de cada bacia; desative o acompanhamento para posicionar manualmente.
func _atualizar_pontos() -> void:

	if not is_node_ready():

		return

	for i in range(1, 4):

		var ponto: Marker2D = get_node("PontosColeta/Bacia%d" % i) as Marker2D

		if acompanhar_bacias:

			var agua: Node2D = get_node("Agua/Ponto%d/Agua" % i) as Node2D
			var dimensoes: Vector2 = agua.get("tamanho")
			ponto.global_position = agua.to_global(dimensoes * 0.5)

		if not Engine.is_editor_hint():

			ponto.set("acao_interagir", acao_interagir)
			ponto.set("distancia_coleta", distancia_coleta)


# Consultar o inventário da personagem
# ---------------------
# Usa o mesmo nó Inventario empregado pelos demais coletáveis.
func _obter_inventario(jogador: CharacterBody2D) -> Node:

	if not is_instance_valid(jogador):

		return null

	return jogador.get_node_or_null("Inventario")


# Consultar cápsulas vazias
# ---------------------
# Considera apenas as cápsulas guardadas na bolsa, sem retirar ingredientes da oficina.
func possui_capsula(jogador: CharacterBody2D) -> bool:

	var inventario: Node = _obter_inventario(jogador)

	return inventario != null and inventario.has_method("possui_capsula_vazia") and bool(inventario.call("possui_capsula_vazia"))


# Escolher a mensagem da fonte
# ---------------------
# Mantém a indicação visível mesmo quando não existe cápsula para encher.
func obter_mensagem(jogador: CharacterBody2D) -> String:

	return mensagem_encher if possui_capsula(jogador) else mensagem_sem_capsulas


# Encher uma cápsula
# ---------------------
# Solicita uma troca atômica no mesmo espaço da bolsa, sem remover ou adicionar por etapas.
func encher_capsula(jogador: CharacterBody2D) -> bool:

	if Engine.is_editor_hint() or get_tree().paused or not possui_capsula(jogador):

		return false

	var inventario: Node = _obter_inventario(jogador)

	if not inventario.has_method("encher_capsula_com_seiva"):

		if not _avisou_integracao:

			_avisou_integracao = true
			push_warning("Seiva: adicione encher_capsula_com_seiva() ao script atual do inventário.")

		return false

	if not bool(inventario.call("encher_capsula_com_seiva")):

		return false

	_tocar_som(jogador.global_position)
	capsula_preenchida.emit(jogador)

	return true


# Tocar o preenchimento
# ---------------------
# Reproduz o efeito sonoro na posição da personagem que encheu a cápsula.
func _tocar_som(posicao: Vector2) -> void:

	if som_encher == null:

		return

	var audio: AudioStreamPlayer2D = $SomEncher
	audio.global_position = posicao
	audio.stream = som_encher
	audio.bus = barramento_som if AudioServer.get_bus_index(barramento_som) >= 0 else &"Master"
	audio.volume_db = volume_encher_db
	audio.play()

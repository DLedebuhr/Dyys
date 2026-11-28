class_name EntradaPortalAbertura
extends Node
## Cuida da entrada no portal da abertura: só quando Ophelia pisa em ZonaEntrada (e a entrada foi
## liberada) a sobreposição frontal é ativada e a transição para o tutorial começa. Reaproveita o
## entrar() do Portal comum, que já empilha as camadas e troca de cena com o clarão.
signal entrada_iniciada(corpo: Node2D)

var portal: PortalAbertura
var _liberada: bool = false
var _zona: Area2D

# Preparar o nó
# ---------------------
# Deve ser filho do PortalAbertura.
func _ready() -> void:

	portal = get_parent() as PortalAbertura

	if portal == null:

		push_error("EntradaPortalAbertura deve ser filho de um PortalAbertura.")
		return

	_zona = portal.get_node("ZonaEntrada") as Area2D
	_zona.body_entered.connect(_ao_entrar_zona)

# Liberar
# ---------------------
# A partir daqui, pisar em ZonaEntrada inicia a entrada. Antes disso, nada acontece
# e a sobreposição frontal continua desligada.
func liberar() -> void:

	_liberada = true

	for corpo in _zona.get_overlapping_bodies():

		_ao_entrar_zona(corpo)

# Ao entrar na zona
# ---------------------
# Reconhece o jogador pelo grupo e inicia a entrada uma única vez.
func _ao_entrar_zona(corpo: Node2D) -> void:

	if not _liberada or not corpo.is_in_group(portal.grupo_jogador):

		return

	_liberada = false
	entrada_iniciada.emit(corpo)
	portal.iniciar_entrada(corpo)

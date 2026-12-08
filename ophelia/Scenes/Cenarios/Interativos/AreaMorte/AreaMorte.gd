extends Area2D
## Área invisível que causa morte imediata ao jogador.
## Usa Vitalidade.matar() para manter as regras de inventário, chapéu e checkpoint.

@export var ativada: bool = true:
	set(valor):
		ativada = valor
		if is_inside_tree():
			monitoring = valor

func _ready() -> void:
	monitoring = ativada
	body_entered.connect(_ao_corpo_entrar)
	# Um jogador que já esteja dentro da área ao ativá-la também morre.
	call_deferred("_verificar_corpos_iniciais")

func _verificar_corpos_iniciais() -> void:
	if not ativada:
		return
	for corpo in get_overlapping_bodies():
		_ao_corpo_entrar(corpo)

func _ao_corpo_entrar(corpo: Node2D) -> void:
	if not ativada:
		return
	# A cena original da Ophelia possui um filho Vitalidade com método matar().
	# Outros corpos e objetos que caírem aqui são ignorados.
	var vitalidade: Node = corpo.get_node_or_null("Vitalidade")
	if vitalidade == null or not vitalidade.has_method("matar"):
		return
	# Morrer após o sinal físico evita desativar colisores enquanto
	# o PhysicsServer2D ainda está processando body_entered.
	vitalidade.call_deferred("matar", global_position)

extends Node2D
## Cena de teste do fundo de Inverno. Teclas: 1 = céu azul, 2 = céu azul com roxo, N = liga/desliga a neve, L = liga/desliga a estrela.
## Uma silhueta de personagem no centro mostra a neve de PERTO passando acima dela (a camada mais transparente).

@onready var fundo: FundoInverno = $FundoInverno
@onready var rotulo: Label = $Interface/Rotulo

func _ready() -> void:

	_atualizar_rotulo()

func _unhandled_input(evento: InputEvent) -> void:

	if not (evento is InputEventKey) or not evento.pressed or evento.echo:

		return

	match evento.keycode:

		KEY_1:

			fundo.paleta = FundoInverno.PaletaInverno.AZUL

		KEY_2:

			fundo.paleta = FundoInverno.PaletaInverno.AZUL_COM_ROXO

		KEY_N:

			fundo.neve_ativa = not fundo.neve_ativa

		KEY_L:

			fundo.estrela_ativa = not fundo.estrela_ativa

	_atualizar_rotulo()

func _atualizar_rotulo() -> void:

	var nome: String = "azul com roxo" if fundo.paleta == FundoInverno.PaletaInverno.AZUL_COM_ROXO else "azul"
	rotulo.text = "Fundo de Inverno (noite) - céu %s   |   1: azul   2: azul com roxo   N: neve %s   L: estrela %s" % [nome, "ligada" if fundo.neve_ativa else "desligada", "ligada" if fundo.estrela_ativa else "desligada"]

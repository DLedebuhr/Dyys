extends Node2D
## Cena de teste do fundo de Inverno. Teclas: 1 = paleta padrão, 2 = profunda, 3 = clara,
## N = liga/desliga a neve, L = liga/desliga a estrela, A = liga/desliga a aurora.

@onready var fundo: FundoInverno = $FundoInverno
@onready var rotulo: Label = $Interface/Rotulo

func _ready() -> void:

	_atualizar_rotulo()

func _unhandled_input(evento: InputEvent) -> void:

	if not (evento is InputEventKey) or not evento.pressed or evento.echo:

		return

	match evento.keycode:

		KEY_1:
			fundo.paleta_fundo = FundoInverno.PaletaFundoInverno.PADRAO

		KEY_2:
			fundo.paleta_fundo = FundoInverno.PaletaFundoInverno.PROFUNDA

		KEY_3:
			fundo.paleta_fundo = FundoInverno.PaletaFundoInverno.CLARA

		KEY_N:
			fundo.neve_ativa = not fundo.neve_ativa

		KEY_L:
			fundo.estrela_ativa = not fundo.estrela_ativa

		KEY_A:
			fundo.aurora_ativa = not fundo.aurora_ativa

	_atualizar_rotulo()

func _nome_paleta() -> String:

	match fundo.paleta_fundo:
		FundoInverno.PaletaFundoInverno.PROFUNDA:
			return "profunda"
		FundoInverno.PaletaFundoInverno.CLARA:
			return "clara"
		_:
			return "padrão"

func _atualizar_rotulo() -> void:

	rotulo.text = "Fundo de Inverno - paleta %s   |   1: padrão   2: profunda   3: clara   A: aurora %s   N: neve %s   L: estrela %s" % [_nome_paleta(), "ligada" if fundo.aurora_ativa else "desligada", "ligada" if fundo.neve_ativa else "desligada", "ligada" if fundo.estrela_ativa else "desligada"]

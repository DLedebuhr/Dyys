extends "res://Scenes/Levels/Inverno/Mecanicas/Pontes/PonteGeloBase.gd"
## Versão A: a ponte racha e quebra DEPOIS que a Ophelia pisa nela.
## Dá tempo de perceber o perigo e saltar (tempo_para_quebrar, padrão 1.6 s).
## Cada instância tem os próprios tempos, artes e polígonos.

# Ao pousar
# ---------------------
# Chamado pela base quando a personagem pisa na ponte.
func _ao_pousar(_corpo: CharacterBody2D, _velocidade_vertical: float) -> void:

	_iniciar_rachadura()

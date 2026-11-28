extends "res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/GalhosBase.gd"
## Galhos reforçados: IMUNES aos ataques comuns do lenço.
## Só quebram com receber_dano_explosao() (disparado pela explosão das bolotas).
## O tipo de dano é decidido pelo MÉTODO chamado, nunca pelo nome do nó de origem.

@export_group("Resistência a explosões")
@export_range(1, 20, 1) var explosoes_necessarias: int = 1
@export_group("Golpes comuns")
@export var tremer_ao_receber_golpe_comum: bool = true

# Receber dano
# ---------------------
# O lenço chama este método; retornar false significa "bloqueado".
func receber_dano(_quantidade: int = 1) -> bool:

	if esta_quebrado():

		return false

	golpe_ignorado.emit()

	if tremer_ao_receber_golpe_comum:

		_tremer(intensidade_tremor * 0.35)

	return false

func receber_golpe(quantidade: int, _inicio: Vector2, _fim: Vector2) -> bool:

	return receber_dano(quantidade)

# Receber dano de explosão
# ---------------------
func receber_dano_explosao(_dano: int, _origem: Vector2, fonte: Node = null) -> bool:

	if esta_quebrado() or _fonte_repetida(fonte):

		return false

	var contou: bool = _receber_unidades(1.0, float(explosoes_necessarias))

	if contou:

		explosao_recebida.emit(progresso_dano())

	return contou

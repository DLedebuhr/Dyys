extends "res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/GalhosBase.gd"
## Galhos comuns: quebram com os golpes do lenço (corte e projétil) e também com explosões.
## O lenço chama receber_dano()/receber_golpe(); explosões chamam receber_dano_explosao().

@export_group("Resistência")
## 0 = cada golpe vale 1 (use "golpes_necessarios"); 1 = o dano do golpe é descontado de "resistencia".
@export_enum("Por golpes", "Por pontos de dano") var modo_resistencia: int = 0
@export_range(1, 50, 1) var golpes_necessarios: int = 3
@export_range(1.0, 500.0, 1.0) var resistencia: float = 30.0
@export_range(0.0, 1.0, 0.05) var intervalo_minimo_entre_golpes: float = 0.2
@export_group("Explosões")
@export var aceita_explosoes: bool = true
@export var explosao_destroi_imediatamente: bool = true
## Usado só se a explosão não destruir de uma vez (modo "Por golpes").
@export_range(1, 20, 1) var golpes_por_explosao: int = 2

var _ultimo_golpe_ms: int = -100000

# Receber dano
# ---------------------
# Chamado pelo ataque do lenço (via OpheliaDano). Retorna true se o golpe contou.
func receber_dano(quantidade: int = 1) -> bool:

	if esta_quebrado():

		return false

	var agora: int = Time.get_ticks_msec()

	if agora - _ultimo_golpe_ms < int(intervalo_minimo_entre_golpes * 1000.0):

		return false

	_ultimo_golpe_ms = agora
	var unidades: float = 1.0 if modo_resistencia == 0 else float(maxi(quantidade, 1))
	var necessario: float = float(golpes_necessarios) if modo_resistencia == 0 else resistencia
	var contou: bool = _receber_unidades(unidades, necessario)

	if contou:

		golpeado.emit(progresso_dano())

	return contou

# Receber golpe
# ---------------------
# Variante usada quando o lenço informa o trajeto do golpe.
func receber_golpe(quantidade: int, _inicio: Vector2, _fim: Vector2) -> bool:

	return receber_dano(quantidade)

# Receber dano de explosão
# ---------------------
func receber_dano_explosao(dano: int, _origem: Vector2, fonte: Node = null) -> bool:

	if not aceita_explosoes or esta_quebrado() or _fonte_repetida(fonte):

		return false

	if explosao_destroi_imediatamente:

		explosao_recebida.emit(1.0)
		quebrar()
		return true

	var unidades: float = float(golpes_por_explosao) if modo_resistencia == 0 else float(maxi(dano, 1)) * 10.0
	var necessario: float = float(golpes_necessarios) if modo_resistencia == 0 else resistencia
	var contou: bool = _receber_unidades(unidades, necessario)

	if contou:

		explosao_recebida.emit(progresso_dano())

	return contou

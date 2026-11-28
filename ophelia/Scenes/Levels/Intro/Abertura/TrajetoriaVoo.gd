class_name TrajetoriaVoo
extends Path2D
## Trajetória de voo da abertura. É um Path2D: os pontos e as alças Bézier se editam direto na Godot
## (selecione este nó e arraste os pontos na tela; Shift+clique cria pontos, alças ficam em cada ponto).
##
## Em jogo, Ophelia voa como LUZ (a mesma forma do voo debug, via VooDebug) ao longo da curva,
## com aceleração suave no início e desaceleração no final. No fim a luz vira boneca e a física
## volta: ela pousa pela gravidade e pela colisão.
signal voo_iniciado
signal voo_concluido
signal progresso_alterado(progresso: float)

@export_group("Tempo")
## Duração total do voo, em segundos.
@export_range(1.0, 60.0, 0.1) var duracao: float = 11.0
## Fração do tempo gasta acelerando no começo (0 a 0.5).
@export_range(0.0, 0.5, 0.01) var fracao_aceleracao: float = 0.12
## Fração do tempo gasta desacelerando perto da plataforma (0 a 0.8).
@export_range(0.0, 0.8, 0.01) var fracao_desaceleracao: float = 0.32
## Velocidade ao chegar ao fim da curva, relativa à de cruzeiro (0 = para; 0.2 = pousa com um resto de embalo).
@export_range(0.0, 1.0, 0.01) var velocidade_final_relativa: float = 0.22
var jogador: CharacterBody2D
var _ativo: bool = false
var _tempo: float = 0.0
var _comprimento: float = 0.0
var _normalizador: float = 1.0
var _voo: Node

# Preparar o nó
# ---------------------
# O voo só roda depois de iniciar().
func _ready() -> void:

	set_physics_process(false)

# Posição inicial
# ---------------------
# Ponto global onde o voo começa.
func posicao_inicial_global() -> Vector2:

	if curve == null or curve.point_count == 0:

		return global_position

	return to_global(curve.get_point_position(0))

# Posição final
# ---------------------
# Ponto global onde o voo termina (acima da plataforma de pouso).
func posicao_final_global() -> Vector2:

	if curve == null or curve.point_count == 0:

		return global_position

	return to_global(curve.get_point_position(curve.point_count - 1))

# Iniciar o voo
# ---------------------
# Ophelia vira luz no começo da curva e passa a ser conduzida. Termina em voo_concluido.
func iniciar(corpo: CharacterBody2D) -> bool:

	if corpo == null or curve == null or curve.point_count < 2:

		push_error("TrajetoriaVoo: precisa de um jogador e de uma curva com pelo menos 2 pontos.")
		return false

	jogador = corpo
	_voo = jogador.find_child("VooDebug", true, false)

	if _voo == null:

		push_error("TrajetoriaVoo: o jogador não tem o nó VooDebug (forma de luz).")
		return false

	_comprimento = curve.get_baked_length()

	if _comprimento < 1.0:

		push_error("TrajetoriaVoo: a curva tem comprimento zero.")
		return false

	_normalizador = _distancia_normalizada(1.0)
	_tempo = 0.0
	jogador.global_position = posicao_inicial_global()
	_voo.call("entrar_forma_luz_instantaneo")
	_ativo = true
	set_physics_process(true)
	voo_iniciado.emit()
	return true

# Cancelar o voo
# ---------------------
# Interrompe a condução e devolve a forma de boneca no ponto em que está.
func cancelar() -> void:

	if not _ativo:

		return

	_ativo = false
	set_physics_process(false)

	if is_instance_valid(_voo):

		_voo.call("sair_forma_luz")

# Atualizar a física
# ---------------------
# Avança a luz pela curva com o perfil de velocidade configurado.
func _physics_process(delta: float) -> void:

	if not _ativo or not is_instance_valid(jogador):

		return

	_tempo += delta
	var x: float = clampf(_tempo / maxf(duracao, 0.01), 0.0, 1.0)
	var distancia: float = _comprimento * _distancia_normalizada(x) / _normalizador
	jogador.global_position = to_global(curve.sample_baked(distancia, true))
	progresso_alterado.emit(x)

	if x >= 1.0:

		_concluir()

# Concluir o voo
# ---------------------
# A luz vira boneca e a física volta: o pouso acontece pela gravidade e pelas colisões reais.
func _concluir() -> void:

	_ativo = false
	set_physics_process(false)
	jogador.olhando_esquerda = false
	_voo.call("sair_forma_luz")
	await _voo.voo_encerrado
	voo_concluido.emit()

# Tangente
# ---------------------
# Direção da curva na distância (em pixels) informada, no espaço global.
func _tangente_em(distancia: float) -> Vector2:

	var a: Vector2 = to_global(curve.sample_baked(maxf(distancia - 6.0, 0.0), true))
	var b: Vector2 = to_global(curve.sample_baked(minf(distancia + 6.0, _comprimento), true))
	var v: Vector2 = b - a

	if v.length() < 0.001:

		return Vector2.RIGHT

	return v.normalized()

# Velocidade relativa
# ---------------------
# Perfil trapezoidal suave: sobe, mantém e desacelera até a velocidade final.
func _velocidade_relativa(x: float) -> float:

	var a: float = maxf(fracao_aceleracao, 0.0001)
	var b: float = maxf(fracao_desaceleracao, 0.0001)
	var vf: float = velocidade_final_relativa

	if x < a:

		return smoothstep(0.0, 1.0, x / a)

	if x > 1.0 - b:

		var k: float = (x - (1.0 - b)) / b
		return lerpf(1.0, vf, smoothstep(0.0, 1.0, k))

	return 1.0

# Distância normalizada
# ---------------------
# Integral numérica do perfil de velocidade: dá a fração do caminho percorrida até o instante x.
func _distancia_normalizada(x: float) -> float:

	var passos: int = 200
	var total: float = 0.0
	var h: float = x / float(passos)

	for i in passos:

		total += _velocidade_relativa((float(i) + 0.5) * h) * h

	return total

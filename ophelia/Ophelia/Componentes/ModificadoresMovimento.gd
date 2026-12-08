extends RefCounted
## Modificadores externos de movimento da Ophelia (Inverno).
## Vive em Ophelia.modificadores. Não substitui nenhum sistema: apenas empilha
##   - multiplicadores de velocidade NOMEADOS (frutas, congelamento...), que se multiplicam entre si;
##   - correntes de vento registradas pelas áreas de CorrenteVento.
##
## velocidade_final = velocidade_base * produto(multiplicadores) + vento_x
##
## Cada dono (congelamento, fruta...) mexe só no próprio nome, então nunca sobrescreve o dos outros.

const MULTIPLICADOR_MINIMO: float = 0.05
const MULTIPLICADOR_MAXIMO: float = 4.0
## Quão rápido a deriva do vento some quando a personagem sai da corrente (px/s por segundo).
const DESACELERACAO_SAIDA_VENTO: float = 900.0

## Deriva horizontal causada pelo vento (somada ao movimento normal em MovimentoOphelia).
var vento_x: float = 0.0

var corpo
var _multiplicadores: Dictionary = {}   # StringName -> float
var _ventos: Array = []                 # WeakRef de nós com vento_para() e aceleracao_para()
var _gelo: Dictionary = {}              # parâmetros do piso escorregadio atual (vazio = piso normal)
var _tempo_sem_gelo: float = 0.0

# Configurar o componente
# ---------------------
# Guarda a referência da Ophelia.
func configurar(coordenador) -> void:

	corpo = coordenador

# Definir multiplicador
# ---------------------
# Cria ou atualiza o multiplicador de uma origem (ex.: &"congelamento", &"fruta").
func definir_multiplicador(origem: StringName, valor: float) -> void:

	_multiplicadores[origem] = maxf(valor, 0.0)

# Remover multiplicador
# ---------------------
# Remove o multiplicador de uma origem (volta a valer 1 para ela).
func remover_multiplicador(origem: StringName) -> void:

	_multiplicadores.erase(origem)

# Tem multiplicador
# ---------------------
# Informa se a origem tem um multiplicador ativo.
func tem_multiplicador(origem: StringName) -> bool:

	return _multiplicadores.has(origem)

# Multiplicador da origem
# ---------------------
# Valor atual de uma origem (1.0 se não existir).
func multiplicador_de(origem: StringName) -> float:

	return float(_multiplicadores.get(origem, 1.0))

# Multiplicador de velocidade
# ---------------------
# Produto de todos os multiplicadores nomeados, limitado a uma faixa segura.
func multiplicador_velocidade() -> float:

	var total: float = 1.0

	for valor in _multiplicadores.values():

		total *= float(valor)

	return clampf(total, MULTIPLICADOR_MINIMO, MULTIPLICADOR_MAXIMO)

# Registrar vento
# ---------------------
# Chamado pela CorrenteVento quando a Ophelia entra na área.
func registrar_vento(no: Node) -> void:

	for referencia in _ventos:

		if (referencia as WeakRef).get_ref() == no:

			return

	_ventos.append(weakref(no))

# Remover vento
# ---------------------
# Chamado pela CorrenteVento quando a Ophelia sai da área.
func remover_vento(no: Node) -> void:

	for i in range(_ventos.size() - 1, -1, -1):

		var atual: Object = (_ventos[i] as WeakRef).get_ref()

		if atual == null or atual == no:

			_ventos.remove_at(i)

# Em gelo
# ---------------------
# true enquanto ela pisa numa superfície escorregadia.
func em_gelo() -> bool:

	return not _gelo.is_empty()

# Calcular velocidade horizontal
# ---------------------
# Piso normal: velocidade imediata (alvo + vento). Piso escorregadio: inércia, com aceleração
# baixa ao andar e atrito baixo ao soltar (a Ophelia desliza).
func calcular_velocidade_x(atual: float, alvo: float, delta: float) -> float:

	if not _gelo.is_empty() and corpo.is_on_floor():

		var andando: bool = absf(alvo) > 0.01
		var aceleracao: float = float(_gelo.get("aceleracao", 1100.0))
		var atrito: float = float(_gelo.get("atrito", 260.0))
		var inverteu: bool = andando and absf(atual) > 1.0 and signf(atual) != signf(alvo)
		var passo: float = (aceleracao + atrito) if inverteu else (aceleracao if andando else atrito)
		return move_toward(atual, alvo, passo * delta)

	return alvo + vento_x

# Detectar gelo
# ---------------------
# Olha o piso em que ela pisou no último move_and_slide (nó com parametros_gelo()).
func _detectar_gelo(delta: float) -> void:

	var achou: bool = false

	if corpo.is_on_floor():

		for i in range(corpo.get_slide_collision_count()):

			var contato: KinematicCollision2D = corpo.get_slide_collision(i)
			var alvo: Object = contato.get_collider()

			if contato.get_normal().y < -0.45 and alvo != null and alvo.has_method("parametros_gelo"):

				_gelo = alvo.call("parametros_gelo")
				achou = true
				break

	if achou:

		_tempo_sem_gelo = 0.0

	else:

		_tempo_sem_gelo += delta

		if _tempo_sem_gelo > 0.12:

			_gelo = {}

# Limpar
# ---------------------
# Zera o vento (renascimento). Os multiplicadores continuam com seus donos.
func limpar() -> void:

	_ventos.clear()
	vento_x = 0.0
	_gelo = {}

# Atualizar
# ---------------------
# Chamado por Ophelia._physics_process logo depois da gravidade.
# O vento NUNCA liga a planagem: só empurra, e ajuda mais quando ela já está planando.
func atualizar(delta: float) -> void:

	if corpo == null:

		return

	_detectar_gelo(delta)
	var alvo: Vector2 = Vector2.ZERO
	var aceleracao: float = 0.0
	var preso_no_gancho: bool = corpo._em_gancho()

	for i in range(_ventos.size() - 1, -1, -1):

		var no: Object = (_ventos[i] as WeakRef).get_ref()

		if no == null or not is_instance_valid(no):

			_ventos.remove_at(i)
			continue

		if preso_no_gancho:

			continue   # o pêndulo do lenço manda; o vento não interfere

		alvo += no.call("vento_para", corpo)
		aceleracao = maxf(aceleracao, float(no.call("aceleracao_para", corpo)))

	vento_x = move_toward(vento_x, alvo.x, maxf(aceleracao, DESACELERACAO_SAIDA_VENTO) * delta)

	if aceleracao <= 0.0 or is_zero_approx(alvo.y):

		return
	# Componente vertical: empurra a velocidade vertical rumo ao alvo, sem "teletransportar".

	if alvo.y < 0.0 and corpo.velocity.y > alvo.y:

		corpo.velocity.y = move_toward(corpo.velocity.y, alvo.y, aceleracao * delta)

	elif alvo.y > 0.0 and corpo.velocity.y < alvo.y:

		corpo.velocity.y = move_toward(corpo.velocity.y, alvo.y, aceleracao * delta)

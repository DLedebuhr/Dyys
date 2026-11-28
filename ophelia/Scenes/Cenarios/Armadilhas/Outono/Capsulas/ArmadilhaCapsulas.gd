extends StaticBody2D
## Mecanismo vegetal que lança cápsulas-bumerangue para baixo quando Ophelia passa pelo sensor.
## Cada cápsula volta ao marcador de PontosLancamento de onde saiu. Respeita artes, polígonos,
## sensor e marcadores editados na cena; nada é redimensionado por código.

signal disparou_capsula(ponto: Marker2D)
signal capsula_rebatida(velocidade_nova: Vector2)
signal capsula_acertou(dano: int)
signal ciclo_concluido()

const CENA_CAPSULA: PackedScene = preload("res://Scenes/Cenarios/Armadilhas/Outono/Capsulas/CapsulaBumerangue.tscn")
const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")

enum Fase { PRONTA, DISPARANDO, AGUARDANDO, RECARGA }

@export_group("Disparo")
@export_range(1, 16, 1) var quantidade_capsulas: int = 2
@export_range(0.01, 10.0, 0.01) var intervalo_disparos: float = 0.35
@export_range(0.0, 60.0, 0.05) var tempo_recarga: float = 1.5
@export var repetir_enquanto_presente: bool = true
@export_group("Trajeto")
@export_range(50.0, 4000.0, 10.0) var velocidade_ida: float = 650.0
@export_range(50.0, 4000.0, 10.0) var velocidade_retorno: float = 900.0
@export_range(20.0, 5000.0, 10.0) var distancia_maxima: float = 520.0
@export_range(0.05, 3.0, 0.05) var tempo_desaceleracao: float = 0.3
@export_range(0.0, 10.0, 0.05) var tempo_espera_antes_do_retorno: float = 0.25
@export_group("Rebatimento")
@export_enum("Orientação da Ophelia", "Mira do lenço", "Normal do escudo", "Direção fixa") var modo_rebatimento: int = 0
@export_range(50.0, 4000.0, 10.0) var forca_rebatimento: float = 750.0
@export_range(-85.0, 85.0, 1.0) var angulo_rebatimento: float = 25.0
@export var direcao_rebatimento: Vector2 = Vector2(1.0, -0.5)
@export_range(0.05, 5.0, 0.05) var tempo_voo_rebatimento: float = 0.5
@export_group("Ataque do lenço")
@export_enum("Destruir", "Desviar", "Iniciar o retorno antes") var reacao_ataque: int = 0
@export_group("Dano")
@export_range(0, 20, 1) var dano: int = 1
@export_group("Detecção e colisão")
@export_flags_2d_physics var mascara_sensor: int = CamadasFisica.JOGADOR
@export_flags_2d_physics var mascara_capsula: int = CamadasFisica.SOLIDOS | CamadasFisica.JOGADOR

var fase: Fase = Fase.PRONTA

var _restantes: int = 0
var _tempo: float = 0.0
var _ativas: Dictionary = {}
var _disparo_da_direita: bool = false

@onready var sensor_inferior: Area2D = $SensorInferior
@onready var pontos_lancamento: Node2D = $PontosLancamento
@onready var modelo: Sprite2D = get_node_or_null("Recursos/CapsulaModelo") as Sprite2D
@onready var entrada_esquerda: Marker2D = get_node_or_null("MarcadoresEntrada/EntradaEsquerda") as Marker2D
@onready var entrada_direita: Marker2D = get_node_or_null("MarcadoresEntrada/EntradaDireita") as Marker2D

func _ready() -> void:

	sensor_inferior.collision_mask = mascara_sensor
	sensor_inferior.monitoring = true
	sensor_inferior.body_entered.connect(_ao_passar_embaixo)

# Ativar
# ---------------------
# Inicia um ciclo de disparos (também pode ser chamado por outros nós/sinais).
func ativar() -> void:

	if fase != Fase.PRONTA:

		return

	_restantes = maxi(1, quantidade_capsulas)
	_tempo = 0.0
	fase = Fase.DISPARANDO

func _ao_passar_embaixo(corpo: Node2D) -> void:

	if _corpo_valido(corpo):

		if fase == Fase.PRONTA:

			_definir_lado_entrada(corpo)

		ativar()

func _corpo_valido(corpo: Node) -> bool:

	return is_instance_valid(corpo) and (DANO.eh_jogador(corpo) or corpo is CharacterBody2D)

func _physics_process(delta: float) -> void:

	match fase:

		Fase.DISPARANDO:

			_tempo -= delta

			if _tempo <= 0.0:

				_disparar_proxima()

		Fase.AGUARDANDO:

			# Só recarrega quando TODAS as cápsulas voltaram ou foram removidas.
			if _ativas.is_empty():

				fase = Fase.RECARGA
				_tempo = tempo_recarga

		Fase.RECARGA:

			_tempo -= delta

			if _tempo <= 0.0:

				fase = Fase.PRONTA
				ciclo_concluido.emit()

		Fase.PRONTA:

			if repetir_enquanto_presente:

				for alvo in sensor_inferior.get_overlapping_bodies():

					if _corpo_valido(alvo):

						_definir_lado_entrada(alvo)
						ativar()
						break

func _definir_lado_entrada(corpo: Node2D) -> void:

	if entrada_esquerda == null or entrada_direita == null:

		return

	var distancia_esquerda: float = absf(corpo.global_position.x - entrada_esquerda.global_position.x)
	var distancia_direita: float = absf(corpo.global_position.x - entrada_direita.global_position.x)

	if is_equal_approx(distancia_esquerda, distancia_direita):

		if corpo is CharacterBody2D:

			_disparo_da_direita = (corpo as CharacterBody2D).velocity.x < 0.0

	else:

		_disparo_da_direita = distancia_direita < distancia_esquerda

func _disparar_proxima() -> void:

	if _restantes <= 0:

		fase = Fase.AGUARDANDO
		return

	var indice: int = maxi(0, quantidade_capsulas - _restantes)
	var ponto: Node2D = _obter_ponto(indice)
	var capsula = CENA_CAPSULA.instantiate()
	capsula.velocidade_ida = velocidade_ida
	capsula.velocidade_retorno = velocidade_retorno
	capsula.distancia_maxima = distancia_maxima
	capsula.tempo_desaceleracao = tempo_desaceleracao
	capsula.tempo_espera = tempo_espera_antes_do_retorno
	capsula.modo_rebatimento = modo_rebatimento
	capsula.forca_rebatimento = forca_rebatimento
	capsula.angulo_rebatimento = angulo_rebatimento
	capsula.direcao_rebatimento = direcao_rebatimento
	capsula.tempo_voo_rebatimento = tempo_voo_rebatimento
	capsula.reacao_ataque = reacao_ataque
	capsula.dano = dano
	capsula.mascara_colisao = mascara_capsula
	add_child(capsula)
	capsula.definir_origem(ponto, self)
	capsula.global_position = ponto.global_position

	if modelo != null and modelo.texture != null:

		capsula.configurar_visual(modelo.texture, modelo.scale, modelo.position, modelo.modulate)

	var id: int = capsula.get_instance_id()
	_ativas[id] = true
	capsula.tree_exiting.connect(_ao_capsula_sair.bind(id))
	capsula.rebatida.connect(_repassar_rebatida)
	capsula.acertou_jogador.connect(_repassar_acerto)
	capsula.lancar(Vector2.DOWN)
	disparou_capsula.emit(ponto as Marker2D)
	_restantes -= 1

	if _restantes <= 0:

		fase = Fase.AGUARDANDO

	else:

		_tempo = maxf(0.01, intervalo_disparos)

func _ao_capsula_sair(id: int) -> void:

	_ativas.erase(id)

func _repassar_rebatida(velocidade_nova: Vector2) -> void:

	capsula_rebatida.emit(velocidade_nova)

func _repassar_acerto(valor: int) -> void:

	capsula_acertou.emit(valor)

# Obter ponto
# ---------------------
# A ordem depende das coordenadas reais dos marcadores (não dos nomes).
func _obter_ponto(indice: int) -> Node2D:

	var marcadores: Array[Marker2D] = []

	for filho in pontos_lancamento.get_children():

		if filho is Marker2D:

			marcadores.append(filho)

	if marcadores.is_empty():

		return pontos_lancamento

	marcadores.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return a.position.x < b.position.x)
	var posicao: int = indice % marcadores.size()

	if _disparo_da_direita:

		posicao = marcadores.size() - 1 - posicao

	return marcadores[posicao]

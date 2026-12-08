@tool
extends Node2D
## Som da água da Seiva 2.
## As quatro quedas são independentes: cada nó "Queda..." tem a própria aparência,
## espessura e marcadores. Este nó só cuida do áudio por proximidade.

@export_group("Som da agua")
@export var som_agua: AudioStream
@export var ouvinte: Node2D
@export var repetir_som: bool = true
@export_range(20, 3000) var alcance_som: float = 700.0
@export_range(0.2, 4) var curva_volume: float = 1.4
@export_range(-60, 0) var volume_bacia_1_db: float = -22.0
@export_range(-60, 0) var volume_bacia_2_db: float = -12.0
@export_range(-60, 0) var volume_bacia_3_db: float = -6.0
@export var bus_som: StringName = &"Master"

var fontes_som: Array[AudioStreamPlayer] = []
var stream_atual: AudioStream


# Preparar o áudio da água
# ---------------------
# Cria os três emissores de som somente durante a partida.
func _ready() -> void:

	if Engine.is_editor_hint():

		return
	for i in range(3):

		var player := AudioStreamPlayer.new()
		player.name = "SomBacia%d" % (i + 1)
		player.volume_db = -80
		player.finished.connect(_repetir.bind(player))
		add_child(player)
		fontes_som.append(player)


# Repetir o som
# ---------------------
# Reinicia a reprodução quando a repetição está habilitada.
func _repetir(player: AudioStreamPlayer) -> void:

	if repetir_som and som_agua != null:

		player.play()


# Atualizar o áudio
# ---------------------
# Só roda durante a partida.
func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not is_node_ready():

		return
	_atualizar_som(delta)


# Calcular o volume por distância
# ---------------------
# Aplica a atenuação conforme a posição do ouvinte.
func volume_por_distancia(base_db: float, distancia: float) -> float:

	var ganho: float = pow(clampf(1.0 - distancia / maxf(alcance_som, 1), 0, 1), curva_volume)
	return maxf(-80, base_db + linear_to_db(maxf(ganho, 0.00001)))


# Ponto médio da chegada de duas quedas
# ---------------------
# O som de cada nível sai do meio entre as duas quedas que chegam nele.
func _chegada(queda_a: String, queda_b: String) -> Vector2:

	var a: Node2D = get_node_or_null(queda_a) as Node2D
	var b: Node2D = get_node_or_null(queda_b) as Node2D
	if a == null or b == null:

		return global_position
	var pos_a: Vector2 = a.call("posicao_chegada")
	var pos_b: Vector2 = b.call("posicao_chegada")
	return (pos_a + pos_b) * 0.5


# Atualizar o som das bacias
# ---------------------
# Mantém os volumes e as transições definidos para cada ponto da fonte.
func _atualizar_som(delta: float) -> void:

	if fontes_som.size() != 3:

		return
	if stream_atual != som_agua:

		stream_atual = som_agua
		var audio: AudioStream = som_agua.duplicate() as AudioStream if som_agua != null else null
		if repetir_som and audio != null:

			if audio is AudioStreamOggVorbis or audio is AudioStreamMP3:

				audio.loop = true
			elif audio is AudioStreamWAV:

				audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
				audio.loop_begin = 0
				audio.loop_end = int(audio.get_length() * audio.mix_rate)
		for player in fontes_som:

			player.stop()
			player.stream = audio
			if audio != null:

				player.play()
	var pos_ouvinte: Vector2
	if is_instance_valid(ouvinte):

		pos_ouvinte = ouvinte.global_position
	else:

		pos_ouvinte = (
			get_viewport().get_canvas_transform().affine_inverse()
			* (get_viewport_rect().size * 0.5)
		)
	var posicoes: Array[Vector2] = [
		(
			$Ponto1/Agua.global_position
			+ global_transform.basis_xform(Vector2($Ponto1/Agua.tamanho.x * 0.5, 0))
		),
		_chegada("Queda12Esquerda", "Queda12Direita"),
		_chegada("Queda23Esquerda", "Queda23Direita")
	]
	var volumes: Array[float] = [volume_bacia_1_db, volume_bacia_2_db, volume_bacia_3_db]
	for i in range(3):

		fontes_som[i].bus = bus_som
		var alvo: float = volume_por_distancia(volumes[i], pos_ouvinte.distance_to(posicoes[i]))
		fontes_som[i].volume_db = move_toward(fontes_som[i].volume_db, alvo, delta * 100)

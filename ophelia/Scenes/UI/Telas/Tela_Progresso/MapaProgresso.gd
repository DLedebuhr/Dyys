extends Control
## Apresentação do progresso: arte da linha e seis marcadores são nós editáveis.
## Não escreve no save; lê EstadoPartida e permite teleporte apenas no debug.

const CENAS := [
	"res://Scenes/Levels/Tutorial/Tutorial.tscn",
	"res://Scenes/Levels/Verao/Verao.tscn",
	"res://Scenes/Levels/Outono/Outono.tscn",
	"res://Scenes/Levels/Inverno/Inverno.tscn",
	"res://Scenes/Levels/Primavera/Primavera.tscn",
	"res://Scenes/Levels/Topo/Topo.tscn"
]
const NOMES := ["Tutorial", "Verão", "Outono", "Inverno", "Primavera", "Boss"]
const FLORES := [
	[],
	["Calla", "Lotus", "Lirio", "Cosmos", "Lavanda"],
	["Colquico", "Princesa", "Viola", "Dalia", "Azaleia"],
	["Heleboro", "Primula", "FlocoNeve", "Ciclame", "Camelia"],
	["Muguet", "Sakura", "Narciso", "Iris", "Tulipa"]
]

@export_group("Progressão")
@export var usar_progresso_das_flores: bool = true
@export var caminho_cena_boss: String = "res://Scenes/Levels/Topo/Topo.tscn"

@onready var percurso: Path2D = $Percurso
@onready var linha_iluminada: TextureRect = $LinhaIluminada
@onready var icone_em_transito: TextureRect = $IconeOpheliaEmTransito
@onready var marcadores: Node = $Marcadores

var _lista_marcadores: Array[TextureButton] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	for i in range(6):
		var marcador := marcadores.get_node_or_null("Marcador%d" % i) as TextureButton
		if marcador == null:
			push_warning("Progresso: marcador ausente: %d" % i)
			continue
		_lista_marcadores.append(marcador)
		marcador.pressed.connect(_ao_clicar_marcador.bind(i))
	atualizar()

func atualizar() -> void:
	if not is_node_ready():
		return
	var atual := _indice_atual()
	var ultimo: int = 0
	var finalizado := _finalizado()
	if EstadoPartida.partida != null:
		ultimo = clampi(EstadoPartida.partida.progresso_fase, 0, 5)
	ultimo = maxi(ultimo, atual)
	var fracao := _fracao_flores(atual)
	var deslocamento: float = _deslocamento_marcador(atual)
	var em_transito := atual >= 1 and atual <= 4 and fracao > 0.001
	if em_transito:
		var final: float = _deslocamento_marcador(atual + 1)
		deslocamento = lerpf(deslocamento, final, fracao)
	if finalizado:
		deslocamento = _comprimento()
	for i in range(_lista_marcadores.size()):
		var marcador := _lista_marcadores[i]
		var estado := 0  # PENDENTE
		if finalizado or (i < ultimo or (i == atual and em_transito)) or (i <= ultimo and i != atual):
			estado = 2  # CONCLUIDO
		elif i == atual:
			estado = 1  # ATUAL
		marcador.call("definir_estado", estado)
		var debug := _debug_ativo()
		marcador.disabled = not debug
		marcador.mouse_filter = Control.MOUSE_FILTER_STOP if debug else Control.MOUSE_FILTER_IGNORE
		marcador.tooltip_text = "Debug: ir para %s" % NOMES[i] if debug else ""
	icone_em_transito.visible = em_transito and not finalizado
	if icone_em_transito.visible:
		var ponto: Vector2 = percurso.curve.sample_baked(deslocamento, true)
		var posicao: Vector2 = get_global_transform().affine_inverse() * percurso.to_global(ponto)
		icone_em_transito.position = posicao - icone_em_transito.size * 0.5
	# A linha iluminada cobre a parte percorrida; só o boss finalizado ilumina tudo.
	var limite: float = 1.0 if finalizado else clampf(_ponto_x(deslocamento) / maxf(size.x, 1.0), 0.0, 1.0)
	var material_linha := linha_iluminada.material as ShaderMaterial
	if material_linha != null:
		material_linha.set_shader_parameter("limite_x", limite)
	linha_iluminada.modulate = Color(1.0, 0.98, 0.82, 1.0) if finalizado else Color(1.0, 1.0, 1.0, 0.95)

func _comprimento() -> float:
	if percurso.curve == null:
		return 0.0
	return percurso.curve.get_baked_length()

func _deslocamento_marcador(indice: int) -> float:
	if indice < 0 or indice >= _lista_marcadores.size() or percurso.curve == null:
		return 0.0
	var marcador: Control = _lista_marcadores[indice]
	var centro: Vector2 = marcador.global_position + marcador.size * 0.5
	return percurso.curve.get_closest_offset(percurso.to_local(centro))

func _ponto_x(deslocamento: float) -> float:
	if percurso.curve == null:
		return 0.0
	var ponto: Vector2 = percurso.curve.sample_baked(deslocamento, true)
	return (get_global_transform().affine_inverse() * percurso.to_global(ponto)).x

func _indice_atual() -> int:
	var caminho := ""
	if EstadoPartida.partida != null:
		caminho = EstadoPartida.partida.cena_atual
	elif get_tree().current_scene != null:
		caminho = get_tree().current_scene.scene_file_path
	if caminho == caminho_cena_boss or caminho.get_file().get_basename() in ["Topo", "Final"]:
		return 5
	for i in range(5):
		if caminho == CENAS[i]:
			return i
	if EstadoPartida.partida != null:
		return clampi(EstadoPartida.partida.progresso_fase, 0, 5)
	return 0

func _fracao_flores(etapa: int) -> float:
	if not usar_progresso_das_flores or etapa < 1 or etapa > 4 or EstadoPartida.partida == null:
		return 0.0
	var ids: Array = EstadoPartida.partida.dados_jogo.get("especies_catalogadas", [])
	var total := 0
	for especie in FLORES[etapa]:
		if ids.has(especie):
			total += 1
	return float(total) / 5.0

func _finalizado() -> bool:
	return EstadoPartida.partida != null and EstadoPartida.partida.finalizado

func _debug_ativo() -> bool:
	var jogador := get_tree().get_first_node_in_group("jogador")
	return jogador != null and jogador.has_method("em_modo_debug") and bool(jogador.call("em_modo_debug"))

func _ao_clicar_marcador(indice: int) -> void:
	if not _debug_ativo():
		return
	var destino: String = caminho_cena_boss if indice == 5 else CENAS[indice]
	if not ResourceLoader.exists(destino):
		push_warning("Progresso: cena de destino não encontrada: " + destino)
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if EstadoPartida.partida != null and jogador != null:
		EstadoPartida.entrar_nivel(destino, jogador)
	get_tree().paused = false
	get_tree().change_scene_to_file(destino)

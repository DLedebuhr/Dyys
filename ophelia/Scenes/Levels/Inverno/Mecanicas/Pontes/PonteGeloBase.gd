extends "res://Scenes/Levels/Inverno/Plataformas/Compartilhado/PlataformaComPecas.gd"
## Comportamento comum das pontes de gelo rachado (não use esta cena direto).
## Estados: intacta -> rachando (estágios) -> quebrada -> (opcional) reconstruída.
## Colisão: os CollisionPolygon2D do corpo são só LIGADOS/DESLIGADOS; nunca redimensionados.
## Artes (opcionais, em "Artes"): Intacta, Rachadura_1..Rachadura_N (cumulativas), Quebrada.
## Sem texturas, um gelo provisório com rachaduras procedurais é desenhado sobre o 1º polígono.
## Sons (opcionais): nós AudioStreamPlayer2D "SomAviso" (a cada estágio) e "SomQuebra" com um stream seu.

signal iniciou_rachadura()
signal rachou(estagio: int)
signal quebrou()
signal reconstruiu()

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")

enum EstadoPonte { INTACTA, RACHANDO, QUEBRADA }

@export_group("Quebra")
@export_range(0.05, 30.0, 0.05) var tempo_para_quebrar: float = 1.5
@export_range(1, 8, 1) var estagios_de_rachadura: int = 3
@export_range(0.0, 20.0, 0.1) var intensidade_tremor: float = 2.5
@export_group("Reaparecimento")
@export var reaparecer: bool = true
@export_range(0.1, 60.0, 0.1) var tempo_de_reconstrucao: float = 4.0
@export_group("Visual provisório")
@export var desenhar_provisorio: bool = true
@export var cor_gelo: Color = Color(0.68, 0.88, 1.0, 0.95)
@export var cor_rachadura: Color = Color(1.0, 1.0, 1.0, 0.95)

@onready var _fragmentos: CPUParticles2D = get_node_or_null("Fragmentos") as CPUParticles2D
@onready var _som_aviso: AudioStreamPlayer2D = get_node_or_null("SomAviso") as AudioStreamPlayer2D
@onready var _som_quebra: AudioStreamPlayer2D = get_node_or_null("SomQuebra") as AudioStreamPlayer2D

var estado_ponte: EstadoPonte = EstadoPonte.INTACTA
var estagio: int = 0
var _progresso_tempo: float = 0.0
var _tempo_reconstrucao: float = 0.0
var _posicao_arte: Vector2 = Vector2.ZERO
var _rachaduras: Array[PackedVector2Array] = []
var _retangulo: Rect2 = Rect2(-100, -15, 200, 30)

# Preparar o nó
# ---------------------
# Gera as rachaduras provisórias e mostra a arte intacta.
func _ready() -> void:

	super._ready()
	_posicao_arte = artes.position
	_preparar_rachaduras()
	_atualizar_visual()

# Atualizar a física
# ---------------------
# Conta o tempo de rachadura e de reconstrução.
func _physics_process(delta: float) -> void:

	super._physics_process(delta)

	match estado_ponte:

		EstadoPonte.RACHANDO:

			_progresso_tempo += delta
			var fracao: float = clampf(_progresso_tempo / maxf(tempo_para_quebrar, 0.01), 0.0, 1.0)
			var novo_estagio: int = mini(int(floor(fracao * float(estagios_de_rachadura + 1))), estagios_de_rachadura)

			if novo_estagio != estagio:

				estagio = novo_estagio
				rachou.emit(estagio)

				if _som_aviso != null and _som_aviso.stream != null:

					_som_aviso.play()

			artes.position = _posicao_arte + Vector2(sin(_progresso_tempo * 80.0) * intensidade_tremor * fracao, 0.0)
			_atualizar_visual()

			if fracao >= 1.0:

				_quebrar()

		EstadoPonte.QUEBRADA:

			if reaparecer:

				_tempo_reconstrucao -= delta

				if _tempo_reconstrucao <= 0.0:

					_tentar_reconstruir()

# Iniciar rachadura
# ---------------------
# Começa a contagem (só se estiver intacta).
func _iniciar_rachadura() -> void:

	if estado_ponte != EstadoPonte.INTACTA:

		return

	estado_ponte = EstadoPonte.RACHANDO
	_progresso_tempo = 0.0
	estagio = 0
	iniciou_rachadura.emit()

# Cancelar rachadura
# ---------------------
# Volta ao estado intacto sem quebrar.
func _cancelar_rachadura() -> void:

	if estado_ponte != EstadoPonte.RACHANDO:

		return

	estado_ponte = EstadoPonte.INTACTA
	_progresso_tempo = 0.0
	estagio = 0
	artes.position = _posicao_arte
	_atualizar_visual()

# Antes de quebrar
# ---------------------
# Gancho para as versões (por exemplo, soltar o lenço ANTES de a colisão sumir).
func _antes_de_quebrar() -> void:

	return

# Quebrar
# ---------------------
# Desliga a colisão, mostra a arte quebrada e dispara os efeitos.
func _quebrar() -> void:

	_antes_de_quebrar()
	estado_ponte = EstadoPonte.QUEBRADA
	_tempo_reconstrucao = tempo_de_reconstrucao
	artes.position = _posicao_arte
	Util.ativar_poligonos(self, false)

	if _fragmentos != null:

		_fragmentos.restart()
		_fragmentos.emitting = true

	if _som_quebra != null and _som_quebra.stream != null:

		_som_quebra.play()

	_atualizar_visual()
	quebrou.emit()

# Tentar reconstruir
# ---------------------
# Só reconstrói se não houver personagem dentro dos polígonos.
func _tentar_reconstruir() -> void:

	if not _pode_restaurar_colisoes():

		_tempo_reconstrucao = 0.15
		return

	estado_ponte = EstadoPonte.INTACTA
	_progresso_tempo = 0.0
	estagio = 0
	Util.ativar_poligonos(self, true)
	_atualizar_visual()
	reconstruiu.emit()

# Forçar quebra
# ---------------------
# Gatilho externo.
func quebrar_agora() -> void:

	if estado_ponte != EstadoPonte.QUEBRADA:

		_quebrar()

# Atualizar visual
# ---------------------
# Mostra Intacta, as rachaduras cumulativas ou Quebrada, conforme as texturas existentes.
func _atualizar_visual() -> void:

	var quebrada: bool = estado_ponte == EstadoPonte.QUEBRADA
	var intacta: Sprite2D = artes.get_node_or_null("Intacta") as Sprite2D
	var arte_quebrada: Sprite2D = artes.get_node_or_null("Quebrada") as Sprite2D

	if intacta != null and intacta.texture != null:

		intacta.visible = not quebrada

	if arte_quebrada != null and arte_quebrada.texture != null:

		arte_quebrada.visible = quebrada

	for k in range(1, estagios_de_rachadura + 1):

		var rachadura: Sprite2D = artes.get_node_or_null("Rachadura_%d" % k) as Sprite2D

		if rachadura != null and rachadura.texture != null:

			rachadura.visible = not quebrada and estagio >= k

	var provisorio: bool = desenhar_provisorio and not _tem_arte()

	if provisorio:

		queue_redraw()

# Tem arte
# ---------------------
# true se alguma textura de ponte foi definida.
func _tem_arte() -> bool:

	for filho in artes.get_children():

		if filho is Sprite2D and (filho as Sprite2D).texture != null:

			return true

	return false

# Preparar rachaduras
# ---------------------
# Cria rachaduras aleatórias (mas estáveis) dentro do retângulo do primeiro polígono.
func _preparar_rachaduras() -> void:

	var poligonos: Array[CollisionPolygon2D] = Util.poligonos_do(self)

	if not poligonos.is_empty() and poligonos[0].polygon.size() >= 3:

		var minimo: Vector2 = poligonos[0].polygon[0]
		var maximo: Vector2 = minimo

		for ponto in poligonos[0].polygon:

			minimo = minimo.min(ponto)
			maximo = maximo.max(ponto)

		_retangulo = Rect2(minimo, maximo - minimo)

	var gerador := RandomNumberGenerator.new()
	gerador.seed = hash(str(get_path()))
	_rachaduras.clear()

	for k in range(estagios_de_rachadura * 3):

		var x: float = gerador.randf_range(_retangulo.position.x + _retangulo.size.x * 0.1, _retangulo.end.x - _retangulo.size.x * 0.1)
		var linha := PackedVector2Array()
		var passos: int = 5

		for p in range(passos + 1):

			var t: float = float(p) / float(passos)
			linha.append(Vector2(x + gerador.randf_range(-12.0, 12.0) * t, lerpf(_retangulo.position.y, _retangulo.end.y, t)))

		_rachaduras.append(linha)

# Desenhar
# ---------------------
# Gelo provisório com rachaduras que aumentam a cada estágio.
func _draw() -> void:

	if not desenhar_provisorio or _tem_arte() or estado_ponte == EstadoPonte.QUEBRADA:

		return

	for poligono in Util.poligonos_do(self):

		draw_colored_polygon(poligono.polygon, cor_gelo)
		draw_polyline(poligono.polygon + PackedVector2Array([poligono.polygon[0]]), Color(1, 1, 1, 0.8), 2.0)

	var visiveis: int = mini(estagio * 3, _rachaduras.size())

	for k in range(visiveis):

		draw_polyline(_rachaduras[k], cor_rachadura, 2.0)

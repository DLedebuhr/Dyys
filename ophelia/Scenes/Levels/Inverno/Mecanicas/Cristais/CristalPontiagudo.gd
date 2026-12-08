extends Node2D
## Cristal pontiagudo ENGANOSO: parece (e é) um ponto de ancoragem do lenço. O jogador prende o lenço
## e se pendura, mas isso dispara a armadilha: o cristal avisa, abre espinhos radiais e depois
## ARREMESSA cada espinho como projétil na direção em que ele abriu.
##
## Âncora: o nó "Ancora" (StaticBody2D na camada ApoiosLenco) é o que o gancho existente prende; nenhum
## sistema novo de gancho. O cristal observa o lenço da Ophelia (estado e ponto de ancoragem) e dispara
## quando o ponto preso está sobre ele. Também dispara por golpe do lenço (AreaToque, camada RecebeDano).
## Os espinhos machucam por contato enquanto estão abertos e, ao serem lançados, como projéteis.
##
## Área de dano: gerada por código (só em runtime). Para desenhar a sua, adicione uma Area2D
## "AreaDanoPersonalizada" com formas: ela passa a ser usada (apenas ligada/desligada).

signal avisou()
signal expandiu()
signal recolheu()
signal causou_dano(corpo: Node2D)

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")
const Lancador = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/LancadorEspinhos.gd")

enum Estado { DORMENTE, AVISO, EXPANDINDO, ATIVO, RECOLHENDO, RECARGA }

@export_group("Espinhos")
@export_range(3, 24, 1) var quantidade_pontas: int = 8
@export_range(30.0, 400.0, 1.0) var raio_maximo: float = 130.0
@export_range(4.0, 80.0, 1.0) var largura_da_base: float = 22.0
@export_range(0.0, 360.0, 1.0) var rotacao_inicial_graus: float = 0.0
@export_group("Tempos")
@export_range(0.0, 3.0, 0.05) var tempo_de_aviso: float = 0.3
@export_range(0.05, 3.0, 0.05) var tempo_de_expansao: float = 0.2
@export_range(0.05, 10.0, 0.05) var tempo_ativo: float = 0.5
@export_range(0.05, 3.0, 0.05) var tempo_de_recolhimento: float = 0.35
@export_range(0.0, 10.0, 0.05) var intervalo_entre_ativacoes: float = 1.2
@export_group("Ativação pelo lenço")
@export var ativa: bool = true
@export var ativar_por_golpe: bool = true
@export var ativar_por_gancho: bool = true
## Raio em que o trajeto do gancho conta como toque na ponta.
@export_range(5.0, 200.0, 1.0) var area_de_deteccao_do_lenco: float = 38.0
## false = a Ophelia continua pendurada (a ideia da armadilha). true = o lenço é solto ao disparar.
@export var soltar_gancho_ao_tocar: bool = false
@export_group("Projéteis")
@export var lancar_projeteis: bool = true
@export_range(50.0, 1500.0, 10.0) var velocidade_dos_projeteis: float = 560.0
@export_range(50.0, 2000.0, 10.0) var alcance_dos_projeteis: float = 520.0
@export_group("Dano")
@export_range(0, 6, 1) var dano: int = 1
## Crescimento mínimo (0 a 1) para os espinhos machucarem.
@export_range(0.0, 1.0, 0.01) var crescimento_minimo_para_dano: float = 0.6
@export_range(0.1, 3.0, 0.05) var intervalo_dano: float = 0.8
@export_flags_2d_physics var mascara_dano: int = Util.MASCARA_JOGADOR
@export var usar_area_personalizada: bool = true
@export_group("Visual")
@export var desenhar_provisorio: bool = true
@export var cor_cristal: Color = Color(0.6, 0.85, 1.0, 1.0)
@export var cor_espinhos: Color = Color(0.85, 0.96, 1.0, 1.0)
@export_range(8.0, 80.0, 1.0) var raio_do_cristal: float = 24.0

@onready var _artes: Node2D = get_node_or_null("Artes") as Node2D
@onready var _arte_nucleo: Sprite2D = get_node_or_null("Artes/Nucleo") as Sprite2D
@onready var _arte_espinho: Sprite2D = get_node_or_null("Artes/Espinho") as Sprite2D
@onready var _area_toque: Area2D = get_node_or_null("AreaToque") as Area2D
@onready var _ancora: StaticBody2D = get_node_or_null("Ancora") as StaticBody2D
@onready var _area_personalizada: Area2D = get_node_or_null("AreaDanoPersonalizada") as Area2D

var estado: Estado = Estado.DORMENTE
var crescimento: float = 0.0   # 0 recolhido, 1 expandido
var _tempo: float = 0.0
var _area_dano: Area2D = null
var _formas: Array[CollisionShape2D] = []
var _clones: Array[Sprite2D] = []
var _ultimo_dano: Dictionary = {}
var _aviso_anterior: float = 0.0
var _estado_lenco_anterior: int = -1
var _ponto_anterior: Vector2 = Vector2.INF

# Preparar o nó
# ---------------------
# Configura a área de toque e cria a área de dano dos espinhos.
func _ready() -> void:

	add_to_group(&"cristais_enganosos")

	if _area_toque != null:

		_area_toque.collision_layer = CamadasFisica.RECEBE_DANO
		_area_toque.collision_mask = 0
		_area_toque.monitoring = false

	if _ancora != null:

		_ancora.collision_layer = CamadasFisica.APOIOS_LENCO
		_ancora.collision_mask = 0

	if _area_personalizada != null and usar_area_personalizada:

		_area_dano = _area_personalizada

	else:

		_area_dano = _criar_area_gerada()

	_area_dano.collision_layer = 0
	_area_dano.collision_mask = mascara_dano
	_area_dano.monitorable = false
	_area_dano.monitoring = false
	_criar_clones_de_arte()
	_atualizar_geometria()
	_atualizar_visual()

# Atualizar a física
# ---------------------
# Observa o lenço e roda a máquina de estados.
func _physics_process(delta: float) -> void:

	_observar_gancho()

	match estado:

		Estado.AVISO:

			_tempo -= delta

			if _tempo <= 0.0:

				_ir_para(Estado.EXPANDINDO, tempo_de_expansao)

		Estado.EXPANDINDO:

			_tempo -= delta
			crescimento = 1.0 - clampf(_tempo / maxf(tempo_de_expansao, 0.01), 0.0, 1.0)

			if _tempo <= 0.0:

				crescimento = 1.0
				_ir_para(Estado.ATIVO, tempo_ativo)
				expandiu.emit()

		Estado.ATIVO:

			_tempo -= delta

			if _tempo <= 0.0:

				if lancar_projeteis:

					_lancar_espinhos()

				else:

					_ir_para(Estado.RECOLHENDO, tempo_de_recolhimento)

		Estado.RECOLHENDO:

			_tempo -= delta
			crescimento = clampf(_tempo / maxf(tempo_de_recolhimento, 0.01), 0.0, 1.0)

			if _tempo <= 0.0:

				crescimento = 0.0
				_ir_para(Estado.RECARGA, intervalo_entre_ativacoes)
				recolheu.emit()

		Estado.RECARGA:

			_tempo -= delta

			if _tempo <= 0.0:

				_ir_para(Estado.DORMENTE, 0.0)

	_atualizar_geometria()
	_atualizar_dano()
	_atualizar_visual()

# Receber dano
# ---------------------
# O golpe do lenço (corte ou projétil) chama isto via OpheliaDano. Não é dano na Ophelia.
func receber_dano(_quantidade: int = 1) -> bool:

	if not ativar_por_golpe:

		return false

	return disparar()

# Receber golpe
# ---------------------
# Variante usada quando o lenço informa o trajeto do golpe.
func receber_golpe(quantidade: int, _inicio: Vector2, _fim: Vector2) -> bool:

	return receber_dano(quantidade)

# Disparar
# ---------------------
# Começa o ciclo se estiver dormente. Também serve como gatilho externo.
func disparar() -> bool:

	if not ativa or estado != Estado.DORMENTE:

		return false

	_ir_para(Estado.AVISO, tempo_de_aviso)
	avisou.emit()
	return true

# Ir para estado
# ---------------------
# Troca de estado e zera o tempo.
func _ir_para(novo: Estado, tempo: float) -> void:

	estado = novo
	_tempo = tempo

	if novo == Estado.DORMENTE or novo == Estado.AVISO:

		_ultimo_dano.clear()

# Observar gancho
# ---------------------
# Detecta uma tentativa de gancho cujo trajeto passa pelo cristal.
func _observar_gancho() -> void:

	if not ativar_por_gancho:

		return

	var jogador: CharacterBody2D = Util.encontrar_jogador(get_tree())
	var lenco = Util.lenco_do(jogador)   # sem tipo: lê as variáveis públicas do ControladorLenco

	if lenco == null or not ("raio_alcance" in lenco) or lenco.raio_alcance == null:

		return

	var aviso: float = float(lenco.tempo_aviso_alcance)
	var estado_lenco: int = int(lenco.estado_atual)
	var ponto: Vector2 = lenco.ponto_ancora_gancho
	var gancho: int = int(lenco.EstadoLenco.GANCHO)
	var tentou_sem_alvo: bool = aviso > _aviso_anterior + 0.001
	var ancorou: bool = estado_lenco == gancho and (_estado_lenco_anterior != gancho or ponto != _ponto_anterior)
	_aviso_anterior = aviso
	_estado_lenco_anterior = estado_lenco
	_ponto_anterior = ponto

	if not ancorou:

		return

	if ponto.distance_to(global_position) > area_de_deteccao_do_lenco:

		return

	if disparar() and soltar_gancho_ao_tocar and lenco.has_method("soltar_gancho"):

		lenco.call("soltar_gancho")   # não é uma âncora válida: o toque dispara a armadilha

# Lançar espinhos
# ---------------------
# Arremessa um projétil por espinho, na direção em que ele abriu, e recolhe o cristal.
func _lancar_espinhos() -> void:

	var direcoes: Array[Vector2] = []

	for i in range(quantidade_pontas):

		direcoes.append(Vector2.from_angle(global_rotation + deg_to_rad(rotacao_inicial_graus) + float(i) * TAU / float(quantidade_pontas)))

	Lancador.lancar(self, direcoes, raio_maximo * 0.8, velocidade_dos_projeteis, alcance_dos_projeteis, dano)
	crescimento = 0.0
	_ir_para(Estado.RECARGA, intervalo_entre_ativacoes)
	recolheu.emit()

# Criar área gerada
# ---------------------
# Area2D só de runtime, com um triângulo convexo por espinho (não toca em nenhum nó do editor).
func _criar_area_gerada() -> Area2D:

	var area := Area2D.new()
	area.name = "AreaEspinhosGerada"
	add_child(area)

	for i in range(quantidade_pontas):

		var forma := CollisionShape2D.new()
		forma.shape = ConvexPolygonShape2D.new()
		area.add_child(forma)
		_formas.append(forma)

	return area

# Atualizar geometria
# ---------------------
# Cresce/encolhe a área gerada junto com o visual (a personalizada não é alterada).
func _atualizar_geometria() -> void:

	if _formas.is_empty():

		return

	var comprimento: float = maxf(raio_do_cristal + 2.0, crescimento * raio_maximo)

	for i in range(_formas.size()):

		var ang: float = deg_to_rad(rotacao_inicial_graus) + float(i) * TAU / float(_formas.size())
		var dir: Vector2 = Vector2.from_angle(ang)
		var perp: Vector2 = dir.orthogonal() * largura_da_base * 0.5
		var forma: ConvexPolygonShape2D = _formas[i].shape as ConvexPolygonShape2D
		forma.points = PackedVector2Array([dir * raio_do_cristal * 0.6 + perp, dir * comprimento, dir * raio_do_cristal * 0.6 - perp])

# Espinhos expostos
# ---------------------
# Nunca machuca recolhido nem durante o aviso.
func _espinhos_expostos() -> bool:

	return (estado == Estado.EXPANDINDO or estado == Estado.ATIVO or estado == Estado.RECOLHENDO) and crescimento >= crescimento_minimo_para_dano

# Atualizar dano
# ---------------------
# Liga a área só com espinhos expostos e aplica dano sem repetir.
func _atualizar_dano() -> void:

	var expostos: bool = _espinhos_expostos()

	if _area_dano.monitoring != expostos:

		_area_dano.monitoring = expostos

	if not expostos or not _area_dano.monitoring:

		return

	var agora: float = Time.get_ticks_msec() / 1000.0

	for corpo in _area_dano.get_overlapping_bodies():

		if not Util.eh_jogador(corpo):

			continue

		var id: int = corpo.get_instance_id()

		if agora - float(_ultimo_dano.get(id, -9999.0)) < intervalo_dano:

			continue

		_ultimo_dano[id] = agora

		if Util.aplicar_dano(corpo, dano, global_position):

			causou_dano.emit(corpo as Node2D)

# Criar clones de arte
# ---------------------
# Se "Artes/Espinho" tiver textura, cria uma cópia por ponta, girada radialmente.
func _criar_clones_de_arte() -> void:

	if _arte_espinho == null or _arte_espinho.texture == null:

		return

	_arte_espinho.visible = false

	for i in range(quantidade_pontas):

		var copia: Sprite2D = _arte_espinho.duplicate() as Sprite2D
		copia.visible = true
		copia.rotation = deg_to_rad(rotacao_inicial_graus) + float(i) * TAU / float(quantidade_pontas)
		_artes.add_child(copia)
		_clones.append(copia)

# Atualizar visual
# ---------------------
# Aviso pulsante, espinhos crescendo e núcleo reagindo.
func _atualizar_visual() -> void:

	var aviso: float = 0.0

	if estado == Estado.AVISO:

		aviso = sin((1.0 - _tempo / maxf(tempo_de_aviso, 0.01)) * 30.0) * 0.5 + 0.5

	if _arte_nucleo != null:

		_arte_nucleo.modulate = Color(1.0 + aviso * 0.5, 1.0 + aviso * 0.5, 1.0 + aviso * 0.6, 1.0)

	for clone in _clones:

		clone.scale = Vector2.ONE * maxf(crescimento, 0.001)
		clone.modulate.a = clampf(crescimento * 2.0, 0.0, 1.0)

	if desenhar_provisorio and (_arte_nucleo == null or _arte_nucleo.texture == null):

		queue_redraw()

# Desenhar
# ---------------------
# Cristal provisório (parece uma âncora) e espinhos crescendo.
func _draw() -> void:

	if not desenhar_provisorio or (_arte_nucleo != null and _arte_nucleo.texture != null):

		return

	var aviso: float = 0.0

	if estado == Estado.AVISO:

		aviso = sin((1.0 - _tempo / maxf(tempo_de_aviso, 0.01)) * 30.0) * 0.5 + 0.5

	if _clones.is_empty():

		var comprimento: float = maxf(0.0, crescimento * raio_maximo)

		for i in range(quantidade_pontas):

			var dir: Vector2 = Vector2.from_angle(deg_to_rad(rotacao_inicial_graus) + float(i) * TAU / float(quantidade_pontas))
			var perp: Vector2 = dir.orthogonal() * largura_da_base * 0.5

			if comprimento > raio_do_cristal:

				draw_colored_polygon(PackedVector2Array([dir * raio_do_cristal * 0.6 + perp, dir * comprimento, dir * raio_do_cristal * 0.6 - perp]), cor_espinhos)

	var cor: Color = cor_cristal.lerp(Color.WHITE, aviso)
	var hexagono: PackedVector2Array = PackedVector2Array()

	for k in range(6):

		hexagono.append(Vector2.from_angle(float(k) * TAU / 6.0 + PI / 6.0) * raio_do_cristal)

	draw_colored_polygon(hexagono, cor)
	draw_polyline(hexagono + PackedVector2Array([hexagono[0]]), Color(1, 1, 1, 0.95), 2.0)
	draw_circle(Vector2.ZERO, raio_do_cristal * 0.35, Color(1, 1, 1, 0.9))

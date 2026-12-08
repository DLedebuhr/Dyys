extends Node2D
## Flor de gelo: decoração que, quando a Ophelia chega perto, avisa, abre as pétalas e expõe espinhos.
## O núcleo pode ser atingido pelo lenço (corte ou projétil) para recolher a flor por um tempo.
##
## Artes (todas opcionais, em "Artes"): Fechada, Abrindo, Aberta, Nucleo, EfeitosGelo.
##   - Só Fechada + Aberta: a transição é feita por mistura, escala e rotação, sem sprites novos.
##   - Nenhuma textura: um desenho provisório procedural é usado.
## Colisões (tudo editável no editor, o script NUNCA altera formas):
##   - SensorAtivacao (Area2D): onde a Ophelia "acorda" a flor.
##   - AreaDano (Area2D) com CollisionPolygon2D/CollisionShape2D: os espinhos. Só machuca com eles expostos.
##   - AreaNucleo (Area2D, camada RecebeDano): onde o lenço acerta.
##   - PlataformaFechada (StaticBody2D, opcional): sólida só com a flor fechada/desativada.

signal avisou()
signal abriu()
signal fechou()
signal desativada_pelo_lenco()
signal estourou()
signal causou_dano(corpo: Node2D)

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")
const Lancador = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/LancadorEspinhos.gd")

enum Estado { FECHADA, AVISO, ABRINDO, ABERTA, FECHANDO, RECOLHENDO, DESATIVADA, RECARGA }

@export_group("Ciclo")
@export var ativa: bool = true
@export_range(0.0, 3.0, 0.05) var tempo_de_aviso: float = 0.45
@export_range(0.05, 3.0, 0.05) var tempo_de_abertura: float = 0.35
@export_range(0.1, 10.0, 0.05) var tempo_aberta: float = 1.4
@export_range(0.05, 3.0, 0.05) var tempo_de_fechamento: float = 0.5
@export_range(0.0, 10.0, 0.05) var intervalo_entre_ciclos: float = 1.0
@export_group("Dano")
@export_range(0, 6, 1) var dano: int = 1
## Abertura mínima (0 a 1) para os espinhos machucarem. Abaixo disso a área de dano fica desligada.
@export_range(0.0, 1.0, 0.01) var abertura_minima_para_dano: float = 0.8
@export_range(0.1, 3.0, 0.05) var intervalo_dano: float = 0.8
@export_flags_2d_physics var mascara_dano: int = Util.MASCARA_JOGADOR
@export_flags_2d_physics var mascara_ativacao: int = Util.MASCARA_JOGADOR
@export_group("Ataque ao núcleo")
@export var aceita_ataque: bool = true
## true = um golpe no núcleo faz a flor ARREMESSAR os espinhos nas direções das pétalas e se destruir.
## false = o golpe só recolhe a flor por um tempo (comportamento antigo).
@export var estourar_ao_ser_atacada: bool = true
## true = estoura em qualquer estado (até fechada). false = só com a flor ativa (aviso/abrindo/aberta).
@export var estourar_em_qualquer_estado: bool = true
@export var destruir_apos_estourar: bool = true
@export_range(3, 24, 1) var espinhos_lancados: int = 8
@export_range(-360.0, 360.0, 1.0) var rotacao_dos_espinhos_graus: float = -90.0
@export_range(0.0, 300.0, 1.0) var distancia_de_saida: float = 60.0
@export_range(50.0, 1500.0, 10.0) var velocidade_dos_projeteis: float = 520.0
@export_range(50.0, 2000.0, 10.0) var alcance_dos_projeteis: float = 480.0
@export var desativar_no_aviso: bool = true
@export var desativar_abrindo: bool = true
@export var desativar_aberta: bool = true
@export_range(0.5, 30.0, 0.1) var tempo_desativada: float = 4.0
@export_range(0.05, 2.0, 0.05) var tempo_de_recolhimento: float = 0.2
@export var usar_fechada_como_plataforma: bool = true
@export_group("Visual")
@export_range(0.1, 1.5, 0.05) var escala_inicial_aberta: float = 0.55
@export_range(0.0, 30.0, 0.5) var rotacao_ao_abrir_graus: float = 8.0
@export var desenhar_provisorio: bool = true
@export var cor_petalas: Color = Color(0.7, 0.9, 1.0, 0.95)
@export var cor_nucleo: Color = Color(0.95, 1.0, 1.0, 1.0)
@export_range(3, 16, 1) var petalas_provisorias: int = 8
@export_range(20.0, 300.0, 1.0) var raio_provisorio: float = 90.0

@onready var _artes: Node2D = get_node_or_null("Artes") as Node2D
@onready var _fechada: Sprite2D = get_node_or_null("Artes/Fechada") as Sprite2D
@onready var _abrindo: Sprite2D = get_node_or_null("Artes/Abrindo") as Sprite2D
@onready var _aberta: Sprite2D = get_node_or_null("Artes/Aberta") as Sprite2D
@onready var _nucleo: Sprite2D = get_node_or_null("Artes/Nucleo") as Sprite2D
@onready var _efeitos: Node2D = get_node_or_null("Artes/EfeitosGelo") as Node2D
@onready var _sensor: Area2D = get_node_or_null("SensorAtivacao") as Area2D
@onready var _area_dano: Area2D = get_node_or_null("AreaDano") as Area2D
@onready var _area_nucleo: Area2D = get_node_or_null("AreaNucleo") as Area2D
@onready var _plataforma: StaticBody2D = get_node_or_null("PlataformaFechada") as StaticBody2D

var estado: Estado = Estado.FECHADA
var abertura: float = 0.0   # 0 fechada, 1 totalmente aberta
var _tempo: float = 0.0
var _ultimo_dano: Dictionary = {}
var abertura_no_golpe: float = 0.0

# Preparar o nó
# ---------------------
# Configura sensores e deixa a área de dano desligada.
func _ready() -> void:

	if _sensor != null:

		_sensor.collision_layer = 0
		_sensor.collision_mask = mascara_ativacao
		_sensor.monitorable = false

	if _area_dano != null:

		_area_dano.collision_layer = 0
		_area_dano.collision_mask = mascara_dano
		_area_dano.monitorable = false
		_area_dano.monitoring = false

	if _area_nucleo != null:

		_area_nucleo.collision_layer = CamadasFisica.RECEBE_DANO
		_area_nucleo.collision_mask = 0
		_area_nucleo.monitoring = false

	_definir_plataforma(true)
	_atualizar_visual()

# Atualizar a física
# ---------------------
# Máquina de estados da flor.
func _physics_process(delta: float) -> void:

	match estado:

		Estado.FECHADA:

			if ativa and _jogador_na_area():

				_ir_para(Estado.AVISO, tempo_de_aviso)
				avisou.emit()

		Estado.AVISO:

			_tempo -= delta

			if _tempo <= 0.0:

				_ir_para(Estado.ABRINDO, tempo_de_abertura)

		Estado.ABRINDO:

			_tempo -= delta
			abertura = 1.0 - clampf(_tempo / maxf(tempo_de_abertura, 0.01), 0.0, 1.0)

			if _tempo <= 0.0:

				abertura = 1.0
				_ir_para(Estado.ABERTA, tempo_aberta)
				abriu.emit()

		Estado.ABERTA:

			_tempo -= delta

			if _tempo <= 0.0:

				_ir_para(Estado.FECHANDO, tempo_de_fechamento)

		Estado.FECHANDO:

			_tempo -= delta
			abertura = clampf(_tempo / maxf(tempo_de_fechamento, 0.01), 0.0, 1.0)

			if _tempo <= 0.0:

				abertura = 0.0
				_ir_para(Estado.RECARGA, intervalo_entre_ciclos)
				fechou.emit()

		Estado.RECOLHENDO:

			_tempo -= delta
			abertura = clampf(_tempo / maxf(tempo_de_recolhimento, 0.01), 0.0, 1.0) * abertura_no_golpe

			if _tempo <= 0.0:

				abertura = 0.0
				_ir_para(Estado.DESATIVADA, tempo_desativada)

		Estado.DESATIVADA:

			_tempo -= delta

			if _tempo <= 0.0:

				_ir_para(Estado.RECARGA, 0.2)

		Estado.RECARGA:

			_tempo -= delta

			if _tempo <= 0.0:

				_ir_para(Estado.FECHADA, 0.0)

	_atualizar_dano()
	_atualizar_plataforma()
	_atualizar_visual()

# Receber dano
# ---------------------
# O lenço chama este método ao acertar o núcleo (via OpheliaDano). true = a flor foi recolhida.
func receber_dano(_quantidade: int = 1) -> bool:

	if not aceita_ataque:

		return false

	if estourar_ao_ser_atacada:

		var ativa_agora: bool = estado == Estado.AVISO or estado == Estado.ABRINDO or estado == Estado.ABERTA

		if estado == Estado.RECOLHENDO or estado == Estado.DESATIVADA or (not estourar_em_qualquer_estado and not ativa_agora):

			return false

		_estourar()
		return true

	var no_momento_certo: bool = (estado == Estado.AVISO and desativar_no_aviso) \
			or (estado == Estado.ABRINDO and desativar_abrindo) \
			or (estado == Estado.ABERTA and desativar_aberta)

	if not no_momento_certo:

		return false

	abertura_no_golpe = maxf(abertura, 0.01)
	_ir_para(Estado.RECOLHENDO, tempo_de_recolhimento)
	desativada_pelo_lenco.emit()
	return true

# Estourar
# ---------------------
# Arremessa os espinhos como projéteis nas direções das pétalas e se destrói (ou fica desativada).
func _estourar() -> void:

	var direcoes: Array[Vector2] = []

	for i in range(espinhos_lancados):

		direcoes.append(Vector2.from_angle(global_rotation + deg_to_rad(rotacao_dos_espinhos_graus) + float(i) * TAU / float(espinhos_lancados)))

	Lancador.lancar(self, direcoes, distancia_de_saida, velocidade_dos_projeteis, alcance_dos_projeteis, dano)
	estourou.emit()
	abertura = 0.0

	if destruir_apos_estourar:

		set_physics_process(false)

		if _area_dano != null:

			_area_dano.monitoring = false

		queue_free.call_deferred()

	else:

		_ir_para(Estado.DESATIVADA, tempo_desativada)

# Receber golpe
# ---------------------
# Variante usada quando o lenço informa o trajeto do golpe.
func receber_golpe(quantidade: int, _inicio: Vector2, _fim: Vector2) -> bool:

	return receber_dano(quantidade)

# Ir para estado
# ---------------------
# Troca de estado e zera o tempo; recolher e fechar apagam o histórico de dano.
func _ir_para(novo: Estado, tempo: float) -> void:

	estado = novo
	_tempo = tempo

	if novo == Estado.FECHADA or novo == Estado.RECOLHENDO:

		_ultimo_dano.clear()

# Jogador na área
# ---------------------
# true se a Ophelia está dentro do sensor de ativação.
func _jogador_na_area() -> bool:

	if _sensor == null:

		return false

	for corpo in _sensor.get_overlapping_bodies():

		if Util.eh_jogador(corpo):

			return true

	return false

# Espinhos expostos
# ---------------------
# Só com a flor realmente aberta (não no aviso, nem recolhendo, nem desativada).
func _espinhos_expostos() -> bool:

	if estado == Estado.ABERTA:

		return true

	return (estado == Estado.ABRINDO or estado == Estado.FECHANDO) and abertura >= abertura_minima_para_dano

# Atualizar dano
# ---------------------
# Liga a área de dano só com espinhos expostos e aplica dano sem repetir.
func _atualizar_dano() -> void:

	if _area_dano == null:

		return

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

# Plataforma fechada
# ---------------------
# Colisão sólida só com a flor fechada/desativada; reconstrói só se não houver ninguém dentro.
func _atualizar_plataforma() -> void:

	if _plataforma == null:

		return

	var deve_ter: bool = usar_fechada_como_plataforma and (estado == Estado.FECHADA or estado == Estado.DESATIVADA or estado == Estado.RECARGA)
	_definir_plataforma(deve_ter)

# Definir plataforma
# ---------------------
# Liga/desliga os polígonos sem mudar suas formas.
func _definir_plataforma(ligada: bool) -> void:

	if _plataforma == null:

		return

	var atual_ligada: bool = false

	for poligono in Util.poligonos_do(_plataforma):

		if not poligono.disabled:

			atual_ligada = true

	if ligada == atual_ligada:

		return

	if ligada and not Util.poligonos_livres(_plataforma):

		return   # a Ophelia está onde a colisão voltaria

	Util.ativar_poligonos(_plataforma, ligada)

# Atualizar visual
# ---------------------
# Mistura as artes disponíveis (ou usa o desenho provisório).
func _atualizar_visual() -> void:

	var aviso: float = 0.0

	if estado == Estado.AVISO:

		aviso = sin((1.0 - _tempo / maxf(tempo_de_aviso, 0.01)) * 28.0) * 0.5 + 0.5

	var tem_arte: bool = _tem_arte()

	if _artes != null:

		var escala: float = lerpf(escala_inicial_aberta, 1.0, abertura)
		_artes.scale = Vector2.ONE * escala   # escala o conjunto; o tamanho de cada sprite continua seu
		_artes.rotation = deg_to_rad(rotacao_ao_abrir_graus) * (1.0 - abertura) * (1.0 if abertura > 0.0 else 0.0)
		_artes.modulate = Color(1.0 + aviso * 0.3, 1.0 + aviso * 0.3, 1.0 + aviso * 0.4, 1.0)

	if _fechada != null and _fechada.texture != null:

		var a_fechada: float = 1.0 - clampf(abertura * 2.0, 0.0, 1.0) if _abrindo != null and _abrindo.texture != null else 1.0 - abertura
		_fechada.modulate.a = a_fechada

	if _abrindo != null and _abrindo.texture != null:

		_abrindo.modulate.a = sin(clampf(abertura, 0.0, 1.0) * PI)

	if _aberta != null and _aberta.texture != null:

		var inicio: float = 0.5 if _abrindo != null and _abrindo.texture != null else 0.0
		_aberta.modulate.a = clampf((abertura - inicio) / maxf(1.0 - inicio, 0.01), 0.0, 1.0)

	if _nucleo != null:

		_nucleo.modulate = Color(0.6, 0.65, 0.75, 1.0) if estado == Estado.DESATIVADA else Color.WHITE

	if _efeitos != null:

		_efeitos.visible = abertura > 0.05

	if not tem_arte and desenhar_provisorio:

		queue_redraw()

# Tem arte
# ---------------------
# true se o artista definiu ao menos uma textura da flor.
func _tem_arte() -> bool:

	for s in [_fechada, _abrindo, _aberta]:

		if s != null and s.texture != null:

			return true

	return false

# Desenhar
# ---------------------
# Flor cristalina provisória: botão fechado que se abre em pétalas pontiagudas.
func _draw() -> void:

	if _tem_arte() or not desenhar_provisorio:

		return

	var a: float = clampf(abertura, 0.0, 1.0)
	var cor: Color = cor_petalas
	cor.a *= 0.55 + 0.45 * a

	if estado == Estado.DESATIVADA:

		cor = Color(0.55, 0.62, 0.72, 0.85)

	if estado == Estado.AVISO:

		cor = cor.lerp(Color(1.0, 1.0, 1.0, 1.0), sin((1.0 - _tempo / maxf(tempo_de_aviso, 0.01)) * 28.0) * 0.5 + 0.5)

	var n: int = petalas_provisorias

	for i in range(n):

		var aberta_ang: float = float(i) * TAU / float(n) - PI * 0.5
		var fechada_ang: float = -PI * 0.5 + (float(i) / float(maxi(n - 1, 1)) - 0.5) * 0.9
		var ang: float = lerp_angle(fechada_ang, aberta_ang, a)
		var comprimento: float = lerpf(raio_provisorio * 0.45, raio_provisorio, a)
		var meia_largura: float = lerpf(8.0, 11.0, a)
		var dir: Vector2 = Vector2.from_angle(ang)
		var perp: Vector2 = dir.orthogonal()
		var ponta: PackedVector2Array = PackedVector2Array([perp * meia_largura * 0.7, dir * comprimento, -perp * meia_largura * 0.7])
		draw_colored_polygon(ponta, cor)
		draw_polyline(PackedVector2Array([perp * meia_largura * 0.7, dir * comprimento, -perp * meia_largura * 0.7]), Color(1, 1, 1, 0.9), 1.5)

	draw_circle(Vector2.ZERO, 16.0, cor_nucleo if estado != Estado.DESATIVADA else Color(0.6, 0.65, 0.75, 1.0))
	draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 20, Color(0.5, 0.8, 1.0, 1.0), 2.0)

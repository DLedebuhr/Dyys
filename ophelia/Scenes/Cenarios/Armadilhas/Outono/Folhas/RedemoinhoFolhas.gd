extends Node2D
## Redemoinho de folhas. Sistema PRÓPRIO de folhas (desenhadas aqui): não depende das partículas
## decorativas do fundo; use "texturas_folhas" e "cores_folhas" para combinar com a identidade do Outono.
##
## Estados: FOLHAS_NO_CHAO -> FORMANDO -> ATIVO -> DISPERSANDO -> DESATIVADO (-> FOLHAS_NO_CHAO).
## Colisões (Nucleo, AreaPerigo, SensorGatilho, AreaInicialFolhas) são as que você desenhou na cena;
## largura/altura abaixo definem só o desenho do funil de folhas.

signal estado_alterado(novo_estado: int)
signal formacao_iniciada()
signal ativado()
signal dispersado()
signal reformado()
signal jogador_atingido(dano: int)

enum EstadoRedemoinho { FOLHAS_NO_CHAO, FORMANDO, ATIVO, DISPERSANDO, DESATIVADO }
enum Gatilho { PROXIMIDADE, AUTOMATICO, EXTERNO }

const DANO := preload("res://Scenes/Cenarios/Armadilhas/Outono/Compartilhado/DanoOutono.gd")

@export_group("Folhas")
@export_range(4, 200, 1) var quantidade_folhas: int = 48
@export var texturas_folhas: Array[Texture2D] = []
@export var cores_folhas: Array[Color] = [Color(0.82, 0.38, 0.12), Color(0.92, 0.62, 0.16), Color(0.62, 0.2, 0.1), Color(0.76, 0.5, 0.12)]
## Tamanho do desenho provisório (sem textura). Com textura: multiplica o tamanho original da imagem.
@export var tamanho_folha: Vector2 = Vector2(26.0, 14.0)
@export_range(0.05, 4.0, 0.05) var escala_textura: float = 0.5
@export_group("Formação")
@export var gatilho: Gatilho = Gatilho.PROXIMIDADE
@export_range(0.2, 15.0, 0.1) var tempo_formacao: float = 2.0
## Só para o gatilho AUTOMATICO: espera com as folhas no chão antes de começar a formar.
@export_range(0.0, 30.0, 0.1) var atraso_automatico: float = 2.5
@export_range(0.0, 20.0, 0.5) var intensidade_tremor: float = 3.0
@export_group("Forma do redemoinho")
@export_range(40.0, 800.0, 5.0) var largura_redemoinho: float = 220.0
@export_range(60.0, 1200.0, 5.0) var altura_redemoinho: float = 300.0
@export_range(0.5, 20.0, 0.1) var velocidade_rotacao: float = 5.0
@export_group("Deslocamento")
@export var desloca_horizontalmente: bool = true
@export_range(0.0, 600.0, 5.0) var velocidade_deslocamento: float = 90.0
@export_range(4.0, 200.0, 1.0) var raio_sondagem_parede: float = 30.0
@export_flags_2d_physics var mascara_paredes: int = CamadasFisica.CENARIO_SOLIDO
@export_group("Perigo")
@export_range(0, 20, 1) var dano: int = 1
@export_range(0.1, 5.0, 0.05) var intervalo_dano: float = 0.8
@export var aplicar_empurrao: bool = true
@export_range(0.0, 3000.0, 10.0) var intensidade_empurrao: float = 420.0
@export_range(0.0, 1.0, 0.05) var fator_empurrao_defendendo: float = 0.4
@export_group("Dispersão e reconstrução")
@export_range(0.1, 5.0, 0.05) var tempo_dispersao: float = 0.8
@export var reformar_apos_dispersar: bool = true
@export_range(0.5, 60.0, 0.1) var tempo_reconstrucao: float = 5.0

var estado: EstadoRedemoinho = EstadoRedemoinho.FOLHAS_NO_CHAO

var _t_estado: float = 0.0
var _relogio: float = 0.0
var _giro: float = 0.0
var _giro_vel: float = 0.0
var _dir_mov: float = 1.0
var _tempo_dano: float = 0.0
var _folhas_prontas: bool = false

# Dados das folhas (arrays paralelos, um item por folha)
var _pos: PackedVector2Array = PackedVector2Array()
var _alvo_chao: PackedVector2Array = PackedVector2Array()
var _inicio: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _rot: PackedFloat32Array = PackedFloat32Array()
var _ang0: PackedFloat32Array = PackedFloat32Array()
var _raio_frac: PackedFloat32Array = PackedFloat32Array()
var _alt0: PackedFloat32Array = PackedFloat32Array()
var _fase: PackedFloat32Array = PackedFloat32Array()
var _atraso: PackedFloat32Array = PackedFloat32Array()
var _cor_idx: PackedInt32Array = PackedInt32Array()
var _formato_folha: PackedVector2Array = PackedVector2Array()

@onready var vortice: Node2D = $Vortice
@onready var area_perigo: Area2D = $Vortice/AreaPerigo
@onready var nucleo: Area2D = $Vortice/Nucleo
@onready var area_inicial: Area2D = $AreaInicialFolhas
@onready var sensor: Area2D = $SensorGatilho
@onready var limite_esquerdo: Marker2D = $Marcadores/LimiteEsquerdo
@onready var limite_direito: Marker2D = $Marcadores/LimiteDireito

func _ready() -> void:

	add_to_group(DANO.GRUPO_ARMADILHAS)
	sensor.body_entered.connect(_ao_entrar_sensor)
	_formato_folha = PackedVector2Array([Vector2(-0.5, 0.0), Vector2(-0.2, -0.38), Vector2(0.25, -0.4), Vector2(0.5, 0.0), Vector2(0.25, 0.4), Vector2(-0.2, 0.38)])
	_criar_folhas()
	_folhas_prontas = true
	queue_redraw()

# Criar folhas
# ---------------------
# Espalha as folhas dentro da área inicial editada no editor.
func _criar_folhas() -> void:

	_pos.resize(quantidade_folhas)
	_alvo_chao.resize(quantidade_folhas)
	_inicio.resize(quantidade_folhas)
	_vel.resize(quantidade_folhas)
	_rot.resize(quantidade_folhas)
	_ang0.resize(quantidade_folhas)
	_raio_frac.resize(quantidade_folhas)
	_alt0.resize(quantidade_folhas)
	_fase.resize(quantidade_folhas)
	_atraso.resize(quantidade_folhas)
	_cor_idx.resize(quantidade_folhas)

	for i in range(quantidade_folhas):

		var ponto: Vector2 = _ponto_na_area_inicial()
		_pos[i] = ponto
		_alvo_chao[i] = ponto
		_inicio[i] = ponto
		_vel[i] = Vector2.ZERO
		_rot[i] = randf_range(-PI, PI)
		_ang0[i] = randf() * TAU
		_raio_frac[i] = randf_range(0.35, 1.0)
		_alt0[i] = randf()
		_fase[i] = randf() * TAU
		_atraso[i] = randf() * 0.5
		_cor_idx[i] = randi_range(0, 9999)

# Ponto na área inicial
# ---------------------
func _ponto_na_area_inicial() -> Vector2:

	for filho in area_inicial.get_children():

		if filho is CollisionShape2D and (filho as CollisionShape2D).shape is RectangleShape2D:

			var forma: CollisionShape2D = filho as CollisionShape2D
			var tamanho: Vector2 = (forma.shape as RectangleShape2D).size
			var local := Vector2(randf_range(-0.5, 0.5) * tamanho.x, randf_range(-0.5, 0.5) * tamanho.y)
			return to_local(forma.to_global(local))

	return to_local(area_inicial.global_position) + Vector2(randf_range(-120.0, 120.0), randf_range(-6.0, 6.0))

# API pública
# ---------------------
# Começa a formação (equivale ao gatilho por proximidade).
func ativar() -> void:

	if estado == EstadoRedemoinho.FOLHAS_NO_CHAO:

		for i in range(quantidade_folhas):

			_inicio[i] = _pos[i]

		_giro = 0.0
		_giro_vel = 0.0
		_mudar_estado(EstadoRedemoinho.FORMANDO)
		formacao_iniciada.emit()

# Dispersar
# ---------------------
# Espalha as folhas (acerto no núcleo, ou chamada externa).
func dispersar() -> void:

	if estado != EstadoRedemoinho.ATIVO and estado != EstadoRedemoinho.FORMANDO:

		return

	var centro: Vector2 = vortice.position + Vector2(0.0, -altura_redemoinho * 0.5)

	for i in range(quantidade_folhas):

		var fora: Vector2 = _pos[i] - centro
		fora = Vector2.RIGHT.rotated(randf() * TAU) if fora.length() < 1.0 else fora.normalized()
		_vel[i] = fora * randf_range(180.0, 520.0) + Vector2(0.0, randf_range(-260.0, -60.0))

	_mudar_estado(EstadoRedemoinho.DISPERSANDO)
	dispersado.emit()

func resetar() -> void:

	_voltar_ao_chao()

func esta_ativo() -> bool:

	return estado == EstadoRedemoinho.ATIVO

# Receber dano (ataque do lenço)
# ---------------------
# O lenço encontra este método pelo Nucleo (camada RECEBE_DANO). Só conta com o redemoinho ativo.
func receber_dano(_quantidade: int = 1) -> bool:

	if estado == EstadoRedemoinho.ATIVO:

		dispersar()
		return true

	return false

func receber_golpe(quantidade: int, _inicio_golpe: Vector2, _fim_golpe: Vector2) -> bool:

	return receber_dano(quantidade)

func _ao_entrar_sensor(corpo: Node2D) -> void:

	if gatilho == Gatilho.PROXIMIDADE and DANO.eh_jogador(corpo):

		ativar()

func _mudar_estado(novo: EstadoRedemoinho) -> void:

	estado = novo
	_t_estado = 0.0
	estado_alterado.emit(int(novo))

	# O núcleo só é alvo durante o redemoinho ativo/formando; sem monitoramento fora disso.
	area_perigo.set_deferred("monitoring", novo == EstadoRedemoinho.ATIVO)

func _physics_process(delta: float) -> void:

	if not _folhas_prontas:

		return

	_relogio += delta
	_t_estado += delta

	match estado:

		EstadoRedemoinho.FOLHAS_NO_CHAO:

			_atualizar_chao(delta)

			if gatilho == Gatilho.AUTOMATICO and _t_estado >= atraso_automatico:

				ativar()

		EstadoRedemoinho.FORMANDO:

			_atualizar_formacao(delta)

		EstadoRedemoinho.ATIVO:

			_atualizar_ativo(delta)

		EstadoRedemoinho.DISPERSANDO:

			_atualizar_dispersao(delta)

		EstadoRedemoinho.DESATIVADO:

			if reformar_apos_dispersar and _t_estado >= tempo_reconstrucao:

				_voltar_ao_chao()

	queue_redraw()

# Chão
# ---------------------
# Folhas quase paradas, deslizando suavemente até o alvo e com leve tremor.
func _atualizar_chao(delta: float) -> void:

	var suavizacao: float = 1.0 - exp(-3.0 * delta)

	for i in range(quantidade_folhas):

		_pos[i] = _pos[i].lerp(_alvo_chao[i], suavizacao)

# Formação
# ---------------------
# Progressiva: cada folha tem atraso próprio; tremem, deslizam, giram e sobem juntas.
func _atualizar_formacao(delta: float) -> void:

	var p: float = clampf(_t_estado / maxf(tempo_formacao, 0.01), 0.0, 1.0)
	_giro_vel = velocidade_rotacao * smoothstep(0.15, 1.0, p)
	_giro += _giro_vel * delta

	for i in range(quantidade_folhas):

		var pl: float = clampf((p - _atraso[i]) / 0.5, 0.0, 1.0)
		var base: Vector2 = _inicio[i]
		var tremor := Vector2(sin(_relogio * 45.0 + _fase[i]), cos(_relogio * 38.0 + _fase[i] * 1.7)) * intensidade_tremor * smoothstep(0.0, 0.35, p) * (1.0 - pl)
		var deslize: Vector2 = Vector2((vortice.position.x - base.x) * 0.3 * smoothstep(0.1, 0.6, p), 0.0)
		var chao: Vector2 = base + deslize + tremor
		var orbita: Vector2 = _posicao_orbita(i)
		_pos[i] = chao.lerp(orbita, smoothstep(0.0, 1.0, pl))
		_rot[i] += (_giro_vel * (0.4 + _raio_frac[i]) * delta) * pl

	if p >= 1.0:

		_mudar_estado(EstadoRedemoinho.ATIVO)
		ativado.emit()

# Posição na órbita
# ---------------------
# Funil: estreito embaixo, largo em cima; cada folha oscila em altura.
func _posicao_orbita(i: int) -> Vector2:

	var altura_frac: float = 0.5 + 0.5 * sin(_fase[i] + _relogio * 0.9 + _alt0[i] * TAU)
	altura_frac = lerpf(0.04, 1.0, altura_frac)
	var raio_x: float = largura_redemoinho * 0.5 * (0.3 + 0.7 * altura_frac) * _raio_frac[i]
	var angulo: float = _ang0[i] + _giro * (1.0 + 0.3 * _raio_frac[i])
	return vortice.position + Vector2(cos(angulo) * raio_x, -altura_frac * altura_redemoinho + sin(angulo) * 10.0)

# Ativo
# ---------------------
func _atualizar_ativo(delta: float) -> void:

	_giro_vel = velocidade_rotacao
	_giro += _giro_vel * delta

	for i in range(quantidade_folhas):

		_pos[i] = _posicao_orbita(i)
		_rot[i] += _giro_vel * (0.4 + _raio_frac[i]) * delta

	_deslocar(delta)
	_aplicar_perigo(delta)

# Deslocar
# ---------------------
# Anda entre os marcadores de limite e inverte ao encontrar parede ou limite.
func _deslocar(delta: float) -> void:

	if not desloca_horizontalmente or velocidade_deslocamento <= 0.0:

		return

	var minimo: float = minf(limite_esquerdo.position.x, limite_direito.position.x)
	var maximo: float = maxf(limite_esquerdo.position.x, limite_direito.position.x)
	var passo: float = _dir_mov * velocidade_deslocamento * delta
	var sonda: Vector2 = vortice.global_position + Vector2(0.0, -altura_redemoinho * 0.35)
	var impacto: Dictionary = ColisaoLenco.varrer(self, sonda, Vector2(passo + _dir_mov * 2.0, 0.0), raio_sondagem_parede, mascara_paredes)

	if not impacto.is_empty():

		_dir_mov = -_dir_mov
		return

	var novo_x: float = vortice.position.x + passo

	if novo_x <= minimo or novo_x >= maximo:

		_dir_mov = -_dir_mov
		novo_x = clampf(novo_x, minimo, maximo)

	vortice.position.x = novo_x

# Perigo
# ---------------------
# Dano periódico + empurrão contínuo. O escudo é respeitado por Ophelia.receber_dano().
func _aplicar_perigo(delta: float) -> void:

	_tempo_dano = maxf(0.0, _tempo_dano - delta)

	for corpo in area_perigo.get_overlapping_bodies():

		if not DANO.eh_jogador(corpo):

			continue

		if _tempo_dano <= 0.0:

			if DANO.aplicar_no_jogador(corpo, dano, vortice.global_position):

				jogador_atingido.emit(dano)

			_tempo_dano = intervalo_dano

		if aplicar_empurrao and intensidade_empurrao > 0.0 and corpo is Node2D:

			var lado: float = signf((corpo as Node2D).global_position.x - vortice.global_position.x)
			lado = 1.0 if is_zero_approx(lado) else lado
			var fator: float = fator_empurrao_defendendo if DANO.defendendo(corpo) else 1.0
			DANO.impulsionar_jogador(corpo, Vector2(lado * intensidade_empurrao * fator * delta, 0.0), 0.12)

# Dispersão
# ---------------------
# As folhas voam para fora, caem e pousam no chão (sem "teleporte").
func _atualizar_dispersao(delta: float) -> void:

	for i in range(quantidade_folhas):

		var velocidade: Vector2 = _vel[i]
		velocidade.y += 900.0 * delta
		velocidade *= (1.0 - 1.5 * delta)
		_vel[i] = velocidade
		_pos[i] += velocidade * delta
		_rot[i] += velocidade.x * 0.01 * delta
		var chao_y: float = to_local(area_inicial.global_position).y

		if _pos[i].y > chao_y:

			_pos[i] = Vector2(_pos[i].x, chao_y)
			_vel[i] = Vector2.ZERO

	if _t_estado >= tempo_dispersao:

		for i in range(quantidade_folhas):

			_alvo_chao[i] = _pos[i]

		_mudar_estado(EstadoRedemoinho.DESATIVADO)

# Voltar ao chão
# ---------------------
# Novos alvos dentro da área inicial: as folhas deslizam de volta (suave, sem pop).
func _voltar_ao_chao() -> void:

	for i in range(quantidade_folhas):

		_alvo_chao[i] = _ponto_na_area_inicial()
		_vel[i] = Vector2.ZERO

	_dir_mov = 1.0
	_mudar_estado(EstadoRedemoinho.FOLHAS_NO_CHAO)
	reformado.emit()

# Desenho
# ---------------------
func _draw() -> void:

	if not _folhas_prontas:

		return

	for i in range(quantidade_folhas):

		var cor: Color = Color(0.8, 0.4, 0.12)

		if not cores_folhas.is_empty():

			cor = cores_folhas[_cor_idx[i] % cores_folhas.size()]

		draw_set_transform(_pos[i], _rot[i], Vector2.ONE)

		if not texturas_folhas.is_empty():

			var textura: Texture2D = texturas_folhas[_cor_idx[i] % texturas_folhas.size()]

			if textura != null:

				var tamanho: Vector2 = textura.get_size() * escala_textura
				draw_texture_rect(textura, Rect2(-tamanho * 0.5, tamanho), false)
				continue

		var contorno := PackedVector2Array()

		for ponto in _formato_folha:

			contorno.append(ponto * tamanho_folha)

		draw_colored_polygon(contorno, cor)
		draw_line(Vector2(-tamanho_folha.x * 0.5, 0.0), Vector2(tamanho_folha.x * 0.4, 0.0), cor.darkened(0.35), 1.5)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

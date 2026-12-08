@tool
extends Node2D
## Raios holográficos verticais do Verão.
## Mantém o mesmo estilo visual, mas agora os feixes são colunas VERTICAIS
## distribuídas pela largura do mapa, sem convergir para um ponto.
## A posição deste nó representa o TOPO CENTRAL da área do mapa.

@export_group("Mapa e distribuição")
@export_range(1, 120, 1) var camada_frontal: int = 100
@export_range(1000.0, 50000.0, 100.0) var largura_mapa: float = 20000.0
@export_range(1000.0, 50000.0, 100.0) var altura_mapa: float = 14000.0
@export_range(4, 96, 1) var quantidade_colunas: int = 96
@export_range(1, 96, 1) var raios_por_aparicao: int = 64
@export_range(0.0, 400.0, 1.0) var jitter_horizontal: float = 80.0
@export_range(0.30, 1.0, 0.01) var comprimento_minimo_normalizado: float = 0.48
@export_range(0.30, 1.0, 0.01) var comprimento_maximo_normalizado: float = 0.82

@export_group("Visual")
@export_range(0.3, 5.0, 0.05) var largura: float = 1.65
@export_range(100.0, 2000.0, 10.0) var escala_largura_pixels: float = 900.0
@export_range(0.0, 5.0, 0.05) var brilho: float = 2.5
@export_range(0.0, 4.0, 0.05) var intensidade_raios: float = 1.25
@export var cor_centro: Color = Color.WHITE
@export var cor_halo: Color = Color("fed48a")
@export var cor_borda: Color = Color("fea666")
@export_range(0.0, 3.0, 0.05) var velocidade_animacao: float = 0.35

@export_group("Aparições")
@export var ativa: bool = true
@export_range(0.1, 30.0, 0.1) var intervalo_minimo: float = 2.0
@export_range(0.1, 30.0, 0.1) var intervalo_maximo: float = 4.0
@export_range(0.3, 20.0, 0.1) var duracao_minima: float = 5.0
@export_range(0.3, 20.0, 0.1) var duracao_maxima: float = 6.8
@export_range(0.1, 8.0, 0.05) var entrada_suave: float = 3.0
@export_range(0.05, 4.0, 0.01) var saida_suave: float = 2.0
@export var previsualizar_no_editor: bool = true
## Para visualizar os níveis de intensidade no editor: 0.2, 0.5, 0.8, 1.0.
@export_range(0.0, 1.0, 0.05) var progresso_previa: float = 0.65
@export_range(0.05, 1.0, 0.01) var duracao_pulso_dano: float = 0.42
@export_range(0.0, 0.20, 0.01) var expansao_pulso: float = 0.07
@export_range(0.0, 0.15, 0.005) var luz_extra_pulso: float = 0.055

@export_group("Dano")
@export_range(0, 6, 1) var dano: int = 1
@export_range(0.1, 4.0, 0.05) var intervalo_dano: float = 1.0
@export_range(0.0, 40.0, 1.0) var raio_personagem_pixels: float = 10.0
@export_range(0.1, 1.0, 0.05) var largura_area_dano: float = 0.85
@export_range(0.005, 0.2, 0.005) var alcance_minimo_dano: float = 0.035
@export var grupo_jogador: StringName = &"jogador"

const MAX_RAIOS := 96
var _rng := RandomNumberGenerator.new()
var _material: ShaderMaterial
var _sobreposicao: ColorRect
var _jogador: Node2D
var _ativos := PackedFloat32Array()
var _forcas := PackedFloat32Array()
var _larguras := PackedFloat32Array()
var _comprimentos := PackedFloat32Array()
var _tintas := PackedFloat32Array()
var _xs := PackedFloat32Array()
var _y_inicios := PackedFloat32Array()
var _espera: float = 0.0
var _idade: float = 0.0
var _duracao: float = 0.0
var _tempo_animacao: float = 0.0
var _visibilidade: float = 0.0
var _em_onda: bool = false
var _tempo_ate_dano: float = 0.0
var _dano_habilitado: bool = false
var _topo_centro_mundo: Vector2 = Vector2.ZERO
var _top_left_world: Vector2 = Vector2.ZERO
var _viewport_world_size: Vector2 = Vector2.ONE
var _previa_inicializada: bool = false

func _ready() -> void:
	var camada := get_node("CamadaRaios") as CanvasLayer
	camada.layer = camada_frontal
	_sobreposicao = get_node_or_null("CamadaRaios/SobreposicaoRaios") as ColorRect
	if _sobreposicao == null:
		push_error("Raios: nó SobreposicaoRaios não encontrado.")
		return
	_sobreposicao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = _sobreposicao.material as ShaderMaterial
	if _material == null:
		push_error("Raios: ShaderMaterial ausente em SobreposicaoRaios.")
		set_process(false)
		set_physics_process(false)
		return
	_material = _material.duplicate() as ShaderMaterial
	_sobreposicao.material = _material
	_rng.randomize()
	_configurar_listas()
	_sortear_espera()
	if Engine.is_editor_hint():
		set_physics_process(false)
	else:
		_jogador = get_tree().get_first_node_in_group(grupo_jogador) as Node2D
		set_process(false)
	_sincronizar_shader()

func _configurar_listas() -> void:
	_ativos.resize(MAX_RAIOS)
	_forcas.resize(MAX_RAIOS)
	_larguras.resize(MAX_RAIOS)
	_comprimentos.resize(MAX_RAIOS)
	_tintas.resize(MAX_RAIOS)
	_xs.resize(MAX_RAIOS)
	_y_inicios.resize(MAX_RAIOS)
	for i in range(MAX_RAIOS):
		_ativos[i] = 0.0
		_forcas[i] = _rng.randf_range(0.45, 1.0)
		_larguras[i] = _rng.randf_range(0.025, 0.075)
		_comprimentos[i] = _rng.randf_range(comprimento_minimo_normalizado, comprimento_maximo_normalizado)
		_tintas[i] = _rng.randf()
		_xs[i] = 0.0
		_y_inicios[i] = 0.0

func _sortear_espera() -> void:
	_espera = _rng.randf_range(minf(intervalo_minimo, intervalo_maximo), maxf(intervalo_minimo, intervalo_maximo))

func _sortear_colunas() -> void:
	for i in range(MAX_RAIOS):
		_ativos[i] = 0.0
		_xs[i] = 0.0
		_y_inicios[i] = 0.0
		_comprimentos[i] = _rng.randf_range(comprimento_minimo_normalizado, comprimento_maximo_normalizado)
	var total := clampi(quantidade_colunas, 4, MAX_RAIOS)
	var disponiveis: Array[int] = []
	for i in range(total):
		disponiveis.append(i)
	disponiveis.shuffle()
	var metade := largura_mapa * 0.5
	for i in range(mini(raios_por_aparicao, disponiveis.size())):
		var indice := disponiveis[i]
		var t := (float(indice) + 0.5) / float(total)
		var x_base := -metade + t * largura_mapa
		var jitter := _rng.randf_range(-jitter_horizontal, jitter_horizontal)
		_xs[indice] = x_base + jitter
		# Os feixes ocupam trechos de alturas diferentes; não saem todos do teto.
		_y_inicios[indice] = _rng.randf_range(0.0, 1.0 - _comprimentos[indice])
		_ativos[indice] = 1.0

func _iniciar_onda() -> void:
	_topo_centro_mundo = global_position
	_dano_habilitado = false
	_em_onda = true
	_idade = 0.0
	var minimo_real := entrada_suave + duracao_pulso_dano + saida_suave
	_duracao = maxf(_rng.randf_range(minf(duracao_minima, duracao_maxima), maxf(duracao_minima, duracao_maxima)), minimo_real)
	_sortear_colunas()

func _atualizar_onda(delta: float) -> void:
	_tempo_animacao += delta
	if not ativa:
		_em_onda = false
		_visibilidade = 0.0
		_dano_habilitado = false
		return
	if not _em_onda:
		_espera -= delta
		if _espera <= 0.0:
			_iniciar_onda()
	if not _em_onda:
		return

	_idade += delta
	var fim_entrada := maxf(entrada_suave, 0.001)
	var fim_pico := fim_entrada + maxf(duracao_pulso_dano, 0.001)
	if _idade < fim_entrada:
		# O brilho aumenta por TODOS os 3 segundos (sem saturar no shader).
		_visibilidade = clampf(_idade / fim_entrada, 0.0, 1.0)
	elif _idade < fim_pico:
		_visibilidade = 1.0
	else:
		var duracao_saida_real := maxf(_duracao - fim_pico, 0.001)
		_visibilidade = 1.0 - smoothstep(0.0, 1.0, (_idade - fim_pico) / duracao_saida_real)

	var dano_no_pico := _idade >= fim_entrada and _idade < fim_pico
	if dano_no_pico and not _dano_habilitado:
		_tempo_ate_dano = 0.0
	_dano_habilitado = dano_no_pico

	if _idade >= _duracao:
		_em_onda = false
		_visibilidade = 0.0
		_dano_habilitado = false
		_sortear_espera()

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	if previsualizar_no_editor:
		_topo_centro_mundo = global_position
		if not _previa_inicializada:
			_sortear_colunas()
			_previa_inicializada = true
		_visibilidade = progresso_previa
	else:
		_visibilidade = 0.0
	_atualizar_projecao_mundo()
	_sincronizar_shader()

func _physics_process(delta: float) -> void:
	_tempo_ate_dano = maxf(0.0, _tempo_ate_dano - delta)
	_atualizar_onda(delta)
	_atualizar_projecao_mundo()
	_sincronizar_shader()
	if not ativa or not visible or not _sobreposicao.is_visible_in_tree() or not _em_onda or not _dano_habilitado or dano <= 0 or _tempo_ate_dano > 0.0:
		return
	if not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group(grupo_jogador) as Node2D
	if not is_instance_valid(_jogador):
		return
	var offsets: Array[Vector2] = [Vector2.ZERO, Vector2.LEFT * raio_personagem_pixels, Vector2.RIGHT * raio_personagem_pixels, Vector2.UP * raio_personagem_pixels, Vector2.DOWN * raio_personagem_pixels]
	for offset_px in offsets:
		if _ponto_perigoso(_jogador.global_position + offset_px):
			if _jogador.has_method("receber_dano"):
				_jogador.call("receber_dano", dano, _jogador.global_position - Vector2.UP * 24.0)
			elif _jogador.has_method("tomar_dano"):
				_jogador.call("tomar_dano", dano)
			_tempo_ate_dano = intervalo_dano
			return

func _atualizar_projecao_mundo() -> void:
	_topo_centro_mundo = global_position
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var screen_size := get_viewport().get_visible_rect().size
	_top_left_world = inv * Vector2.ZERO
	var bottom_right_world := inv * screen_size
	_viewport_world_size = bottom_right_world - _top_left_world
	if absf(_viewport_world_size.x) < 0.001:
		_viewport_world_size.x = 0.001
	if absf(_viewport_world_size.y) < 0.001:
		_viewport_world_size.y = 0.001

func _ponto_perigoso(posicao_mundo: Vector2) -> bool:
	var topo_y := _topo_centro_mundo.y
	var base_x := _topo_centro_mundo.x
	var total := clampi(quantidade_colunas, 4, MAX_RAIOS)
	for i in range(total):
		if _ativos[i] < 0.5:
			continue
		var x_raio := base_x + _xs[i]
		var meia_largura := _larguras[i] * largura * escala_largura_pixels * 0.5
		if absf(posicao_mundo.x - x_raio) > meia_largura * largura_area_dano:
			continue
		var alcance_y := _comprimentos[i] * altura_mapa
		var y_local := posicao_mundo.y - (topo_y + _y_inicios[i] * altura_mapa)
		if y_local >= 30.0 and y_local <= alcance_y * 0.97 and alcance_y >= altura_mapa * alcance_minimo_dano:
			return true
	return false

func _sincronizar_shader() -> void:
	if _material == null:
		return
	var total := float(clampi(quantidade_colunas, 4, MAX_RAIOS))
	var fim_entrada := maxf(entrada_suave, 0.001)
	var fim_pico := fim_entrada + maxf(duracao_pulso_dano, 0.001)
	var em_pico := _em_onda and _idade >= fim_entrada and _idade < fim_pico
	# O clarão é a indicação do disparo: pequena dilatação e luz extra,
	# durante o pico inteiro, com entrada/saída suave dentro do próprio pico.
	var pulso_progresso: float = 0.0
	if em_pico:
		var fracao := clampf((_idade - fim_entrada) / maxf(duracao_pulso_dano, 0.001), 0.0, 1.0)
		pulso_progresso = sin(fracao * PI)
	var pulso_larg := 1.0 + expansao_pulso * pulso_progresso
	var pulso_luz := luz_extra_pulso * pulso_progresso
	_material.set_shader_parameter("viewport_world_min", _top_left_world)
	_material.set_shader_parameter("viewport_world_size", _viewport_world_size)
	_material.set_shader_parameter("topo_centro_mundo", _topo_centro_mundo)
	_material.set_shader_parameter("largura_mapa", largura_mapa)
	_material.set_shader_parameter("altura_mapa", altura_mapa)
	_material.set_shader_parameter("quantidade", total)
	_material.set_shader_parameter("largura_extra", largura)
	_material.set_shader_parameter("escala_largura_pixels", escala_largura_pixels)
	_material.set_shader_parameter("intensidade", brilho)
	_material.set_shader_parameter("raios_intensidade", intensidade_raios)
	_material.set_shader_parameter("visibilidade_onda", _visibilidade)
	_material.set_shader_parameter("pulso_largura", pulso_larg)
	_material.set_shader_parameter("pulso_luz", pulso_luz)
	_material.set_shader_parameter("tempo_animacao", _tempo_animacao)
	_material.set_shader_parameter("velocidade", velocidade_animacao)
	_material.set_shader_parameter("cor_nucleo", cor_centro)
	_material.set_shader_parameter("cor_halo", cor_halo)
	_material.set_shader_parameter("cor_borda", cor_borda)
	_material.set_shader_parameter("raio_ativo", _ativos)
	_material.set_shader_parameter("raio_forca", _forcas)
	_material.set_shader_parameter("raio_largura", _larguras)
	_material.set_shader_parameter("raio_comprimento", _comprimentos)
	_material.set_shader_parameter("raio_tinta", _tintas)
	_material.set_shader_parameter("raio_x", _xs)
	_material.set_shader_parameter("raio_inicio_y", _y_inicios)

class_name PortalAbertura
extends Portal
## Portal da cinemática de abertura. Herda do Portal comum (que continua intacto) e muda só o gatilho:
## ele NÃO abre nem assume o jogador sozinho. Quem manda é o ControladorAbertura.
##
## A estrela é a ORIGINAL da arte das portas: o brilho usa uma máscara extraída da própria textura
## (EstrelaMascara.png) e é dividido em duas metades, cada uma filha da sua porta, então acompanha
## a porta quando ela desliza.
signal jogador_entrou_na_zona_de_ativacao(corpo: Node2D)
signal estrela_ativada
signal centelha_absorvida
signal portas_abertas

@export_group("Camadas da entrada")
## Todos os z_index abaixo são relativos ao MUNDO (plataformas e tiles = 0). Ficam todos negativos
## de propósito: assim nenhuma parte do portal sobe por cima do cenário (chão, plataformas) na hora
## da entrada. A ordem, de trás para frente: Fundo < Interior < Ophelia < Gambiarra < Portas < Adorno.
@export var z_fundo_entrada: int = -10
@export var z_interior_entrada: int = -9
## Ophelia desce a este z ao entrar (as partes dela vão de -1 a +3 em volta; lenço e asas inclusos).
@export var z_jogador_entrando: int = -7
@export var z_gambiarra_entrada: int = -3
@export var z_mascara_entrada: int = -2
@export var z_adorno_entrada: int = -1
@export_group("Estrela")
## Centro da estrela em coordenadas da textura FundoPortas (380x1060).
@export var centro_estrela_na_mascara: Vector2 = Vector2(190.0, 548.0)
## Duração do acendimento progressivo da estrela (s).
@export_range(0.1, 10.0, 0.05) var duracao_acender: float = 1.8
## Brilho (0 a 1) em que a estrela fica depois de acordar.
@export_range(0.0, 1.0, 0.01) var brilho_acordada: float = 0.4
## Duração do pequeno pulso de despertar (s).
@export_range(0.05, 3.0, 0.05) var duracao_pulso: float = 0.5
## Duração do pulso ao absorver a centelha (s).
@export_range(0.05, 3.0, 0.05) var duracao_pulso_absorcao: float = 0.6
## Tempo para o brilho se apagar quando não é informado (a abertura usa a duração das portas).
@export_range(0.0, 10.0, 0.1) var duracao_apagar: float = 1.2
## Quantidade de partículas delicadas ao redor da estrela.
@export_range(0, 80, 1) var particulas: int = 26

@onready var _zona_ativar := $ZonaAtivarCinematica as Area2D
@onready var _mascara := $MascaraPortas as Control
@onready var _particulas := $ParticulasEstrela as CPUParticles2D
@onready var _sprites_nucleo: Array[Sprite2D] = [
	$MascaraPortas/PortaEsquerda/EstrelaNucleo as Sprite2D,
	$MascaraPortas/PortaDireita/EstrelaNucleo as Sprite2D,
]
# O halo NÃO fica dentro da máscara das portas (ela recortaria a luz): são dois sprites soltos,
# cada um seguindo a metade da estrela da sua porta. Fechadas, os dois se somam num halo só.
@onready var _sprites_halo: Array[Sprite2D] = [
	$HaloEsq as Sprite2D,
	$HaloDir as Sprite2D,
]

var _brilho: float = 0.0
var _tween_brilho: Tween
var _ativacao_disparada: bool = false
var _entrada_iniciada: bool = false

# Preparar o nó
# ---------------------
# Desliga a detecção automática do portal comum e conecta só a zona de ativação.
func _ready() -> void:

	super._ready()
	set_process(true)
	_zona_ativar.body_entered.connect(_ao_entrar_zona_ativar)
	OpheliaEfeitosComuns.configurar_emissor(_particulas)
	_particulas.amount = maxi(particulas, 1)
	_aplicar_brilho(0.0)

# Sem detecção automática
# ---------------------
# O portal da abertura nunca abre sozinho (nada da detecção do portal comum roda aqui).
# O _process só mantém os halos de luz acompanhando as metades da estrela/portas.
func _process(_delta: float) -> void:

	_sprites_halo[0].global_position = posicao_meia_estrela_global(-1)
	_sprites_halo[1].global_position = posicao_meia_estrela_global(1)

func _ao_entrar_zona_abrir(_corpo: Node2D) -> void:

	pass

func _ao_sair_zona_abrir(_corpo: Node2D) -> void:

	pass

func _ao_entrar_zona_entrada(_corpo: Node2D) -> void:

	pass

func _ao_sair_zona_entrada(_corpo: Node2D) -> void:

	pass

# Ao entrar na zona de ativação
# ---------------------
# Só reconhece o jogador (pelo grupo) e só dispara uma vez.
func _ao_entrar_zona_ativar(corpo: Node2D) -> void:

	if _ativacao_disparada or not corpo.is_in_group(grupo_jogador):

		return

	_ativacao_disparada = true
	jogador_entrou_na_zona_de_ativacao.emit(corpo)

# Zona já disparada
# ---------------------
# true se Ophelia já entrou em ZonaAtivarCinematica.
func ativacao_disparada() -> bool:

	return _ativacao_disparada

# Empilhar camadas (entrada)
# ---------------------
# Versão da abertura: todas as camadas ficam abaixo do mundo (z <= -1), então nada do portal
# pula para cima do chão. Ophelia passa a ficar atrás das portas/moldura, como se entrasse.
func _empilhar_camadas() -> void:

	_definir_z("Fundo", z_fundo_entrada)
	_definir_z("Interior", z_interior_entrada)
	_mascara.z_index = z_mascara_entrada
	porta_esq.z_index = 0
	porta_dir.z_index = 0
	_definir_z("Adorno", z_adorno_entrada)
	_definir_z("Gambiarra", z_gambiarra_entrada)

# Iniciar a entrada
# ---------------------
# Chamado ao pisar em ZonaEntrada: liga a sobreposição frontal e põe Ophelia atrás dela.
# Não troca de cena: isso só acontece em concluir_entrada(), depois que ela entrou por completo.
func iniciar_entrada(corpo: Node2D) -> void:

	if _entrada_iniciada:

		return

	_entrada_iniciada = true
	_entrando = true
	_jogador_entrando = corpo
	_empilhar_camadas()
	corpo.z_index = z_jogador_entrando

# Concluir a entrada
# ---------------------
# Ophelia já está totalmente dentro: emite entrou e faz a transição para a cena de destino.
func concluir_entrada() -> void:

	entrou.emit(_jogador_entrando)

	if cena_destino != "":

		_trocar_cena()

# Posição da estrela
# ---------------------
# Centro global da estrela com as portas fechadas.
func posicao_estrela_global() -> Vector2:

	return _mascara.get_global_transform() * centro_estrela_na_mascara

# Posição de uma metade da estrela
# ---------------------
# lado -1 = metade da porta esquerda, +1 = da direita. Acompanha a porta enquanto ela desliza.
func posicao_meia_estrela_global(lado: int) -> Vector2:

	var porta: Node2D = porta_esq if lado < 0 else porta_dir
	return porta.to_global(centro_estrela_na_mascara - porta.position)

# Ativar a estrela
# ---------------------
# Brilho branco progressivo, pequeno pulso e partículas delicadas. Termina em estrela_ativada.
func ativar_estrela() -> void:

	_particulas.global_position = posicao_estrela_global()
	_particulas.emitting = true
	await _animar_brilho(brilho_acordada, duracao_acender, Tween.EASE_IN)
	await _animar_brilho(0.8, duracao_pulso * 0.4, Tween.EASE_OUT)
	await _animar_brilho(brilho_acordada + 0.1, duracao_pulso * 0.6, Tween.EASE_IN_OUT)
	estrela_ativada.emit()

# Absorver a centelha
# ---------------------
# A estrela emite um pulso branco ao receber a centelha por completo.
func absorver_centelha() -> void:

	await _animar_brilho(0.85, duracao_pulso_absorcao * 0.3, Tween.EASE_OUT)
	centelha_absorvida.emit()
	await _animar_brilho(0.55, duracao_pulso_absorcao * 0.7, Tween.EASE_IN_OUT)

# Abrir pela cinemática
# ---------------------
# Usa o mecanismo ORIGINAL de abertura do portal (abrir) e espera as portas terminarem.
func abrir_cinematica() -> void:

	abrir()

	if not _completo:

		await abriu

	portas_abertas.emit()

# Apagar a estrela
# ---------------------
# Esmaece o brilho e as partículas.
func apagar_estrela(duracao_s: float = -1.0) -> void:

	_particulas.emitting = false
	await _animar_brilho(0.0, duracao_apagar if duracao_s < 0.0 else duracao_s, Tween.EASE_IN_OUT)

# Animar o brilho
# ---------------------
# Leva o brilho até o valor alvo; espera terminar.
func _animar_brilho(alvo: float, duracao_s: float, suavizacao: Tween.EaseType) -> void:

	if _tween_brilho:

		_tween_brilho.kill()

	_tween_brilho = create_tween().set_trans(Tween.TRANS_SINE).set_ease(suavizacao)
	_tween_brilho.tween_method(_aplicar_brilho, _brilho, alvo, maxf(duracao_s, 0.01))
	await _tween_brilho.finished

# Aplicar o brilho
# ---------------------
# 0 = estrela original sem luz; 1 = brilho cheio; acima de 1 = pulso forte.
func _aplicar_brilho(valor: float) -> void:

	_brilho = valor
	var nucleo: float = clampf(valor, 0.0, 1.5)
	var halo: float = clampf(valor * 0.9, 0.0, 1.4)

	for s in _sprites_nucleo:

		s.modulate = Color(1.0, 1.0, 1.0, minf(nucleo, 1.0) * 0.7)
		s.visible = nucleo > 0.002

	for s in _sprites_halo:

		# Halo com o formato da estrela, delicado: duas metades somam ~0.9 no máximo
		s.modulate = Color(1.0, 1.0, 1.0, minf(halo, 1.0) * 0.3)
		s.scale = Vector2.ONE * (1.0 + 0.06 * maxf(valor - 0.5, 0.0))
		s.visible = halo > 0.002

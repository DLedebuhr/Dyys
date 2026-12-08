extends Node2D
## Tocha de aquecimento do Inverno: área segura contra o congelamento.
## Reutilizável: cada instância tem a própria arte, área de calor, taxa e estado (acesa/apagada).
##
## - A arte vai nos Sprite2D "Artes/SpriteAcesa" e "Artes/SpriteApagada" (posição/escala livres).
##   Sem nenhuma textura, um desenho provisório (só código) aparece; basta definir uma textura para ele sumir.
## - A área de calor é a Area2D "AreaCalor": redimensione ou troque a forma no editor.
## - "Chama" (CPUParticles2D) e "Luz" (PointLight2D) são opcionais; apague os nós se não quiser.
## - Várias tochas se sobrepondo NÃO somam: o controlador usa a maior taxa.

signal acendeu()
signal apagou()

const Util = preload("res://Scenes/Levels/Inverno/Mecanicas/Compartilhado/UtilInverno.gd")
const GRUPO_CALOR: StringName = &"fontes_calor"

@export_group("Estado")
## Também pode ser mudado por código (acender/apagar/alternar) ou por sinais de outros objetos.
@export var acesa: bool = true:
	set(valor):
		if acesa == valor:
			return
		acesa = valor
		if is_node_ready():
			_aplicar_estado()
			if acesa:
				acendeu.emit()
			else:
				apagou.emit()
@export_group("Calor")
## Multiplica a taxa de recuperação (1 = normal).
@export_range(0.0, 3.0, 0.05) var intensidade_calor: float = 1.0
## Recuperação em % por segundo. 0 = usa a taxa do ControladorCongelamento.
@export_range(0.0, 200.0, 0.5) var velocidade_recuperacao: float = 0.0
## Camadas que a área de calor enxerga. A Ophelia está na camada 2: não deixe só a 1.
@export_flags_2d_physics var mascara_jogador: int = Util.MASCARA_JOGADOR
@export_group("Visual")
@export var desenhar_provisorio: bool = true
@export var cor_provisoria: Color = Color(1.0, 0.62, 0.22, 1.0)
@export_group("Fogo (opcional)")
@export var efeito_fogo: bool = true
@export_group("Iluminação (opcional)")
@export var iluminacao: bool = true
@export_range(0.0, 3.0, 0.05) var energia_luz: float = 0.8
@export_range(0.0, 1.0, 0.05) var tremulo_luz: float = 0.25

@onready var _sprite_acesa: Sprite2D = get_node_or_null("Artes/SpriteAcesa") as Sprite2D
@onready var _sprite_apagada: Sprite2D = get_node_or_null("Artes/SpriteApagada") as Sprite2D
@onready var _area: Area2D = get_node_or_null("AreaCalor") as Area2D
@onready var _chama: CPUParticles2D = get_node_or_null("Chama") as CPUParticles2D
@onready var _luz: PointLight2D = get_node_or_null("Luz") as PointLight2D

var _tempo: float = 0.0
var _fase: float = 0.0

# Preparar o nó
# ---------------------
# Registra a tocha como fonte de calor e configura a área.
func _ready() -> void:

	add_to_group(GRUPO_CALOR)
	_fase = randf() * TAU

	if _area != null:

		_area.collision_layer = 0
		_area.collision_mask = mascara_jogador
		_area.monitoring = true
		_area.monitorable = false

	_aplicar_estado()

# Atualizar a cada quadro
# ---------------------
# Anima a luz e o desenho provisório.
func _process(delta: float) -> void:

	_tempo += delta

	if _luz != null and acesa and iluminacao:

		var pulso: float = sin(_tempo * 9.0 + _fase) * 0.5 + sin(_tempo * 15.7 + _fase * 2.0) * 0.5
		_luz.energy = energia_luz * (1.0 + pulso * tremulo_luz * 0.5)

	if _usa_desenho_provisorio():

		queue_redraw()

# Acender
# ---------------------
# Acende a tocha.
func acender() -> void:

	acesa = true

# Apagar
# ---------------------
# Apaga a tocha (ela deixa de aquecer).
func apagar() -> void:

	acesa = false

# Alternar
# ---------------------
# Liga/desliga. Pode ser ligado a alavancas e gatilhos.
func alternar() -> void:

	acesa = not acesa

# Taxa de recuperação
# ---------------------
# Chamado pelo ControladorCongelamento. Retorna % por segundo (0 = não está aquecendo).
func taxa_recuperacao_para(jogador: Node, taxa_base: float) -> float:

	if not acesa or _area == null or not is_instance_valid(jogador):

		return 0.0

	if not (jogador is PhysicsBody2D) or not _area.overlaps_body(jogador as PhysicsBody2D):

		return 0.0

	var taxa: float = velocidade_recuperacao if velocidade_recuperacao > 0.0 else taxa_base
	return taxa * intensidade_calor

# Aplicar estado
# ---------------------
# Troca textura, fogo e luz conforme acesa/apagada.
func _aplicar_estado() -> void:

	var acesa_tem_arte: bool = _sprite_acesa != null and _sprite_acesa.texture != null
	var apagada_tem_arte: bool = _sprite_apagada != null and _sprite_apagada.texture != null

	if _sprite_acesa != null:

		_sprite_acesa.visible = acesa_tem_arte and (acesa or not apagada_tem_arte)

	if _sprite_apagada != null:

		_sprite_apagada.visible = apagada_tem_arte and (not acesa or not acesa_tem_arte)

	if _chama != null:

		_chama.emitting = acesa and efeito_fogo
		_chama.visible = efeito_fogo

	if _luz != null:

		_luz.visible = acesa and iluminacao
		_luz.energy = energia_luz

	queue_redraw()

# Usa desenho provisório
# ---------------------
# true só quando não há nenhuma textura definida pelo artista.
func _usa_desenho_provisorio() -> bool:

	if not desenhar_provisorio:

		return false

	var tem_arte: bool = (_sprite_acesa != null and _sprite_acesa.texture != null) or (_sprite_apagada != null and _sprite_apagada.texture != null)
	return not tem_arte

# Desenhar
# ---------------------
# Tocha provisória (cabo + chama) para testar sem artes.
func _draw() -> void:

	if not _usa_desenho_provisorio():

		return

	draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(4, -52), Vector2(-4, -52)]), Color(0.32, 0.24, 0.2, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -52), Vector2(13, -52), Vector2(9, -64), Vector2(-9, -64)]), Color(0.45, 0.4, 0.42, 1.0))

	if not acesa:

		draw_circle(Vector2(0, -66), 3.0, Color(0.5, 0.5, 0.55, 0.8))
		return

	var oscila: float = sin(_tempo * 11.0 + _fase) * 3.0
	var altura: float = 34.0 + sin(_tempo * 7.0 + _fase * 1.7) * 5.0
	var externa := PackedVector2Array([Vector2(-11, -64), Vector2(-7 + oscila * 0.3, -64 - altura * 0.55), Vector2(oscila, -64 - altura), Vector2(7 + oscila * 0.3, -64 - altura * 0.55), Vector2(11, -64)])
	draw_colored_polygon(externa, cor_provisoria)
	var interna := PackedVector2Array([Vector2(-5, -64), Vector2(oscila * 0.5, -64 - altura * 0.6), Vector2(5, -64)])
	draw_colored_polygon(interna, Color(1.0, 0.92, 0.6, 1.0))

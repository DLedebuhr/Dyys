@tool
class_name FundoVeraoCamadaNuvens
extends Node2D
## Grupo de nuvens de UMA profundidade (distantes, intermediárias, próximas ou frontais). Guarda o material da camada
## (3 tonalidades, desfoque, luz) e o movimento (velocidade, parallax); as NuvemVerao filhas obedecem. Os valores vêm
## do nó raiz do fundo (um único lugar no Inspector); este script não tem propriedades próprias para editar.

var tela: Vector2 = Vector2(1920.0, 1080.0)
var referencia: Vector2 = Vector2(1920.0, 1080.0)
var parallax: float = 0.1
var velocidade: Vector2 = Vector2(8.0, 14.0)
var direcao: float = 1.0
var animado: bool = true
var tempo: float = 0.0
var deslocamento_camera: Vector2 = Vector2.ZERO

var _cam_ref: Vector2 = Vector2.ZERO
var _tem_ref: bool = false

# Atualizar
# ---------------------
# Só em jogo: avança o tempo, lê a câmera e manda cada nuvem se posicionar.
func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not visible:

		return

	if animado:

		tempo += delta

	deslocamento_camera = _camera()

	for filho in get_children():

		if filho is NuvemVerao and filho.visible:

			(filho as NuvemVerao).atualizar_movimento(self)

# Deslocamento da câmera
# ---------------------
# Quanto a câmera do jogo se moveu desde o primeiro quadro (zero sem câmera).
func _camera() -> Vector2:

	var cam: Camera2D = get_viewport().get_camera_2d()

	if cam == null:

		return Vector2.ZERO

	var p: Vector2 = cam.get_screen_center_position()

	if not _tem_ref:

		_cam_ref = p
		_tem_ref = true

	return p - _cam_ref

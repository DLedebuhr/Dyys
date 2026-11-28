extends Node2D
## Cena de testes do BackgroundVerao (câmera própria, não usa a câmera da Ophelia).
## Setas ou WASD: move a câmera.  Shift: mais rápido.  R: volta ao início.
## 1 Céu | 2 Sol | 3 Raios | 4 Nuvens distantes | 5 Intermediárias | 6 Próximas | 7 Flare | 8 Manchas | 9 Raios na frente | 0 Brilhos
## Usa teclas físicas direto (não cria nem altera ações do Input Map).
@export var velocidade: float = 700.0
@export var mostrar_grade: bool = true

@onready var _camera: Camera2D = $CameraTeste
@onready var _fundo: BackgroundVerao = $BackgroundVerao
@onready var _info: Label = $HUD/Info

# Teclas de alternância: tecla -> propriedade booleana do BackgroundVerao
const ALTERNAR: Dictionary = {
	KEY_1: "mostrar_ceu", KEY_2: "mostrar_sol", KEY_3: "mostrar_raios",
	KEY_4: "mostrar_nuvens_distantes", KEY_5: "mostrar_nuvens_intermediarias", KEY_6: "mostrar_nuvens_proximas",
	KEY_7: "mostrar_flare", KEY_8: "mostrar_manchas_de_luz", KEY_9: "mostrar_raios_na_frente", KEY_0: "mostrar_brilhos_atmosfericos",
}

# Atualizar
# ---------------------
# Move a câmera e atualiza o texto de ajuda.
func _process(delta: float) -> void:

	var dir := Vector2.ZERO

	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):

		dir.x -= 1.0

	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):

		dir.x += 1.0

	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):

		dir.y -= 1.0

	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):

		dir.y += 1.0

	var rapido: float = 3.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	_camera.position += dir * velocidade * rapido * delta
	_info.text = "Câmera: %s   |   Setas/WASD move (Shift = rápido, R = início)\n1 Céu  2 Sol  3 Raios  4-6 Nuvens  7 Flare  8 Manchas  9 Raios frente  0 Brilhos" % [str(_camera.position.round())]

# Teclas de alternância
# ---------------------
# Liga/desliga camadas para inspecionar cada uma.
func _unhandled_key_input(evento: InputEvent) -> void:

	if evento is InputEventKey and evento.pressed and not evento.echo:

		if evento.physical_keycode == KEY_R:

			_camera.position = Vector2.ZERO
			return

		var chave: int = evento.physical_keycode

		if ALTERNAR.has(chave):

			var prop: String = ALTERNAR[chave]
			_fundo.set(prop, not _fundo.get(prop))

# Desenhar a grade do mundo
# ---------------------
# Linhas e blocos fixos no mundo: servem para ver o parallax (o céu NÃO acompanha, as nuvens acompanham pouco).
func _draw() -> void:

	if not mostrar_grade:

		return

	for i in range(-40, 41):

		var x: float = float(i) * 200.0
		draw_line(Vector2(x, -4000.0), Vector2(x, 4000.0), Color(1, 1, 1, 0.10 if i % 5 != 0 else 0.25), 2.0)
		draw_line(Vector2(-8000.0, x), Vector2(8000.0, x), Color(1, 1, 1, 0.10 if i % 5 != 0 else 0.25), 2.0)

	for i in range(-12, 13):

		draw_rect(Rect2(Vector2(float(i) * 700.0 - 120.0, 260.0), Vector2(240.0, 40.0)), Color(0.22, 0.10, 0.2, 0.9))
		draw_rect(Rect2(Vector2(float(i) * 700.0 - 30.0, 120.0), Vector2(60.0, 140.0)), Color(0.22, 0.10, 0.2, 0.9))

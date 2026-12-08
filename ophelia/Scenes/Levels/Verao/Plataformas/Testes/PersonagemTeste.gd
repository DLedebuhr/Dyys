extends CharacterBody2D
## Boneco de testes independente da Ophelia. Comandos de teste no InputMap padrão (setas/espaço).
@export var velocidade: float = 290.0
@export var salto: float = -580.0
@export var gravidade: float = 1050.0
@export var vida: int = 5

func _ready() -> void:
	add_to_group("personagem_teste")
	floor_snap_length = 6.0

func _physics_process(delta: float) -> void:
	var horizontal: float = Input.get_axis("ui_left", "ui_right")
	velocity.x = horizontal * velocidade
	if is_on_floor() and Input.is_action_just_pressed("ui_accept"):
		velocity.y = salto
	if not is_on_floor():
		velocity.y += gravidade * delta
	move_and_slide()

func receber_dano(quantidade: int) -> bool:
	vida = maxi(0, vida - quantidade)
	print("Personagem provisório: dano=", quantidade, " vida=", vida)
	if vida <= 0:
		vida = 5
		global_position = Vector2(80, 220)
		velocity = Vector2.ZERO
	return true

func _draw() -> void:
	draw_rect(Rect2(-13, -34, 26, 34), Color("#64D4CE"))
	draw_circle(Vector2(0, -43), 13, Color("#F2D1CE"))

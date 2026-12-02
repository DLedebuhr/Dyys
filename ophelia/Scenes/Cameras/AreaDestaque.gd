@tool
class_name AreaDestaque
extends Area2D
## Área de destaque para a CameraDinamica. Quando Ophelia entra, a câmera aumenta ou diminui o zoom (e, se quiser,
## se centraliza na área) para mostrar a área INTEIRA, com transição suave. Ao sair, volta ao normal suavemente.
##
## Como usar: instancie AreaDestaque.tscn, redimensione o CollisionShape2D (retângulo) sobre a região que deve
## aparecer inteira na tela. A área precisa detectar a camada do jogador (collision_mask = 2, já configurado na cena).
signal jogador_entrou(area: AreaDestaque)
signal jogador_saiu(area: AreaDestaque)

@export var ativa: bool = true
@export var grupo_jogador: StringName = &"jogador"
@export_group("Tamanho da área")
## Largura e altura em pixels. Ajustável diretamente em cada instância no Inspetor.
## O CollisionShape2D acompanha automaticamente o tamanho configurado.
@export var tamanho_area: Vector2 = Vector2(1600.0, 900.0):
	set(valor):
		tamanho_area = Vector2(maxf(valor.x, 1.0), maxf(valor.y, 1.0))
		_aplicar_tamanho_area()

func _aplicar_tamanho_area() -> void:
	var colisao: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if colisao == null or not (colisao.shape is RectangleShape2D):
		return
	(colisao.shape as RectangleShape2D).size = tamanho_area

@export_group("Enquadramento")
## Folga (px do mundo) ao redor da área, para não ficar colada na borda da tela.
@export_range(0.0, 1000.0, 1.0) var margem: float = 80.0
## true = a câmera se centraliza no centro da área; false = continua seguindo Ophelia, só muda o zoom.
@export var centralizar_na_area: bool = true
## Permite aproximar (zoom maior que o normal) se a área for pequena.
@export var permitir_aproximar: bool = true
## Permite afastar (zoom menor que o normal) se a área for grande.
@export var permitir_afastar: bool = true
@export_range(0.05, 1.0, 0.01) var zoom_minimo: float = 0.2
@export_range(1.0, 4.0, 0.01) var zoom_maximo: float = 2.0
@export_group("Transição")
## Velocidade da transição (menor = mais lenta e suave).
@export_range(0.2, 10.0, 0.1) var suavidade: float = 2.0
## Maior prioridade vence quando Ophelia está em mais de uma área ao mesmo tempo.
@export var prioridade: int = 0

# Preparar o nó
# ---------------------
# Registra a área no grupo e avisa as câmeras dinâmicas.
func _ready() -> void:

	_aplicar_tamanho_area()
	if Engine.is_editor_hint():
		return

	add_to_group("areas_destaque")
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	get_tree().call_group("camera_dinamica", "registrar_area", self)

# Ao entrar
# ---------------------
# Só reconhece o jogador (pelo grupo).
func _ao_entrar(corpo: Node2D) -> void:

	if ativa and corpo.is_in_group(grupo_jogador):

		jogador_entrou.emit(self)

# Ao sair
# ---------------------
# Só reconhece o jogador (pelo grupo).
func _ao_sair(corpo: Node2D) -> void:

	if corpo.is_in_group(grupo_jogador):

		jogador_saiu.emit(self)

# Retângulo global
# ---------------------
# Retângulo (no mundo) coberto pelas formas de colisão desta área.
func retangulo_global() -> Rect2:

	return retangulo_de_colisao(self)

# Retângulo de colisão
# ---------------------
# União das caixas das formas de colisão filhas de um nó (também usado para a delimitação da câmera).
static func retangulo_de_colisao(no: Node) -> Rect2:

	var resultado: Rect2 = Rect2()
	var tem: bool = false

	for filho in no.get_children():

		var pontos: PackedVector2Array = PackedVector2Array()

		if filho is CollisionShape2D and (filho as CollisionShape2D).shape != null and not (filho as CollisionShape2D).disabled:

			var forma: Shape2D = (filho as CollisionShape2D).shape
			var local: Rect2 = Rect2()

			if forma is RectangleShape2D:

				var tam: Vector2 = (forma as RectangleShape2D).size
				local = Rect2(-tam * 0.5, tam)

			elif forma is CircleShape2D:

				var r: float = (forma as CircleShape2D).radius
				local = Rect2(Vector2(-r, -r), Vector2(r * 2.0, r * 2.0))

			elif forma is CapsuleShape2D:

				var c: CapsuleShape2D = forma as CapsuleShape2D
				local = Rect2(Vector2(-c.radius, -c.height * 0.5), Vector2(c.radius * 2.0, c.height))

			else:

				local = forma.get_rect()

			var t: Transform2D = (filho as CollisionShape2D).global_transform
			pontos = PackedVector2Array([t * local.position, t * Vector2(local.end.x, local.position.y), t * local.end, t * Vector2(local.position.x, local.end.y)])

		elif filho is CollisionPolygon2D and not (filho as CollisionPolygon2D).disabled:

			var tp: Transform2D = (filho as CollisionPolygon2D).global_transform

			for p in (filho as CollisionPolygon2D).polygon:

				pontos.append(tp * p)

		if pontos.is_empty():

			continue

		var caixa: Rect2 = Rect2(pontos[0], Vector2.ZERO)

		for p in pontos:

			caixa = caixa.expand(p)

		resultado = caixa if not tem else resultado.merge(caixa)
		tem = true

	return resultado

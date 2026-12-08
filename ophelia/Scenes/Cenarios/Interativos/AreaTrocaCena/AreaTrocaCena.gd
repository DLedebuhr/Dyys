extends Area2D
## Travessia entre cenas por contato. Usa o mesmo registro de passagem do Portal.
## Cada instância tem seu próprio CollisionShape2D e cena de destino.

@export_group("Destino")
@export_file("*.tscn") var cena_destino: String = ""
@export var grupo_jogador: StringName = &"jogador"

@export_group("Transição visual")
@export var usar_clarao: bool = true
@export var cor_clarao: Color = Color(1.0, 0.97, 0.91, 1.0)
@export_range(0.0, 3.0, 0.05) var tempo_aparecer: float = 0.35
@export_range(0.0, 3.0, 0.05) var tempo_desaparecer: float = 0.65

var _ativada: bool = false

func _ready() -> void:
	body_entered.connect(_quando_entrar)

func _quando_entrar(corpo: Node2D) -> void:
	if _ativada or not corpo.is_in_group(grupo_jogador):
		return
	if cena_destino.is_empty():
		push_warning("AreaTrocaCena: defina a cena de destino no Inspetor.")
		return
	if not ResourceLoader.exists(cena_destino, "PackedScene"):
		push_warning("AreaTrocaCena: destino não encontrado: " + cena_destino)
		return
	_ativada = true
	# Um controlador na raiz sobrevive à troca de cena e conclui o fade no destino.
	var transicao := CanvasLayer.new()
	transicao.name = "TransicaoTrocaCena"
	transicao.layer = 120
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	transicao.set_script(preload("res://Scenes/Cenarios/Interativos/AreaTrocaCena/TransicaoTrocaCena.gd"))
	get_tree().root.add_child(transicao)
	transicao.call("iniciar", cena_destino, corpo, usar_clarao, cor_clarao, tempo_aparecer, tempo_desaparecer)

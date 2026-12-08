extends CanvasLayer
@onready var menu_interno: Control = $MenuInterno/TelaMenu

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    # Tutorial é um nível normal: apenas os elementos VISUAIS do HUD
    # ficam ocultos. Inventário, interações, catálogo, progresso e menu
    # continuam instanciados e recebendo os mesmos comandos.
    var cena_pai := get_parent()
    if cena_pai != null and cena_pai.scene_file_path == "res://Scenes/Levels/Tutorial/Tutorial.tscn":
        var interface_visual := get_node_or_null("Interface") as CanvasItem
        if interface_visual != null:
            interface_visual.hide()
        var mensagens := get_node_or_null("IndicadorInteracao/Margem") as CanvasItem
        if mensagens != null:
            mensagens.hide()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.echo:
        return
    if not event.is_action_pressed(&"ControlePausar"):
        return
    if menu_interno != null and bool(menu_interno.get("aberto")):
        get_viewport().set_input_as_handled()
        menu_interno.call("voltar_ou_fechar")
    elif not get_tree().paused:
        get_viewport().set_input_as_handled()
        menu_interno.call("abrir")

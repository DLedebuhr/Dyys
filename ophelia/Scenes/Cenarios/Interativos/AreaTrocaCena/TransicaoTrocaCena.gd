extends CanvasLayer
## Sobrevive ao descarregamento do nível para concluir o clarão.

func iniciar(destino: String, jogador: Node2D, mostrar_clarao: bool, cor: Color, entrada: float, saida: float) -> void:
	var tela := ColorRect.new()
	tela.name = "Clarao"
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.color = Color(cor.r, cor.g, cor.b, 0.0)
	add_child(tela)
	if mostrar_clarao and entrada > 0.0:
		var antes := create_tween()
		antes.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		antes.tween_property(tela, "color:a", cor.a, entrada)
		await antes.finished
	elif mostrar_clarao:
		tela.color.a = cor.a
	if not is_inside_tree():
		return
	if is_instance_valid(jogador):
		EstadoPartida.entrar_nivel(destino, jogador)
	get_tree().paused = false
	var erro := get_tree().change_scene_to_file(destino)
	if erro != OK:
		push_error("AreaTrocaCena: falha ao abrir " + destino)
		queue_free()
		return
	# O controlador vive em root, não dentro da cena removida.
	if mostrar_clarao and saida > 0.0:
		await get_tree().process_frame
		var depois := create_tween()
		depois.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		depois.tween_property(tela, "color:a", 0.0, saida)
		await depois.finished
	queue_free()

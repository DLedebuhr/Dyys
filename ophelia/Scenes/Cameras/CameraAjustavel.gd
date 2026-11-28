extends Camera2D
## Câmera ajustável: enquanto Ophelia está de pé, a câmera fica mais ALTA (ela aparece mais embaixo na tela,
## centralizada na horizontal). Quando ela pula, cai ou usa o lenço, a câmera centraliza nela por completo.
## Todas as transições são suaves. Mantém o olhar para cima/baixo da CameraJogador.
##
## Compatível com a CameraJogador (mesmos nomes de grupo e de ações de olhar), então pode substituí-la nas cenas.
@export var jogador: Node2D
@export var grupo_jogador: StringName = &"jogador"
@export_group("Enquadramento")
## Quanto a câmera sobe (px do mundo) quando Ophelia está de pé. Maior = Ophelia mais para baixo na tela.
@export_range(0.0, 600.0, 1.0) var deslocamento_em_pe: float = 150.0
## Centraliza por completo enquanto ela está no ar (pulo, queda, planar).
@export var centralizar_no_ar: bool = true
## Centraliza por completo enquanto o lenço está em uso (gancho, ataque, defesa, propulsor).
@export var centralizar_com_lenco: bool = true
@export_group("Suavidade")
## Velocidade com que a câmera sobe de volta ao enquadramento "de pé" (menor = mais lento).
@export_range(0.1, 20.0, 0.1) var suavidade_voltar_em_pe: float = 2.5
## Velocidade com que a câmera centraliza em Ophelia ao pular/usar o lenço.
@export_range(0.1, 20.0, 0.1) var suavidade_centralizar: float = 6.0
## Tempo (s) que Ophelia precisa estar firme no chão antes de a câmera subir de novo (evita balançar em pulinhos).
@export_range(0.0, 2.0, 0.01) var tempo_para_estabilizar: float = 0.2
@export_group("Olhar para cima / baixo")
@export var acao_olhar_cima: StringName = &"ControleOlharCima"
@export var acao_olhar_baixo: StringName = &"ControleOlharBaixo"
@export_range(0.0, 500.0, 1.0) var deslocamento_olhar_cima: float = 130.0
@export_range(0.0, 500.0, 1.0) var deslocamento_olhar_baixo: float = 105.0
@export_range(0.1, 20.0, 0.1) var suavidade_olhar: float = 5.0

var deslocamento_vertical_atual: float = 0.0   # olhar para cima/baixo (px)
var deslocamento_base_atual: float = 0.0       # enquadramento: -deslocamento_em_pe (de pé) ou 0 (centralizada)
var _tempo_firme: float = 0.0

# Preparar o nó
# ---------------------
# Configura referências, sinais e estado inicial.
func _ready() -> void:

	set_process(false)
	call_deferred("_encontrar_jogador")

# Encontrar jogador
# ---------------------
# Procura jogador e já começa no enquadramento de pé, sem salto na tela.
func _encontrar_jogador() -> void:

	if not is_instance_valid(jogador):

		jogador = get_tree().get_first_node_in_group(grupo_jogador) as Node2D

	if not is_instance_valid(jogador):

		push_warning("CameraAjustavel: arraste a OPHELIA para Jogador no Inspetor ou confirme o grupo '%s'." % grupo_jogador)
		return

	deslocamento_vertical_atual = 0.0
	deslocamento_base_atual = -deslocamento_em_pe
	_tempo_firme = tempo_para_estabilizar
	global_position = jogador.global_position + Vector2(0.0, deslocamento_base_atual)
	make_current()
	reset_smoothing()
	force_update_scroll()
	set_process(true)

# Ela está firme de pé?
# ---------------------
# true quando está no chão e sem usar o lenço (e, se configurado, sem estar no ar).
func _esta_de_pe() -> bool:

	if jogador is CharacterBody2D:

		var personagem: CharacterBody2D = jogador as CharacterBody2D

		if centralizar_no_ar and not personagem.is_on_floor():

			return false

	if centralizar_com_lenco:

		var lenco: Node = jogador.get_node_or_null("Lenco")

		if lenco != null and int(lenco.get("estado_atual")) != 0:

			return false

	return true

# Atualizar a cada quadro
# ---------------------
# Move a câmera: horizontal sempre centralizada; vertical = enquadramento + olhar.
func _process(delta: float) -> void:

	if not is_instance_valid(jogador):

		set_process(false)
		return

	# Enquadramento (de pé x centralizada)
	var de_pe: bool = _esta_de_pe()
	_tempo_firme = _tempo_firme + delta if de_pe else 0.0
	var alvo_base: float = -deslocamento_em_pe if _tempo_firme >= tempo_para_estabilizar else 0.0
	var velocidade: float = suavidade_voltar_em_pe if alvo_base < 0.0 else suavidade_centralizar
	deslocamento_base_atual = lerpf(deslocamento_base_atual, alvo_base, 1.0 - exp(-velocidade * delta))

	# Olhar para cima / baixo (só parada no chão, como na CameraJogador)
	var alvo_olhar: float = 0.0
	var pode_olhar: bool = not get_tree().paused

	if jogador is CharacterBody2D:

		var personagem: CharacterBody2D = jogador as CharacterBody2D
		pode_olhar = pode_olhar and personagem.is_on_floor() and absf(personagem.velocity.x) < 12.0

		if personagem.has_method("_reacao_trava"):

			pode_olhar = pode_olhar and not bool(personagem.call("_reacao_trava"))

	if pode_olhar:

		if InputMap.has_action(acao_olhar_cima) and Input.is_action_pressed(acao_olhar_cima):

			alvo_olhar = -deslocamento_olhar_cima

		elif InputMap.has_action(acao_olhar_baixo) and Input.is_action_pressed(acao_olhar_baixo):

			alvo_olhar = deslocamento_olhar_baixo

	deslocamento_vertical_atual = lerpf(deslocamento_vertical_atual, alvo_olhar, 1.0 - exp(-suavidade_olhar * delta))
	global_position = jogador.global_position + Vector2(0.0, deslocamento_base_atual + deslocamento_vertical_atual)

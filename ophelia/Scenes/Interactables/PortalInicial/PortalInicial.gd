extends "res://Scenes/Interactables/Portal/Portal.gd"
## Portão da abertura: herda a arte, a máscara e o deslizamento do Portal.
## A sequência só começa na ZonaAtivarCinematica; o voo pertence à cena ChegadaVooInicial.

signal cinematica_comecou
signal magia_roubada
signal cinematica_terminou

@export_group("Ativação")
@export var ativar_ao_entrar_na_area: bool = true
@export var exigir_voo_finalizado: bool = true
@export var devolver_controle_sem_destino: bool = true

@export_group("Tempos")
@export var duracao_observacao: float = 1.65
@export var duracao_despertar: float = 1.10
@export var duracao_disparo: float = 0.16
@export var duracao_roubo: float = 2.40
@export var duracao_retorno_centelha: float = 1.50
@export var pausa_apos_absorcao: float = 0.40
@export var pausa_apos_abertura: float = 0.55
@export var duracao_olhar_para_tras: float = 0.75
@export var duracao_olhar_frente: float = 0.50
@export var duracao_caminhada_portal: float = 2.00

@export_group("Animações")
@export var animacao_andar_cinematica: StringName = &"Andar"
@export var animacao_parada: StringName = &"Parado"
@export var animacao_olhar_cima: StringName = &"OlharCima"
@export var animacao_olhar_baixo: StringName = &"OlharBaixo"

@export_group("Áudio opcional")
@export var som_despertar: AudioStream
@export var som_disparo: AudioStream
@export var som_extracao: AudioStream
@export var som_absorcao: AudioStream
@export var som_portas: AudioStream

@onready var estrela_cinematica: Marker2D = $EstrelaCinematica
@onready var efeitos_cinematica: Node2D = $EfeitoRouboPortal
@onready var ativacao_cs: CollisionShape2D = $ZonaAtivarCinematica/CollisionShape2D
@onready var entrar_fim: Marker2D = $PontosCinematica/FimEntrada
@onready var audio_cinematica: AudioStreamPlayer2D = $AudioCinematica

var _em_cinematica: bool = false
var _ja_executada: bool = false
var _personagem: Node2D
var _sprite_personagem: AnimatedSprite2D
var _asas_personagem: Node2D
var _z_original: int = 0
var _fisica_original: bool = true
var _input_original: bool = true
var _camadas_de_entrada_ativadas: bool = false
var _posicao_inicio_entrada: Vector2 = Vector2.ZERO
var _posicao_fim_entrada: Vector2 = Vector2.ZERO


func _ready() -> void:
	# A lógica de proximidade do portal comum fica desativada nesta versão.
	deteccao = Deteccao.POSICAO
	fechar_ao_sair = false
	exige_interacao = false
	modo = Modo.DESLIZAR
	super._ready()
	# Sem sobreposição frontal antes de Ophelia pisar na entrada.
	_definir_z("Fundo", -10)
	_definir_z("Interior", -9)
	_definir_z("MascaraPortas", -4)
	_definir_z("Adorno", -3)
	_definir_z("Gambiarra", -5)
	set_process(true)
	set_process_unhandled_input(false)
	# A arte contém a estrela original; o efeito desenha SOMENTE luz sobre ela.


func _process(_delta: float) -> void:
	if not ativar_ao_entrar_na_area or _em_cinematica or _ja_executada:
		return
	var candidato: Node2D = _achar_jogador()
	if candidato == null:
		return
	if exigir_voo_finalizado and candidato.has_meta("voo_inicial_em_andamento"):
		if bool(candidato.get_meta("voo_inicial_em_andamento")):
			return
	if _dentro(ativacao_cs, candidato.global_position):
		iniciar_cinematica()


func iniciar_cinematica() -> void:
	if _em_cinematica or _ja_executada:
		return
	var encontrado: Node2D = _achar_jogador()
	if encontrado == null:
		return
	# Mesmo para ativação manual, respeita a zona escolhida no editor.
	if not _dentro(ativacao_cs, encontrado.global_position):
		return
	if exigir_voo_finalizado and encontrado.has_meta("voo_inicial_em_andamento"):
		if bool(encontrado.get_meta("voo_inicial_em_andamento")):
			return

	_em_cinematica = true
	_ja_executada = true
	_personagem = encontrado
	_sprite_personagem = _personagem.find_child("SpritePersonagem", true, false) as AnimatedSprite2D
	_asas_personagem = _personagem.find_child("Asas", true, false) as Node2D
	_z_original = _personagem.z_index
	_fisica_original = _personagem.is_physics_processing()
	_input_original = _personagem.is_processing_unhandled_input()
	_camadas_de_entrada_ativadas = false
	cinematica_comecou.emit()

	_personagem.set_physics_process(false)
	_personagem.set_process_unhandled_input(false)
	if _personagem is CharacterBody2D:
		(_personagem as CharacterBody2D).velocity = Vector2.ZERO
	if "planando" in _personagem:
		_personagem.set("planando", false)
	if _asas_personagem != null:
		if _asas_personagem.has_method("definir_asas_cinematica"):
			_asas_personagem.call("definir_asas_cinematica", true)
		_asas_personagem.set("cor_brilho", Color.WHITE)
	_virar_para_portal()
	_tocar_pose(animacao_parada)
	efeitos_cinematica.call("preparar", estrela_cinematica, _personagem, _asas_personagem, porta_esq, porta_dir)

	await _observar_portal()
	_tocar_som(som_despertar)
	await _animar_efeito("intensidade", 0.0, 0.85, duracao_despertar)
	_tocar_som(som_disparo)
	await _animar_efeito("disparo", 0.0, 1.0, duracao_disparo)
	_tocar_som(som_extracao)
	await _animar_efeito("extracao", 0.0, 1.0, duracao_roubo)

	var origem: Vector2 = efeitos_cinematica.call("ponto_origem_magia")
	efeitos_cinematica.call("definir_centelha", origem)
	efeitos_cinematica.set("extracao", 0.0)
	var puxar: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	puxar.tween_property(efeitos_cinematica, "centelha_posicao", estrela_cinematica.global_position, duracao_retorno_centelha)
	puxar.tween_property(efeitos_cinematica, "disparo", 0.0, duracao_retorno_centelha)
	await puxar.finished
	efeitos_cinematica.call("esconder_centelha")
	magia_roubada.emit()
	_tocar_som(som_absorcao)
	await _animar_efeito("intensidade", 0.85, 1.0, 0.32)
	await _esperar(pausa_apos_absorcao)

	# A luz fica dividida em duas metades e acompanha cada folha enquanto abre.
	efeitos_cinematica.set("feixe_residual", 0.36)
	efeitos_cinematica.set("estrela_dividida", true)
	_tocar_som(som_portas)
	abrir() # Abre as mesmas portas da cena Portal.tscn.
	if not _completo:
		await abriu
	await _animar_efeito("feixe_residual", 0.36, 0.08, 0.75)
	await _esperar(pausa_apos_abertura)

	# Volta a atenção para o que deixou para trás, depois encara a passagem.
	_olhar_para_tras()
	await _esperar(duracao_olhar_para_tras)
	_virar_para_portal()
	await _esperar(duracao_olhar_frente)

	# Só agora as asas desaparecem (usando a animação original de recolhimento).
	if _asas_personagem != null and _asas_personagem.has_method("definir_asas_cinematica"):
		_asas_personagem.call("definir_asas_cinematica", false)
		await _esperar(float(_asas_personagem.get("duracao_sumir")) + 0.12)

	_tocar_pose(animacao_andar_cinematica)
	await _entrar_pelo_portal(entrar_fim.global_position, duracao_caminhada_portal)
	_tocar_pose(animacao_parada)
	entrou.emit(_personagem)
	cinematica_terminou.emit()
	_em_cinematica = false
	if cena_destino != "":
		_jogador_entrando = _personagem
		_trocar_cena()
	elif devolver_controle_sem_destino:
		_restaurar_jogador()


func _observar_portal() -> void:
	_tocar_pose(animacao_olhar_cima)
	await _esperar(duracao_observacao * 0.55)
	_tocar_pose(animacao_olhar_baixo)
	await _esperar(duracao_observacao * 0.25)
	_tocar_pose(animacao_parada)
	await _esperar(duracao_observacao * 0.20)


func _tocar_pose(nome_base: StringName) -> void:
	if _sprite_personagem == null or _sprite_personagem.sprite_frames == null:
		return
	var sufixo: String = "Chapeu" if bool(_personagem.get("usando_chapeu")) else "Base"
	var nome: StringName = StringName(String(nome_base) + sufixo)
	if _sprite_personagem.sprite_frames.has_animation(nome):
		_sprite_personagem.play(nome)
	else:
		var parado: StringName = StringName(String(animacao_parada) + sufixo)
		if _sprite_personagem.sprite_frames.has_animation(parado):
			_sprite_personagem.play(parado)


func _virar_para_portal() -> void:
	if _sprite_personagem != null:
		_sprite_personagem.flip_h = _personagem.global_position.x > global_position.x


func _olhar_para_tras() -> void:
	if _sprite_personagem != null:
		_sprite_personagem.flip_h = not _sprite_personagem.flip_h


func _entrar_pelo_portal(destino: Vector2, tempo: float) -> void:
	_posicao_inicio_entrada = _personagem.global_position
	_posicao_fim_entrada = destino
	var t: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(_atualizar_entrada, 0.0, 1.0, maxf(0.05, tempo))
	await t.finished


func _atualizar_entrada(progresso: float) -> void:
	_personagem.global_position = _posicao_inicio_entrada.lerp(_posicao_fim_entrada, progresso)
	# Portas/máscara passam à frente só quando a personagem pisa na ZonaEntrada.
	if not _camadas_de_entrada_ativadas and _dentro(_cs_entrada, _personagem.global_position):
		_empilhar_camadas()
		_personagem.z_index = z_jogador
		_camadas_de_entrada_ativadas = true


func _animar_efeito(propriedade: String, inicial: float, final: float, tempo: float) -> void:
	efeitos_cinematica.set(propriedade, inicial)
	var t: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(efeitos_cinematica, propriedade, final, maxf(tempo, 0.05))
	await t.finished


func _restaurar_jogador() -> void:
	_personagem.z_index = _z_original
	_personagem.set_physics_process(_fisica_original)
	_personagem.set_process_unhandled_input(_input_original)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(maxf(0.01, segundos)).timeout


func _tocar_som(som: AudioStream) -> void:
	if som == null:
		return
	audio_cinematica.stream = som
	audio_cinematica.play()

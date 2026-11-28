extends AnimatedSprite2D
@export var jogador: CharacterBody2D                # Se vazio, usa o pai
@export var sprite_principal: AnimatedSprite2D      # Sprite do OPHELIA (se vazio, procura sozinho)
@export var posicao_local: Vector2 = Vector2.ZERO   # Deslocamento em relação ao sprite do OPHELIA (arte virada para a direita)
@export var igualar_escala_ao_principal: bool = false
@export var animacao: StringName = &"planar"
@export_group("Marcadores na imagem")
# Dois Marker2D filhos deste nó, arrastados sobre a imagem das asas no editor:
#   OrigemAsa = onde as asas nascem (começam a surgir e para onde recolhem ao sumir)
#   PontaAsa  = a ponta (define a direção em que elas se abrem)
# Se ficarem vazios, o script procura filhos com esses nomes.
@export var marcador_origem: Marker2D
@export var marcador_ponta: Marker2D
@export_range(0.0, 1.0) var mistura_eixo: float = 0.5   # 0 = abre em círculo a partir da origem | 1 = varredura reta até a ponta
@export var origem_pixels: Vector2 = Vector2.ZERO   # Só é usado se NÃO houver o marcador OrigemAsa (relativo ao centro da imagem)
@export var alcance_px: float = 0.0                 # 0 = calcula sozinho pelo pixel visível mais distante
@export_group("Aparecer / sumir")
@export var duracao_aparecer: float = 0.7
@export var duracao_sumir: float = 0.4
@export var suavidade: float = 0.3                  # Maciez da borda da revelação (0.05 a 0.5)
@export var angulo_fechada: float = 30.0            # Graus: quanto a asa começa fechada (negativo inverte o giro)
@export var escala_inicial: float = 0.6             # Tamanho no começo da abertura
@export_group("Brilho")
@export var cor_brilho: Color = Color(1.0, 0.9, 0.6)
@export var intensidade_brilho: float = 2.5         # Brilho na frente da revelação
@export var brilho_vivo: float = 0.3                # Brilho que percorre as asas enquanto planam (0 = desliga)
@export var brilhos_por_segundo: float = 120.0      # Faíscas durante a transição
@export var tamanho_brilho: float = 2.0             # Tamanho das faíscas (pixels)
@export var vida_brilho: float = 0.8                # Duração das faíscas (s)
@export_group("Movimento natural")
@export var balanco_graus: float = 3.0              # Quanto as asas balançam (0 = parado)
@export var movimento_velocidade: float = 1.0
@export var dobra_ponta_px: float = 3.5             # Quanto a ponta ondula (0 = desliga)
@export_group("Teste")
@export var testar_visivel: bool = false            # Mostra as asas sempre e repete o brilho a cada 1,5 s
@export var testar_ciclo: bool = false              # Abre e fecha as asas sozinhas (sem planar) para ajustar o surgir/sumir
@export var intervalo_ciclo: float = 2.5            # Segundos entre abrir e fechar no teste de ciclo
@export var debug: bool = true
# Emitido quando o surgir/sumir das asas termina (true = terminou de aparecer, false = terminou de sumir)
signal transicao_concluida(visivel: bool)
const SHADER = preload("res://Ophelia/Efeitos/RevelacaoAsas.gdshader")
class Brilho:

	var pos: Vector2
	var vel: Vector2
	var vida: float
	var vida_max: float
	var tam: float
	var fase: float

# Estado visual de cinemática: mantém as asas abertas mesmo parada/andando/pulando.
# Desligado (padrão), as asas obedecem só ao planar, como no jogo normal.
var forcar_visivel: bool = false
var _mat: ShaderMaterial
var _progresso: float = 0.0
var _tween: Tween
var _tween_pulso: Tween
var _alvo_visivel: bool = false
var _transicionando: bool = false
var _escala_base: Vector2 = Vector2.ONE
var _alcance: float = 100.0
var _tempo: float = 0.0
var _tempo_teste: float = 0.0
var _ciclo_ligado: bool = false
# Marcadores resolvidos (coordenadas locais da imagem, em pixels)
var _origem: Vector2 = Vector2.ZERO
var _ponta: Vector2 = Vector2.ZERO
var _eixo: Vector2 = Vector2.ZERO
var _mistura: float = 0.0
var _brilhos: Node2D
var _lista: Array = []
var _pontos: Array[Vector2] = []
var _distancias: Array[float] = []
var _acumulo: float = 0.0

# Preparar o nó
# ---------------------
# Configura referências, sinais e estado inicial.
func _ready() -> void:

	if jogador == null:

		jogador = owner as CharacterBody2D

	if jogador == null:

		push_warning("Asas: precisa pertencer à cena OPHELIA (CharacterBody2D).")

	elif not ("planando" in jogador):

		push_warning("Asas: o OPHELIA não tem a variável 'planando'.")

	if sprite_principal == null and jogador:

		sprite_principal = %SpritePersonagem as AnimatedSprite2D

	_escala_base = scale

	if igualar_escala_ao_principal and sprite_principal:

		_escala_base = sprite_principal.scale

	_escala_base.x = absf(_escala_base.x)
	show_behind_parent = false

	if sprite_principal:

		centered = sprite_principal.centered
		offset = sprite_principal.offset

	if sprite_frames == null:

		push_warning("Asas: sem SpriteFrames. Crie um no Inspetor e coloque a imagem.")

	elif not sprite_frames.has_animation(animacao):

		push_warning("Asas: não existe a animação '%s'. Renomeie a 'default' ou mude o campo 'animacao'." % animacao)
	# Ordem importa: marcadores -> pontos/alcance -> material (o shader usa os três)

	_resolver_marcadores()
	_preparar_pontos()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("origem", _origem)
	_mat.set_shader_parameter("eixo", _eixo)
	_mat.set_shader_parameter("mistura_eixo", _mistura)
	_mat.set_shader_parameter("alcance", _alcance)
	_mat.set_shader_parameter("suavidade", suavidade)
	_mat.set_shader_parameter("cor_brilho", cor_brilho)
	_mat.set_shader_parameter("intensidade_brilho", intensidade_brilho)
	_mat.set_shader_parameter("brilho_vivo", brilho_vivo)
	_mat.set_shader_parameter("dobra_px", dobra_ponta_px)
	_mat.set_shader_parameter("movimento_vel", movimento_velocidade)
	_mat.set_shader_parameter("brilho_geral", 0.0)
	material = _mat
	# Camada onde as faíscas são desenhadas (soma de luz por cima das asas)
	_brilhos = Node2D.new()
	var mat_add = OpheliaEfeitosComuns.material_aditivo()
	_brilhos.material = mat_add
	_brilhos.draw.connect(_desenhar_brilhos)
	add_child(_brilhos)

	if debug:

		print("Asas: alcance=", _alcance, " origem=", _origem, " eixo=", _eixo, " escala=", _escala_base)

	if testar_visivel:

		visible = true
		_definir_progresso(1.0)

		if sprite_frames and sprite_frames.has_animation(animacao):

			play(animacao)

	else:

		_definir_progresso(0.0)
		visible = false

# Atualizar a cada quadro
# ---------------------
# Atualiza os temporizadores, a interface ou os efeitos deste nó.
func _process(delta: float) -> void:

	if jogador == null:

		return

	_tempo += delta
	_atualizar_transform()
	_atualizar_brilhos(delta)

	if testar_visivel:

		_tempo_teste -= delta

		if _tempo_teste <= 0.0:

			_tempo_teste = 1.5
			_explosao_brilhos(20)
			_pulso_brilho()

		return
	# Começou ou terminou de planar

	var planando: bool = jogador.planando or forcar_visivel

	if testar_ciclo:

		# Teste: abre e fecha sozinha, sem precisar planar
		_tempo_teste -= delta

		if _tempo_teste <= 0.0:

			_tempo_teste = maxf(intervalo_ciclo, 0.5)
			_ciclo_ligado = not _ciclo_ligado

		planando = _ciclo_ligado

	if planando != _alvo_visivel:

		_alvo_visivel = planando

		if debug:

			print("Asas: ", "aparecendo" if planando else "sumindo")

		_animar(planando)
	# Só esconde de vez quando as faíscas acabarem

	if visible and not _alvo_visivel and not _transicionando and _lista.is_empty():

		visible = false
		stop()
# --- MARCADORES ---
# Lê as posições dos Marker2D (já em coordenadas locais da imagem, o mesmo espaço do shader)

# Resolver marcadores
# ---------------------
# Localiza marcadores.
func _resolver_marcadores() -> void:

	if marcador_origem == null:

		marcador_origem = get_node_or_null("OrigemAsa") as Marker2D

	if marcador_ponta == null:

		marcador_ponta = get_node_or_null("PontaAsa") as Marker2D

	_origem = marcador_origem.position if marcador_origem else origem_pixels
	_eixo = Vector2.ZERO
	_mistura = 0.0
	_ponta = _origem

	if marcador_ponta:

		_ponta = marcador_ponta.position
		var v := _ponta - _origem

		if v.length() > 1.0:

			_eixo = v.normalized()
			_mistura = mistura_eixo

	if marcador_origem == null:

		push_warning("Asas: sem o marcador 'OrigemAsa'. Usando origem_pixels = %s. Adicione um Marker2D com esse nome como filho de Asas." % str(origem_pixels))
# Distância (em pixels) usada para revelar: mesma conta do shader

# Medir
# ---------------------
# Mede a rotina deste componente.
func _medir(p: Vector2) -> float:

	var v := p - _origem
	var radial := v.length()

	if _mistura <= 0.0:

		return radial

	var ao_longo := maxf(v.dot(_eixo), 0.0)
	return lerpf(radial, ao_longo, _mistura)
# --- POSIÇÃO, ESCALA E MOVIMENTO NATURAL ---

# Atualizar transform
# ---------------------
# Atualiza transform.
func _atualizar_transform() -> void:

	var lado := -1.0 if (sprite_principal and sprite_principal.flip_h) else 1.0
	var k := lerpf(escala_inicial, 1.0, _progresso)
	var esc := Vector2(_escala_base.x * lado * k, _escala_base.y * k)
	# Balanço lento + tremor leve, mais a abertura (asa fechada -> aberta)
	var t := _tempo * movimento_velocidade
	var balanco := sin(t * PI) * 0.7 + sin(t * 3.7 + 1.3) * 0.3
	var ang := deg_to_rad(balanco_graus) * balanco + deg_to_rad(angulo_fechada) * (1.0 - _progresso)
	scale = esc
	rotation = ang * lado
	# Gira e escala em torno da origem das asas (ela fica parada no corpo)
	var base_pos := sprite_principal.position if sprite_principal else Vector2.ZERO
	var pos0 := base_pos + Vector2(posicao_local.x * lado, posicao_local.y)
	var fixo := pos0 + Vector2(_origem.x * _escala_base.x * lado, _origem.y * _escala_base.y)
	var pivo := Vector2(_origem.x * esc.x, _origem.y * esc.y)
	position = fixo - pivo.rotated(rotation)
# --- APARECER / SUMIR ---
# Surgir: abre da origem até a ponta (com um leve "estouro" no fim).
# Sumir: o caminho contrário, recolhendo da ponta de volta para a origem (com um leve "tomar impulso" no começo).

# Animar
# ---------------------
# Anima a rotina deste componente.
func _animar(aparecer: bool) -> void:

	if _tween:

		_tween.kill()

	if _tween_pulso:

		_tween_pulso.kill()

	_mat.set_shader_parameter("brilho_geral", 0.0)
	_transicionando = true
	var alvo := 1.0 if aparecer else 0.0
	var dur := (duracao_aparecer if aparecer else duracao_sumir) * maxf(absf(alvo - minf(_progresso, 1.0)), 0.15)

	if aparecer:

		visible = true

		if sprite_frames and sprite_frames.has_animation(animacao):

			play(animacao)

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_BACK)

	if aparecer:

		_tween.set_ease(Tween.EASE_OUT)

	else:

		_tween.set_ease(Tween.EASE_IN)

	_tween.tween_method(_definir_progresso, _progresso, alvo, dur)
	_tween.tween_callback(_ao_terminar.bind(aparecer))

# Definir progresso
# ---------------------
# Define progresso.
func _definir_progresso(valor: float) -> void:

	_progresso = valor
	_mat.set_shader_parameter("progresso", valor)

# Ao terminar
# ---------------------
# Trata o evento: terminar.
func _ao_terminar(apareceu: bool) -> void:

	_transicionando = false

	if apareceu:

		_explosao_brilhos(20)
		_pulso_brilho()

	transicao_concluida.emit(apareceu)

# Pulso brilho
# ---------------------
# Processa pulso brilho.
func _pulso_brilho() -> void:

	if _tween_pulso:

		_tween_pulso.kill()

	_tween_pulso = create_tween()
	_tween_pulso.tween_method(_definir_brilho_geral, 1.0, 0.0, 0.7)

# Definir brilho geral
# ---------------------
# Define brilho geral.
func _definir_brilho_geral(valor: float) -> void:

	_mat.set_shader_parameter("brilho_geral", valor)
# --- CINEMÁTICA: ESTADO FORÇADO E EXTRAÇÃO DA CENTELHA ---
# Usados só pela abertura do jogo. Nada aqui muda o comportamento normal das asas.

# Definir forcar visivel
# ---------------------
# Liga/desliga o estado visual de cinemática (asas sempre abertas).
func definir_forcar_visivel(valor: bool) -> void:

	forcar_visivel = valor

# Asas visíveis e estáveis
# ---------------------
# true quando as asas terminaram de abrir (e não estão sumindo).
func esta_aberta() -> bool:

	return _alvo_visivel and not _transicionando and visible

# Definir extração
# ---------------------
# Controla o brilho branco que percorre as asas. progresso 0 = ponta, 1 = origem.
# forca 0 desliga o brilho (valor padrão do jogo normal).
func definir_extracao(progresso: float, forca: float) -> void:

	if _mat == null:

		return

	_mat.set_shader_parameter("extracao", progresso if forca > 0.0 else -1.0)
	_mat.set_shader_parameter("extracao_forca", forca)

# Posição global ao longo das asas
# ---------------------
# t = 0 na origem das asas (onde elas nascem) e t = 1 na ponta.
func posicao_global_ao_longo(t: float) -> Vector2:

	return to_global(_origem.lerp(_ponta, clampf(t, 0.0, 1.0)))

# Origem global das asas
# ---------------------
# Ponto de onde nascem as asas: é aqui que a centelha se concentra.
func posicao_global_origem() -> Vector2:

	return to_global(_origem)

# Faíscas brancas ao longo das asas
# ---------------------
# Cria faíscas nos pixels visíveis das asas, perto da distância normalizada d (0 origem, 1 ponta).
func emitir_faiscas_em(d: float, quantidade: int) -> void:

	if _pontos.is_empty() or not visible:

		return

	var alvo: float = clampf(d, 0.0, 1.0) * _alcance
	var banda: float = maxf(0.16 * _alcance, 4.0)

	for i in quantidade:

		for tentativa in 10:

			var idx: int = randi() % _pontos.size()

			if absf(_distancias[idx] - alvo) <= banda:

				_criar_brilho(_pontos[idx])
				break

# --- FAÍSCAS E ALCANCE ---
# Guarda pontos sobre os pixels visíveis da imagem, para as faíscas nascerem em cima das asas.
# Também calcula o alcance: a distância (mesma conta do shader) até o pixel visível mais distante,
# assim a revelação termina exatamente na ponta real das asas, sem esperar por área transparente.

# Preparar pontos
# ---------------------
# Prepara pontos.
func _preparar_pontos() -> void:

	_pontos.clear()
	_distancias.clear()
	_alcance = alcance_px if alcance_px > 0.0 else 100.0

	if sprite_frames == null:

		return

	var nome: StringName = animacao if sprite_frames.has_animation(animacao) else animation

	if not sprite_frames.has_animation(nome) or sprite_frames.get_frame_count(nome) == 0:

		return

	var tex := sprite_frames.get_frame_texture(nome, 0)

	if tex == null:

		return

	var img := tex.get_image()

	if img == null:

		return

	if img.is_compressed():

		img.decompress()

	var tam := img.get_size()
	var canto := offset - Vector2(tam) * 0.5 if centered else offset
	# Amostra grossa: pontos das faíscas
	var passo := maxi(1, int(maxf(tam.x, tam.y) / 48.0))

	for y in range(0, tam.y, passo):

		for x in range(0, tam.x, passo):

			if img.get_pixel(x, y).a > 0.3:

				var p := canto + Vector2(x, y)
				_pontos.append(p)
				_distancias.append(_medir(p))
	# Amostra fina: pixel visível mais distante (define o alcance)

	if alcance_px <= 0.0:

		var maior := 0.0
		var passo_fino := maxi(1, int(maxf(tam.x, tam.y) / 160.0))

		for y in range(0, tam.y, passo_fino):

			for x in range(0, tam.x, passo_fino):

				if img.get_pixel(x, y).a > 0.3:

					maior = maxf(maior, _medir(canto + Vector2(x, y)))

		if marcador_ponta:

			maior = maxf(maior, _medir(_ponta))

		if maior > 1.0:

			_alcance = maior * 1.03   # pequena folga para a ponta não ficar cortada

	if debug:

		print("Asas: pontos de brilho=", _pontos.size())

# Atualizar brilhos
# ---------------------
# Atualiza brilhos.
func _atualizar_brilhos(delta: float) -> void:

	# Emite faíscas na frente da revelação enquanto a transição acontece

	if _transicionando and not _pontos.is_empty():

		_acumulo += brilhos_por_segundo * delta
		var n := int(_acumulo)
		_acumulo -= float(n)
		var frente := (_progresso * (1.0 + suavidade) - suavidade * 0.5) * _alcance

		for i in n:

			_emitir_na_frente(frente)

	var i := _lista.size() - 1

	while i >= 0:

		var b: Brilho = _lista[i]
		b.vida -= delta

		if b.vida <= 0.0:

			_lista.remove_at(i)

		else:

			b.pos += b.vel * delta

		i -= 1

	if visible:

		_brilhos.queue_redraw()

# Emitir na frente
# ---------------------
# Emite na frente.
func _emitir_na_frente(frente: float) -> void:

	var banda := maxf(suavidade * _alcance, 4.0)

	for tentativa in 10:

		var idx := randi() % _pontos.size()

		if absf(_distancias[idx] - frente) <= banda:

			_criar_brilho(_pontos[idx])
			return

# Explosao brilhos
# ---------------------
# Processa explosao brilhos.
func _explosao_brilhos(quantidade: int) -> void:

	if _pontos.is_empty():

		return

	for i in quantidade:

		_criar_brilho(_pontos[randi() % _pontos.size()])

# Criar brilho
# ---------------------
# Cria brilho.
func _criar_brilho(pos: Vector2) -> void:

	if _lista.size() > 300:

		return

	var b := Brilho.new()
	b.pos = pos + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
	b.vel = Vector2(randf_range(-10.0, 10.0), randf_range(-26.0, -6.0))
	b.vida_max = vida_brilho * randf_range(0.6, 1.2)
	b.vida = b.vida_max
	b.tam = tamanho_brilho * randf_range(0.6, 1.4)
	b.fase = randf() * TAU
	_lista.append(b)

# Desenhar brilhos
# ---------------------
# Desenha brilhos.
func _desenhar_brilhos() -> void:

	for item in _lista:

		var b: Brilho = item
		var f := b.vida / b.vida_max
		var piscar := 0.6 + 0.4 * sin(b.fase + _tempo * 18.0)
		var cor := Color(cor_brilho, clampf(f * 1.4, 0.0, 1.0) * piscar)
		var s := maxf(1.0, b.tam * (0.5 + f * 0.5))
		OpheliaEfeitosComuns.desenhar_cintilo(_brilhos, b.pos, s * 3.0, Color(OpheliaEfeitosComuns.cor_particula(), cor.a))

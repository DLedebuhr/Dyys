class_name EfeitoRouboCentelha
extends Node2D
## Efeito do roubo da centelha de voo: feixe de luz, brilho nas asas, núcleo e centelha.
##
## Inverte a lógica do efeito de aprendizado do lenço: em vez de a luz entrar em Ophelia, ela
## sai das pontas das asas, converge num núcleo, vira uma centelha branca e viaja pelo feixe
## até a estrela. A centelha tem sempre o mesmo visual (ver desenhar_centelha) para poder ser
## reconhecida quando Ophelia recuperar a magia, no fim do jogo.
##
## Tudo é desenhado em coordenadas globais, com mistura aditiva, em branco suave.
signal feixe_atingiu
signal centelha_desprendida
signal centelha_chegou

@export_group("Feixe")
## Tempo (s) para as linhas irem da estrela até Ophelia.
@export_range(0.05, 3.0, 0.01) var duracao_disparo: float = 0.5
## Atraso (fração) entre o disparo de uma linha e da seguinte.
@export_range(0.0, 0.3, 0.01) var escalonamento: float = 0.09
## Largura do halo de cada linha (px) e do núcleo claro.
@export_range(0.5, 20.0, 0.1) var largura_halo: float = 4.5
@export_range(0.2, 6.0, 0.1) var largura_nucleo: float = 1.1
## Intensidade geral das linhas (0 a 1).
@export_range(0.0, 1.0, 0.01) var intensidade_feixe: float = 0.8
## Escala dos 5 pontos de origem sobre a estrela (1 = o tamanho da estrela original).
@export_range(0.2, 2.0, 0.01) var escala_origens: float = 1.0
## Partículas brancas por segundo ao longo das linhas.
@export_range(0.0, 80.0, 0.5) var particulas_por_segundo: float = 16.0
## Tempo (s) das linhas recolhendo de volta para a estrela no fim.
@export_range(0.1, 5.0, 0.05) var duracao_recolher: float = 1.0
@export_group("Extração")
## Tempo (s) em que as pontas das asas acendem antes de a luz correr.
@export_range(0.05, 5.0, 0.05) var duracao_brilho_pontas: float = 0.8
## Tempo (s) da luz correndo da ponta até a origem das asas.
@export_range(0.1, 5.0, 0.05) var duracao_percurso_asas: float = 1.5
## Tempo (s) da energia convergindo no núcleo.
@export_range(0.05, 3.0, 0.05) var duracao_convergencia: float = 0.8
## Pausa (s) com o núcleo pronto antes de se desprender.
@export_range(0.0, 3.0, 0.05) var pausa_nucleo: float = 0.3
## Tempo (s) da centelha percorrendo o feixe até a estrela.
@export_range(0.1, 6.0, 0.05) var duracao_viagem: float = 1.6
## Tempo (s) da centelha sendo absorvida pela estrela.
@export_range(0.05, 2.0, 0.05) var duracao_absorcao: float = 0.35
## Raio do núcleo/centelha (px).
@export_range(2.0, 60.0, 0.5) var raio_centelha: float = 11.0
## Os 5 pontos de origem das linhas, relativos ao centro da estrela (pontas laterais e três pontos do corpo).
const ORIGENS: PackedVector2Array = [
	Vector2(-80.0, 0.0), Vector2(-40.0, 14.0), Vector2(0.0, -4.0), Vector2(40.0, 16.0), Vector2(78.0, 0.0),
]
## Linha do meio: é por ela que a centelha viaja.
const LINHA_CENTRAL: int = 2

var portal: PortalAbertura
var jogador: Node2D
var asas: Node2D

var _t: float = 0.0
var _feixe_prog: float = 0.0
var _feixe_alfa: float = 0.0
var _recolhendo: bool = false
var _impacto: float = 0.0
var _nucleo_raio: float = 0.0
var _nucleo_alfa: float = 0.0
var _centelha_t: float = -1.0
var _centelha_escala: float = 1.0
var _trilha: Array[Vector2] = []
var _motas: Array[Dictionary] = []
var _acumulo_motas: float = 0.0
var _extracao_progresso: float = 0.0

# Preparar o nó
# ---------------------
# Desenha em coordenadas globais, por cima de Ophelia, com mistura aditiva.
func _ready() -> void:

	top_level = true
	global_position = Vector2.ZERO
	z_index = 10
	material = OpheliaEfeitosComuns.material_aditivo()
	set_process(false)

# Configurar
# ---------------------
# Liga o efeito ao portal, a Ophelia e às asas dela.
func configurar(portal_alvo: PortalAbertura, corpo: Node2D, asas_alvo: Node2D) -> void:

	portal = portal_alvo
	jogador = corpo
	asas = asas_alvo

# --- ETAPAS (use await) ---

# Disparar o feixe
# ---------------------
# Um feixe branco dispara da estrela até Ophelia e fica conectado a ela.
func disparar_feixe() -> void:

	set_process(true)
	_recolhendo = false
	_feixe_prog = 0.0
	_feixe_alfa = 1.0
	await _animar(func(v: float) -> void: _feixe_prog = v, 0.0, 1.0, duracao_disparo, Tween.EASE_IN)
	_explosao_motas(18)
	feixe_atingiu.emit()
	await _animar(func(v: float) -> void: _impacto = v, 1.0, 0.0, 0.5, Tween.EASE_OUT)

# Extrair a centelha
# ---------------------
# Pontas das asas brilham, a luz corre até a origem, vira núcleo, se desprende e viaja pelo
# feixe até a estrela, que a absorve. Termina quando a centelha some dentro da estrela.
func extrair_centelha() -> void:

	# 1. As pontas das asas começam a brilhar em branco
	await _animar(func(v: float) -> void: _definir_asas(0.0, v), 0.0, 1.0, duracao_brilho_pontas, Tween.EASE_IN)

	# 2. A luz percorre as asas em direção à origem
	await _animar(_percorrer_asas, 0.0, 1.0, duracao_percurso_asas, Tween.EASE_IN_OUT)

	# 3. A energia converge num pequeno núcleo luminoso
	_nucleo_alfa = 1.0
	var apagar_asas: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	apagar_asas.tween_method(func(v: float) -> void: _definir_asas(1.0, v), 1.0, 0.0, duracao_convergencia)
	await _animar(func(v: float) -> void: _nucleo_raio = v * raio_centelha, 0.0, 1.0, duracao_convergencia, Tween.EASE_OUT)
	_definir_asas(1.0, 0.0)
	await get_tree().create_timer(pausa_nucleo).timeout

	# 4. O núcleo se desprende e vira centelha; 5. percorre o feixe até a estrela
	centelha_desprendida.emit()
	_trilha.clear()
	_centelha_t = 0.0
	await _animar(func(v: float) -> void: _centelha_t = v, 0.0, 1.0, duracao_viagem, Tween.EASE_IN_OUT)

	# 6. A estrela absorve a centelha por completo
	centelha_chegou.emit()
	await _animar(func(v: float) -> void: _centelha_escala = v, 1.0, 0.0, duracao_absorcao, Tween.EASE_IN)
	_centelha_t = -1.0
	_nucleo_alfa = 0.0
	_nucleo_raio = 0.0
	_centelha_escala = 1.0

# Recolher os feixes
# ---------------------
# As 5 linhas voltam para a estrela e somem. Termina quando não resta nenhuma luz do feixe.
func recolher_feixes(duracao_s: float = -1.0) -> void:

	_recolhendo = true
	var d: float = duracao_recolher if duracao_s < 0.0 else duracao_s
	var alfa_tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	alfa_tween.tween_method(func(v: float) -> void: _feixe_alfa = v, 1.0, 0.0, d)
	await _animar(func(v: float) -> void: _feixe_prog = v, 1.0, 0.0, d, Tween.EASE_IN_OUT)
	_feixe_alfa = 0.0
	_motas.clear()
	set_process(false)
	queue_redraw()

# Limpar imediatamente
# ---------------------
# Usado ao abortar a cinemática.
func limpar() -> void:

	_feixe_alfa = 0.0
	_nucleo_alfa = 0.0
	_centelha_t = -1.0
	_motas.clear()
	_definir_asas(0.0, 0.0)
	set_process(false)
	queue_redraw()

# --- AUXILIARES ---

# Animar
# ---------------------
# Anima um valor com um tween e espera terminar.
func _animar(metodo: Callable, de: float, para: float, duracao_s: float, suavizacao: Tween.EaseType) -> void:

	var tw: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(suavizacao)
	tw.tween_method(metodo, de, para, maxf(duracao_s, 0.01))
	await tw.finished

# Definir asas
# ---------------------
# progresso 0 = ponta, 1 = origem; forca = intensidade do brilho branco nas asas.
func _definir_asas(progresso: float, forca: float) -> void:

	_extracao_progresso = progresso

	if asas != null and is_instance_valid(asas):

		asas.call("definir_extracao", progresso, forca)

# Percorrer as asas
# ---------------------
# Leva o brilho da ponta até a origem e solta faíscas brancas por onde passa.
func _percorrer_asas(p: float) -> void:

	_definir_asas(p, 1.0)

	if asas != null and is_instance_valid(asas) and randf() < 0.7:

		asas.call("emitir_faiscas_em", 1.0 - p, 1)

# Ponto alvo
# ---------------------
# Onde o feixe termina: a origem das asas de Ophelia (acompanha o movimento real dela).
func _ponto_alvo() -> Vector2:

	if asas != null and is_instance_valid(asas):

		return asas.call("posicao_global_origem")

	return jogador.global_position

# Atualizar
# ---------------------
# Anima partículas e redesenha.
func _process(delta: float) -> void:

	_t += delta

	if _feixe_alfa > 0.01 and _feixe_prog > 0.05:

		_acumulo_motas += particulas_por_segundo * delta * _feixe_alfa

		while _acumulo_motas >= 1.0:

			_acumulo_motas -= 1.0
			_motas.append({"s": randf(), "desl": randf_range(-1.0, 1.0), "vida": 0.0, "dur": randf_range(0.8, 1.6), "tam": randf_range(4.0, 8.0), "linha": randi() % ORIGENS.size()})

	for m in _motas:

		m["vida"] += delta
		m["s"] = clampf(m["s"] - delta * 0.18, 0.0, 1.0)

	_motas = _motas.filter(func(m: Dictionary) -> bool: return m["vida"] < m["dur"])

	if _centelha_t >= 0.0:

		_trilha.append(_posicao_centelha())

		if _trilha.size() > 16:

			_trilha.pop_front()

	queue_redraw()

# Desenhar
# ---------------------
# Cinco linhas finas, partículas, núcleo e centelha.
func _draw() -> void:

	if portal == null or jogador == null:

		return

	var fim: Vector2 = _ponto_alvo()
	var centro: Vector2 = portal.posicao_estrela_global()

	if _feixe_alfa > 0.005:

		for i in ORIGENS.size():

			_desenhar_linha(i, centro, fim)

		_desenhar_motas(centro, fim)

		# Pequeno clarão onde as linhas se encontram em Ophelia
		var chegada: float = _feixe_prog if not _recolhendo else 0.0
		_desenhar_brilho(fim, 20.0 + 10.0 * sin(_t * 7.0), 0.30 * _feixe_alfa * chegada)

	if _impacto > 0.01:

		_desenhar_brilho(fim, 40.0 * (1.0 + (1.0 - _impacto) * 0.6), 0.4 * _impacto)

	if _nucleo_alfa > 0.01 and _centelha_t < 0.0:

		var pulso: float = 1.0 + 0.12 * sin(_t * 9.0)
		_desenhar_centelha(fim, _nucleo_raio * pulso, _nucleo_alfa)

	if _centelha_t >= 0.0:

		_desenhar_trilha()
		var pulso2: float = 1.0 + 0.12 * sin(_t * 9.0)
		_desenhar_centelha(_posicao_centelha(), raio_centelha * _centelha_escala * pulso2, 1.0)

# Origem de uma linha
# ---------------------
# Ponto sobre a estrela de onde a linha i nasce.
func _origem_linha(i: int, centro: Vector2) -> Vector2:

	return centro + ORIGENS[i] * escala_origens

# Progresso de uma linha
# ---------------------
# As linhas disparam em sequência rápida; ao recolher, todas voltam juntas.
func _progresso_linha(i: int) -> float:

	if _recolhendo:

		return _feixe_prog

	var folga: float = escalonamento * float(ORIGENS.size() - 1)
	return clampf((_feixe_prog * (1.0 + folga) - escalonamento * float(i)), 0.0, 1.0)

# Posição da centelha
# ---------------------
# Ponto sobre a linha central, entre as asas e a estrela.
func _posicao_centelha() -> Vector2:

	var centro: Vector2 = portal.posicao_estrela_global()
	return _ponto_alvo().lerp(_origem_linha(LINHA_CENTRAL, centro), clampf(_centelha_t, 0.0, 1.0))

# Desenhar linha
# ---------------------
# Linha fina e delicada: núcleo claro + halo muito suave, com brilho que corre por ela.
func _desenhar_linha(i: int, centro: Vector2, destino: Vector2) -> void:

	var origem: Vector2 = _origem_linha(i, centro)
	var prog: float = _progresso_linha(i)
	var ponta: Vector2 = origem.lerp(destino, prog)
	var vetor: Vector2 = ponta - origem
	var comprimento: float = vetor.length()

	if comprimento < 6.0:

		return

	var dir: Vector2 = vetor / comprimento
	var normal: Vector2 = dir.orthogonal()
	var passos: int = maxi(int(comprimento / 20.0), 4)
	var centros: PackedVector2Array = PackedVector2Array()
	var larguras: PackedFloat32Array = PackedFloat32Array()
	var alfas: PackedFloat32Array = PackedFloat32Array()

	for k in passos + 1:

		var s: float = float(k) / float(passos)
		var onda: float = sin(_t * 4.0 + s * 9.0 + float(i) * 1.7) * 0.9 * sin(s * PI)
		centros.append(origem + dir * (comprimento * s) + normal * onda)
		larguras.append(1.0)
		# Brilho que corre pela linha + leve esmaecer nas pontas
		var corre: float = 0.62 + 0.38 * sin(s * 16.0 - _t * 5.5 + float(i) * 1.3)
		var borda: float = smoothstep(0.0, 0.06, s) * (1.0 - 0.35 * s)
		alfas.append(corre * borda)

	var a: float = _feixe_alfa * intensidade_feixe
	_faixa(centros, larguras, alfas, normal, largura_halo, a * 0.20)
	_faixa(centros, larguras, alfas, normal, largura_nucleo, a * 0.95)

# Faixa
# ---------------------
# Quadriláteros com cor no eixo e transparência nas bordas; alfa varia ao longo da linha.
func _faixa(centros: PackedVector2Array, larguras: PackedFloat32Array, alfas: PackedFloat32Array, normal: Vector2, largura: float, alfa: float) -> void:

	for k in centros.size() - 1:

		var c0: Vector2 = centros[k]
		var c1: Vector2 = centros[k + 1]
		var l0: float = larguras[k] * largura
		var l1: float = larguras[k + 1] * largura
		var f0: Color = Color(1.0, 1.0, 1.0, alfa * alfas[k])
		var f1: Color = Color(1.0, 1.0, 1.0, alfa * alfas[k + 1])
		var z: Color = Color(1.0, 1.0, 1.0, 0.0)
		# draw_primitive não triangula: não falha com quadriláteros muito finos
		draw_primitive(PackedVector2Array([c0, c1, c1 + normal * l1, c0 + normal * l0]), PackedColorArray([f0, f1, z, z]), PackedVector2Array())
		draw_primitive(PackedVector2Array([c0, c1, c1 - normal * l1, c0 - normal * l0]), PackedColorArray([f0, f1, z, z]), PackedVector2Array())

# Desenhar partículas do feixe
# ---------------------
# Pontinhos de luz branca que cintilam ao longo das linhas.
func _desenhar_motas(centro: Vector2, fim: Vector2) -> void:

	for m in _motas:

		var i: int = m["linha"]
		var prog: float = _progresso_linha(i)
		var u: float = m["vida"] / m["dur"]
		var vida_alfa: float = sin(u * PI)
		var origem: Vector2 = _origem_linha(i, centro)
		var vetor: Vector2 = (fim - origem) * prog
		var normal: Vector2 = vetor.orthogonal().normalized() if vetor.length() > 1.0 else Vector2.UP
		var pos: Vector2 = origem + vetor * m["s"] + normal * m["desl"] * 7.0 * (1.0 + u)
		OpheliaEfeitosComuns.desenhar_cintilo(self, pos, m["tam"], Color(1.0, 1.0, 1.0, 0.8 * vida_alfa * _feixe_alfa))

# Desenhar brilho
# ---------------------
# Brilho radial suave.
func _desenhar_brilho(pos: Vector2, raio: float, alfa: float) -> void:

	var textura: Texture2D = OpheliaEfeitosComuns.textura_radial(64)
	draw_texture_rect(textura, Rect2(pos - Vector2.ONE * raio, Vector2.ONE * raio * 2.0), false, Color(1.0, 1.0, 1.0, alfa))

# Desenhar centelha
# ---------------------
# A centelha: pequena concentração de luz branca, halo suave, cintilo sutil e pulsação.
# É o MESMO desenho do núcleo, para ter identidade visual única.
func _desenhar_centelha(pos: Vector2, raio: float, alfa: float) -> void:

	if raio < 0.5:

		return

	_desenhar_brilho(pos, raio * 3.4, 0.35 * alfa)
	_desenhar_brilho(pos, raio * 1.7, 0.7 * alfa)
	_desenhar_brilho(pos, raio * 0.8, 1.0 * alfa)
	OpheliaEfeitosComuns.desenhar_cintilo(self, pos, raio * 3.0, Color(1.0, 1.0, 1.0, 0.8 * alfa))

# Desenhar trilha
# ---------------------
# Rastro curto e delicado atrás da centelha.
func _desenhar_trilha() -> void:

	var n: int = _trilha.size()

	for i in n:

		var u: float = float(i) / float(maxi(n - 1, 1))
		_desenhar_brilho(_trilha[i], raio_centelha * (0.4 + 0.6 * u), 0.22 * u * _centelha_escala)

# Explosão de partículas
# ---------------------
# Rajada pequena de pontos de luz perto da estrela, no começo do feixe.
func _explosao_motas(quantidade: int) -> void:

	for i in quantidade:

		var s: float = clampf(randf_range(0.85, 1.0), 0.0, 1.0)
		_motas.append({"s": s, "desl": randf_range(-2.0, 2.0), "vida": 0.0, "dur": randf_range(0.5, 1.0), "tam": randf_range(5.0, 9.0), "linha": randi() % ORIGENS.size()})

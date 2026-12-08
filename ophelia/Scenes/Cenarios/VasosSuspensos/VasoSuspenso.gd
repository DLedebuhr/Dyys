@tool
extends Node2D
## Os dois marcadores controlam as pontas da corda.
## FixacaoTeto é livre na instância; EncaixeVaso é o ponto exato na arte.
## Para arrastá-los numa instância: botão direito -> Editable Children.
## A simulação mexe na corda; o vaso só acompanha a sua extremidade.

enum Estacao { VERAO, OUTONO, INVERNO, PRIMAVERA }

@export_group("Escolhas da instância")
@export var estacao: Estacao = Estacao.VERAO:
	set(valor):
		estacao = valor
		_atualizar_arte()
@export_enum("Folhagem 1", "Folhagem 2", "Folhagem 3", "Folhagem 4", "Folhagem 5") var folhagem: int = 0:
	set(valor):
		folhagem = clampi(valor, 0, 4)
		_atualizar_arte()

@export_group("Texturas dos vasos")
@export var vaso_verao: Texture2D:
	set(valor):
		vaso_verao = valor
		_atualizar_arte()
@export var vaso_outono: Texture2D:
	set(valor):
		vaso_outono = valor
		_atualizar_arte()
@export var vaso_inverno: Texture2D:
	set(valor):
		vaso_inverno = valor
		_atualizar_arte()
@export var vaso_primavera: Texture2D:
	set(valor):
		vaso_primavera = valor
		_atualizar_arte()

@export_group("Texturas das folhagens")
@export var folhagem_1: Texture2D:
	set(valor):
		folhagem_1 = valor
		_atualizar_arte()
@export var folhagem_2: Texture2D:
	set(valor):
		folhagem_2 = valor
		_atualizar_arte()
@export var folhagem_3: Texture2D:
	set(valor):
		folhagem_3 = valor
		_atualizar_arte()
@export var folhagem_4: Texture2D:
	set(valor):
		folhagem_4 = valor
		_atualizar_arte()
@export var folhagem_5: Texture2D:
	set(valor):
		folhagem_5 = valor
		_atualizar_arte()

@export_group("Escala das artes")
@export_range(0.1, 1.5, 0.01) var escala_arte: float = 0.38:
	set(valor):
		escala_arte = valor
		_atualizar_arte()

# Controle da ponta superior sem precisar abrir os filhos da instância.
# X desloca para os lados; Y define a altura (valores negativos = acima do vaso).
# Também é possível mover FixacaoTeto diretamente ao ativar "Filhos editáveis".
@export_group("Posição da ponta da corda")
@export var posicao_ponta_superior: Vector2 = Vector2(0, -350):
	set(valor):
		posicao_ponta_superior = valor
		if is_node_ready():
			fixacao_teto.position = valor
			if Engine.is_editor_hint():
				_atualizar_previa_editor()

@export_group("Vento e corda")
@export var balancar: bool = true
@export_range(4, 32, 1) var segmentos: int = 12
@export_range(0.0, 120.0, 1.0) var vento: float = 30.0
@export_range(0.0, 1.0, 0.01) var amortecimento: float = 0.92
@export_range(0.0, 12.0, 0.5) var inclinacao_maxima: float = 8.0
@export_range(0.0, 6.28, 0.01) var fase: float = 0.0
@export var cor_corda: Color = Color.WHITE:
	set(valor):
		cor_corda = valor
		_atualizar_visual_linha()
@export_range(1.0, 15.0, 0.5) var largura_corda: float = 4.0:
	set(valor):
		largura_corda = valor
		_atualizar_visual_linha()

@onready var fixacao_teto: Marker2D = $FixacaoTeto
@onready var linha: Line2D = $Corda
@onready var encaixe_vaso: Marker2D = $CorpoPendente/EncaixeVaso
@onready var corpo: AnimatableBody2D = $CorpoPendente
@onready var desenho_vaso: Sprite2D = $CorpoPendente/Vaso
@onready var suporte_folhas: Node2D = $CorpoPendente/MovimentoFolhas
@onready var desenho_folhas: Sprite2D = $CorpoPendente/MovimentoFolhas/Folhas
@onready var colisao: CollisionPolygon2D = $CorpoPendente/ColisaoVaso

var _pontos: PackedVector2Array = PackedVector2Array()
var _anteriores: PackedVector2Array = PackedVector2Array()
var _comprimento: float = 350.0
var _inicio_referencia: Vector2 = Vector2.ZERO
var _fim_referencia: Vector2 = Vector2.ZERO
var _tempo: float = 0.0
var _vaso_original: Texture2D
var _folhas_originais: Texture2D

func _ready() -> void:
	_vaso_original = desenho_vaso.texture
	_folhas_originais = desenho_folhas.texture
	_atualizar_arte()
	_atualizar_visual_linha()
	# Ao abrir uma cena/instância com o valor exportado alterado,
	# aplica a posição escolhida pelo Inspetor.
	# Com valor padrão, preserva o marcador movido manualmente na cena.
	if posicao_ponta_superior != Vector2(0, -350):
		fixacao_teto.position = posicao_ponta_superior
	_reiniciar_corda()
	if Engine.is_editor_hint():
		set_physics_process(false)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and is_node_ready():
		# Mostra a corda entre os dois marcadores SEM mover nenhum deles.
		# Assim é possível arrastar as pontas no editor, inclusive nas instâncias.
		_atualizar_previa_editor()

func _atualizar_previa_editor() -> void:
	var inicio: Vector2 = to_local(fixacao_teto.global_position)
	var fim: Vector2 = to_local(encaixe_vaso.global_position)
	if linha.points.size() != 2 or linha.points[0].distance_squared_to(inicio) > 0.01 or linha.points[1].distance_squared_to(fim) > 0.01:
		linha.points = PackedVector2Array([inicio, fim])

func _textura_vaso() -> Texture2D:
	match estacao:
		Estacao.VERAO: return vaso_verao if vaso_verao != null else _vaso_original
		Estacao.OUTONO: return vaso_outono if vaso_outono != null else _vaso_original
		Estacao.INVERNO: return vaso_inverno if vaso_inverno != null else _vaso_original
		Estacao.PRIMAVERA: return vaso_primavera if vaso_primavera != null else _vaso_original
	return _vaso_original

func _textura_folhagem() -> Texture2D:
	var texturas: Array[Texture2D] = [folhagem_1, folhagem_2, folhagem_3, folhagem_4, folhagem_5]
	return texturas[folhagem] if texturas[folhagem] != null else _folhas_originais

func _atualizar_arte() -> void:
	if not is_node_ready():
		return
	desenho_vaso.texture = _textura_vaso()
	desenho_folhas.texture = _textura_folhagem()
	# As artes originais estão alinhadas em um quadro de 2048 x 2048.
	desenho_vaso.position = Vector2(0.0, 1024.0 * escala_arte)
	desenho_vaso.scale = Vector2.ONE * escala_arte
	suporte_folhas.position = Vector2(0.0, 370.0 * escala_arte)
	suporte_folhas.rotation = 0.0
	desenho_folhas.position = Vector2(0.0, 654.0 * escala_arte)
	desenho_folhas.scale = Vector2.ONE * escala_arte
	# A colisão é um CollisionPolygon2D editado manualmente na cena.
	# Não alterar seus pontos nem sua posição quando trocar a arte.

func _atualizar_visual_linha() -> void:
	if not is_node_ready():
		return
	linha.width = largura_corda
	linha.default_color = cor_corda

func _reiniciar_corda() -> void:
	_pontos.clear()
	_anteriores.clear()
	_inicio_referencia = to_local(fixacao_teto.global_position)
	_fim_referencia = to_local(encaixe_vaso.global_position)
	_comprimento = maxf(_inicio_referencia.distance_to(_fim_referencia), 1.0)
	var quantidade: int = maxi(segmentos, 2)
	for i in range(quantidade + 1):
		var ponto: Vector2 = _inicio_referencia.lerp(_fim_referencia, float(i) / float(quantidade))
		_pontos.append(ponto)
		_anteriores.append(ponto)
	_atualizar_desenho()

func _physics_process(delta: float) -> void:
	var inicio_atual: Vector2 = to_local(fixacao_teto.global_position)
	if _pontos.size() != maxi(segmentos, 2) + 1 or inicio_atual.distance_squared_to(_inicio_referencia) > 0.01:
		_reiniciar_corda()
	if not balancar:
		_pontos = PackedVector2Array()
		_reiniciar_corda()
		return
	_tempo += delta
	var passo: float = minf(delta, 1.0 / 30.0)
	# Mesmo Verlet do GalhoFrutas: vento na linha, não rotação do vaso.
	var aceleracao: Vector2 = Vector2(sin(_tempo * 1.6 + fase) * vento, 500.0)
	for i in range(1, _pontos.size()):
		var atual: Vector2 = _pontos[i]
		_pontos[i] += (_pontos[i] - _anteriores[i]) * pow(amortecimento, passo * 60.0) + aceleracao * passo * passo
		_anteriores[i] = atual
	var tamanho_segmento: float = _comprimento / float(maxi(segmentos, 2))
	for repeticao in range(10):
		_pontos[0] = inicio_atual
		for i in range(_pontos.size() - 1):
			var vetor: Vector2 = _pontos[i + 1] - _pontos[i]
			var distancia: float = vetor.length()
			if distancia < 0.001:
				continue
			var ajuste: Vector2 = vetor * ((distancia - tamanho_segmento) / distancia)
			if i == 0:
				_pontos[i + 1] -= ajuste
			else:
				_pontos[i] += ajuste * 0.5
				_pontos[i + 1] -= ajuste * 0.5
	_atualizar_desenho()

func _atualizar_desenho() -> void:
	if _pontos.size() < 2 or not is_node_ready():
		return
	linha.points = _pontos
	# A ponta termina EXATAMENTE no marcador EncaixeVaso, e não na origem do corpo.
	# A arte, a colisão e as folhas se movem juntas, guiadas pela ponta da corda.
	var tangente: Vector2 = _pontos[-1] - _pontos[-2]
	var angulo: float = tangente.angle() - PI * 0.5
	corpo.rotation = clampf(wrapf(angulo, -PI, PI), deg_to_rad(-inclinacao_maxima), deg_to_rad(inclinacao_maxima))
	corpo.position = _pontos[-1] - encaixe_vaso.position.rotated(corpo.rotation)

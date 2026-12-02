@tool
class_name FolhasCaindoOutono
extends Node2D
## UMA camada de folhas caindo, em coordenadas de TELA (como as partículas de luz do fundo).
## O FundoOutono usa três: longe, meio e perto (a de perto fica acima de Ophelia).
##
## Cada folha é um sprite DESFOCADO (a folha de sprites traz as 8 silhuetas das folhas do jogo, em branco/cinza),
## pintado em tempo de execução com UMA cor da paleta. Movimento: queda com balanço lateral (pêndulo), vento com
## rajadas lentas, rotação oscilante e um "tombo" (a folha vira de lado ao cair) que também faz a cor cintilar.
## Não usa física, nem nós por folha: uma única chamada de desenho por quadro.

## Fração da célula da folha de sprites ocupada pela folha (o resto é margem para a desfocagem).
const FRACAO_FOLHA: float = 0.55

var tela: Vector2 = Vector2(1152.0, 648.0)
## Folha de sprites desfocada (8 colunas, 1 linha). Pode ser trocada por uma sua com o mesmo formato.
@export var textura: Texture2D = null:
	set(v):
		textura = v
		queue_redraw()

var colunas: int = 8
var quantidade: int = 14
var opacidade: float = 0.65
## Comprimento VISÍVEL da folha, em pixels de uma tela de 648 px de altura (escala com a resolução).
var tamanho_folha: Vector2 = Vector2(56.0, 84.0)
var velocidade_queda: Vector2 = Vector2(55.0, 95.0)
var balanco: Vector2 = Vector2(22.0, 46.0)
var vento: float = 14.0
var cores: Array[Color] = [Color("F77D4B"), Color("DF5B21")]
## 0 = nada; 1 = as folhas quase somem ao passar pelo centro da tela (onde costuma estar Ophelia).
var proteger_centro: float = 0.0
var semente: int = 7
var animado: bool = true

var _folhas: Array[Dictionary] = []
var _t: float = 0.0
var _escala_tela: float = 1.0
var _margem: float = 160.0

# Reconstruir
# ---------------------
# Sorteia as folhas (determinístico pela semente) já espalhadas pela tela, sem "chuva inicial".
func reconstruir() -> void:

	_folhas.clear()
	_escala_tela = maxf(tela.y, 1.0) / 648.0
	_margem = 120.0 * _escala_tela + tamanho_folha.y * _escala_tela
	var rng := RandomNumberGenerator.new()
	rng.seed = semente

	for i in range(maxi(quantidade, 0)):

		var comprimento: float = rng.randf_range(tamanho_folha.x, tamanho_folha.y) * _escala_tela
		var cor: Color = cores[rng.randi() % cores.size()] if not cores.is_empty() else Color.WHITE
		_folhas.append({
			"x": rng.randf_range(-_margem, tela.x + _margem),
			"y": rng.randf_range(-_margem, tela.y + _margem),
			"lado": comprimento / FRACAO_FOLHA,
			"vy": rng.randf_range(velocidade_queda.x, velocidade_queda.y) * _escala_tela,
			"amp": rng.randf_range(balanco.x, balanco.y) * _escala_tela,
			"freq": rng.randf_range(0.7, 1.5),
			"fase": rng.randf() * TAU,
			"rot": rng.randf() * TAU,
			"giro": rng.randf_range(-0.5, 0.5),
			"balanco_rot": rng.randf_range(0.4, 1.0),
			"tombo_freq": rng.randf_range(0.8, 1.7),
			"tombo_fase": rng.randf() * TAU,
			"quadro": rng.randi() % maxi(colunas, 1),
			"cor": cor,
			"vento": rng.randf_range(0.7, 1.3),
		})

	queue_redraw()

func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not animado or _folhas.is_empty():

		return

	var dt: float = minf(delta, 0.05)
	_t += dt
	var rajada: float = 0.5 * sin(_t * 0.13) + 0.5 * sin(_t * 0.31 + 1.7)
	var vento_atual: float = vento * (1.0 + 0.6 * rajada) * _escala_tela

	for folha in _folhas:

		var balanco_lateral: float = float(folha["amp"]) * cos(_t * float(folha["freq"]) + float(folha["fase"]))
		folha["x"] = float(folha["x"]) + (vento_atual * float(folha["vento"]) + balanco_lateral) * dt
		folha["y"] = float(folha["y"]) + float(folha["vy"]) * (0.85 + 0.15 * cos(_t * 0.9 + float(folha["fase"]))) * dt
		folha["rot"] = float(folha["rot"]) + float(folha["giro"]) * dt

		if float(folha["y"]) > tela.y + _margem:

			folha["y"] = -_margem - randf() * 80.0
			folha["x"] = randf_range(-_margem, tela.x + _margem)

		elif float(folha["x"]) > tela.x + _margem:

			folha["x"] = -_margem

		elif float(folha["x"]) < -_margem:

			folha["x"] = tela.x + _margem

	queue_redraw()

# Fator de centro
# ---------------------
# Reduz a opacidade perto do centro da tela, onde costuma estar a personagem.
func _fator_centro(x: float, y: float) -> float:

	if proteger_centro <= 0.0:

		return 1.0

	var dx: float = (x - tela.x * 0.5) / (tela.x * 0.22)
	var dy: float = (y - tela.y * 0.55) / (tela.y * 0.38)
	var distancia: float = sqrt(dx * dx + dy * dy)
	return 1.0 - proteger_centro * (1.0 - smoothstep(0.5, 1.3, distancia))

# Desenhar
# ---------------------
# Uma chamada por folha: sprite desfocado, com tombo (achatamento), balanço de rotação e cintilação.
func _draw() -> void:

	if textura == null or _folhas.is_empty():

		return

	var largura_celula: float = float(textura.get_width()) / float(maxi(colunas, 1))
	var altura_celula: float = float(textura.get_height())

	for folha in _folhas:

		var x: float = float(folha["x"])
		var y: float = float(folha["y"])
		var tombo: float = cos(_t * float(folha["tombo_freq"]) + float(folha["tombo_fase"]))
		var achatamento: float = 0.3 + 0.7 * absf(tombo)
		var rotacao: float = float(folha["rot"]) + sin(_t * float(folha["freq"]) * 0.9 + float(folha["fase"])) * float(folha["balanco_rot"])
		var lado: float = float(folha["lado"])
		var cor: Color = folha["cor"]
		var brilho: float = 0.85 + 0.15 * absf(tombo)
		var alfa: float = opacidade * (0.8 + 0.2 * absf(tombo)) * _fator_centro(x, y)
		draw_set_transform(Vector2(x, y), rotacao, Vector2(1.0, achatamento))
		draw_texture_rect_region(textura, Rect2(-lado * 0.5, -lado * 0.5, lado, lado), Rect2(float(folha["quadro"]) * largura_celula, 0.0, largura_celula, altura_celula), Color(cor.r * brilho, cor.g * brilho, cor.b * brilho, alfa))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

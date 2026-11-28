@tool
class_name SolVerao
extends Node2D
## Sol do fundo de verão, desenhado em coordenadas de TELA (pixels). Disco vetorial com gradiente radial,
## halo suave, anéis concêntricos delicados e pulsação quase imperceptível. Configurado pelo BackgroundVerao.

var centro: Vector2 = Vector2(576.0, 270.0)
var raio_px: float = 120.0
var cor_central: Color = Color(1.0, 0.93, 0.78)
var cor_externa: Color = Color(1.0, 0.776, 0.38)
var intensidade: float = 1.0
var tamanho_halo: float = 2.6            # múltiplo do raio
var intensidade_halo: float = 0.55
var pulsacao_ativa: bool = true
var pulsacao_amplitude: float = 0.015
var pulsacao_velocidade: float = 0.6
var qualidade_aneis: int = 3
## Fator de pulso atual (~1.0); os raios usam o mesmo valor para pulsar em sincronia.
var fator_pulso: float = 1.0

var _t: float = 0.0
var _tex_disco: GradientTexture2D
var _tex_halo: GradientTexture2D

# Preparar o nó
# ---------------------
# Cria os gradientes radiais em memória (nada é salvo em disco).
func _ready() -> void:

	_tex_disco = _criar_gradiente_radial(PackedFloat32Array([0.0, 0.6, 0.97, 1.0]), PackedColorArray([cor_central, cor_central, cor_externa, Color(cor_externa.r, cor_externa.g, cor_externa.b, 0.0)]))
	_tex_halo = _criar_gradiente_radial(PackedFloat32Array([0.0, 0.25, 0.55, 1.0]), PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)]))
	_atualizar_disco()
	queue_redraw()

# Criar gradiente radial
# ---------------------
# Textura procedural: o raio vai do centro até a metade da largura.
func _criar_gradiente_radial(offsets: PackedFloat32Array, cores: PackedColorArray) -> GradientTexture2D:

	var g := Gradient.new()
	g.offsets = offsets
	g.colors = cores
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t

# Aplicar
# ---------------------
# Pede para redesenhar com os valores atuais.
func aplicar() -> void:

	_atualizar_disco()
	queue_redraw()

# Atualizar o gradiente do disco
# ---------------------
# Centro claro e cremoso; só a borda se aproxima da cor externa (sem aparência de "alvo").
func _atualizar_disco() -> void:

	if _tex_disco == null:

		return

	var borda: Color = cor_central.lerp(cor_externa, 0.4)
	var luz: Color = cor_central.lerp(Color.WHITE, clampf(intensidade - 1.0, 0.0, 1.0) * 0.6)
	_tex_disco.gradient.colors = PackedColorArray([luz, luz, borda, Color(borda.r, borda.g, borda.b, 0.0)])

# Atualizar
# ---------------------
# Pulsação lenta (só em jogo); redesenha apenas quando há pulsação.
func _process(delta: float) -> void:

	if Engine.is_editor_hint() or not pulsacao_ativa:

		if fator_pulso != 1.0:

			fator_pulso = 1.0
			queue_redraw()

		return

	_t += delta
	fator_pulso = 1.0 + pulsacao_amplitude * sin(_t * pulsacao_velocidade * TAU)
	queue_redraw()

# Desenhar
# ---------------------
# Halo, anéis, disco e contorno delicado.
func _draw() -> void:

	if _tex_disco == null:

		return

	var r: float = raio_px * fator_pulso
	var luz: float = clampf(intensidade, 0.0, 2.0)
	var halo_r: float = r * tamanho_halo
	var tinta: Color = cor_externa

	# Halo suave
	draw_texture_rect(_tex_halo, Rect2(centro - Vector2.ONE * halo_r, Vector2.ONE * halo_r * 2.0), false, Color(tinta.r, tinta.g, tinta.b, clampf(intensidade_halo * luz * 0.8, 0.0, 1.0)))

	# Anéis concêntricos muito sutis (aparência de vetor, como na referência)
	var raios_aneis: Array[float] = [1.4, 1.85, 2.4]
	var alfas_aneis: Array[float] = [0.075, 0.05, 0.03]

	for i in mini(qualidade_aneis, 3):

		draw_circle(centro, r * raios_aneis[i], Color(tinta.r, tinta.g, tinta.b, alfas_aneis[i] * luz * intensidade_halo * 1.6), true, -1.0, true)

	# Disco único, claro, com o gradiente radial
	draw_texture_rect(_tex_disco, Rect2(centro - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color.WHITE)

	# Contorno delicado
	draw_arc(centro, r * 1.005, 0.0, TAU, 96, Color(1.0, 0.97, 0.85, 0.22), 1.2, true)

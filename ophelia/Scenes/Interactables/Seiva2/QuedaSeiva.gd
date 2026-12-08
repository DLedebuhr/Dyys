@tool
extends Node2D
## Queda de água INDEPENDENTE, vista de frente (2D, sem profundidade).
## Cada queda é uma faixa vertical própria: não depende da bacia, do reservatório
## nem das outras quedas. Todos os ajustes ficam neste nó.
##
## Posicione os dois marcadores filhos:
##   "Inicio" -> borda do vaso de onde a água sai (fica escondido atrás da borda da frente)
##   "Fim"    -> onde a água entra na bacia de baixo (fica escondido atrás da frente da bacia)
## A Seiva2Frente (z maior que a água) cobre as pontas e dá a impressão de a água
## sair de dentro da fonte e cair para fora.

@export_group("Forma")
@export_range(1.0, 250.0) var espessura_inicio: float = 40.0
@export_range(1.0, 250.0) var espessura_final: float = 42.0

@export_group("Aparência")
@export_range(0.0, 1.0) var opacidade: float = 0.85
@export var tom: Color = Color("83dfe9")
@export_group("Cores da paleta")
@export var cor_base_agua: Color = Color(0.61, 0.78, 0.84, 1.0)
@export var cor_reflexo_claro: Color = Color(0.96, 0.95, 1.0, 1.0)
@export var cor_reflexo_escuro: Color = Color(0.81, 0.80, 0.90, 1.0)
@export var cor_reflexo_suave: Color = Color(0.96, 1.0, 1.0, 1.0)
@export var cor_luz_chegada: Color = Color(0.91, 1.0, 0.94, 1.0)
@export_range(0.05, 3.0) var velocidade: float = 2.323
@export_range(0.0, 500.0) var suavidade_inicio: float = 220.0
@export_range(0, 500) var atraso_detalhes: float = 150.0

@export_group("Movimento")
## Aceleração da água: no começo ela viaja mais devagar e ganha velocidade ao cair.
@export_range(0.1, 3.0) var velocidade_queda: float = 2.393

@export_group("Chegada da água")
@export_range(0, 1) var clareza_final: float = 0.0
@export_range(1, 300) var extensao_clara: float = 1.0
@export_range(0, 1) var inicio_opacidade_final: float = 0.9
@export_range(0, 1) var opacidade_final: float = 0.75

var tempo: float = 0.0
var malha: MeshInstance2D
var material_fluxo: ShaderMaterial
var assinatura: Array = []
var _inicio: Vector2 = Vector2.ZERO
var _fim: Vector2 = Vector2(0, 300)


# Preparar a queda
# ---------------------
# Cria a malha e o material próprios desta queda (nada é compartilhado).
func _ready() -> void:

	malha = MeshInstance2D.new()
	malha.name = "MalhaQueda"
	material_fluxo = ShaderMaterial.new()
	material_fluxo.shader = preload("Agua.gdshader")
	malha.material = material_fluxo
	add_child(malha)


# Ler os marcadores
# ---------------------
# Os marcadores filhos "Inicio" e "Fim" definem o trajeto desta queda.
func _ler_marcadores() -> void:

	var marcador_inicio: Node2D = get_node_or_null("Inicio") as Node2D
	var marcador_fim: Node2D = get_node_or_null("Fim") as Node2D
	if marcador_inicio != null:

		_inicio = marcador_inicio.position
	if marcador_fim != null:

		_fim = marcador_fim.position


# Posição do centro da água
# ---------------------
# Trajeto reto entre início e fim (queda de frente, sem perspectiva).
func ponto(t: float) -> Vector2:

	return _inicio.lerp(_fim, t)


# Posição global onde a água chega
# ---------------------
# Útil para som ou efeitos que precisem saber onde a queda termina.
func posicao_chegada() -> Vector2:

	return to_global(_fim)


# Atualizar o fluxo
# ---------------------
# Reconstrói a malha só quando a geometria muda e avança a animação.
func _process(delta: float) -> void:

	if not is_instance_valid(malha):

		return
	tempo += delta
	_ler_marcadores()
	var nova: Array = [_inicio, _fim, espessura_inicio, espessura_final, velocidade_queda]
	if nova != assinatura:

		assinatura = nova
		_montar()
	material_fluxo.set_shader_parameter("relogio", tempo)
	material_fluxo.set_shader_parameter("inicio_opacidade_final", inicio_opacidade_final)
	material_fluxo.set_shader_parameter("opacidade_final", opacidade_final)
	material_fluxo.set_shader_parameter("clareza_final", clareza_final)
	material_fluxo.set_shader_parameter("extensao_clara", extensao_clara)
	material_fluxo.set_shader_parameter("suavidade_inicio", suavidade_inicio)
	material_fluxo.set_shader_parameter("atraso_detalhes", atraso_detalhes)
	material_fluxo.set_shader_parameter("opacidade", opacidade)
	material_fluxo.set_shader_parameter("velocidade", velocidade)
	material_fluxo.set_shader_parameter("tom", tom)
	material_fluxo.set_shader_parameter("cor_base_agua", cor_base_agua)
	material_fluxo.set_shader_parameter("cor_reflexo_claro", cor_reflexo_claro)
	material_fluxo.set_shader_parameter("cor_reflexo_escuro", cor_reflexo_escuro)
	material_fluxo.set_shader_parameter("cor_reflexo_suave", cor_reflexo_suave)
	material_fluxo.set_shader_parameter("cor_luz_chegada", cor_luz_chegada)
	material_fluxo.set_shader_parameter("distancia_borda", 0.0)


# Montar a malha
# ---------------------
# Faixa contínua do início ao fim, com a mesma animação de fluxo de antes.
func _montar() -> void:

	const PASSOS: int = 128
	const MARGEM: float = 2.0
	var centros := PackedVector2Array()
	var grossuras := PackedFloat32Array()
	for k in range(PASSOS + 1):

		var u: float = float(k) / float(PASSOS)
		centros.append(ponto(u))
		grossuras.append(lerpf(espessura_inicio, espessura_final, smoothstep(0.0, 1.0, u)))
	var distancias := PackedFloat32Array([0.0])
	for k in range(1, centros.size()):

		distancias.append(distancias[k - 1] + centros[k].distance_to(centros[k - 1]))
	var total: float = maxf(distancias[-1], 1.0)
	# Tempo de viagem: a água acelera no começo e cai em velocidade constante depois.
	var viagem := PackedFloat32Array([0.0])
	for k in range(1, centros.size()):

		var razao: float = lerpf(
			velocidade_queda * 0.36,
			velocidade_queda,
			smoothstep(0.0, 0.55, float(k) / float(PASSOS))
		)
		viagem.append(viagem[k - 1] + (distancias[k] - distancias[k - 1]) / maxf(razao, 0.02))
	var total_viagem: float = maxf(viagem[-1], 1.0)
	var cores := PackedColorArray()
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in range(centros.size()):

		var tang: Vector2 = (
			(centros[mini(k + 1, centros.size() - 1)] - centros[maxi(k - 1, 0)]).normalized()
		)
		var normal := Vector2(-tang.y, tang.x)
		for lado in range(2):

			var q: Vector2 = centros[k] + normal * ((grossuras[k] + MARGEM * 2.0) * (float(lado) - 0.5))
			vertices.append(Vector3(q.x, q.y, 0))
			var lateral: float = -MARGEM / grossuras[k] if lado == 0 else 1.0 + MARGEM / grossuras[k]
			uvs.append(Vector2(lateral, viagem[k] / total_viagem))
			cores.append(Color(distancias[k] / total, 1, 1, 1))
		if k < centros.size() - 1:

			var j: int = k * 2
			indices.append_array(PackedInt32Array([j, j + 1, j + 2, j + 1, j + 3, j + 2]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_COLOR] = cores
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha.mesh = mesh
	material_fluxo.set_shader_parameter("comprimento", total)
	material_fluxo.set_shader_parameter("tempo_caminho", total_viagem)
	queue_redraw()


# Mostrar os guias de edição
# ---------------------
# Desenha a linha central e as larguras apenas no editor.
func _draw() -> void:

	if not Engine.is_editor_hint():

		return
	var cor := Color(0.3, 1, 0.75, 0.85)
	draw_line(_inicio, _fim, Color(cor, 0.35), 1, true)
	draw_line(
		_inicio - Vector2(espessura_inicio * 0.5, 0),
		_inicio + Vector2(espessura_inicio * 0.5, 0),
		cor, 1, true
	)
	draw_line(
		_fim - Vector2(espessura_final * 0.5, 0),
		_fim + Vector2(espessura_final * 0.5, 0),
		cor, 1, true
	)

@tool
class_name AreaDestaqueEnquadramento
extends AreaDestaque
## AreaDestaque independente: configure os eixos que a camera centraliza
## e a regra de zoom, sem confundir a caixa de DETECCAO com o enquadramento.
## Mantem os sinais, o grupo, a prioridade e a transicao da AreaDestaque original.

enum Eixos { NENHUM, HORIZONTAL, VERTICAL, AMBOS }
enum TipoZoom { MANTER_PADRAO, FIXO, PELA_LARGURA, PELA_ALTURA, AREA_INTEIRA }

@export_group("Enquadramento personalizado")
## Qual coordenada da camera sera levada ao centro da AreaDestaque.
## VERTICAL: so ajusta Y; Ophelia continua sendo acompanhada no eixo X.
@export var enquadrar: Eixos = Eixos.VERTICAL

## O tamanho da caixa determina ONDE o destaque ativa, nao o zoom fixo.
## Escolha PELA_ALTURA para mostrar a altura da caixa, sem afastar para caber a largura.
@export var modo_zoom: TipoZoom = TipoZoom.PELA_ALTURA

## Usado somente quando Modo Zoom = FIXO.
@export_range(0.05, 4.0, 0.01) var zoom_fixo: float = 0.8

## Folga ao calcular zoom pela largura, altura ou area inteira.
## Nao afeta o modo FIXO.
@export_range(0.0, 1200.0, 1.0) var margem_horizontal: float = 0.0
@export_range(0.0, 1200.0, 1.0) var margem_vertical: float = 0.0

## Desloca o centro desejado da area sem mover o sensor.
@export var ajuste_centro: Vector2 = Vector2.ZERO

## Se verdadeiro, os limites zoom_minimo e zoom_maximo herdados tambem sao aplicados.
@export var respeitar_limites_zoom: bool = false

func obter_centro_enquadramento() -> Vector2:
	return retangulo_global().get_center() + ajuste_centro

func calcular_zoom(tamanho_tela: Vector2, zoom_padrao: float) -> float:
	var retangulo: Rect2 = retangulo_global()
	var largura: float = maxf(retangulo.size.x + margem_horizontal * 2.0, 1.0)
	var altura: float = maxf(retangulo.size.y + margem_vertical * 2.0, 1.0)
	var destino: float = maxf(zoom_padrao, 0.01)
	match modo_zoom:
		TipoZoom.MANTER_PADRAO:
			destino = zoom_padrao
		TipoZoom.FIXO:
			destino = zoom_fixo
		TipoZoom.PELA_LARGURA:
			destino = tamanho_tela.x / largura
		TipoZoom.PELA_ALTURA:
			destino = tamanho_tela.y / altura
		TipoZoom.AREA_INTEIRA:
			destino = minf(tamanho_tela.x / largura, tamanho_tela.y / altura)
	if respeitar_limites_zoom:
		destino = clampf(destino, zoom_minimo, zoom_maximo)
	return clampf(destino, 0.05, 4.0)

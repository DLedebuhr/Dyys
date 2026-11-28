class_name PontoCinematica
extends Marker2D
## Um passo da sequência automática de Ophelia. A POSIÇÃO deste marcador é o lugar onde os PÉS dela
## devem ficar ao terminar o passo (arraste o marcador sobre a plataforma, na altura do chão).
##
## O SequenciadorPlataformas executa os marcadores filhos NA ORDEM em que aparecem na árvore.
##   CAMINHAR : anda até o X do marcador.
##   PULAR    : pula a partir de onde está e pousa no marcador (pelo jogo real de física, sem teletransporte).
##   LENCO    : pula, prende o lenço na âncora, balança e solta para pousar no marcador.
##   ESPERAR  : fica parada pelo tempo indicado.
enum Acao { CAMINHAR, PULAR, LENCO, ESPERAR }

@export var acao: Acao = Acao.CAMINHAR
@export_group("Comum")
## Pausa (s) antes de começar este passo.
@export_range(0.0, 5.0, 0.05) var pausa_antes: float = 0.0
## Pausa (s) depois de terminar este passo.
@export_range(0.0, 5.0, 0.05) var pausa_depois: float = 0.12
## Se o passo demorar mais que isso (s), conta como falha.
@export_range(0.5, 30.0, 0.1) var tempo_limite: float = 6.0
## Quantas vezes repetir o passo se ele falhar (sem forçar nada: ela tenta de novo pela física).
@export_range(0, 5, 1) var novas_tentativas: int = 1
## Distância horizontal (px) aceita entre os pés e o marcador.
@export_range(1.0, 300.0, 1.0) var tolerancia_x: float = 14.0
## Diferença vertical (px) aceita entre os pés e o marcador ao pousar.
@export_range(1.0, 300.0, 1.0) var tolerancia_y: float = 40.0
@export_group("Caminhar")
## Fração da velocidade normal (0.45 = passos calmos).
@export_range(0.05, 1.0, 0.01) var velocidade_caminhada: float = 0.45
@export_group("Pular")
## Fração da velocidade horizontal normal usada no ar.
@export_range(0.05, 1.0, 0.01) var velocidade_no_ar: float = 0.55
## Só avança no ar depois que os pés passam desta altura (px) acima do marcador (evita bater na quina). Valor negativo = já avança durante a subida (pulo natural, use com plataformas afastadas).
@export_range(-400.0, 200.0, 1.0) var margem_subida: float = -400.0
@export_group("Lenço")
## Ponto onde o lenço prende (precisa ter uma colisão da camada ApoiosLenco ou CenarioSolido).
@export var ancora: Marker2D
## Segundos depois de sair do chão para lançar o lenço.
@export_range(0.0, 3.0, 0.01) var atraso_gancho: float = 0.3
## Força (0 a 1) com que ela empurra o balanço na direção do marcador.
@export_range(0.0, 1.0, 0.01) var forca_balanco: float = 1.0
## Quanto os pés precisam estar acima do marcador (px) para soltar o lenço.
@export_range(0.0, 400.0, 1.0) var altura_para_soltar: float = 90.0
## Fração da velocidade horizontal usada no ar depois de soltar.
@export_range(0.05, 1.0, 0.01) var velocidade_apos_soltar: float = 0.7
@export_group("Esperar")
@export_range(0.0, 20.0, 0.05) var duracao_espera: float = 1.0

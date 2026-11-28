# Cinemática de abertura de Ophelia

Sequência automática: Ophelia **entra voando como luz** (vinda de fora do quadro) → vira boneca e pousa → anda até o portal →
a estrela acorda → 5 linhas de luz → roubo da centelha → toda a luz se apaga → as portas abrem → olha para trás e para a frente →
asas somem → entra por completo no portal → tutorial. Só caminhada: sem pulos e sem lenço.

Validado no Godot 4.5 (simulação headless da física completa + renderização por software). Não havia o 4.7.1 disponível.

## Arquivos criados
| Arquivo | Função |
|---|---|
| `Scenes/Levels/Intro/Abertura/ControladorAbertura.gd` | Coordena as etapas, guia a câmera no início, aborta com segurança |
| `Scenes/Levels/Intro/Abertura/TrajetoriaVoo.gd` | `Path2D` editável (Bézier); conduz a luz de voo |
| `Scenes/Levels/Intro/Abertura/SequenciadorPlataformas.gd` | Executa os passos (caminhar; também pular/lenço, não usados) pela física real |
| `Scenes/Levels/Intro/Abertura/PontoCinematica.gd` | Marcador editável de cada passo |
| `Scenes/Levels/Intro/Abertura/EfeitoRouboCentelha.gd` | Feixe, brilho nas asas, núcleo, centelha |
| `Scenes/Levels/Intro/Abertura/AberturaCinematica.tscn` / `PlataformasAbertura.tscn` | Cena montada e chão-guia |
| `Scenes/Interactables/Portal/PortalAbertura.gd/.tscn` | Portal da abertura (herda de `Portal`, que não foi alterado) |
| `Scenes/Interactables/Portal/EntradaPortalAbertura.gd` | Gatilho de `ZonaEntrada` |
| `Assets/Textures/Interativeis/Portal/EstrelaMascara.png`, `EstrelaHalo.png` | Máscara e halo extraídos da estrela original |

## Arquivos modificados (aditivos)
- `Ophelia/Ophelia.gd`: flag `bloquear_inatividade`. `Ophelia/Componentes/ReacoesOphelia.gd`: respeita a flag (não senta).
- `Ophelia/Ferramentas/VooDebug.gd`: modo `cinematico` que reaproveita a forma de luz (`entrar_forma_luz_instantaneo`, `sair_forma_luz`).
- `Ophelia/Componentes/EntradaOphelia.gd`: `injetar_pedido()`. `Ophelia/Efeitos/Asas.gd` + `RevelacaoAsas.gdshader`: estado forçado e extração.
- `Scenes/Levels/Intro/Intro.tscn`: instância de `AberturaCinematica` (depois de `OPHELIA` na árvore).

## O que mudou nesta versão
- **Luz acaba antes das portas:** depois que a estrela absorve a centelha, as 5 linhas recolhem de volta para a estrela enquanto o
  brilho se apaga (mesma duração, `PortalAbertura.duracao_apagar`); só então, após `pausa_antes_de_abrir` (ControladorAbertura) com tudo apagado,
  as portas abrem. Não resta luz nem feixe na abertura.
- **Feixe de 5 linhas:** finas e delicadas, nascem de 5 pontos da estrela (`ORIGENS` em `EfeitoRouboCentelha.gd`: pontas laterais e três pontos
  do corpo) e convergem na origem das asas de Ophelia, com brilho que corre pelas linhas e partículas. A centelha viaja pela linha central.
  Ajustes: `intensidade_feixe`, `largura_halo`, `largura_nucleo`, `escala_origens`, `escalonamento`, `duracao_disparo`.
- **Luz da estrela com o formato da estrela:** o halo (`EstrelaHalo.png`) é derivado da máscara da própria estrela (braços longos, pouco borrado)
  e mais suave; intensidade em `_aplicar_brilho` e `brilho_acordada`/pulsos no `PortalAbertura`.
- **Camadas da entrada:** a versão da abertura de `_empilhar_camadas` usa só z **negativos** (relativos ao mundo = 0):
  Fundo −10 < Interior −9 < **Ophelia −7** < Gambiarra −3 < Portas −2 < Adorno −1. Assim nada do portal sobe por cima do chão/plataforma
  (antes a "Gambiarra" ia para z=1 e cobria o cenário do lado direito), e o lenço/asas dela, que têm z até +3 sobre o dela,
  ficam todos atrás das portas. Ajustáveis em "Camadas da entrada" do `PortalAbertura`.
  **Importante para o TileMapLayer:** o mundo deve ter z ≥ 0 (padrão), senão o portal pode ficar por cima dele.
- **Entrada completa:** ao pisar em `ZonaEntrada` só as camadas mudam; Ophelia segue andando até `PontoAtravessarPortal`
  (fica escondida atrás da porta direita), espera `pausa_dentro_do_portal` e só então `concluir_entrada()` troca a cena.
- **Voo fora do quadro:** a câmera fica parada num ponto da curva e Ophelia nasce além da borda (`margem_fora_do_quadro`),
  a câmera passa a segui-la suavemente ao entrar. Desligue com `entrar_voando_de_fora_do_quadro`.
- **Só caminhar:** `PlataformasAbertura` é um chão plano; marcadores `1_CaminharAlgunsPassos` e `2_CaminharAteOPortal`.

## Como configurar
- **Trajetória:** `TrajetoriaVoo` (Path2D). Arraste pontos/alças. O último ponto fica logo acima do chão de pouso.
- **Passos:** a posição do `PontoCinematica` = onde ficam os PÉS. Execução na ordem da árvore.
- **Portal:** `ZonaAtivarCinematica` (onde ela para e o portal acorda), `ZonaEntrada` (liga as camadas), `PontoAtravessarPortal`
  (precisa ficar **atrás da porta direita aberta**, ~+250 px do centro do portal).
- **Tempos:** `ControladorAbertura`, `PortalAbertura`, `EfeitoRouboCentelha`, `PontoCinematica`.
- **Trocar pelo TileMapLayer:** apague `PlataformasAbertura`; reposicione marcadores, `PortalAbertura` e a trajetória.

## Como testar
Rode `Intro.tscn` (F6). Console: `voo → plataformas → portal → reacao → asas → entrada`. Se algo falhar, a abertura é abortada
com a causa no painel de erros e o controle volta a Ophelia.

## Observações
- Erro já existente no zip: `CeuParallax.tscn` aponta para `res://Scenes/Backgrounds/CeuParallax/GradienteCeu.gdshader` (arquivo está em `Scenes/Levels/Intro/CeuParallax/`).
- `ControleVooDebug` precisa existir no Input Map (já existe no seu projeto); a abertura não exige o modo debug ligado.

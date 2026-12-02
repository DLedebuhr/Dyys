# Verão: quatro fundos independentes com nuvens novas

## Instalação
Extraia o ZIP na raiz do projeto (`res://Scenes/Cenarios/Backgrounds/VeraoHolografico/`). Requer os arquivos que já existem nessa pasta de entregas anteriores:
`FundoHoloBase/Prisma/Camadas/Luz.gdshader` e `FundoHoloBrilhos.gd` (o sol, os raios e os efeitos aprovados continuam usando exatamente esses shaders).
`FundoHoloNuvemModelos.gd` (os 6 desenhos de nuvem dos SVGs) vai junto neste ZIP.
O `FundoVeraoHolografico.tscn` anterior não foi alterado; use as quatro cenas novas e apague a antiga quando nenhum nível a referenciar.

## Qual cena é cada paleta
| Cena | Atmosfera |
|---|---|
| `Original/FundoVeraoOriginal.tscn` | Cores originais aprovadas |
| `RoxoLaranja/FundoVeraoRoxoLaranja.tscn` | Roxos (A33079, AD2062) e laranja (FC973B), sem amarelo |
| `AzulRoxo/FundoVeraoAzulRoxo.tscn` | Azuis, lilás e roxo suave |
| `Azul/FundoVeraoAzul.tscn` | Azuis claros e branco azulado |

Para usar num nível: arraste a cena escolhida para o nível (sem câmera própria; o parallax lê a câmera do nível). Para trocar de versão, troque a cena.

## Independência
Cada cena guarda os seus próprios valores e os seus próprios materiais (`resource_local_to_scene`). Mudar cor, desfoque, nuvem ou luz em uma não altera as outras (testado), e duas instâncias da mesma cena também não se afetam. O script `Compartilhado/FundoVerao.gd` é só lógica compartilhada.

## Nuvens (4 grupos de profundidade)
`Camada/NuvensDistantes`, `NuvensIntermediarias`, `NuvensProximas` (atrás da personagem) e `NuvensFrontais` (à frente dela). Cada nuvem é um nó `NuvemVerao`:
- **Mover / escalar / duplicar:** selecione o nó, mova no editor, use a **Escala** do nó para o tamanho, **Ctrl+D** para duplicar (ou arraste outro `NuvemVerao`). Cada cena tem a sua própria composição (posições, modelos, tamanhos).
- **Modelo** (6 desenhos dos SVGs) e **Espelhar** estão no Inspector da nuvem. Opacidade = alfa do **Modulate**; visibilidade = **Visible**.
- Posições são em "pixels de projeto" (1920x1080 por padrão, `Tamanho de Referência`); em jogo adaptam-se a qualquer resolução.
- Para trazer uma nuvem para outra profundidade, arraste o nó para outro grupo.

### Três tonalidades
Cada grupo tem 3 cores no Inspector do fundo (grupos **Nuvens distantes / intermediárias / próximas / frontais**): **corpo** (1ª), **sombra/volume de trás** (2ª) e **luz** (3ª, partes iluminadas). Uma nuvem pode ter cores próprias: ligue **Usar Cores Proprias** nela (ex.: uma nuvem laranja no meio das roxas).

### Desfoque (real)
**Desfoque** (px) por grupo no Inspector do fundo: distantes sutil, intermediárias médio, próximas forte, frontais mais forte. Cada nuvem soma o seu **Desfoque Extra**. É desfoque de verdade (shader sobre a máscara da nuvem, com mipmaps), não só opacidade, e barato mesmo com nuvens grandes.

### Iluminação das nuvens
Grupo **Sol e iluminação > Luz sobre as nuvens**: **Influência da Luz** (clareia a borda/lado voltado para o sol e escurece o oposto), **Calor da Luz** (a cor da luz tinge os tons), **Integração com o Brilho** (nuvens perto do sol se misturam ao céu), **Brilho nas Bordas** e **Raio de Integração**. Cada grupo tem ainda o seu multiplicador (`..._influencia_da_luz`) e cada nuvem o dela. A luz usada é a mesma do sol aprovado; nenhum efeito novo foi adicionado.

### Nuvens à frente da Ophelia
As frontais ficam no mesmo canvas da personagem com `z_index` 10 (a Ophelia usa 2), coladas à tela e seguindo a câmera; por isso nunca ficam acima da interface (HUD). Ajuste em **Nuvens frontais**: `Frontais Z Index`, ou mude **Frontais Onde Ficam** para "Camada de tela" (CanvasLayer próprio, com `Frontais Camada Canvas`; use um número acima do jogo e abaixo da sua interface). Para posicionar: mova as nuvens dentro de `NuvensFrontais`; opacidade, desfoque e parallax estão no mesmo grupo. Não têm colisão e não interferem nos controles.

## Inspector reorganizado
Grupos: **Geral**, **Céu**, **Sol e iluminação** (subgrupos: luz principal e raios, camadas holográficas, reflexos prismáticos, brilhos, luz sobre as nuvens), **Nuvens distantes / intermediárias / próximas / frontais** (cores, desfoque, opacidade, velocidade, parallax, influência da luz), **Avançado**.

Renomeados: `cor_roxo ... cor_amarelo_suave` -> `cor_faixa_1..6`; `posicao_1..6` -> `posicao_faixa_1..6`; `base_*` -> `ceu_*` (`ceu_velocidade_da_ondulacao`); `cor_pincelada_rosa/amarela` -> `cor_pincelada_1/2`; `mostrar_*` -> `ativar_*`.
Removidos: `Paleta` (substituída pelas 4 cenas) e todas as propriedades antigas de nuvens (`nuvens_*`: quantidade, semente, modelos ativos, escalas, cores...), já que cada nuvem agora é um nó editável. Todos os parâmetros do sol, raios, holografia, prisma e brilhos foram mantidos com os mesmos valores.

## Validação (Godot 4.5; não havia o 4.7.1)
Com as nuvens desligadas, sol/raios/holografia/brilhos ficam idênticos aos aprovados nas 4 paletas (Original e Azul: zero pixels diferentes; as outras duas: 3 pixels com diferença de 1/255). Também verificado: independência entre cenas e entre instâncias, composições diferentes, desfoque crescente com a profundidade, laço das nuvens sem salto visível em 300 s, parallax por camada (30/80/160/340 px para 1000 px de câmera), nuvens frontais à frente da Ophelia, abertura das 4 cenas no editor sem erros.

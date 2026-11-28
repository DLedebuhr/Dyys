# Fundo Verão Holográfico — 4 paletas e nuvens novas

Alteração aplicada em `FundoVeraoHolografico` (o fundo holográfico aprovado). O `BackgroundVerao` (primeiro fundo) **não foi tocado**.
Só mudaram as cores e o desenho das nuvens; camadas, shaders, gradientes, movimentos, velocidades e o tamanho do fundo são os mesmos.

## Como escolher a paleta
Selecione o nó `FundoVeraoHolografico` (ou a instância dele no nível) e, no Inspector, grupo **Paleta**, use a lista **Paleta**:

| Opção | O que é |
|---|---|
| **Original** | As cores dos grupos do Inspector (padrões aprovados). Verificado: sem nuvens, o quadro é **idêntico pixel a pixel** à versão anterior. |
| **Verão roxo e laranja** | Só `A33079` (roxo), `AD2062` (segundo roxo, profundidade) e `FC973B` (laranja) da paleta de 6 cores. **Sem amarelo**; o brilho do horizonte é laranja claro (laranja + branco). Nuvens em lilás e laranja suave. |
| **Azul e roxo** | Azuis e lilases extraídos da referência de céu azul (`7C95F8 AFBDFA C7BDF8 B5ACF4 E7F2FA`), `5F608C` da Ophelia no alto e o roxo `B94D92` da paleta do jogo no horizonte. Nuvens azul-claras/lavanda. |
| **Azul** | Gradiente da referência de cumulus (`3681C6 4892D1 60A6DC 83BDEA BADBF7 DAEFFC`), levemente suavizado em direção ao `5F608C` da Ophelia; lilás só como reflexo sutil. Nuvens azul-claras, azul-acinzentadas e branco azulado. |

Mudar a lista atualiza **céu, luz, película holográfica, prisma, brilhos e nuvens** de uma vez (também no editor, `@tool`). Os valores salvos nos grupos
de cor **não são alterados**: voltar para *Original* restaura exatamente a aparência aprovada. Os materiais são locais a cada instância
(`resource_local_to_scene`), então duas instâncias podem ter paletas diferentes sem interferir.

## Onde ficam as cores
Todas as paletas estão em **`FundoHoloPaletas.gd`** (um único lugar), com os hex e a lista das referências no cabeçalho. Para ajustar uma paleta, edite o bloco dela
(`_verao_roxo_laranja`, `_azul_roxo`, `_azul`). Cores intermediárias são sempre derivadas das de referência (`_m(a, b, t)` mistura duas cores).
A paleta Original usa as cores do Inspector; `FundoHoloPaletas.original()` guarda os mesmos valores como referência.

## Nuvens novas
As nuvens antigas (pinceladas e texturas opcionais) foram removidas. Agora são **6 modelos vetoriais** convertidos dos seus SVGs `Frame_86` a `Frame_91`
(`FundoHoloNuvemModelos.gd`): cada modelo tem uma camada de **fundo** (o tom `#C9E4F4` do SVG) e uma de **frente** (o branco), com as mesmas silhuetas e proporções.
Nenhuma imagem é usada; as cores das duas camadas vêm da paleta escolhida. Cada nuvem é um nó próprio (`Camada/Nuvens/Modelos/Nuvem_N`, com um `Polygon2D` por forma).

Edição pelo Inspector, grupo **Nuvens**:
- **Modelos Ativos** (6 caixas, na ordem dos SVGs) — liga/desliga cada desenho. **Escala Dos Modelos** — tamanho de cada modelo.
- **Quantidade**, **Escala**, **Faixa Vertical**, **Velocidade**, **Opacidade** — distribuição e movimento (mesmo laço de antes: saem por um lado, voltam do outro **fora da tela**).
- **Semente** — sorteia outra distribuição; todos os 6 modelos aparecem antes de qualquer repetir (variedade de formato). Cópias do mesmo modelo variam em tamanho, espelhamento e profundidade.
- **Profundidade** (0 a 1) — distantes ficam menores, mais lentas e mais transparentes; as próximas ficam por cima.
- **Cores Personalizadas** + **Cor Frente / Cor Fundo** — usar cores próprias em vez das da paleta (na paleta Original essas são as cores das nuvens).

Para **trocar um desenho**: exporte o novo SVG (uma `<path>` por camada, na ordem de desenho; `fill="#C9E4F4"` = fundo, qualquer outra cor = frente) e rode
`python3 Ferramentas/converter_svg_nuvens.py Frame_xx.svg`; cole o bloco gerado no lugar do modelo em `FundoHoloNuvemModelos.gd`.

## Observações
- Removidos por serem do sistema antigo de nuvens: `Nuvens Texturas`, `Nuvens Cor A/B/C` e `Nuvens Inclinacao`. Se alguma cena salva tinha valores neles, são ignorados sem erro.
- Padrões de `Nuvens Opacidade` (0.9) e `Nuvens Escala` (0.55 a 1.1) foram ajustados porque as nuvens novas são formas sólidas de dois tons.
- Testado no Godot 4.5 (não havia o 4.7.1 disponível): render real das 4 paletas, comparação com a versão anterior, laço das nuvens e abertura no editor sem erros.

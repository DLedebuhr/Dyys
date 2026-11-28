# JanelaLuz: luz entrando pela janela (corredor do tutorial)

Componente reutilizável: instancie `JanelaLuz.tscn` quantas vezes quiser ao longo do corredor. Tudo é @tool: você vê e ajusta no editor.
`TesteCorredor.tscn` é uma cena de exemplo (parede, chão, 3 janelas, Ophelia e câmera) só para testar; apague quando quiser.

## Camadas (de trás para frente)
1. **Vidro** – a "luz lá fora" atrás da janela: vidro luminoso procedural (arco no topo) com manchas pastéis que derivam devagar, como nas suas referências, mais um brilho suave que escapa para a parede.
2. **ArteJanela** (Sprite2D) – **a sua arte, com fundo transparente**. Arraste a textura em "Textura" e alinhe a abertura dela com o vidro. Depois desmarque `desenhar_divisorias` (as divisórias de teste saem e a sua arte assume).
3. **Brilhos** – estrelinhas de 4 pontas nos cruzamentos do vidro (como no seu mockup), usando a estrela do portal. Posições em `posicoes_brilhos`.
4. **Feixe** – feixe de luz inclinado da janela ao chão, com a **sombra dos caixilhos verticais** (alargando com a distância), riscos que cintilam e brilho onde pousa.
5. **Motas** – poeira flutuando dentro do feixe.

## Sem profundidade no chão
O chão é uma **linha**: o feixe desce em diagonal e termina nela com um brilho. Não há poça em perspectiva. Ajuste `distancia_ate_o_chao` (da base da janela até o piso). A origem do nó é o **centro da base da abertura** da janela.

## Ajustes principais (Inspetor)
- **Janela:** `largura`, `altura` (da abertura do vidro), `colunas`/`espessura_barra` (usadas também na sombra do feixe: combine com a sua arte).
- **Feixe:** `angulo_graus`, `lado` (+1 cai para a direita, -1 para a esquerda), `distancia_ate_o_chao`, `recuo_inicio`, `intensidade`, `respiracao` (nuvens passando), `forca_sombra_caixilhos`, `brilho_no_chao`.
- **Cor:** `paleta` (GradientTexture1D: cores do vitral; vazio = pastel creme/lilás/menta/rosa), `saturacao_vidro`, `saturacao_feixe`, `velocidade_animacao`.
- **Camadas:** `feixe_na_frente_do_jogador` (true = Ophelia é banhada pela luz ao passar, o feixe soma por cima dela). Os z são `z_feixe_na_frente` (3) e `z_feixe_atras` (-1). Ophelia usa z=2.

## Dicas
- Para vitral colorido forte (referência 3), troque a `paleta` por cores saturadas e suba `saturacao_vidro`/`saturacao_feixe`.
- Para variar o corredor: janelas com `lado` alternado, ângulos e intensidades diferentes.
- Se o TileMapLayer do corredor ficar na frente do feixe, ajuste o z do TileMapLayer ou `z_feixe_na_frente`.
- Os shaders são `JanelaVidro.gdshader` e `FeixeLuz.gdshader` (procedurais, sem texturas).

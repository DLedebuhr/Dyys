# Fundo Verão Holográfico (Ophelia)

Extraia em `res://Scenes/Cenarios/Backgrounds/VeraoHolografico/` e instancie `FundoVeraoHolografico.tscn` no nível.
Sem câmera, sem parallax, sem demo: é um fundo de tela (CanvasLayer) que cobre qualquer resolução. Tudo é gerado por código.

Módulos (cada um tem seu grupo no Inspector): Base (cor e gradiente), Luz principal difusa, Camadas holográficas,
Reflexos prismáticos, Brilhos delicados, Nuvens (6 modelos vetoriais dos SVGs; ver LEIA-ME.md), Camadas (liga/desliga), Desempenho.
A versão anterior (`Backgrounds/Verao`) não é tocada.

## Paleta (somente as 12 cores do Ophelia + branco)
Base: A33079 -> B94D92 -> D34D8C -> FA7959 -> FC973B -> FED48A. Pinceladas: D34D8C e FFC661.
Luz: núcleo FFFFFF (branco extra), halo FED48A, borda FEA666. Película holográfica e facetas: D34D8C, B94D92, FFC661, FC973B.
Brilhos: FFFFFF, FED48A, FFC661, FEA666. Nuvens: D34D8C, B94D92, FFC661.
Todas as cores são editáveis no Inspector.

> Atualização: o grupo **Paleta** oferece 4 versões de cor e as nuvens foram redesenhadas. Veja `LEIA-ME.md`.

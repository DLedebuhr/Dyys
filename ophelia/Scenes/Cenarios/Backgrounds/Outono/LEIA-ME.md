# Fundo de Outono: céu, nuvens, luz e folhas caindo (Ophelia)

Nenhum arquivo existente foi alterado: o pacote só **adiciona** `Scenes/Cenarios/Backgrounds/Outono/`.
O fundo de Verão (`Backgrounds/Verao` e `Backgrounds/VeraoHolografico`) continua intacto.

> **O que foi testado:** somente validação **estática** (sintaxe, caminhos, nós, variáveis em escopo) e composições de pré-visualização em Python. **Nada foi executado na Godot** (não havia Godot no ambiente); o comportamento no jogo precisa ser conferido por você.

## Instalar
1. Copie a pasta `Scenes/` deste ZIP para a raiz do projeto e deixe a Godot importar (inclui as três imagens de folhas desfocadas).
2. Instancie `Scenes/Cenarios/Backgrounds/Outono/FundoOutono.tscn` no nível (em qualquer posição: o céu é um `CanvasLayer` de tela, sem câmera própria, como o holográfico do Verão).
3. **Brisas:** o sistema de brisas foi deixado de lado e saiu do `FundoOutono`. Se você instalou a versão anterior, a pasta `Backgrounds/Outono/Brisas` não é mais usada e pode ser apagada.

## Estrutura
```
Outono/
├── FundoOutono.tscn / .gd / .gdshader   céu (degradê + névoa), controla tudo
├── FundoOutonoRaios.gdshader             luz e raios (versão suave da luz do Verão), entre as nuvens
├── NuvensOutono.gd                       nuvens em camadas (usado duas vezes: atrás e diante da luz)
├── Folhas/FolhasCaindoOutono.gd          UMA camada de folhas caindo (usado três vezes)
├── Recursos/Folhas/                      FolhasDesfocadas_Longe / _Meio / _Perto .png (folhas de sprites)
├── Ferramentas/gerar_folhas_desfocadas.py  regenera as imagens (mudar silhuetas ou desfoque)
└── Recursos/LEIA-ME.txt
```

## Paletas (alternar no Inspetor de `FundoOutono` > Paleta)
Duas opções: `QUENTE` e `QUENTE_COM_AZUL`. Trocar atualiza o fundo na hora, inclusive no editor. Luz e nuvens têm a mesma organização nas duas.

| Uso | Hex | Origem |
|---|---|---|
| Quente, topo | `F77D4B` | paleta enviada (laranja pêssego) |
| Quente, meio | `FFB564` | paleta enviada (amarelo dourado suave) |
| Quente, base | `FFD19D` | paleta enviada (pêssego claro) |
| Azul, topo | `85C9E8` | amostrado do céu da referência da floresta |
| Azul, meio/baixo | `FFD19D`, `FFB564`, `F77D4B` | paleta enviada |
| Luz difusa | `FFE8CE` | `FFD19D` + 50% de branco |
| Nuvens (quente) | `FFE8CE`, `FFD19D`; sombra `FFB564` | derivadas da paleta |
| Nuvens (azul) | `E1F1F9`, `FFE8CE`; sombra `B0DCF0` | `85C9E8` + branco; creme |
| Folhas | `FAC01B`, `FFB564`, `DF5B21`, `C33917`, `AA3014`, `99380E` | paleta enviada; amarelo amostrado da imagem das folhas |

Máximo de 4 cores no degradê (a quente usa 3 distintas). Sem holografia, aberração cromática ou prisma.

## Céu e luz
`Iluminação`: intensidade (brilho de fundo no céu), posição (fração da tela; padrão no canto superior esquerdo), tamanho e difusão. Sem disco de sol.

### Luz e raios (versão suave do Verão holográfico)
No Verão a luz é um bloom em **camadas** (halo largo, halo médio, núcleo discreto), com **muitos raios finos** que se dissolvem com a distância e uma pulsação mínima. No Outono o princípio é o mesmo, mais calmo:
- **halos em camadas** quentes (`FFB564`, `FFD19D`, `FFE8CE`), núcleo quase invisível (`luz_nucleo_visivel` 0,08) e pulsação de 1,2% (Verão: 3%);
- **raios finos** (`raios_finos_*`) bem mais fracos que os do Verão (intensidade 0,16);
- **poucos feixes largos e macios** (`raios_*`) que atravessam o céu **entre as nuvens**: ficam atrás das nuvens da frente e diante das de trás;
- uma única família de cores quentes: sem arco-íris, prisma ou facetas.
Tudo em `Luz e raios` no Inspetor. Para aproximar do Verão, aumente `raios_finos_intensidade` e `luz_halo_intensidade`.

## Nuvens
Mesma ideia do fundo de Verão: coordenadas de tela, camadas de profundidade (longe = menor, mais lenta, mais transparente), deriva lenta e retorno sempre fora da tela. Agora são **mais numerosas** (14, em 4 camadas) e com silhueta de cúmulo: topo claro, luz do lado do sol e barriga em sombra. As camadas de trás ficam **atrás** dos raios de luz e as da frente **diante** deles, e assim os raios parecem passar entre as nuvens. Em `Nuvens`: `quantidade`, `opacidade`, `camadas`, `velocidade`, `escala`, `faixa_vertical`, `semente` e `texturas` (opcional).
Cada nuvem é desenhada uma única vez e depois só se move (nada é recalculado a cada quadro).
Observação: o fundo holográfico do Verão não tem parallax de câmera nem nuvens ativas na cena (`mostrar_nuvens = false`); por isso não recriei parallax e mantive a arquitetura de tela dele.

## Partículas e névoa (vida do fundo)
- **Partículas de luz** (`Partículas de luz`): poeirinhas luminosas flutuando devagar, como nas referências. Quantidade e intensidade.
- **Névoa**: faixa baixa suave no céu para dar profundidade.

## Folhas caindo (3 camadas)
Partículas independentes das de luz, também em **coordenadas de tela**, feitas com as silhuetas das folhas atuais (bordos, bétula, carvalho, gotas), **desfocadas** e **pintadas só com cores da paleta**. Cada camada é um nó `FolhasCaindoOutono` com uma única chamada de desenho por folha (sem nó, física ou `RigidBody2D` por folha).

| Camada | Onde fica | Desfoque | Tamanho | Opacidade | Folhas |
|---|---|---|---|---|---|
| **Longe** | entre os raios e as nuvens da frente | médio | pequena | 0,45 | 22 |
| **Meio** | diante das nuvens, atrás do jogo | **o menor** (plano de foco) | média | 0,70 | 18 |
| **Perto** | `CanvasLayer` acima do jogo e de Ophelia | **o maior** | grande | 0,30 | 6 |

**Por que essa ordem de nitidez:** é a profundidade de campo de uma foto. O foco está no meio; o fundo fica um pouco desfocado e se funde ao céu; a folha mais próxima da câmera é a mais borrada. Assim a camada de perto vira uma mancha de luz e cor que passa pela frente sem competir com a personagem.

**Cuidados com a camada acima de Ophelia:** opacidade baixa (0,30), poucas folhas (6), desfoque maior e `folhas_proteger_centro` (0,6): perto do centro da tela, onde costuma estar a personagem, ela fica até 60% mais transparente. Suba `folhas_opacidade_perto` se quiser mais presença, ou zere `folhas_quantidade_perto` para desligá-la.

**Cores (paleta enviada):** longe `FFD19D`, `F77D4B`, `DF5B21`, `BE5D3A`, `C33917`; meio `F77D4B`, `DF5B21`, `DB4E19`, `C33917`, `AB2315`, `99380E`, `BE5D3A`; perto `FFD19D`, `F77D4B`, `DF5B21`, `DB4E19`, `BE5D3A` (sem tons escuros, para não esconder Ophelia). Nenhuma camada usa `FFB564`, a cor do céu, senão a folha desaparece nele. Cada folha recebe uma cor da lista; a nervura e a metade sombreada seguem mais escuras que o resto.

**Movimento:** queda com balanço lateral em pêndulo, vento com rajadas lentas, rotação oscilante e um "tombo" (a folha vira de lado) que achata o sprite e faz a cor cintilar. Ao sair da tela a folha reaparece no topo, e já começa espalhada pela tela (sem "chuva inicial").

**Ajustes no Inspetor do `FundoOutono` > Folhas caindo:** `folhas_ativas`, quantidade e opacidade de cada camada, `folhas_proteger_centro`, `folhas_vento` (px/s; negativo = para a esquerda), `folhas_escala` (tamanho geral), `folhas_semente` e `folhas_camada_perto`.
**Camada de desenho da folha de perto:** `folhas_camada_perto` = 1 (maior que o jogo, que usa 0). Se a sua interface usa uma camada maior, ela fica por cima das folhas; se usa 1 ou menos e as folhas cobrirem a HUD, coloque a HUD em uma camada maior.

## Folhas e texturas
As oito silhuetas seguem a imagem de folhas enviada (bordos, bétula, carvalho, gotas). O comportamento está descrito em **Folhas caindo**.

### Trocar as folhas
As folhas de sprites ficam em `Recursos/Folhas/` (8 colunas; as folhas são brancas/cinza-claro e o jogo as pinta). Para usar as suas, troque a propriedade `Textura` do nó `FolhasLonge`, `FolhasMeio` ou `FolhasPerto` por uma imagem no mesmo formato (8 colunas, 1 linha). Para mudar silhuetas ou desfoque, edite `Ferramentas/gerar_folhas_desfocadas.py` (`SIGMAS`) e rode-o.
As nuvens aceitam texturas em `nuvens_texturas`.

## Observações
- **O que foi verificado:** validação estática (sintaxe, caminhos, nós, variáveis em escopo) e uma composição em Python, com céu das duas paletas, uma silhueta de personagem e as três camadas nos tamanhos e opacidades padrão. **Nada foi executado na Godot.**
- As cores das folhas são escolhidas em `FundoOutono.gd` (`_configurar_folhas`), em listas por camada.
- Se algo não carregar na Godot, me envie a mensagem do console.

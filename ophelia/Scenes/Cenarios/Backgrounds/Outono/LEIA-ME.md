# Fundo de Outono e Brisas Mágicas (Ophelia)

Nenhum arquivo existente foi alterado: o pacote só **adiciona** `Scenes/Cenarios/Backgrounds/Outono/`.
O fundo de Verão (`Backgrounds/Verao` e `Backgrounds/VeraoHolografico`) continua intacto.

> **O que foi testado:** somente validação **estática** (sintaxe das cenas, caminhos de recursos, nós usados pelos scripts, indentação, balanceamento, nomes de classe sem conflito com o projeto). **Nada foi executado na Godot** (não havia Godot no ambiente). A matemática da trajetória e da perseguição foi simulada em Python (modelo equivalente), e as paletas e silhuetas das folhas foram pré-visualizadas, mas **o comportamento no jogo precisa ser conferido por você**.

## Instalar
1. Copie a pasta `Scenes/` deste ZIP para a raiz do projeto e deixe a Godot importar.
2. Instancie `Scenes/Cenarios/Backgrounds/Outono/FundoOutono.tscn` no nível (em qualquer posição: o céu é um `CanvasLayer` de tela, sem câmera própria, como o holográfico do Verão).
3. O nó filho `Brisas` (GerenciadorBrisas) já vem na cena.

## Estrutura
```
Outono/
├── FundoOutono.tscn / .gd / .gdshader   céu (degradê + luz difusa + névoa), controla tudo
├── FundoOutonoRaios.gdshader             raios de luz entre as nuvens
├── NuvensOutono.gd                       nuvens em camadas (usado duas vezes: atrás e diante dos raios)
├── Brisas/
│   ├── GerenciadorBrisas.gd              surgimento, limites, regiões
│   ├── BrisaOutono.tscn / .gd            uma brisa (fluxo + folhas + estados)
│   ├── FolhaBrisa.gd                     dado da folha (carregada, queda, chão, some)
│   └── AuxiliaresBrisa.gd                utilitários (jogador, escudo, dano)
└── Recursos/                             onde colocar texturas próprias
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
`Iluminação`: intensidade, posição (fração da tela; padrão no canto superior esquerdo, como na referência das nuvens), tamanho e difusão. É um brilho dissolvido no degradê: sem disco, sem pulsação, praticamente estático. `Névoa e profundidade`: névoa baixa e vinheta leve.

## Nuvens
Mesma ideia do fundo de Verão: coordenadas de tela, camadas de profundidade (longe = menor, mais lenta, mais transparente), deriva lenta e retorno sempre fora da tela. Agora são **mais numerosas** (14, em 4 camadas) e com silhueta de cúmulo: topo claro, luz do lado do sol e barriga em sombra. As camadas de trás ficam **atrás** dos raios de luz e as da frente **diante** deles, e assim os raios parecem passar entre as nuvens. Em `Nuvens`: `quantidade`, `opacidade`, `camadas`, `velocidade`, `escala`, `faixa_vertical`, `semente` e `texturas` (opcional).
Cada nuvem é desenhada uma única vez e depois só se move (nada é recalculado a cada quadro).
Observação: o fundo holográfico do Verão não tem parallax de câmera nem nuvens ativas na cena (`mostrar_nuvens = false`); por isso não recriei parallax e mantive a arquitetura de tela dele.

## Raios de luz, partículas e névoa (vida do fundo)
- **Raios de luz** (`Raios de luz`): feixes largos e suaves saindo da região luminosa, com cintilação lenta, inspirados nos raios do holográfico do Verão, mas em uma única cor quente (sem arco-íris). Ajuste intensidade, quantidade, alcance, largura e velocidade.
- **Partículas de luz** (`Partículas de luz`): poeirinhas luminosas flutuando devagar, como nas referências. Quantidade e intensidade.
- **Névoa**: faixa baixa suave no céu para dar profundidade.

## Brisas
- **Fundo (decorativas):** só ambiente; sem sensor, dano, escudo ou colisão com paredes.
- **Frente (interativas):** nascem iguais às decorativas. Quando Ophelia entra no sensor (círculo em volta da cabeça da brisa, `distancia_ativacao`), passam a `PERSEGUINDO`.
- Estados: `SURGINDO`, `FLUTUANDO`, `PERSEGUINDO`, `DISSIPANDO`, `FINALIZADA`.
- Trajetória: cabeça com direção, velocidade e curvatura suaves; curvas leves, uma ou duas curvas acentuadas e, com `probabilidade_volta`, uma ou duas voltas. Os fios desenham o caminho **real** percorrido.
- Perseguição: a direção é suavizada (curvatura e aceleração limitadas), a velocidade sobe aos poucos e cai em curvas fechadas (`reducao_velocidade_em_curvas`). Há limite de tempo e de distância; se não acertar, dissipa.
- Dano: no máximo **uma vez** por brisa. A área de ataque é desligada ao dissipar.
- Paredes: brisas de frente dissipam no ponto de contato (`mascara_paredes`). As de fundo só se `colidir_paredes_no_fundo` estiver ligado.

### Ciclo de vida e fluidez
Padrões: surgimento **4,5 s** (o fluxo ganha comprimento aos poucos e **só depois** as folhas vão aparecendo, uma a uma, crescendo e ganhando opacidade), vida total **16 s**, dissipação **2,6 s**, velocidade atmosférica 120 px/s. Tudo editável em `BrisaOutono`.
Para o movimento ficar fluido: a brisa agora é simulada na **taxa de quadros da tela** (antes era na física, o que trepida em monitores de outra taxa); o desenho do fluxo é reamostrado a partir da **posição real da cabeça**, com pontos igualmente espaçados (antes a ponta andava em saltos de 6 px e as folhas pulavam); e o desenho foi reduzido a uma chamada por fio.

### Frequência e limites (`Brisas` > GerenciadorBrisas)
`intervalo_minimo`/`intervalo_maximo`, `maximo_simultaneas`, `maximo_frontais`, `chance_frontal` (fração que nasce à frente), `ativar_decorativas`, `ativar_ofensivas`, `intensidade_visual`, direção predominante e variação.
**Regiões de surgimento:** adicione `Area2D` com `CollisionShape2D` retangular dentro de `Brisas/RegioesSurgimento` e ajuste no editor. Sem regiões, as brisas nascem dentro da área visível da câmera (`margem_camera`).
**Parâmetros individuais:** ficam em `BrisaOutono.tscn`. Para outro conjunto de valores, duplique a cena e arraste-a para `cena_brisa`. Uma `BrisaOutono` também funciona avulsa (`iniciar_automaticamente`).

### Ordem de desenho
Brisas de fundo usam `z_index = -2`; as de frente, `6` (Ophelia usa 2 e 3 em partes do corpo e dos efeitos). Se a sua cena tiver árvores/tiles com outro z, ajuste `indice_z_fundo`/`indice_z_frente` no GerenciadorBrisas.

## Como o escudo é detectado
Sem alterar nenhum script da Ophelia. A `AreaDefesa` do lenço (camada 1024, máscara 2048) chama `bloquear_pelo_escudo()` em qualquer objeto da camada `PROJETEIS_HOSTIS` (2048). A `AreaAtaque` da brisa fica nessa camada **somente enquanto persegue**; o escudo então a bloqueia: o fluxo perde a forma, as folhas são projetadas para fora do centro da redoma e a brisa dissipa. Se a brisa tocar o corpo de Ophelia com a defesa ativa (`lenco.defesa_ativa()`), também vira bloqueio. O dano usa `Ophelia.receber_dano()`, que já respeita escudo e invulnerabilidade. Nada lê a tecla E.

## Colisões
- Sensor: máscara `mascara_sensor` (padrão `JOGADOR`, camada 2).
- Paredes: `mascara_paredes` (padrão `CENARIO_SOLIDO`).
- Chão das folhas: `mascara_chao` (padrão `CENARIO_SOLIDO | OBJETOS_MOVEIS`). Cada folha usa um raio por quadro; sem `RigidBody2D`.
Formas de sensor/ataque são criadas por instância (nada de formas compartilhadas).

## Folhas
Dissipando, cada folha conserva parte da velocidade da corrente, cai com gravidade, resistência do ar e balanço, pousa no chão real (achatada), fica `tempo_no_chao` e some em `tempo_desaparecer`. Parâmetros: `quantidade_folhas`, `escala_folhas`, `tamanho_folha_px`, `gravidade_folhas`, `arrasto_folhas`, `velocidade_terminal_folhas`.
As oito silhuetas provisórias seguem a imagem enviada (bordos, bétula, carvalho, gotas).

### Trocar por texturas próprias
Coloque os PNGs em `Recursos/` e arraste para `texturas_folhas` (na `BrisaOutono` ou no GerenciadorBrisas, que substitui as da cena). Nuvens: `nuvens_texturas` no `FundoOutono`.

## Observações
- A brisa fica viva até as folhas sumirem (animação completa; sem `queue_free()` instantâneo). O limite `maximo_simultaneas` conta só as brisas ainda ativas, não as folhas no chão.
- Equilíbrio da perseguição (simulação em Python, fora do jogo): com a brisa ativando a 340 px, ela alcança uma Ophelia parada em ~85% dos casos em ~1,5 s e uma que se desvia em ~75%. O escudo ou o movimento evitam o dano; para facilitar, reduza `velocidade_maxima_ataque` ou `curvatura_maxima_ataque`.
- Se algo não carregar na Godot, me envie a mensagem do console.

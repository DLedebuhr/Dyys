# Ophelia — Portal inicial (revisão da cinemática)

## Mudanças principais

1. O PORTAL NÃO controla Ophelia desde o início. Só ativa após ela entrar na `ZonaAtivarCinematica`.
2. O voo anterior é outro componente: `TrajetoriaVooInicial` — conduz Ophelia pela curva, pousa e dá os passos até a zona.
3. A estrela não é redesenhada: usa a estrela ORIGINAL que já está nas duas folhas do Portal existente. Só a iluminação branca é acrescentada por cima.
4. A centelha é um núcleo simples de brilho branco, sem ícone de asas nem outra silhueta inventada.
5. A drenagem se move das pontas das DUAS asas para o centro, com luz branca.
6. A porta continua abrindo pelo código original herdado de `Portal.gd`.
7. Ao abrir, o brilho residual da estrela se SEPARA junto com as metades da porta.
8. A máscara/sobreposição sobre a personagem só é ativada quando ela pisa na `ZonaEntrada` (durante a entrada).
9. Depois de abrir: Ophelia olha para trás, olha para frente, RECOLHE as asas, e só então entra.

## O que instalar

Copie a pasta `Scenes/Interactables/PortalInicial` e o arquivo `Ophelia/Efeitos/Asas.gd` para a raiz do projeto.

O Portal comum (`Scenes/Interactables/Portal/Portal.gd` e `Portal.tscn`) NÃO é modificado.

## Qual cena usar

### Abertura completa (recomendada)
Instancie `Scenes/Interactables/PortalInicial/AberturaPortal.tscn`.

Ela contém apenas duas cenas lado a lado, no mesmo sistema de coordenadas:
- `PortalInicial` (o portal e o roubo da magia)
- `TrajetoriaVooInicial` (a chegada anterior ao portal)

Adicione `OPHELIA.tscn` ao mesmo nível, ou deixe o jogador da cena normal no grupo `jogador`. NÃO instancie Ophelia dentro do portal.

### Só testar o Portal
Instancie `PortalInicial.tscn`. Posicione Ophelia na área `ZonaAtivarCinematica`. O portal não a reposiciona nem inicia seu voo.

## Ajustes no Editor

### TrajetoriaVooInicial.tscn
Ajuste os marcadores:
- `PontosVoo/Inicio`
- `PontosVoo/VoltaUm`
- `PontosVoo/VoltaDois`
- `PontosVoo/Pouso`
- `PontosVoo/FimPassos`

A linha curva fica visível no EDITOR como guia; durante o jogo ela não aparece.

O marcador `FimPassos` já aponta para a área do portal, mas, se mudar o desenho/posição do portão, ajuste ambos para continuarem alinhados.

### PortalInicial.tscn
- `ZonaAtivarCinematica`: retângulo que inicia o roubo. Não é a `ZonaEntrada`.
- `ZonaEntrada`: região herdada do portal normal; só aqui a máscara ganha prioridade visual sobre Ophelia.
- `EstrelaCinematica`: ponto central da estrela original do desenho. Ajuste se mudar a arte.
- `PontosCinematica/FimEntrada`: ponto que ela alcança após entrar.
- `EfeitoRouboPortal`: halo branco, feixe branco, centelha branca.

## Dependências e comportamento
- O `PortalInicial` herda o `Portal.gd` original do jogo.
- O `Asas.gd` fornecido inclui a asa espelhada apenas para a cinemática, para dar uma de cada lado; a função normal de planar permanece.
- Os controles do jogo e o Input Map não foram alterados.
- O destino permanece `res://Scenes/Levels/Tutorial/Tutorial.tscn`, mas pode ser esvaziado no Inspetor para testar sem trocar de cena.
- Áudios são opcionais e ficam no Inspetor do Portal.
- Nenhuma câmera foi adicionada.

## Ainda precisa validar na Godot
Não tenho a execução do projeto na Godot disponível aqui. Confira o alinhamento do reflexo das asas, a estrela com a textura atual do portal e o momento de ativação da camada frontal.

# Flechas — escala e ordem conforme a entrada

Esta revisão mantém os sprites, os polígonos, o sensor inferior e os pontos de disparo que você editou.

## Escala da flecha

Na cena `Flechas/ArmadilhaPlataformaFlechas.tscn`, abra o nó:

`Recursos/FlechaModelo`

A propriedade `Scale` está em `(0.4, 0.4)` por padrão. Ajustar a escala aqui agora muda a escala **da flecha realmente lançada**, porque o script copia a escala e o posicionamento visual para cada projétil. O sprite invisível `FlechaModelo` é um modelo de arte, não o projétil em si.

## Ordem dos disparos

Na cena existem os marcadores:

- `MarcadoresEntrada/EntradaEsquerda` — referência para entrada pela esquerda
- `MarcadoresEntrada/EntradaDireita` — referência para entrada pela direita

Eles não são sensores físicos novos: são pontos de referência visuais/editáveis, sem adicionar áreas de colisão desnecessárias. O `SensorInferior` existente detecta a entrada; os dois marcadores determinam qual lado está mais próximo da posição de Ophelia naquele momento.

Para ajustar a sensibilidade, posicione cada marcador perto de sua extremidade do sensor. Quando Ophelia entra pela esquerda, a ordem é **esquerda → meio → direita**; quando entra pela direita, é **direita → meio → esquerda**.

A ordem é definida pela posição X real dos `Marker2D` em `PontosDisparo`, e não por nomes. Você pode mover os marcadores como quiser. Se usar mais disparos que marcadores, a ordem reinicia.

A direção inicial fica travada durante uma sequência de 3 flechas. Após recarga, se `repetir_enquanto_presente` estiver ativo, a próxima sequência usa a posição atual do jogador.

## Instalação

Extraia este pacote na raiz do projeto e substitua os arquivos correspondentes em `Scenes/Cenarios/Armadilhas/`.

Não há mudanças em `Assets`, em Ophelia nem nas plataformas comuns.

A validação deste pacote é estática; a execução real ainda depende de abrir a cena no Godot.

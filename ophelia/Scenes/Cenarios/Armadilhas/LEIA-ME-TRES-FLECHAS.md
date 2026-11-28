# Correção do disparo de 3 flechas

O script anterior usava `quantidade_flechas = 1`, mesmo que a cena já tivesse três `Marker2D` em `PontosDisparo`.

Agora o valor padrão do script e o valor explícito na cena são 3. A armadilha disparará uma flecha a partir de cada marcador (01, 02 e 03), com o intervalo definido por `intervalo_disparos` (0,2 s por padrão).

Os sprites Frame 82/83/84, sensor, colisão poligonal e posições foram mantidos.

Para instâncias já colocadas no nível: se a propriedade `quantidade_flechas` tiver sido sobrescrita manualmente, defina-a como 3 no Inspetor dessa instância ou use o botão de reverter ao valor padrão da cena.

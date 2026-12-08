# Raios: origem fixa, aparência consistente

- Origem permanente do emissor: `(10000, -14000)` na cena `Verao.tscn`.
- A posição é global no mundo e não acompanha a câmera nem a Ophelia.
- A largura do feixe é calculada em **pixels do mundo**, e não em frações de ângulo: por isso os raios não afinam visualmente ao ficar muito longe do emissor.
- Mantidas as cores, shader de luz, subida gradual, pulso discreto no máximo, saída suave e dano **apenas durante o pico**.
- Para cobrir um cenário extenso, 96 direções e 72 raios sorteados por onda, alcance de 25000 pixels e cone voltado para baixo de 160°. Ajustáveis no Inspetor.
- `Escala Largura Pixels` (900) permite ajustar somente a espessura na tela, sem alterar a origem ou alcance. `Largura` mantém o controle original.
- A detecção de dano utiliza a mesma distância perpendicular ao eixo central do raio que o shader usa para desenhar.
- O `CanvasLayer` serve apenas como superfície de desenho recortada à tela. A origem nunca é alterada pela câmera.

Observação: com um emissor fixo distante, não é matematicamente possível reproduzir a mesma perspectiva de um raio cuja origem está dentro da tela. A solução preserva a espessura aparente e a identidade visual, mas a convergência continuará apontando para `(10000, -14000)`.

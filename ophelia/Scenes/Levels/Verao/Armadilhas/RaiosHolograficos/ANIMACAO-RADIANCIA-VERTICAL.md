# Animação refeito: feixes verticais

- Os feixes surgem gradualmente durante **3 segundos**, sem cintilação do brilho.
- Ao atingir a intensidade máxima, acontece um clarão curto e discreto (mais núcleo branco e halo, até 5,5% extra), sem interromper o brilho.
- **O dano acontece somente durante o pico**, conforme a última configuração solicitada.
- Depois, os feixes desaparecem suavemente por aproximadamente **2 segundos**, sem dano.
- Os raios ocupam **trechos verticais diferentes** ao longo da área de 20.000×14.000 px, sem convergir para um ponto ou acompanhar a câmera.
- O brilho `intensidade_raios = 3.0` que estava sobrescrito em `Verao.tscn` foi corrigido para `1.25`, evitando a saturação da entrada.
- No Inspetor, `progresso_previa` controla a luminosidade de prévia (0 a 1).

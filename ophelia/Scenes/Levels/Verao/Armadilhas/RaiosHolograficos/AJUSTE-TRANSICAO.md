# Raios - transicao real de brilho

- `entrada_suave` = 3 segundos na cena: opacidade cresce continuamente de 0 a 100%, sem saturacao precoce.
- Ao chegar a 100%, o dano comeca e continua por toda a saida.
- A saida inicia imediatamente no pico e a opacidade cai suavemente ate zero.
- `duracao_pulso_dano` controla apenas o tempo de uma sutil expansao de largura no pico.
- `expansao_pulso` controla quanto a largura expande. Defina 0 para desativar totalmente.
- Nenhuma pulsacao altera intensidade/cor/opacidade; nao existe salto de brilho.
- O shader aplica visibilidade_onda DEPOIS de limitar a intensidade base.
- Se uma instancia da cena sobrescreve `entrada_suave`, ajuste a propriedade na instancia.

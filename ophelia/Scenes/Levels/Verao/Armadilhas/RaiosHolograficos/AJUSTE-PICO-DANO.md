# Raio: pico de luz e dano

- Entrada: aumenta suavemente de 0 a 100% durante `entrada_suave` (padrão 3 s). SEM dano.
- Pico: dura `duracao_pulso_dano` (padrão 0,42 s). O raio permanece em 100% e tem pequena oscilação adicional de brilho `luz_extra_pulso` (0,055 = 5,5%), além de discreta expansão de largura. O dano fica ativo SOMENTE nessa fase.
- Saída: começa após o pico e termina em 0%. SEM dano.
- `luz_extra_pulso` é um reforço sutil sobre os raios durante o pico, não modifica a curva de opacidade que controla a entrada gradual.
- Se a Ophelia tiver invulnerabilidade interna, ela poderá limitar aplicações repetidas de dano durante o pico.

# Correção de parse nas cenas de plataformas

As cinco cenas tinham cores serializadas como `Color("#RRGGBB")`, expressão que o leitor do arquivo `.tscn` não interpretou corretamente. Agora usam `Color(r, g, b, a)` com componentes numéricos.

Instale extraindo este ZIP na raiz do projeto, substituindo as cenas anteriores. A biblioteca continua contendo os 5 tipos, o script compartilhado, gatilho e cena de testes.

Abra `Scenes/Levels/Primavera/Plataformas/Fixa/PlataformaFixa.tscn` primeiro; depois `Scenes/Levels/Primavera/Plataformas/Testes/TesteNovasPlataformas.tscn`.

Verificação: integridade dos arquivos e inspeção estática. Não executado na Godot neste ambiente.

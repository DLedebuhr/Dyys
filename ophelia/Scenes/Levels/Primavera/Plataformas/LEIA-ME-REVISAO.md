# Ophelia — Plataformas separadas / pacote revisado

## Instalação
Extraia o ZIP na **raiz do projeto**, preservando a pasta `Scenes`.
Este pacote contém **todas as cinco plataformas novas**, seus scripts, o script comum, o gatilho e uma cena de testes. Não precisa instalar o ZIP anterior das plataformas separadas. **Não substitui** `PlataformaBase.tscn` ou as armadilhas existentes.

## Teste
Abra `res://Scenes/Levels/Primavera/Plataformas/Testes/TesteNovasPlataformas.tscn` e execute com **F6**. Movimento: setas. Pulo: Enter ou Espaço, segundo ação `ui_accept` do projeto.

## Cada plataforma em sua pasta
- `Fixa/PlataformaFixa.tscn`
- `Movel/PlataformaMovel.tscn`
- `Flexivel/PlataformaFlexivel.tscn`
- `Temporaria/PlataformaTemporaria.tscn`
- `Quebravel/PlataformaQuebravel.tscn`

Cada cena usa um `AnimatableBody2D` e herda a detecção comum de pouso, **sem converter sua arte em retângulo**.

## Personalização por instância
1. Arraste a cena desejada ao nível.
2. Clique em **Filhos Editáveis** para trabalhar sobre uma instância.
3. Sob `Artes/Conjunto_01`, selecione `Imagem_01 (Sprite2D)` e atribua sua textura. Pode ocultar `VisualProvisorio`.
4. Pode criar mais conjuntos `Node2D` sob `Artes`, adicionar outros `Sprite2D` e ajustar posição, rotação e escala individualmente.
5. Ajuste `Colisao_01 (CollisionPolygon2D)` diretamente na raiz da cena usando a ferramenta de editar pontos. Para polígonos adicionais, crie novos `CollisionPolygon2D` **diretamente filhos** da plataforma, com **Build Mode = Solids**.
6. `Colisao_02_Opcional` vem desativada. Ative e desenhe seus pontos se quiser uma colisão extra.
7. O detector `SensorPouso/ZonaSensor` **também é poligonal**: adapte sua cobertura ao formato da arte, em especial sobre a superfície onde a personagem chega. Sem um sensor cobrindo a aproximação, flexível, temporária e quebrável não detectarão pousos.

**Importante:** cada instância mantém textura, polígonos, posições e escala próprios. Não altere a cena original se a mudança for específica de uma instância.

## Comportamentos
- **Fixa**: chão com colisões poligonais.
- **Móvel**: `deslocamento`, `duracao`, `iniciar_automaticamente` e `ir_e_voltar`; métodos públicos `ativar()` e `retornar()`.
- **Flexível**: afunda e retorna, com intensidade relacionada à velocidade vertical do pouso. Não deforma a malha da arte: move o corpo com todas as peças.
- **Temporária**: avisa por transparência, desaparece e reaparece após verificar sobreposição com a personagem.
- **Quebrável**: treme a arte, desliga colisões e reconstrói após checar se pode aparecer com segurança.

## Gatilhos
Instancie `GatilhoPlataforma.tscn`, selecione pelo Inspetor o caminho para a plataforma móvel (propriedade `plataforma`) e ajuste `acao` para `ATIVAR` ou `RETORNAR`. Não é preciso mudar a lógica da Ophelia.

## Camadas de colisão
As cenas novas estão com `collision_layer = 1`. Confirme que a máscara de colisão da Ophelia inclui essa camada. Os sensores reconhecem corpos nas camadas 1 e 2, por padrão (`mascara_personagem = 3`).

## Segurança e versão
O código é escrito para Godot 4.x, usando APIs presentes em Godot 4.7.1. Não altera Ophelia, Assets, níveis, portais, céu nem sistema antigo.
Verificação feita por análise estática dos caminhos, cenas, recursos e ZIP; o executável Godot não estava disponível neste ambiente, portanto **a execução dentro do editor não foi validada**.

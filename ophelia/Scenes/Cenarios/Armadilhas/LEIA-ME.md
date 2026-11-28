# Armadilhas - Ophelia

Foram adicionadas duas novas cenas em `Scenes/Cenarios/Armadilhas/`:

- `Espinhos/ArmadilhaPlataformaEspinhos.tscn`
- `Flechas/ArmadilhaPlataformaFlechas.tscn`

## 1) ArmadilhaPlataformaEspinhos

Pensada para a arte em que a plataforma parece normal e, quando Ophelia pisa, os espinhos sobem.

### Estrutura visual
- `Artes/Plataforma` = sprite da base.
- `Artes/EspinhosPivot/EspinhosRecolhidos` = textura dos espinhos desligados.
- `Artes/EspinhosPivot/EspinhosAtivos` = textura dos espinhos ativos.

### Colisões
- `ColisaoPlataforma_01` e `ColisaoPlataforma_02` = colisões físicas da plataforma.
- `SensorAtivacao/CollisionShape2D` = sensor que detecta quando o jogador pisa.
- `AreaDano/CollisionShape2D` = área que machuca quando os espinhos estão levantados.

Você pode editar os `CollisionPolygon2D` da plataforma livremente.

## 2) ArmadilhaPlataformaFlechas

Pensada para a arte em que o jogador passa por baixo e uma flecha é disparada para baixo.

### Estrutura visual
- `Artes/PlataformaSuperior`
- `Artes/PlataformaInferior`
- `Artes/OrnamentoSuperior`
- `Artes/OrnamentoInferior`
- `Recursos/FlechaModelo` = sprite da flecha usada pelo disparo.

### Sensor e disparo
- `SensorInferior/CollisionShape2D` = sensor abaixo da armadilha.
- `PontosDisparo` = três marcadores prontos. Pode mover, duplicar ou apagar.

### Colisões
- `ColisaoSuperior` e `ColisaoInferior` = colisões físicas da estrutura.

## Ajustes importantes

### Espinhos
No inspetor do nó raiz:
- `atraso_ativacao`
- `tempo_subida`
- `tempo_ativo`
- `tempo_descida`
- `dano`
- `intervalo_dano`
- `deslocamento_espinhos_recolhidos`
- `deslocamento_espinhos_ativos`

### Flechas
No inspetor do nó raiz:
- `quantidade_flechas`
- `intervalo_disparos`
- `tempo_recarga`
- `velocidade_flecha`
- `alcance_flecha`
- `dano`

## Observações
- As plataformas usam `CollisionPolygon2D` para a parte física principal, como você pediu.
- As artes são totalmente trocáveis.
- Se quiser mais variações, basta duplicar a cena e trocar arte/colisão.


## Correção da pressão (26/11/2026)

O sensor dos espinhos agora detecta camadas físicas 1 e 2 (máscara `3`).
É obrigatório que a cena da Ophelia esteja na camada 2, conforme o projeto.
O script monitora também os corpos já sobre o sensor.
O sensor pode ser reposicionado na instância sem modificar os sprites ou colisões da plataforma.
Se o sensor não alcançar o corpo de Ophelia quando ela está apoiada, ajuste
`SensorAtivacao/CollisionShape2D` para interceptar os pés.

Corrigido também o momento de atribuir a textura da flecha: após `add_child`.


## Revisão das suas modificações (25/11)

Este pacote foi feito diretamente sobre `Armadilhas(1).zip`. Foram preservados:
- Espinhos: Frame 80.svg e Frame 81.svg, escala 0.5, posição da arte ativa, colisão poligonal, dimensões da área de dano e dimensões do sensor.
- Flechas: Frame 82.svg, Frame 84.svg e Frame 83.svg, posições, escalas, z-index, polígono, pontos de disparo e tamanho do sensor (230 x 752).

**Correções de funcionamento:**
- O sensor inferior agora reconhece a camada 2 de Ophelia (máscara 3). Antes detectava só a camada 1.
- O disparo também funciona se a personagem permanecer na área quando termina a recarga.
- A textura atribuída em `Recursos/FlechaModelo` é aplicada à flecha criada.
- O disparo não depende de quantidade exata de marcadores; distribui pelas marcações disponíveis.
- O sensor de pressão dos espinhos foi deslocado para a região **acima** da colisão da plataforma, sem alterar seu tamanho nem o polígono editado.

**Instalação:** coloque `Armadilhas` em `res://Scenes/Cenarios/`, substituindo a pasta existente. **Não extraia a pasta na raiz sem preservar esse caminho.**

**Teste:** execute um nível com Ophelia, caminhe abaixo da armadilha de flechas e pressione a plataforma dos espinhos. Se quiser enxergar os sensores, use Debug > Visible Collision Shapes. Os arquivos de arte referenciados precisam continuar em `res://Assets/Caixa/`.

Não foi possível executar Godot neste ambiente: revisão estática.

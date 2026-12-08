# Raios do Verão — curva suave e origem

- A onda começa com a origem capturada no mundo a partir de `Posicao Sol` no enquadramento atual. Em cada aparição, o ponto de emissão é fixo no **mundo**; ao mover a câmera, esse ponto pode sair do centro da tela. É intencional para a Ophelia atravessar os raios.
- A origem visual (shader) e a origem usada no cálculo do dano compartilham `_sol_tela`, calculado a partir de `_ponto_sol_mundo` durante a onda.
- O brilho faz uma única curva: entrada suave até 100% (`Entrada Suave`); breve pulsação no máximo **sem ultrapassá-lo** (`Duracao Pulso Dano` / `Oscilacao Pulso`); saída suave contínua a partir daí até 0% (o tempo restante da onda). `Duracao Minima/Maxima` determina o total; `Saida Suave` garante o tempo minimo reservado a saida.
- O dano começa ao atingir o máximo, permanece ligado durante o pulso e toda a saída, e só termina quando `_idade >= _duracao`. A geometria da colisão não depende da opacidade.
- Objetos azuis/vermelhos e alças mostrados no editor são gizmos dos nós de cena/colisão, não são elementos gerados pelo shader dessa armadilha (que contém apenas um `ColorRect`). Você pode ocultar as sobreposições do editor no menu **Visualizar** do editor 2D; isso não muda a jogabilidade.

Arquivos alterados: `RaiosHolograficosTela.gd`, `RaiosHolograficosTela.gdshader` e este texto. Não modificamos outros nós e armadilhas.

shader_type canvas_item;
// Raios holográficos verticais do Verão.
// Mantém a mesma linguagem visual, mas usa colunas verticais
// fixas no mundo, distribuídas pela largura do mapa.

uniform vec2 viewport_world_min = vec2(0.0);
uniform vec2 viewport_world_size = vec2(1920.0, 1080.0);
uniform vec2 topo_centro_mundo = vec2(10000.0, -14000.0);
uniform float largura_mapa = 20000.0;
uniform float altura_mapa = 14000.0;
uniform float quantidade = 48.0;
uniform float largura_extra = 1.65;
uniform float escala_largura_pixels = 900.0;
uniform float intensidade = 2.5;
uniform float raios_intensidade = 1.25;
uniform float visibilidade_onda = 0.0;
uniform float pulso_largura = 1.0;
uniform float pulso_luz = 0.0;
uniform float tempo_animacao = 0.0;
uniform float velocidade = 0.35;
uniform vec4 cor_nucleo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 cor_halo : source_color = vec4(0.996, 0.831, 0.541, 1.0);
uniform vec4 cor_borda : source_color = vec4(0.996, 0.651, 0.400, 1.0);

uniform float raio_ativo[96];
uniform float raio_forca[96];
uniform float raio_largura[96];
uniform float raio_comprimento[96];
uniform float raio_tinta[96];
uniform float raio_x[96];
uniform float raio_inicio_y[96];

void fragment() {
	vec2 world = viewport_world_min + UV * viewport_world_size;
	float luz_total = 0.0;
	vec3 cor_total = vec3(0.0);
	float topo_y = topo_centro_mundo.y;
	float base_x = topo_centro_mundo.x;
	int total = int(clamp(quantidade, 1.0, 96.0));

	for (int i = 0; i < 96; i++) {
		if (i >= total) { break; }
		if (raio_ativo[i] < 0.5) { continue; }
		float x_raio = base_x + raio_x[i];
		float meia_largura = raio_largura[i] * largura_extra * escala_largura_pixels * 0.5 * pulso_largura;
		float dx = abs(world.x - x_raio);
		// Mesmo feixe dourado/branco da versão anterior, mas com três camadas:
		// halo largo, corpo iluminado e núcleo estreito.
		// Intensidade visual evolui de 0 a 100% durante toda a entrada.
		float halo = 1.0 - smoothstep(meia_largura * 0.18, max(meia_largura * 1.6, 0.001), dx);
		float corpo = 1.0 - smoothstep(0.0, max(meia_largura, 0.001), dx);
		float nucleo = 1.0 - smoothstep(0.0, max(meia_largura * 0.16, 0.001), dx);
		float y_local = world.y - (topo_y + raio_inicio_y[i] * altura_mapa);
		float comprimento = raio_comprimento[i] * altura_mapa;
		float alcance = smoothstep(0.0, 55.0, y_local) * (1.0 - smoothstep(comprimento * 0.82, comprimento, y_local));
		float mascara = alcance * step(0.0, y_local);
		// O aviso começa suave; o brilho NÃO pisca durante a entrada.
		float amplitude = clamp(raio_forca[i] * raios_intensidade * intensidade * 0.3, 0.0, 1.0);
		float alpha_halo = halo * 0.25;
		float alpha_corpo = corpo * 0.62;
		float alpha_nucleo = nucleo * 0.13;
		float luminosidade = clamp((alpha_halo + alpha_corpo + alpha_nucleo) * amplitude, 0.0, 1.0);
		float reforco_pulso = pulso_luz * (halo * 0.3 + nucleo * 0.7);
		float alpha_raio = (luminosidade + reforco_pulso) * mascara;
		vec3 tinta = mix(cor_nucleo.rgb, mix(cor_borda.rgb, cor_halo.rgb, raio_tinta[i]), 0.55);
		vec3 cor_raio = mix(tinta, cor_nucleo.rgb, nucleo * 0.48 + pulso_luz * 0.7);
		cor_total += cor_raio * alpha_raio;
		luz_total = max(luz_total, alpha_raio);
	}

	if (luz_total <= 0.0001) {
		COLOR = vec4(0.0);
	} else {
		vec3 cor_norm = cor_total / max(max(cor_total.r, max(cor_total.g, cor_total.b)), 0.001);
		// Fade aplicado NO FIM: nunca satura antecipadamente.
		float alpha = clamp(luz_total, 0.0, 1.0) * clamp(visibilidade_onda, 0.0, 1.0);
		COLOR = vec4(cor_norm, alpha);
	}
}

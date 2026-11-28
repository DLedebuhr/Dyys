shader_type canvas_item;
// LUZ PRINCIPAL DIFUSA: não é um disco. É um brilho espalhado (bloom) em camadas: halo rosa/lilás muito largo,
// halo dourado médio e um núcleo perolado discreto, mais raios finos e elegantes que irradiam e se dissolvem.

uniform vec2 luz_uv = vec2(0.5, 0.40);
uniform float tamanho : hint_range(0.1, 3.0) = 0.9;        // fração da altura da tela
uniform float difusao : hint_range(0.1, 2.0) = 0.65;
uniform float intensidade : hint_range(0.0, 2.0) = 0.9;
uniform float nucleo_visivel : hint_range(0.0, 1.0) = 0.25;
uniform vec4 cor_nucleo : source_color = vec4(1.000, 1.000, 1.000, 1.0);   // FFFFFF
uniform vec4 cor_halo : source_color = vec4(0.996, 0.831, 0.541, 1.0);   // FED48A
uniform vec4 cor_borda : source_color = vec4(0.996, 0.651, 0.400, 1.0);   // FEA666
uniform float raios_intensidade : hint_range(0.0, 1.0) = 0.35;
uniform float raios_quantidade = 48.0;
uniform float raios_alcance : hint_range(0.2, 3.0) = 1.4;
uniform float pulsacao : hint_range(0.0, 0.2) = 0.03;
uniform float velocidade : hint_range(0.0, 2.0) = 0.35;

float hash11(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d2 = (UV - luz_uv) * vec2(aspecto, 1.0);
	float d = length(d2);
	float vivo = 1.0 + pulsacao * sin(TIME * velocidade * 6.28318);
	float r = tamanho * difusao;

	// halos em camadas (gaussianas suaves). O núcleo é bem discreto: o sol fica dissolvido no brilho geral
	float borda = exp(-pow(d / (r * 0.8), 1.5));
	float halo = exp(-pow(d / (r * 0.6), 1.5));
	float nucleo = exp(-pow(d / (r * 0.17), 2.0));
	vec3 luz = cor_borda.rgb * borda * 0.18 + cor_halo.rgb * halo * 0.5 + cor_nucleo.rgb * nucleo * (0.15 + 0.6 * nucleo_visivel);

	// raios finos que se dissolvem com a distância
	float a = atan(d2.y, d2.x);
	float s = a / 6.28318 * raios_quantidade;
	float id = floor(s);
	float f = fract(s);
	float forca = hash11(id + 1.7);
	float largura = mix(0.015, 0.075, hash11(id + 9.3));
	float linha = 1.0 - smoothstep(0.0, largura, abs(f - 0.5));
	float anima = 0.65 + 0.35 * sin(TIME * velocidade * 2.0 + id * 1.9);
	float comprimento = mix(0.5, 1.0, hash11(id + 4.1)) * raios_alcance;
	float alcance = exp(-pow(d / (comprimento * 0.55), 1.4)) * (1.0 - exp(-d * 9.0));
	vec3 tinta = mix(cor_nucleo.rgb, mix(cor_borda.rgb, cor_halo.rgb, hash11(id + 2.2)), 0.55);
	luz += tinta * linha * step(0.25, forca) * forca * anima * alcance * raios_intensidade;

	// mistura (não soma): a luz tinge e clareia o fundo sem queimar; teto de opacidade evita "bola branca"
	luz *= intensidade * vivo;
	float vigor = max(max(luz.r, luz.g), luz.b);
	COLOR = vec4(luz / max(vigor, 0.001), clamp(vigor, 0.0, 0.8));
}

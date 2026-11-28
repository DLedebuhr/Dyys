shader_type canvas_item;
// Céu de verão em faixas largas e marcadas (estilo pintura vetorial). Renderizado em tela cheia.
// Cada cor c0..c6 é o CENTRO de uma faixa (posição p0..p6, de 0 = topo a 1 = base da tela).
// As fronteiras ficam no meio entre faixas vizinhas e se fundem suavemente; cada fronteira ondula de
// um jeito próprio (como nas camadas de cor da referência). "contraste" mistura entre o degradê
// linear (0) e as faixas marcadas (1).

uniform vec4 c0 : source_color = vec4(0.639, 0.188, 0.475, 1.0);   // A33079
uniform vec4 c1 : source_color = vec4(0.678, 0.125, 0.384, 1.0);   // AD2062
uniform vec4 c2 : source_color = vec4(0.827, 0.302, 0.549, 1.0);   // D34D8C
uniform vec4 c3 : source_color = vec4(0.980, 0.475, 0.349, 1.0);   // FA7959
uniform vec4 c4 : source_color = vec4(0.988, 0.592, 0.231, 1.0);   // FC973B
uniform vec4 c5 : source_color = vec4(1.000, 0.776, 0.380, 1.0);   // FFC661
uniform vec4 c6 : source_color = vec4(0.996, 0.831, 0.541, 1.0);   // FED48A
uniform float p0 = 0.0;
uniform float p1 = 0.14;
uniform float p2 = 0.29;
uniform float p3 = 0.45;
uniform float p4 = 0.60;
uniform float p5 = 0.74;
uniform float p6 = 0.88;

uniform float contraste : hint_range(0.0, 1.0) = 0.75;
uniform float transicao : hint_range(0.002, 0.2) = 0.035;       // metade da largura da fusão, em fração da tela
uniform float saturacao : hint_range(0.0, 2.0) = 1.0;
uniform float luminosidade : hint_range(0.3, 1.6) = 1.0;

uniform bool ondulacao_ativa = true;
uniform float onda_amplitude : hint_range(0.0, 0.08) = 0.012;
uniform float onda_frequencia : hint_range(0.1, 6.0) = 1.6;
uniform float onda_velocidade : hint_range(0.0, 0.5) = 0.05;

uniform vec2 sol_uv = vec2(0.5, 0.42);
uniform float sol_brilho : hint_range(0.0, 1.0) = 0.28;
uniform float sol_raio_brilho : hint_range(0.05, 2.0) = 0.55;
uniform vec4 sol_cor_brilho : source_color = vec4(1.0, 0.78, 0.40, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float onda(float x, float k) {
	float f = onda_frequencia * 6.28318;
	float t = TIME * onda_velocidade * 6.28318;
	return onda_amplitude * (0.6 * sin(x * f + k * 1.7 + t) + 0.4 * sin(x * f * 1.9 - k * 2.9 + t * 0.7));
}

vec3 faixa_linear(float y) {
	vec3 c = c0.rgb;
	c = mix(c, c1.rgb, clamp((y - p0) / max(p1 - p0, 0.0001), 0.0, 1.0));
	c = mix(c, c2.rgb, clamp((y - p1) / max(p2 - p1, 0.0001), 0.0, 1.0));
	c = mix(c, c3.rgb, clamp((y - p2) / max(p3 - p2, 0.0001), 0.0, 1.0));
	c = mix(c, c4.rgb, clamp((y - p3) / max(p4 - p3, 0.0001), 0.0, 1.0));
	c = mix(c, c5.rgb, clamp((y - p4) / max(p5 - p4, 0.0001), 0.0, 1.0));
	c = mix(c, c6.rgb, clamp((y - p5) / max(p6 - p5, 0.0001), 0.0, 1.0));
	return c;
}

vec3 faixa_marcada(float y, float x) {
	float w = transicao;
	float o = ondulacao_ativa ? 1.0 : 0.0;
	vec3 c = c0.rgb;
	c = mix(c, c1.rgb, smoothstep(0.5 * (p0 + p1) - w, 0.5 * (p0 + p1) + w, y + o * onda(x, 1.0)));
	c = mix(c, c2.rgb, smoothstep(0.5 * (p1 + p2) - w, 0.5 * (p1 + p2) + w, y + o * onda(x, 2.0)));
	c = mix(c, c3.rgb, smoothstep(0.5 * (p2 + p3) - w, 0.5 * (p2 + p3) + w, y + o * onda(x, 3.0)));
	c = mix(c, c4.rgb, smoothstep(0.5 * (p3 + p4) - w, 0.5 * (p3 + p4) + w, y + o * onda(x, 4.0)));
	c = mix(c, c5.rgb, smoothstep(0.5 * (p4 + p5) - w, 0.5 * (p4 + p5) + w, y + o * onda(x, 5.0)));
	c = mix(c, c6.rgb, smoothstep(0.5 * (p5 + p6) - w, 0.5 * (p5 + p6) + w, y + o * onda(x, 6.0)));
	return c;
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV;
	vec3 cor = mix(faixa_linear(uv.y), faixa_marcada(uv.y, uv.x * aspecto), contraste);

	// iluminação sutil ao redor do sol (composição "screen": nunca estoura a tela inteira)
	float d = length((uv - sol_uv) * vec2(aspecto, 1.0));
	float g = sol_brilho * exp(-pow(d / sol_raio_brilho, 1.7) * 2.2);
	cor = 1.0 - (1.0 - cor) * (1.0 - sol_cor_brilho.rgb * g);

	float lum = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(lum), cor, saturacao) * luminosidade;

	// micro-dither para evitar banding digital nas áreas suaves
	cor += (hash21(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(clamp(cor, 0.0, 1.0), 1.0);
}

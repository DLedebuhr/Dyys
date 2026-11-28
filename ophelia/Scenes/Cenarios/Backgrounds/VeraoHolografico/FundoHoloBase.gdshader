shader_type canvas_item;
// BASE: degradê vertical suave roxo rosado -> malva -> rosa -> coral -> laranja -> amarelo suave (somente a paleta do Ophelia), com ondulação lenta
// e grandes "pinceladas" de cor diagonais (estilo pintura) em rosa e dourado. Sem faixas duras.

uniform vec4 c0 : source_color = vec4(0.639, 0.188, 0.475, 1.0);   // A33079
uniform vec4 c1 : source_color = vec4(0.725, 0.302, 0.573, 1.0);   // B94D92
uniform vec4 c2 : source_color = vec4(0.827, 0.302, 0.549, 1.0);   // D34D8C
uniform vec4 c3 : source_color = vec4(0.980, 0.475, 0.349, 1.0);   // FA7959
uniform vec4 c4 : source_color = vec4(0.988, 0.592, 0.231, 1.0);   // FC973B
uniform vec4 c5 : source_color = vec4(0.996, 0.831, 0.541, 1.0);   // FED48A
uniform float p0 = 0.0;
uniform float p1 = 0.30;
uniform float p2 = 0.52;
uniform float p3 = 0.67;
uniform float p4 = 0.82;
uniform float p5 = 0.97;
uniform float suavidade : hint_range(0.0, 1.0) = 0.7;
uniform float ondulacao : hint_range(0.0, 0.1) = 0.02;
uniform float velocidade : hint_range(0.0, 1.0) = 0.05;
uniform float pinceladas : hint_range(0.0, 1.0) = 0.55;
uniform vec4 cor_pincelada_a : source_color = vec4(0.827, 0.302, 0.549, 1.0);   // D34D8C
uniform vec4 cor_pincelada_b : source_color = vec4(1.000, 0.776, 0.380, 1.0);   // FFC661
uniform float luminosidade : hint_range(0.5, 1.5) = 1.0;
uniform float saturacao : hint_range(0.0, 1.5) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.02 + 9.1;
		a *= 0.5;
	}
	return v;
}

float passo(float y, float a, float b) {
	float t = clamp((y - a) / max(b - a, 0.0001), 0.0, 1.0);
	return mix(t, t * t * (3.0 - 2.0 * t), suavidade);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV;
	float t = TIME * velocidade;
	float y = uv.y + ondulacao * (0.6 * sin(uv.x * aspecto * 3.2 + t * 6.0) + 0.4 * sin(uv.x * aspecto * 7.1 - t * 4.0));

	vec3 cor = c0.rgb;
	cor = mix(cor, c1.rgb, passo(y, p0, p1));
	cor = mix(cor, c2.rgb, passo(y, p1, p2));
	cor = mix(cor, c3.rgb, passo(y, p2, p3));
	cor = mix(cor, c4.rgb, passo(y, p3, p4));
	cor = mix(cor, c5.rgb, passo(y, p4, p5));

	// pinceladas diagonais enormes e suaves
	vec2 q = vec2(uv.x * aspecto, uv.y);
	float ang = -0.38;
	vec2 r = vec2(q.x * cos(ang) - q.y * sin(ang), q.x * sin(ang) + q.y * cos(ang));
	float n1 = fbm(vec2(r.x * 0.7 + t * 0.6, r.y * 4.5));
	float n2 = fbm(vec2(r.x * 0.5 - t * 0.4 + 7.0, r.y * 6.0 + 3.0));
	cor = mix(cor, cor_pincelada_a.rgb, smoothstep(0.48, 0.78, n1) * pinceladas * 0.45);
	cor = mix(cor, cor_pincelada_b.rgb, smoothstep(0.52, 0.8, n2) * pinceladas * 0.38);

	float lum = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(lum), cor, saturacao) * luminosidade;
	cor += (hash21(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(clamp(cor, 0.0, 1.0), 1.0);
}

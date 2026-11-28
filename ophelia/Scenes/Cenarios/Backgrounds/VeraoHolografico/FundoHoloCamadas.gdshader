shader_type canvas_item;
// CAMADAS HOLOGRÁFICAS: faixas diagonais translúcidas e iridescentes (como película de vidro refletindo luz),
// com gradiente de cor ao longo de cada faixa, bordas finas e brilhantes e manchas que surgem e somem devagar.

uniform float intensidade : hint_range(0.0, 2.0) = 0.55;
uniform int camadas : hint_range(1, 4) = 3;
uniform float angulo_graus = -28.0;
uniform float largura : hint_range(0.05, 1.0) = 0.22;
uniform float arco_iris : hint_range(0.0, 1.0) = 0.45;
uniform float velocidade : hint_range(0.0, 0.3) = 0.02;
uniform float brilho_bordas : hint_range(0.0, 2.0) = 0.6;
uniform float cobertura : hint_range(0.0, 1.0) = 0.55;
uniform vec4 ca : source_color = vec4(0.827, 0.302, 0.549, 1.0);   // D34D8C
uniform vec4 cb : source_color = vec4(0.725, 0.302, 0.573, 1.0);   // B94D92
uniform vec4 cc : source_color = vec4(1.000, 0.776, 0.380, 1.0);   // FFC661
uniform vec4 cd : source_color = vec4(0.988, 0.592, 0.231, 1.0);   // FC973B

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
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + 5.7;
		a *= 0.5;
	}
	return v;
}

vec3 paleta(float t) {
	float u = fract(t) * 4.0;
	vec3 r;
	if (u < 1.0) { r = mix(ca.rgb, cb.rgb, smoothstep(0.0, 1.0, u)); }
	else if (u < 2.0) { r = mix(cb.rgb, cc.rgb, smoothstep(0.0, 1.0, u - 1.0)); }
	else if (u < 3.0) { r = mix(cc.rgb, cd.rgb, smoothstep(0.0, 1.0, u - 2.0)); }
	else { r = mix(cd.rgb, ca.rgb, smoothstep(0.0, 1.0, u - 3.0)); }
	return r;
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = vec2(UV.x * aspecto, UV.y);
	float t = TIME * velocidade;
	vec3 total = vec3(0.0);

	for (int k = 0; k < 4; k++) {
		if (k >= camadas) { break; }
		float fk = float(k);
		float ang = radians(angulo_graus) + fk * 0.23 - 0.1;
		vec2 n = vec2(cos(ang + 1.5708), sin(ang + 1.5708));
		float freq = mix(1.1, 0.55, largura) * (1.0 + fk * 0.35);
		float s = dot(p, n) * freq + t * (1.0 + fk * 0.4) + fk * 0.37;
		float v = fract(s);
		float corpo = smoothstep(0.0, 0.5, v) * smoothstep(1.0, 0.5, v);
		corpo = pow(corpo, 1.6);
		// linhas finas e brilhantes nas bordas da faixa
		float borda = exp(-pow((v - 0.22) / 0.018, 2.0)) + 0.6 * exp(-pow((v - 0.74) / 0.012, 2.0));
		// manchas: a película só aparece em algumas regiões
		float mancha = smoothstep(1.0 - cobertura * 0.75 - 0.15, 1.0 - cobertura * 0.75 + 0.2, fbm(p * vec2(1.3, 0.9) + vec2(fk * 3.1, t * 0.8)));
		vec3 irid = mix(vec3(1.0, 0.97, 0.95), paleta(v * 0.9 + fk * 0.21 + t * 0.4 + dot(p, vec2(0.15, 0.1))), 0.35 + 0.65 * arco_iris);
		total += irid * (corpo * 0.55 + borda * brilho_bordas) * mancha * (1.0 - fk * 0.18);
	}

	total *= intensidade * 0.85;
	float forca = max(max(total.r, total.g), total.b);
	COLOR = vec4(total / max(forca, 0.001), clamp(forca, 0.0, 0.7));
}

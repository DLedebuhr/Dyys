shader_type canvas_item;
// CÉU DE OUTONO: degradê vertical suave de até 4 cores + luz difusa integrada ao gradiente.
// Sem disco de sol, sem raios, sem pulsação, sem holografia, sem aberração cromática e sem faixas duras.
// As cores vêm de FundoOutono.gd (duas paletas extraídas das referências).

uniform vec4 c0 : source_color = vec4(0.969, 0.490, 0.294, 1.0);   // F77D4B
uniform vec4 c1 : source_color = vec4(1.000, 0.710, 0.392, 1.0);   // FFB564
uniform vec4 c2 : source_color = vec4(1.000, 0.820, 0.616, 1.0);   // FFD19D
uniform vec4 c3 : source_color = vec4(1.000, 0.820, 0.616, 1.0);   // FFD19D
uniform float p0 = 0.0;
uniform float p1 = 0.42;
uniform float p2 = 0.80;
uniform float p3 = 1.0;
uniform float suavidade : hint_range(0.0, 1.0) = 0.85;

uniform vec2 luz_uv = vec2(0.42, 0.4);
uniform float luz_tamanho : hint_range(0.1, 3.0) = 0.9;       // fração da altura da tela
uniform float luz_difusao : hint_range(0.1, 2.0) = 0.75;
uniform float luz_intensidade : hint_range(0.0, 1.5) = 0.9;
uniform vec4 cor_luz : source_color = vec4(1.000, 0.910, 0.808, 1.0);   // FFE8CE

uniform float nevoa : hint_range(0.0, 1.0) = 0.3;
uniform float vinheta : hint_range(0.0, 0.5) = 0.12;
uniform float pinceladas : hint_range(0.0, 1.0) = 0.3;
uniform float velocidade : hint_range(0.0, 0.3) = 0.02;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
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
	float t = TIME * velocidade;
	vec3 cor = c0.rgb;
	cor = mix(cor, c1.rgb, passo(UV.y, p0, p1));
	cor = mix(cor, c2.rgb, passo(UV.y, p1, p2));
	cor = mix(cor, c3.rgb, passo(UV.y, p2, p3));

	// textura pictórica muito sutil (variação de luminosidade, sem mudar o matiz)
	vec2 q = vec2(UV.x * aspecto, UV.y);
	float n = fbm(vec2(q.x * 0.9 + t, q.y * 3.2));
	cor *= 1.0 + (n - 0.5) * pinceladas * 0.10;

	// luz difusa: gaussiana larga + halo ainda mais largo e fraco; sem núcleo, sem borda
	vec2 d2 = (UV - luz_uv) * vec2(aspecto, 1.0);
	float d = length(d2);
	float r = luz_tamanho * luz_difusao;
	float brilho = exp(-pow(d / (r * 0.7), 1.6));
	float halo = exp(-pow(d / (r * 1.7), 1.3));
	float forca = clamp(brilho * 0.55 + halo * 0.18, 0.0, 1.0) * luz_intensidade * 0.6;
	cor = mix(cor, cor_luz.rgb, clamp(forca, 0.0, 0.7));

	// névoa baixa (profundidade) e vinheta muito leve; sem bordas nem faixas
	cor = mix(cor, cor_luz.rgb, smoothstep(0.62, 1.0, UV.y) * nevoa * 0.5);
	float canto = length((UV - vec2(0.5)) * vec2(1.0, 0.9));
	cor *= 1.0 - vinheta * smoothstep(0.35, 0.85, canto);

	cor += (hash21(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(clamp(cor, 0.0, 1.0), 1.0);
}

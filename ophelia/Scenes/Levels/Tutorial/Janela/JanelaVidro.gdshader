shader_type canvas_item;
// Vidro luminoso da janela: é a "luz lá fora" que aparece atrás da arte da janela (a arte tem fundo
// transparente). Formato: retângulo com arco semicircular no topo. Tudo procedural e animado devagar.
// Coordenadas: p em pixels, origem no canto superior esquerdo da ABERTURA do vidro.

uniform float largura = 300.0;
uniform float altura = 650.0;
uniform float margem = 120.0;            // folga ao redor para o brilho externo
uniform sampler2D paleta : repeat_enable, filter_linear;
uniform float intensidade : hint_range(0.0, 2.0) = 1.0;
uniform float saturacao : hint_range(0.0, 1.0) = 0.55;
uniform float velocidade = 1.0;
uniform float escala_ruido = 2.2;
uniform float brilho_externo : hint_range(0.0, 1.0) = 0.35;
uniform float raio_brilho = 70.0;

// Divisórias de teste (desligue quando a sua arte estiver no lugar)
uniform bool desenhar_divisorias = true;
uniform int colunas = 4;
uniform float espessura_barra = 6.0;
uniform vec2 linhas_horizontais = vec2(0.38, 0.70);
uniform bool leque = true;
uniform vec4 cor_barra : source_color = vec4(0.12, 0.12, 0.14, 1.0);

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + 11.7;
		a *= 0.5;
	}
	return v;
}

// Distância assinada da abertura (negativa dentro)
float sdf_janela(vec2 p) {
	float r = largura * 0.5;
	vec2 c = vec2(r, r);
	if (p.y < r) {
		return length(p - c) - r;
	}
	float dx = abs(p.x - r) - r;
	float dy = p.y - altura;
	return max(dx, dy);
}

void fragment() {
	vec2 p = lp - vec2(margem);
	float d = sdf_janela(p);
	vec2 uv = p / vec2(largura, altura);
	float t = TIME * velocidade;

	// cor do vidro: manchas suaves que derivam devagar, tingidas pela paleta
	float n1 = fbm(uv * escala_ruido + vec2(t * 0.045, t * 0.03));
	float n2 = fbm(uv * escala_ruido * 1.8 + vec2(-t * 0.035, t * 0.05) + 7.3);
	float k = fract(n1 * 1.1 + n2 * 0.5 + uv.y * 0.25);
	vec3 tinta = texture(paleta, vec2(k, 0.0)).rgb;
	vec3 cor = mix(vec3(1.0), tinta, saturacao);
	float lum = 0.62 + 0.28 * n2 + 0.2 * (1.0 - uv.y);    // mais claro no alto
	cor *= lum * intensidade;

	if (d < 0.0) {
		float borda = smoothstep(0.0, -10.0, d);
		cor = mix(cor * 1.15, cor, borda);                // leve realce na borda interna
		// divisórias de teste
		if (desenhar_divisorias) {
			float meia = espessura_barra * 0.5;
			float bar = 0.0;
			for (int i = 1; i < 12; i++) {
				if (i >= colunas) { break; }
				bar = max(bar, 1.0 - smoothstep(meia - 0.7, meia + 0.7, abs(p.x - largura * float(i) / float(colunas))));
			}
			bar = max(bar, 1.0 - smoothstep(meia - 0.7, meia + 0.7, abs(p.y - altura * linhas_horizontais.x)));
			bar = max(bar, 1.0 - smoothstep(meia - 0.7, meia + 0.7, abs(p.y - altura * linhas_horizontais.y)));
			if (leque && p.y < largura * 0.5) {
				vec2 q = p - vec2(largura * 0.5, largura * 0.5);
				float ang = atan(q.x, -q.y);                    // 0 = para cima
				float passo = 3.14159265 / 6.0;
				float da = abs(mod(ang + passo * 0.5, passo) - passo * 0.5) * length(q);
				bar = max(bar, 1.0 - smoothstep(meia * 0.5 - 0.7, meia * 0.5 + 0.7, da));
			}
			cor = mix(cor, cor_barra.rgb, bar * cor_barra.a);
		}
		COLOR = vec4(cor, 1.0);
	} else {
		// brilho que escapa para fora da abertura
		// some por completo antes da borda do retângulo (sem "caixa" visível)
		vec2 tam = vec2(largura, altura) + vec2(margem * 2.0);
		float dist_borda = min(min(lp.x, tam.x - lp.x), min(lp.y, tam.y - lp.y));
		float fade = smoothstep(0.0, margem * 0.8, dist_borda);
		float g = exp(-d / raio_brilho) * brilho_externo * intensidade * fade * fade;
		COLOR = vec4(mix(vec3(1.0), tinta, saturacao * 0.6), g);
	}
}

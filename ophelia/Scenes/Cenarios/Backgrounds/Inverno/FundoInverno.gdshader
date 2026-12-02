shader_type canvas_item;
// Céu de INVERNO À NOITE: degradê de até 4 cores, estrelas discretas, aurora boreal e
// uma estrela principal grande com raios delicados. A aurora continua ondulando, mas foi
// reescrita para ficar integrada ao céu, sem a curvatura "indo para a frente da tela".
// A estrela principal substitui a lua antiga e recebe um brilho branco com leve toque
// prismático / vítreo inspirado nos brilhos do verão holográfico.

uniform vec4 c0 : source_color = vec4(0.07, 0.07, 0.13, 1.0);
uniform vec4 c1 : source_color = vec4(0.14, 0.15, 0.26, 1.0);
uniform vec4 c2 : source_color = vec4(0.21, 0.22, 0.38, 1.0);
uniform vec4 c3 : source_color = vec4(0.37, 0.38, 0.55, 1.0);
uniform float p0 = 0.0;
uniform float p1 = 0.4;
uniform float p2 = 0.72;
uniform float p3 = 1.0;
uniform float proporcao = 1.7778;

uniform vec4 a0 : source_color = vec4(0.67, 0.83, 0.78, 1.0);
uniform vec4 a1 : source_color = vec4(0.41, 0.69, 0.61, 1.0);
uniform vec4 a2 : source_color = vec4(0.31, 0.59, 0.51, 1.0);
uniform vec4 a3 : source_color = vec4(0.24, 0.46, 0.40, 1.0);
uniform vec4 a4 : source_color = vec4(0.17, 0.33, 0.28, 1.0);
uniform float aurora_intensidade : hint_range(0.0, 3.0) = 0.95;
uniform float aurora_altura : hint_range(0.1, 0.95) = 0.52;
uniform float aurora_alcance : hint_range(0.1, 1.0) = 0.65;
uniform float aurora_cortinas : hint_range(1.0, 4.0) = 3.0;
uniform float aurora_raios : hint_range(10.0, 200.0) = 80.0;
uniform float aurora_profundidade : hint_range(0.0, 0.8) = 0.34;
uniform float aurora_sentido : hint_range(-1.0, 1.0) = 1.0;
uniform float velocidade : hint_range(0.0, 2.0) = 0.5;

uniform float estrelas_densidade : hint_range(0.0, 1.0) = 0.5;
uniform float estrelas_brilho : hint_range(0.0, 2.0) = 1.0;
uniform float nevoa : hint_range(0.0, 1.0) = 0.35;
uniform float vinheta : hint_range(0.0, 1.0) = 0.25;
uniform float suavidade : hint_range(0.0, 1.0) = 0.85;

// Estrela principal (substitui a lua)
uniform float estrela_ativa : hint_range(0.0, 1.0) = 1.0;
uniform vec2 estrela_posicao = vec2(0.9, 0.18);
uniform float estrela_raio : hint_range(0.01, 0.3) = 0.085;
uniform float estrela_intensidade : hint_range(0.0, 3.0) = 1.15;
uniform float estrela_raios_intensidade : hint_range(0.0, 2.0) = 0.6;
uniform float estrela_raios_quantidade : hint_range(4.0, 64.0) = 18.0;
uniform float estrela_raios_alcance : hint_range(0.2, 4.0) = 1.35;
uniform float estrela_holografia : hint_range(0.0, 1.0) = 0.35;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453123);
}

vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453123);
}

float hash11(float p) {
	return fract(sin(p * 127.1) * 43758.5453123);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float valor = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		valor += amplitude * ruido(p);
		p = p * 2.02 + vec2(5.2, 1.3);
		amplitude *= 0.5;
	}
	return valor;
}

vec3 degrade(float t) {
	float s = mix(0.02, 0.5, suavidade);
	vec3 c = c0.rgb;
	c = mix(c, c1.rgb, smoothstep(p0, p1 + s * 0.3, t));
	c = mix(c, c2.rgb, smoothstep(p1, p2 + s * 0.3, t));
	c = mix(c, c3.rgb, smoothstep(p2, p3, t));
	return c;
}

vec3 rampa(float k) {
	vec3 c = a0.rgb;
	c = mix(c, a1.rgb, smoothstep(0.0, 0.18, k));
	c = mix(c, a2.rgb, smoothstep(0.12, 0.45, k));
	c = mix(c, a3.rgb, smoothstep(0.4, 0.75, k));
	c = mix(c, a4.rgb, smoothstep(0.7, 1.0, k));
	return c;
}

// Aurora mais "plana" no espaço: ela ondula e tem camadas, mas não se projeta para a frente.
vec3 aurora(vec2 uv, vec2 p, float t) {
	vec3 total = vec3(0.0);
	float n = max(aurora_cortinas, 1.0);
	float base_horizonte = aurora_altura;
	float altura_total = aurora_alcance * mix(0.45, 0.95, clamp(aurora_profundidade / 0.8, 0.0, 1.0));
	float deriva = aurora_sentido * 0.08;
	for (int i = 0; i < 4; i++) {
		if (float(i) >= aurora_cortinas) {
			break;
		}
		float fi = float(i);
		float camada = n <= 1.0 ? 0.0 : fi / (n - 1.0);
		float semente = 4.37 + fi * 13.17;
		float largura = mix(0.82, 1.14, camada);
		float x = p.x / largura + fi * 0.23;
		float fase = t * mix(0.07, 0.16, camada) + deriva * t + fi * 0.91;
		float onda_grande = sin(x * 1.1 + fase) * mix(0.035, 0.07, camada);
		float onda_media = sin(x * 2.3 - fase * 1.3 + fi * 0.7) * mix(0.014, 0.03, camada);
		float ruido_base = (fbm(vec2(x * 0.65 + semente, fi * 2.1 + t * 0.03)) - 0.5) * mix(0.01, 0.024, camada);
		float base = base_horizonte + mix(-0.05, 0.04, camada) + onda_grande + onda_media + ruido_base;
		float h = base - uv.y;
		float topo = altura_total * mix(0.55, 0.9, 1.0 - abs(camada - 0.5) * 1.2) * (0.88 + 0.16 * ruido(vec2(semente, t * 0.05)));
		float corpo = smoothstep(-0.015, 0.02, h) * (1.0 - smoothstep(0.0, topo, h));
		float afinamento = 1.0 - smoothstep(0.0, topo, h);
		float deform = sin(h * 8.0 + fase * 1.5) * 0.06 * (0.25 + 0.75 * afinamento);
		float col_x = x + deform;
		float envelope = smoothstep(0.16, 0.72, fbm(vec2(col_x * 0.45 + semente * 0.3, 5.0 + fi * 0.8)));
		float raios = ruido(vec2(col_x * aurora_raios * 0.055 + semente, h * 1.5 + t * 0.03));
		raios *= 0.55 + 0.45 * ruido(vec2(col_x * aurora_raios * 0.025 - semente * 1.7, 8.0 + fi));
		raios = smoothstep(0.18, 0.92, raios);
		float perto_da_base = exp(-max(h, 0.0) * 7.0);
		float camada_alpha = mix(0.32, 0.72, camada);
		float k = clamp(h / max(topo, 0.01), 0.0, 1.0);
		float vazamento = exp(-max(-h, 0.0) * 28.0) * smoothstep(-0.12, 0.0, h) * 0.08;
		float brilho = corpo * (0.4 + 0.7 * perto_da_base) * envelope * mix(0.5, 1.0, raios) * camada_alpha;
		total += rampa(k) * (brilho + vazamento);
	}
	float horizonte = exp(-pow((uv.y - base_horizonte) * 7.0, 2.0)) * 0.08;
	total += mix(a2.rgb, a1.rgb, 0.5) * horizonte * smoothstep(0.0, 1.0, 1.0 - abs(p.x) * 0.42);
	return total * aurora_intensidade;
}

float estrelas(vec2 p, float t) {
	float soma = 0.0;
	for (int camada = 0; camada < 2; camada++) {
		float escala = camada == 0 ? 70.0 : 26.0;
		float raio = camada == 0 ? 0.11 : 0.07;
		vec2 g = p * escala + vec2(float(camada) * 17.0);
		vec2 celula = floor(g);
		vec2 f = fract(g) - vec2(0.5);
		vec2 h = hash22(celula);
		float existe = step(1.0 - estrelas_densidade * (camada == 0 ? 0.22 : 0.06), hash21(celula + vec2(3.3)));
		vec2 desloc = (h - vec2(0.5)) * 0.6;
		float d = length(f - desloc);
		float r = raio * (0.6 + 0.8 * h.x);
		float nucleo = smoothstep(r, r * 0.25, d);
		float halo = camada == 1 ? exp(-d * d * 60.0) * 0.25 : 0.0;
		float cintila = 0.65 + 0.35 * sin(TIME * (0.8 + h.y * 2.4) + h.x * 30.0);
		soma += (nucleo + halo) * existe * cintila;
	}
	return soma;
}

float flare_line(vec2 q, vec2 dir, float half_len, float half_width, float soften) {
	float along = dot(q, dir);
	float perp = dot(q, vec2(-dir.y, dir.x));
	float core = exp(-abs(perp) / max(half_width, 0.0001));
	float ends = 1.0 - smoothstep(half_len * 0.65, half_len, abs(along));
	return core * pow(max(ends, 0.0), soften);
}

vec3 estrela_principal(vec2 p, float t) {
	vec2 centro = vec2((estrela_posicao.x - 0.5) * proporcao, estrela_posicao.y);
	vec2 q = p - centro;
	float raio = max(estrela_raio, 0.001);
	float d = length(q);
	float ang = atan(q.y, q.x);
	float pulso = 0.94 + 0.06 * sin(TIME * 1.05 + 1.2);

	float halo_amplo = exp(-d * d / (raio * raio * 38.0)) * 0.22;
	float halo_medio = exp(-d * d / (raio * raio * 12.0)) * 0.28;
	float halo_interno = exp(-d * d / (raio * raio * 2.6)) * 0.55;

	float diamante = max(1.0 - (abs(q.x) + abs(q.y)) / (raio * 0.62), 0.0);
	float nucleo = pow(diamante, 1.9) * 0.95 + halo_interno;

	float cruz = flare_line(q, normalize(vec2(1.0, 0.0)), raio * 4.8 * estrela_raios_alcance, raio * 0.034, 1.6);
	cruz += flare_line(q, normalize(vec2(0.0, 1.0)), raio * 6.8 * estrela_raios_alcance, raio * 0.03, 1.5) * 1.18;
	cruz += flare_line(q, normalize(vec2(1.0, 1.0)), raio * 3.1 * estrela_raios_alcance, raio * 0.04, 1.8) * 0.52;
	cruz += flare_line(q, normalize(vec2(1.0, -1.0)), raio * 3.1 * estrela_raios_alcance, raio * 0.04, 1.8) * 0.52;

	float finos = 0.0;
	for (int i = 0; i < 32; i++) {
		if (float(i) >= estrela_raios_quantidade) {
			break;
		}
		float id = float(i);
		float a = id / max(estrela_raios_quantidade, 1.0) * 6.2831853 + hash11(id + 2.7) * 0.25 + t * 0.015;
		vec2 dir = vec2(cos(a), sin(a));
		float comprimento = raio * estrela_raios_alcance * mix(3.5, 8.0, hash11(id + 6.13));
		float largura = raio * mix(0.010, 0.024, hash11(id + 8.41));
		float forca = smoothstep(0.25, 1.0, hash11(id + 4.91));
		finos += flare_line(q, dir, comprimento, largura, 1.8) * forca;
	}
	finos *= 0.11;

	float estrela_pequena = flare_line(q, normalize(vec2(1.0, 0.0)), raio * 0.95, raio * 0.012, 1.4);
	estrela_pequena += flare_line(q, normalize(vec2(0.0, 1.0)), raio * 1.15, raio * 0.012, 1.4);

	vec3 branco = vec3(1.0);
	vec3 holog1 = vec3(0.88, 0.96, 1.0);
	vec3 holog2 = vec3(1.0, 0.95, 0.86);
	vec3 holog3 = vec3(0.92, 0.88, 1.0);
	float prisma_mix = 0.5 + 0.5 * sin(ang * 3.0 + d * 18.0 - TIME * 0.18);
	vec3 prisma = mix(holog1, holog2, prisma_mix);
	prisma = mix(prisma, holog3, 0.5 + 0.5 * cos(ang * 2.0 - d * 10.0 + TIME * 0.12));
	vec3 cor_raios = mix(branco, prisma, estrela_holografia);

	vec3 col = branco * (nucleo * 0.95 + halo_medio * 0.7 + halo_amplo * 0.5 + estrela_pequena * 0.45) * estrela_intensidade;
	col += cor_raios * cruz * estrela_raios_intensidade * 0.65;
	col += cor_raios * finos * estrela_raios_intensidade * 0.9;
	col += prisma * halo_amplo * 0.35 * estrela_holografia;
	return col * pulso;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2((uv.x - 0.5) * proporcao, uv.y);
	float t = TIME * velocidade;
	vec2 centro_estrela = vec2((estrela_posicao.x - 0.5) * proporcao, estrela_posicao.y);
	float dist_estrela = length(p - centro_estrela);

	vec3 col = degrade(uv.y);
	vec3 aur = aurora(uv, p, t);
	float luz_aurora = max(aur.r, max(aur.g, aur.b));

	float est = estrelas(p, TIME);
	if (estrela_ativa > 0.5) {
		est *= smoothstep(estrela_raio * 1.1, estrela_raio * 5.0, dist_estrela);
	}
	est *= (1.0 - smoothstep(0.55, 0.98, uv.y)) * (1.0 - clamp(luz_aurora * 1.3, 0.0, 0.85));
	col += vec3(0.93, 0.96, 1.0) * est * estrelas_brilho;

	col = vec3(1.0) - (vec3(1.0) - col) * (vec3(1.0) - clamp(aur, 0.0, 1.0));

	if (estrela_ativa > 0.5) {
		vec3 est_principal = estrela_principal(p, t);
		col = vec3(1.0) - (vec3(1.0) - col) * (vec3(1.0) - clamp(est_principal, 0.0, 1.0));
	}

	float faixa_nevoa = smoothstep(0.62, 1.0, uv.y);
	col = mix(col, mix(c3.rgb, vec3(0.8, 0.86, 1.0), 0.35), faixa_nevoa * nevoa * 0.45);

	float r = length((uv - vec2(0.5)) * vec2(1.0, 0.9));
	col *= 1.0 - smoothstep(0.35, 0.95, r) * vinheta;
	col += (hash21(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(col, 1.0);
}

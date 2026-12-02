shader_type canvas_item;
// Vidro fosco (martelado). Sem cor: só desfoque, ondulação do relevo e uma leve variação de luz em cinza.
// Surge nas BORDAS da tela e avança para o centro conforme o congelamento sobe, até cobrir tudo (totalmente fosca). Uma vinheta branca bem fraca nas bordas é o único toque claro.

uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;

// 0 a 1: quanto do congelamento já se formou (vem do ControladorCongelamento).
uniform float progresso : hint_range(0.0, 1.0) = 0.0;
// 0 a 1: fechamento final e rápido na morte por congelamento.
uniform float fechamento : hint_range(0.0, 1.0) = 0.0;
// largura / altura da tela.
uniform float proporcao = 1.7778;

// Nível de desfoque (mipmap) no congelamento total.
uniform float desfoque_maximo : hint_range(0.0, 6.0) = 4.5;
// Quanto o relevo do vidro desvia a imagem.
uniform float distorcao_maxima : hint_range(0.0, 0.05) = 0.012;
// Tamanho das ondulações do vidro: maior = ondulações menores.
uniform float escala_relevo : hint_range(10.0, 300.0) = 90.0;
// Variação de luz (cinza) do relevo.
uniform float brilho_relevo : hint_range(0.0, 0.3) = 0.05;
// Vinheta branca: opacidade máxima e onde ela começa (0 = centro, 1 = canto).
uniform float opacidade_vinheta : hint_range(0.0, 0.6) = 0.18;
uniform float tamanho_vinheta : hint_range(0.2, 1.5) = 0.7;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453123);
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

// Altura do vidro martelado: três escalas de ruído somadas.
float relevo(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.3 + vec2(7.1, 3.7)) * 0.3 + ruido(p * 5.1 + vec2(1.9, 8.3)) * 0.15;
}

vec3 amostra(vec2 uv, float lod) {
	return textureLod(tela, clamp(uv, vec2(0.001), vec2(0.999)), lod).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (UV - vec2(0.5)) * vec2(proporcao, 1.0);
	float r = length((UV - vec2(0.5)) * 2.0) / 1.4142;

	float f = clamp(progresso + fechamento, 0.0, 1.0);
	float suave = f * f * (3.0 - 2.0 * f);
	// Distância até a borda da tela: 0 na borda, 1 no centro.
	vec2 q_borda = abs(UV - vec2(0.5)) * 2.0;
	float retangular = 1.0 - max(q_borda.x, q_borda.y);
	float arredondada = 1.0 - length(q_borda) / 1.4142;
	float dist_borda = clamp(mix(retangular, arredondada, 0.35), 0.0, 1.0);

	// A frente do vidro fosco nasce nas bordas e avança para o centro (com contorno irregular).
	// No fim ela passa do centro, então a tela fica totalmente fosca.
	float irregular = ruido(p * 3.0 + vec2(2.1, 4.7)) * 0.65 + ruido(p * 7.0 + vec2(9.3, 1.7)) * 0.35;
	float alcance = suave * 1.5 + fechamento * 0.3;
	float cobertura = smoothstep(0.0, 0.3, alcance - dist_borda + (irregular - 0.5) * 0.3);
	// Dentro da área coberta o efeito também fica mais forte com o tempo.
	float local = cobertura * mix(0.6, 1.0, suave);

	// Relevo do vidro: o gradiente da altura vira o desvio da imagem.
	vec2 q = p * escala_relevo;
	float e = 0.35;
	vec2 grad = vec2(relevo(q + vec2(e, 0.0)) - relevo(q - vec2(e, 0.0)), relevo(q + vec2(0.0, e)) - relevo(q - vec2(0.0, e)));
	vec2 desloc = grad * distorcao_maxima * local * 2.0;

	// Desfoque: mipmap mais 5 amostras para suavizar.
	float lod = desfoque_maximo * local;
	vec2 o = SCREEN_PIXEL_SIZE * exp2(lod) * 0.75;
	vec2 base = uv + desloc;
	vec3 cor = amostra(base, lod) * 0.4;
	cor += amostra(base + vec2(o.x, o.y), lod) * 0.15;
	cor += amostra(base + vec2(-o.x, o.y), lod) * 0.15;
	cor += amostra(base + vec2(o.x, -o.y), lod) * 0.15;
	cor += amostra(base + vec2(-o.x, -o.y), lod) * 0.15;

	// Luz do relevo, apenas em cinza.
	cor += vec3((grad.x * -0.6 + grad.y * -0.8) * brilho_relevo * 4.0 * local);

	// Vinheta branca fraca.
	float vinheta = smoothstep(tamanho_vinheta, 1.15, r) * opacidade_vinheta * suave;
	cor = mix(cor, vec3(1.0), vinheta);

	COLOR = vec4(cor, 1.0);
}

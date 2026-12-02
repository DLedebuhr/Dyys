
shader_type canvas_item;
render_mode blend_mix;

// VIDRO TRANSPARENTE COM REFLEXOS
// Mantém a abertura arqueada, mas não pinta o interior.
// O fundo atrás do vidro permanece visível.

uniform float largura = 300.0;
uniform float altura = 650.0;
uniform float margem = 120.0;

// Intensidade e visibilidade dos reflexos.
uniform float intensidade : hint_range(0.0, 2.0) = 0.8;
uniform float transparencia : hint_range(0.0, 1.0) = 0.22;
uniform float velocidade : hint_range(0.0, 3.0) = 0.35;
uniform float escala_ruido = 2.2;

// Reflexos do vidro.
uniform float reflexos : hint_range(0.0, 2.0) = 1.0;
uniform float reflexos_diagonais : hint_range(0.0, 2.0) = 0.8;
uniform float ondulacao : hint_range(0.0, 1.0) = 0.15;
uniform float brilho_bordas : hint_range(0.0, 2.0) = 0.6;

// Reflexo externo discreto.
uniform float brilho_externo : hint_range(0.0, 1.0) = 0.08;
uniform float raio_brilho = 70.0;

// Cores sutis dos reflexos, não do vidro.
uniform vec4 cor_reflexo : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform vec4 cor_reflexo_secundario : source_color = vec4(0.76, 0.88, 1.0, 1.0);

// Divisórias opcionais para teste.
// Deixe desligado ao utilizar sua arte da janela.
uniform bool desenhar_divisorias = false;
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

	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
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

// Formato arqueado original.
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

// Reflexo diagonal suave, com bordas difusas.
float faixa_reflexo(float x, float centro, float largura_faixa) {
	float d = abs(x - centro);
	return 1.0 - smoothstep(
		largura_faixa * 0.2,
		largura_faixa,
		d
	);
}

void fragment() {
	vec2 p = lp - vec2(margem);
	vec2 uv = p / vec2(largura, altura);

	float d = sdf_janela(p);
	float t = TIME * velocidade;

	// Suavização da borda da abertura.
	float mascara = 1.0 - smoothstep(-1.5, 1.5, d);

	// Movimento muito discreto da superfície.
	float n1 = fbm(
		uv * escala_ruido +
		vec2(t * 0.025, t * 0.018)
	);

	float n2 = fbm(
		uv * escala_ruido * 1.7 +
		vec2(-t * 0.018, t * 0.025) +
		7.3
	);

	float distorcao = (
		n1 - 0.5
	) * ondulacao * 0.12;

	// REFLEXO 1: faixa diagonal larga.
	float diagonal1 = faixa_reflexo(
		uv.x - uv.y * 0.36 + distorcao,
		0.16 + sin(t * 0.12) * 0.035,
		0.18
	);

	// REFLEXO 2: faixa mais estreita e discreta.
	float diagonal2 = faixa_reflexo(
		uv.x - uv.y * 0.27 - distorcao,
		0.52 - sin(t * 0.09) * 0.025,
		0.07
	);

	// REFLEXO 3: leve brilho na outra direção.
	float diagonal3 = faixa_reflexo(
		uv.x + uv.y * 0.16,
		0.92,
		0.12
	);

	float faixas = (
		diagonal1 * 0.40 +
		diagonal2 * 0.25 +
		diagonal3 * 0.18
	) * reflexos_diagonais;

	// Manchas muito suaves de luz.
	float manchas = smoothstep(
		0.42, 0.83, n1
	) * 0.16;

	float reflexo_movel = smoothstep(
		0.55, 0.88, n2
	) * 0.12;

	float reflexo_total = (
		faixas +
		manchas +
		reflexo_movel
	) * reflexos;

	// Reflexo leve nas bordas internas.
	float borda = 1.0 - smoothstep(
		0.0, 18.0, -d
	);

	borda = clamp(borda, 0.0, 1.0);
	borda *= brilho_bordas * 0.32;

	// Transparência: nada de preenchimento sólido.
	float alpha_vidro = (
		transparencia * 0.08 +
		reflexo_total * 0.32 +
		borda
	) * intensidade;

	alpha_vidro = clamp(
		alpha_vidro, 0.0, 0.65
	);

	// Tons frios somente nos reflexos.
	vec3 cor = mix(
		cor_reflexo.rgb,
		cor_reflexo_secundario.rgb,
		clamp(n1 * 0.45, 0.0, 1.0)
	);

	if (d < 0.0) {

		// Divisórias de teste, opcionais.
		float bar = 0.0;

		if (desenhar_divisorias) {
			float meia = espessura_barra * 0.5;

			for (int i = 1; i < 12; i++) {
				if (i >= colunas) {
					break;
				}

				bar = max(
					bar,
					1.0 - smoothstep(
						meia - 0.7,
						meia + 0.7,
						abs(
							p.x -
							largura * float(i) /
							float(max(colunas, 1))
						)
					)
				);
			}

			bar = max(
				bar,
				1.0 - smoothstep(
					meia - 0.7,
					meia + 0.7,
					abs(
						p.y -
						altura * linhas_horizontais.x
					)
				)
			);

			bar = max(
				bar,
				1.0 - smoothstep(
					meia - 0.7,
					meia + 0.7,
					abs(
						p.y -
						altura * linhas_horizontais.y
					)
				)
			);

			if (leque && p.y < largura * 0.5) {
				vec2 q = p - vec2(
					largura * 0.5,
					largura * 0.5
				);

				float ang = atan(q.x, -q.y);
				float passo = 3.14159265 / 6.0;

				float da = abs(
					mod(
						ang + passo * 0.5,
						passo
					) - passo * 0.5
				) * length(q);

				bar = max(
					bar,
					1.0 - smoothstep(
						meia * 0.5 - 0.7,
						meia * 0.5 + 0.7,
						da
					)
				);
			}
		}

		// Reflexos transparentes + barras opcionais.
		float alpha_final = mix(
			alpha_vidro,
			cor_barra.a,
			bar
		);

		vec3 cor_final = mix(
			cor,
			cor_barra.rgb,
			bar
		);

		COLOR = vec4(
			cor_final,
			alpha_final * mascara
		);

	} else {

		// Brilho externo muito discreto.
		// Desaparece antes dos limites do retângulo.
		vec2 tam = vec2(
			largura,
			altura
		) + vec2(margem * 2.0);

		float dist_borda = min(
			min(lp.x, tam.x - lp.x),
			min(lp.y, tam.y - lp.y)
		);

		float fade = smoothstep(
			0.0,
			margem * 0.8,
			dist_borda
		);

		float g = exp(
			-d / max(raio_brilho, 0.01)
		) * brilho_externo * intensidade;

		g *= fade * fade;
		g *= 1.0 - mascara;

		COLOR = vec4(cor_reflexo.rgb, g);
	}
}

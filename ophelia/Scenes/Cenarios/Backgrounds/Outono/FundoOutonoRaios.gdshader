shader_type canvas_item;
// RAIOS DE LUZ do Outono: feixes largos e suaves saindo da região luminosa, que "passam entre as nuvens".
// Inspirado nos raios do fundo holográfico de Verão (feixes por setor angular com forças diferentes e
// cintilação lenta), mas sem arco-íris/prisma: uma única cor quente, bordas gaussianas e queda com a distância.

uniform vec2 luz_uv = vec2(0.22, 0.14);
uniform vec4 cor : source_color = vec4(1.0, 0.91, 0.81, 1.0);   // FFE8CE
uniform float intensidade : hint_range(0.0, 2.0) = 0.5;
uniform float quantidade : hint_range(2.0, 30.0) = 9.0;
uniform float alcance : hint_range(0.3, 3.0) = 1.6;
uniform float largura : hint_range(0.05, 1.0) = 0.45;
uniform float velocidade : hint_range(0.0, 1.0) = 0.06;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d2 = (UV - luz_uv) * vec2(aspecto, 1.0);
	float d = length(d2);
	float a = atan(d2.y, d2.x);
	float soma = 0.0;

	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float n = quantidade * (i == 0 ? 1.0 : 2.7);
		float s = a / 6.28318 * n + sin(TIME * velocidade * (1.0 + fi) + fi * 3.1) * 0.35;
		float id = floor(s);
		float f = fract(s);
		float forca = hash11(id + 1.7 + fi * 11.0);
		float lar = mix(0.12, 0.5, hash11(id + 9.3)) * largura * (i == 0 ? 1.0 : 0.5);
		float perfil = exp(-pow(abs(f - 0.5) / max(lar * 0.5, 0.01), 2.0));
		float cintila = 0.65 + 0.35 * sin(TIME * velocidade * 3.0 + id * 1.9 + fi);
		float alc = alcance * mix(0.6, 1.0, hash11(id + 4.1));
		float radial = exp(-pow(d / (alc * 0.55), 1.3)) * (1.0 - exp(-d * 6.0));
		soma += step(0.3, forca) * forca * perfil * cintila * radial * (i == 0 ? 1.0 : 0.45);
	}

	COLOR = vec4(cor.rgb, clamp(soma * intensidade, 0.0, 0.55));
}

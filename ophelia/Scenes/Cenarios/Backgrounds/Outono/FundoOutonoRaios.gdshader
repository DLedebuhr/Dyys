shader_type canvas_item;
// LUZ E RAIOS DO OUTONO: versão suave da luz do fundo holográfico de Verão.
// Verão: bloom em camadas (halo largo, halo médio, núcleo discreto) + muitos raios finos que se dissolvem com a distância.
// Outono: o mesmo princípio, mais calmo: halos em camadas quentes, pulsação mínima, raios finos bem fracos
// e poucos feixes largos e macios que "passam entre as nuvens". Cores da paleta, sem arco-íris.
// Esta camada fica ENTRE as nuvens de trás e as da frente.

uniform vec2 luz_uv = vec2(0.22, 0.14);
uniform float tamanho : hint_range(0.1, 3.0) = 0.9;          // fração da altura da tela
uniform float difusao : hint_range(0.1, 2.0) = 0.75;
uniform float halo_intensidade : hint_range(0.0, 2.0) = 0.5;
uniform float nucleo_visivel : hint_range(0.0, 1.0) = 0.08;
uniform vec4 cor_nucleo : source_color = vec4(1.0, 0.91, 0.81, 1.0);   // FFE8CE
uniform vec4 cor_halo : source_color = vec4(1.0, 0.82, 0.616, 1.0);    // FFD19D
uniform vec4 cor_borda : source_color = vec4(1.0, 0.71, 0.392, 1.0);   // FFB564
uniform float raios_finos_intensidade : hint_range(0.0, 1.0) = 0.16;
uniform float raios_finos_quantidade : hint_range(8.0, 120.0) = 40.0;
uniform float raios_intensidade : hint_range(0.0, 2.0) = 0.4;      // feixes largos
uniform float raios_quantidade : hint_range(2.0, 30.0) = 9.0;
uniform float raios_alcance : hint_range(0.2, 3.0) = 1.6;
uniform float raios_largura : hint_range(0.05, 1.0) = 0.45;
uniform float pulsacao : hint_range(0.0, 0.2) = 0.012;
uniform float velocidade : hint_range(0.0, 1.0) = 0.06;

float hash11(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d2 = (UV - luz_uv) * vec2(aspecto, 1.0);
	float d = length(d2);
	float a = atan(d2.y, d2.x);
	float vivo = 1.0 + pulsacao * sin(TIME * velocidade * 6.28318);
	float r = tamanho * difusao;

	// bloom em camadas (gaussianas suaves); o núcleo é só um perolado dissolvido no brilho
	float borda = exp(-pow(d / (r * 0.8), 1.5));
	float halo = exp(-pow(d / (r * 0.6), 1.5));
	float nucleo = exp(-pow(d / (r * 0.17), 2.0));
	vec3 luz = cor_borda.rgb * borda * 0.16 * halo_intensidade + cor_halo.rgb * halo * 0.4 * halo_intensidade + cor_nucleo.rgb * nucleo * (0.08 + 0.4 * nucleo_visivel) * halo_intensidade;

	// raios finos (como no Verão), mas bem mais fracos; dissolvem com a distância
	float s = a / 6.28318 * raios_finos_quantidade;
	float id = floor(s);
	float f = fract(s);
	float forca = hash11(id + 1.7);
	float larg_fina = mix(0.02, 0.08, hash11(id + 9.3));
	float linha = 1.0 - smoothstep(0.0, larg_fina, abs(f - 0.5));
	float anima = 0.65 + 0.35 * sin(TIME * velocidade * 2.0 + id * 1.9);
	float comprimento = mix(0.5, 1.0, hash11(id + 4.1)) * raios_alcance;
	float alcance_fino = exp(-pow(d / (comprimento * 0.55), 1.4)) * (1.0 - exp(-d * 9.0));
	luz += mix(cor_nucleo.rgb, cor_halo.rgb, hash11(id + 2.2)) * linha * step(0.25, forca) * forca * anima * alcance_fino * raios_finos_intensidade;

	// poucos feixes largos e macios, que atravessam o céu entre as nuvens
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float n = raios_quantidade * (i == 0 ? 1.0 : 2.7);
		float sw = a / 6.28318 * n + sin(TIME * velocidade * (1.0 + fi) + fi * 3.1) * 0.35;
		float idw = floor(sw);
		float fw = fract(sw);
		float forca_w = hash11(idw + 1.7 + fi * 11.0);
		float lar = mix(0.12, 0.5, hash11(idw + 9.3)) * raios_largura * (i == 0 ? 1.0 : 0.5);
		float perfil = exp(-pow(abs(fw - 0.5) / max(lar * 0.5, 0.01), 2.0));
		float cintila = 0.65 + 0.35 * sin(TIME * velocidade * 3.0 + idw * 1.9 + fi);
		float alc = raios_alcance * mix(0.6, 1.0, hash11(idw + 4.1));
		float radial = exp(-pow(d / (alc * 0.55), 1.3)) * (1.0 - exp(-d * 6.0));
		luz += cor_halo.rgb * step(0.3, forca_w) * forca_w * perfil * cintila * radial * (i == 0 ? 1.0 : 0.45) * raios_intensidade;
	}

	// mistura (não soma): tinge e clareia sem queimar; teto de opacidade evita "bola branca"
	luz *= vivo;
	float vigor = max(max(luz.r, luz.g), luz.b);
	COLOR = vec4(luz / max(vigor, 0.001), clamp(vigor, 0.0, 0.55));
}

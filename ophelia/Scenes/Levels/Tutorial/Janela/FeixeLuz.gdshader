shader_type canvas_item;
render_mode blend_add;
// Feixe de luz inclinado saindo da janela até o chão. O jogo é 2D sem profundidade: o chão é uma LINHA
// (y = chao) e o feixe termina nela com um brilho. Os caixilhos verticais projetam faixas de sombra
// que se alargam com a distância (penumbra). Coordenadas: origem no centro da base da janela, y para baixo.

uniform float largura = 300.0;
uniform float recuo = 140.0;             // o feixe nasce este tanto acima da base da janela
uniform float inclinacao = 0.5;          // tan(ângulo); sinal = lado para onde a luz cai
uniform float chao = 260.0;              // y do chão (px abaixo da base da janela)
uniform vec2 origem = vec2(0.0);         // canto superior esquerdo deste retângulo, em coordenadas da janela
uniform sampler2D paleta : repeat_enable, filter_linear;
uniform float intensidade : hint_range(0.0, 2.0) = 0.55;
uniform float saturacao : hint_range(0.0, 1.0) = 0.45;
uniform float velocidade = 1.0;
uniform int colunas = 4;
uniform float sombra_barra = 6.0;        // largura da sombra de cada caixilho na janela
uniform float forca_sombra : hint_range(0.0, 1.0) = 0.7;
uniform float brilho_chao : hint_range(0.0, 2.0) = 0.9;
uniform float altura_brilho_chao = 70.0;
uniform float maciez_borda = 26.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float hash(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

float vnoise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

void fragment() {
	vec2 p = lp + origem;
	float t = TIME * velocidade;
	float s = p.y + recuo;                         // distância vertical desde onde o feixe nasce
	float x0 = p.x - inclinacao * s;               // onde este raio atravessa a janela
	float meia = largura * 0.5;

	float penumbra = maciez_borda + s * 0.06;
	float lado = 1.0 - smoothstep(meia - penumbra, meia + 1.0, abs(x0));
	float entra = smoothstep(0.0, recuo * 0.9 + 40.0, s);                  // surge junto da janela
	float desce = mix(1.0, 0.45, clamp(s / (chao + recuo), 0.0, 1.0));     // enfraquece com a distância
	float fim = 1.0 - smoothstep(chao - 6.0, chao + 2.0, p.y);             // termina na linha do chão

	// riscos de luz que cintilam devagar
	float riscos = 0.72 + 0.28 * vnoise1(x0 * 0.045 + t * 0.12) * (0.6 + 0.4 * vnoise1(x0 * 0.13 - t * 0.2));

	// sombras dos caixilhos verticais (alargam com a distância)
	float sombra = 0.0;
	float largura_sombra = sombra_barra + s * 0.045;
	for (int i = 1; i < 12; i++) {
		if (i >= colunas) { break; }
		float bx = (float(i) / float(colunas) - 0.5) * largura;
		sombra = max(sombra, 1.0 - smoothstep(largura_sombra * 0.35, largura_sombra * 0.5 + 6.0, abs(x0 - bx)));
	}

	// brilho que se concentra perto do chão (onde a luz "pousa")
	float perto_chao = smoothstep(chao - altura_brilho_chao, chao, p.y);
	float splash = 1.0 + brilho_chao * perto_chao * perto_chao * 1.4;

	float a = lado * entra * desce * fim * riscos * (1.0 - sombra * forca_sombra) * splash * intensidade;

	float k = fract(x0 / largura + 0.5 + t * 0.012);
	vec3 tinta = texture(paleta, vec2(k, 0.0)).rgb;
	vec3 cor = mix(vec3(1.0), tinta, saturacao);
	COLOR = vec4(cor, clamp(a, 0.0, 1.5));
}

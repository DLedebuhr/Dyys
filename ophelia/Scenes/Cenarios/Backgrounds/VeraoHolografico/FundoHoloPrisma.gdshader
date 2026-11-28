shader_type canvas_item;
// REFLEXOS PRISMÁTICOS: facetas radiais de vidro (como cristal lapidado) que partem da luz principal, em tons perolados
// com leve tinta rosa/lilás/dourada, se dissolvendo com a distância. Giram quase imperceptivelmente.

uniform vec2 luz_uv = vec2(0.5, 0.40);
uniform float intensidade : hint_range(0.0, 1.5) = 0.5;
uniform float setores : hint_range(6.0, 48.0) = 18.0;
uniform float suavidade : hint_range(0.02, 1.0) = 0.35;
uniform float alcance : hint_range(0.3, 3.0) = 1.4;
uniform float rotacao : hint_range(-0.1, 0.1) = 0.006;
uniform vec4 ca : source_color = vec4(0.827, 0.302, 0.549, 1.0);   // D34D8C
uniform vec4 cb : source_color = vec4(0.725, 0.302, 0.573, 1.0);   // B94D92
uniform vec4 cc : source_color = vec4(1.000, 0.776, 0.380, 1.0);   // FFC661

float hash11(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d2 = (UV - luz_uv) * vec2(aspecto, 1.0);
	float d = length(d2);
	float a = atan(d2.y, d2.x) + TIME * rotacao;
	float s = a / 6.28318 * setores;
	float id = floor(s);
	float f = fract(s);

	// brilho de cada faceta, com mistura suave entre vizinhas
	float h0 = hash11(id + 3.3);
	float h1 = hash11(id + 4.3);
	float faceta = mix(h0, h1, smoothstep(1.0 - suavidade, 1.0, f));
	float claro = smoothstep(0.35, 0.95, faceta);
	float sombra = smoothstep(0.45, 0.0, faceta);

	vec3 pearl = vec3(1.0, 0.97, 0.94);
	vec3 tinta = mix(mix(ca.rgb, cb.rgb, hash11(id + 7.7)), cc.rgb, hash11(id + 1.1) * 0.6);
	float cobre = exp(-pow(d / (alcance * 0.65), 1.5)) * (1.0 - exp(-d * 5.0));
	vec3 cor = mix(tinta, pearl, claro);
	float alfa = (claro * 0.55 + sombra * 0.4 + 0.12) * cobre * intensidade;
	COLOR = vec4(cor, clamp(alfa, 0.0, 1.0));
}

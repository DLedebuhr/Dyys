shader_type canvas_item;
// NUVEM de verão: até 3 tonalidades (corpo, sombra, luz), DESFOQUE real e reação à iluminação do cenário.
// A textura é só uma máscara (R = volume de trás, G = volume da frente), então as cores vêm todas daqui.
// O desfoque usa os mipmaps da máscara (1 amostra grande + 8 vizinhas), bem barato mesmo com muitas nuvens grandes.
// Os valores "da camada" são uniforms do material da camada; os ajustes de cada nuvem são "instance uniform".

// --- camada (material compartilhado só pelas nuvens daquela camada daquela cena) ---
uniform vec4 cor_corpo : source_color = vec4(1.0, 0.94, 0.83, 1.0);
uniform vec4 cor_sombra : source_color = vec4(0.94, 0.62, 0.60, 1.0);
uniform vec4 cor_luz : source_color = vec4(1.0, 0.98, 0.92, 1.0);
uniform float desfoque_px = 0.0;                 // desfoque em pixels de tela
uniform float opacidade : hint_range(0.0, 1.0) = 1.0;
uniform float influencia_camada : hint_range(0.0, 1.5) = 1.0;

// --- iluminação do cenário (enviada pelo fundo; mesma luz do sol aprovado) ---
uniform vec2 sol_uv = vec2(0.5, 0.4);
uniform vec2 tela = vec2(1920.0, 1080.0);
uniform vec4 luz_cor : source_color = vec4(1.0, 0.85, 0.65, 1.0);
uniform float luz_forca : hint_range(0.0, 2.0) = 1.0;
uniform float influencia_luz : hint_range(0.0, 1.0) = 0.6;
uniform float calor_luz : hint_range(0.0, 1.0) = 0.25;
uniform float integracao : hint_range(0.0, 1.0) = 0.35;
uniform float borda_luz : hint_range(0.0, 1.0) = 0.6;
uniform float raio_integracao : hint_range(0.1, 2.0) = 0.55;

// --- por nuvem ---
instance uniform vec4 ov_corpo : source_color = vec4(0.0);     // alfa > 0.5 = usar a cor própria
instance uniform vec4 ov_sombra : source_color = vec4(0.0);
instance uniform vec4 ov_luz : source_color = vec4(0.0);
instance uniform float inst_desfoque = 0.0;                    // desfoque extra (px de tela)
instance uniform float inst_escala = 1.0;                      // pixels de tela por pixel da máscara
instance uniform float inst_influencia = 1.0;

varying vec4 mod_cor;
varying vec2 espelho;

void vertex() {
	mod_cor = COLOR;
	espelho = vec2(MODEL_MATRIX[0].x < 0.0 ? -1.0 : 1.0, MODEL_MATRIX[1].y < 0.0 ? -1.0 : 1.0);
}

void fragment() {
	float escala = max(inst_escala, 0.0001);
	float borrao = clamp((desfoque_px + inst_desfoque) / escala, 0.0, 64.0);
	float lod = borrao > 1.0 ? log2(borrao * 0.5) : 0.0;
	vec2 r = TEXTURE_PIXEL_SIZE * borrao * 0.55;

	vec4 s = textureLod(TEXTURE, UV, lod) * 0.2;
	s += textureLod(TEXTURE, UV + vec2(r.x, 0.0), lod) * 0.1;
	s += textureLod(TEXTURE, UV - vec2(r.x, 0.0), lod) * 0.1;
	s += textureLod(TEXTURE, UV + vec2(0.0, r.y), lod) * 0.1;
	s += textureLod(TEXTURE, UV - vec2(0.0, r.y), lod) * 0.1;
	s += textureLod(TEXTURE, UV + r * 0.7071, lod) * 0.1;
	s += textureLod(TEXTURE, UV - r * 0.7071, lod) * 0.1;
	s += textureLod(TEXTURE, UV + vec2(r.x, -r.y) * 0.7071, lod) * 0.1;
	s += textureLod(TEXTURE, UV + vec2(-r.x, r.y) * 0.7071, lod) * 0.1;

	float corpo_a = max(s.r, s.g);
	float tom = clamp(s.g / max(corpo_a, 0.001), 0.0, 1.0);
	vec3 c_corpo = ov_corpo.a > 0.5 ? ov_corpo.rgb : cor_corpo.rgb;
	vec3 c_sombra = ov_sombra.a > 0.5 ? ov_sombra.rgb : cor_sombra.rgb;
	vec3 c_luz = ov_luz.a > 0.5 ? ov_luz.rgb : cor_luz.rgb;
	vec3 col = mix(c_sombra, c_corpo, tom);

	// direção do sol a partir deste pixel (em pixels de tela, sem distorcer pela proporção)
	float asp = tela.x / tela.y;
	vec2 para_sol = (sol_uv - SCREEN_UV) * vec2(asp, 1.0);
	float dist = length(para_sol);
	vec2 ld = para_sol / max(dist, 0.0001);
	vec2 ld_uv = ld * espelho;
	float inf = influencia_luz * influencia_camada * inst_influencia * luz_forca;

	// borda voltada para o sol clareia; borda oposta escurece (mesmo desfoque da nuvem)
	float passo = 12.0 + borrao * 0.6;
	float f_para = textureLod(TEXTURE, UV + ld_uv * passo * TEXTURE_PIXEL_SIZE, lod).g;
	float f_contra = textureLod(TEXTURE, UV - ld_uv * passo * TEXTURE_PIXEL_SIZE, lod).g;
	float rim_luz = s.g * (1.0 - f_para);
	float rim_sombra = s.g * (1.0 - f_contra);

	// o lado da nuvem que olha para o sol fica mais claro, o oposto mais fundo
	vec2 q = (UV - 0.5) / TEXTURE_PIXEL_SIZE;
	q /= 320.0;
	float face = dot(normalize(q + vec2(0.0001)), ld_uv) * clamp(length(q) * 1.6, 0.0, 1.0);

	col = mix(col, c_luz, clamp(rim_luz * borda_luz * inf * 1.5 + max(face, 0.0) * 0.30 * inf, 0.0, 1.0));
	col = mix(col, c_sombra, clamp(rim_sombra * 0.5 * inf + max(-face, 0.0) * 0.22 * inf, 0.0, 0.8));

	// a cor da luz aquece (ou esfria) os tons sem escurecer
	vec3 tinta = luz_cor.rgb / max(max(luz_cor.r, luz_cor.g), max(luz_cor.b, 0.001));
	col = mix(col, col * tinta, clamp(calor_luz * inf, 0.0, 1.0));

	// perto do brilho do sol a nuvem se integra à luz do céu
	float prox = exp(-pow(dist / raio_integracao, 1.5));
	col = mix(col, luz_cor.rgb, clamp(prox * integracao * inf, 0.0, 1.0));

	COLOR = vec4(clamp(col * mod_cor.rgb, 0.0, 1.0), clamp(corpo_a * opacidade * mod_cor.a, 0.0, 1.0));
}

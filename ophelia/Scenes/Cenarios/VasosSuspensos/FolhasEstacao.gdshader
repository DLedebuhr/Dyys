shader_type canvas_item;
render_mode blend_mix;

uniform vec4 cor_estacao : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	float luminosidade = dot(original.rgb, vec3(0.30, 0.59, 0.11));
	// Mantem o contraste e os detalhes das folhas originais.
	vec3 tingido = cor_estacao.rgb * (0.55 + luminosidade * 0.85);
	COLOR = vec4(mix(original.rgb, tingido, intensidade), original.a) * COLOR;
}

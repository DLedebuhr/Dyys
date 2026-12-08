shader_type canvas_item;
// Revela a linha de progresso no sentido horizontal (a arte tem X crescente).
uniform float limite_x : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec4 tinta = texture(TEXTURE, UV);
    float visivel = 1.0 - smoothstep(limite_x - 0.002, limite_x + 0.002, UV.x);
    COLOR = vec4(tinta.rgb, tinta.a * visivel);
}

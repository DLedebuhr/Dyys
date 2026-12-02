shader_type canvas_item;

void fragment() {
    vec4 cor = texture(TEXTURE, UV) * COLOR;
    float cinza = dot(cor.rgb, vec3(0.299, 0.587, 0.114));
    COLOR = vec4(vec3(cinza), cor.a);
}

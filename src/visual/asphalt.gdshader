shader_type spatial;
render_mode cull_disabled;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
    float across = abs(UV.x);
    float grain = texture(aggregate, UV * vec2(0.23, 0.32)).r - 0.5;
    float mottling = texture(aggregate, UV * 0.013).r - 0.5;
    float edge = smoothstep(6.8, 9.3, across);
    float rubber = 1.0 - smoothstep(0.1, 0.8, abs(across - 2.4));
    float wear = 1.0 - 0.085 * rubber - 0.38 * edge;
    ALBEDO = COLOR.rgb * (wear + 0.36 * grain + 0.12 * mottling);
    ROUGHNESS = 0.87 - rubber * 0.18;
    SPECULAR = 0.18;
}

shader_type spatial;
render_mode unshaded;
uniform sampler2D silk : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 panel;
void vertex() { panel = VERTEX.xz+.5; }
void fragment() {
    float x = abs(panel.x*2.0-1.0);
    float wave = max(0.0,cos(6.28*(panel.y+TIME*.78)));
    if (COLOR.g < .65) {
        vec2 uv = vec2(abs(fract(x*1.5)*2.0-1.0),panel.y);
        vec3 art = texture(silk,vec2(.508,.008)+uv*.484).rgb;
        ALBEDO = COLOR.rgb*(.65+.22*wave)+art*.28;
    } else {
        float border = smoothstep(.38,.47,abs(panel.y-.5));
        vec3 light = mix(vec3(.26,.92,.82),vec3(1.,.99,.75),wave*wave+.13*x);
        ALBEDO = mix(light,vec3(.97,.72,.31),border);
    }
}

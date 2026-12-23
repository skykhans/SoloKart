shader_type spatial;
render_mode specular_disabled, depth_prepass_alpha;
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
uniform bool frost;
void fragment() {
    vec2 p = vec2(UV.x,abs(fract(UV.y*1.45)*2.-1.));
    vec3 rock = texture(surfaces,(.018+p*.964)/vec2(3.,2.)).rgb;
    vec3 ink = rock * (vec3(.54,.67,.86)+COLOR.rgb*.66);
    if (frost) {
        ink = mix(ink,vec3(.88,.95,1.),.89*(1.-smoothstep(.04,.15,UV.y)));
    }
    ALBEDO = ink*.79;
    EMISSION = ink*.18;
    ALPHA = 1.0-smoothstep(.16,.88,UV.y+.12*(rock.b-.55));
}

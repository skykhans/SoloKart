shader_type spatial;
render_mode specular_disabled;
#include "illustration.gdshaderinc"

uniform vec3 tint : source_color;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform int fabric;

void fragment() {
    vec3 threads = texture(weave, UV).rgb;
    vec3 base = tint * threads;
    float edge = .32;
    if (fabric == 1) {
        // Preserve the illuminated strands in dark and light hair colours.
        float stroke = smoothstep(.11,.58,threads.b);
        base = tint*(.56+.65*stroke) + threads*(.33+.25*stroke);
        edge = .43;
    } else if (fabric == 2) {
        float gold = smoothstep(.18,.53,threads.r-threads.b);
        base = mix(base,threads,gold);
    } else if (fabric == 3) {
        base = mix(vec3(.78,.42,.14),vec3(1.0,.9,.55),smoothstep(-.65,.42,NORMAL.y));
    } else if (fabric == 4) {
        base *= .72+.6*smoothstep(-.7,.6,NORMAL.y);
        edge = .18;
    }
    ALBEDO = base;
    EMISSION = skylight(NORMAL,VIEW,base,edge);
}

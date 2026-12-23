shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "illustration.gdshaderinc"

uniform sampler2D filigree : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }

void fragment() {
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    NORMAL = n;
    vec3 base = COLOR.rgb;
    vec3 shine = vec3(0.0);
    float edge = .19;
    if (UV.x >= 2.0) {
        // The artist's ivory plume and jade scrolls both follow the panel seams.
        bool enamel = UV.x < 3.0;
        vec2 cell = vec2(enamel ? 0.0 : 1.0,0.0);
        vec3 art = texture(filigree,(cell+.012+.976*vec2(fract(UV.x),UV.y))*.5).rgb;
        float gilt = smoothstep(.28,.71,art.r);
        vec3 dyed = base * (.52 + art.g*1.15);
        base = enamel ? art : mix(dyed,art,gilt);
        edge = .39;
    } else if (UV.x < .15) {
        shine = vec3(.31,.97,1.0);
    } else if (UV.x < .2) {
        float gem = dot(n,normalize(vec3(-.5,.67,.54)));
        base = mix(vec3(.01,.21,.24),vec3(.21,.97,.72),smoothstep(-.2,.81,gem));
        shine = vec3(.82,.92,.79)*smoothstep(.9,.985,gem);
        edge = .47;
    } else if (UV.x > .8) {
        float x = abs(local_pos.x);
        float a = atan(local_pos.y,local_pos.z);
        float stroke = a*48.0 + x*16.0;
        float tick = smoothstep(.71,.98,sin(stroke))*(1.0-smoothstep(.6,3.0,fwidth(stroke)));
        float groove = 1.0-smoothstep(.003,.008+fwidth(x),abs(x-.089));
        float ring = 1.0-smoothstep(.001,.005,abs(length(local_pos.yz)-.326));
        base = mix(vec3(.117,.128,.193),vec3(.31,.36,.46),smoothstep(-.44,.96,n.y));
        if (UV.x > .9) {
            float rubbed = sin(x*177.0+sin(a*9.0)*.38);
            base *= 1.0-.48*groove-.27*tick*smoothstep(.095,.15,x)+.048*rubbed;
            shine = vec3(.13,.109,.085)*smoothstep(.83,.996,n.y);
        } else {
            base += vec3(.38,.25,.1)*ring;
        }
        edge = .12;
    } else if (UV.y > .4) {
        float glint = smoothstep(.61,.96,dot(n,normalize(vec3(-.4,.68,.61))));
        base *= .75+.24*smoothstep(-.5,.42,n.y);
        shine = base*.12 + vec3(.46,.38,.19)*glint;
        edge = .41;
    } else if (UV.x < .3) {
        edge = .32;
        shine = base*.1;
    }
    float low = (1.0-smoothstep(.18,.65,local_pos.y))*smoothstep(.42,.78,abs(local_pos.x));
    ALBEDO = base*(1.0-.27*low);
    EMISSION = skylight(n,VIEW,ALBEDO,edge) + shine;
}

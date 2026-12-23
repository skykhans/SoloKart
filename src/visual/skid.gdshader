shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float elapsed;
varying float fade;
void vertex(){fade=1.0-smoothstep(1.0,5.5,elapsed-INSTANCE_CUSTOM.r);}
void fragment(){ ALBEDO=vec3(0.09,0.11,0.15); ALPHA=0.58*fade*(1.0-smoothstep(0.28,0.5,abs(UV.x-0.5))); }

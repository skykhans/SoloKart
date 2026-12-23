shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying float glow;
void vertex(){
	float phase = MODEL_MATRIX[3].x * 4.0 + TIME * 1.7;
	vec3 drift = vec3(sin(phase*0.7),0.52*cos(phase),sin(phase));
	glow = 0.56 + 0.36*sin(phase*1.8);
	VERTEX = drift + (INV_VIEW_MATRIX*vec4(VERTEX,0.0)).xyz;
}
void fragment(){
	float r=length(UV-0.5);
	ALBEDO=vec3(0.51,1.0,0.96);
	ALPHA=glow*(1.0-smoothstep(0.0,0.13,r)+0.34*exp(-6.0*r));
}

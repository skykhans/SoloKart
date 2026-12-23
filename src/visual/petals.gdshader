shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float pulse;
varying float alpha;
varying vec3 tint;
void vertex(){
	float id=float(INSTANCE_ID);
	float a=id*2.4;
	float t=TIME*(0.52+0.12*sin(id))+id*1.42;
	bool spark=INSTANCE_ID<24;
	vec3 p=vec3(cos(a),0.0,sin(a))*(spark?0.75+pulse:2.25+0.68*sin(t));
	p.y=spark?pulse*(0.6+0.75*fract(id*0.74)):mod(-t,3.5);
	alpha=spark?1.0-pulse:smoothstep(0.0,0.28,p.y);
	tint=spark?vec3(1.0,0.94,0.53):vec3(1.0,0.62+0.19*sin(a),0.69+0.13*sin(a));
	float roll=t*2.0;
	vec2 xy=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*VERTEX.xy;
	VERTEX=p+(INV_VIEW_MATRIX*vec4(xy*vec2(0.047,0.026+0.015*sin(t)),0.0,0.0)).xyz;
}
void fragment(){ ALBEDO=tint; ALPHA=alpha*(1.0-smoothstep(0.27,0.5,length(UV-0.5))); }

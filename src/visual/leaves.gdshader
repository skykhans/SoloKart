shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D clusters : filter_linear_mipmap;
varying float level;
void vertex(){
	level=VERTEX.y+0.5;
	float phase=dot(MODEL_MATRIX[3].xz, vec2(0.48,0.21))+TIME*1.86;
	VERTEX.xz += vec2(sin(phase+VERTEX.z*4.0), cos(phase*0.81))*level*0.034;
}
void fragment(){
	vec2 leaf=texture(clusters, UV).ra;
	ALBEDO=COLOR.rgb * (0.65+0.43*leaf.r) * mix(vec3(0.72,0.82,0.83),vec3(1.12,1.05,0.97),level);
	EMISSION=ALBEDO*0.14;
	ROUGHNESS=1.0;
	ALPHA=leaf.y;
	ALPHA_SCISSOR_THRESHOLD=0.42;
}

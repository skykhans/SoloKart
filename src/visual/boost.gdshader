shader_type spatial;
render_mode unshaded;
void fragment(){
	float pulse=pow(max(0.0,sin(6.28*UV.x+TIME*5.5)),3.0);
	ALBEDO=mix(vec3(0.15,0.8,0.74),vec3(1.0,1.0,0.76),pulse);
}

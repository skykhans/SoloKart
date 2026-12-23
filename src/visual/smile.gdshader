shader_type spatial;
uniform sampler2D skin : source_color;
uniform float joy;
uniform float gaze;
uniform float focus;

void fragment() {
	// Face projection used by build_characters.gd, with the resting lip at v = 0.708.
	vec2 p = UV - vec2(0.5, 0.708);
	float x = abs(p.x) / 0.112;
	vec2 uv = UV;
	vec2 eye=vec2(abs(uv.x-0.5)-0.163,uv.y-0.505);
	uv.x -= gaze * (1.0-smoothstep(0.04,0.094,abs(eye.x))) * (1.0-smoothstep(0.022,0.053,abs(eye.y)));
	uv.y += focus * (eye.x*0.18-0.005)*(1.0-smoothstep(0.015,0.064,abs(uv.y-0.39)));
	float lip = (1.0 - smoothstep(0.08, 0.15, abs(p.x))) * (1.0 - smoothstep(0.04, 0.09, abs(p.y)));
	uv.y += joy * lip * (0.025 * x * x - 0.012);
	uv.x -= joy * lip * p.x * 0.29;
	vec3 base = texture(skin, uv).rgb;
	float opening = max(0.0, 1.0 - x*x) * joy;
	float gap = abs(p.y + 0.038 * x*x - 0.012);
	float mouth = 1.0 - smoothstep(0.016 * opening, 0.016 * opening + 0.006, gap);
	ALBEDO = mix(base, vec3(0.39, 0.068, 0.054), mouth * joy * (1.0 - smoothstep(0.88, 1.0, x)));
	float cel = smoothstep(-0.37,-0.29,dot(NORMAL,normalize(vec3(-0.42,0.74,0.51))));
	ALBEDO *= mix(vec3(0.94,0.77,0.81),vec3(1.0),cel);
	EMISSION = ALBEDO * 0.41;
	ROUGHNESS = 0.62;
	SPECULAR = 0.04;
}

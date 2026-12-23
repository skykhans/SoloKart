shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform bool frozen;
void fragment() {
	float clock = frozen ? 0.0 : TIME;
	float x = UV.x + 0.014 * sin(23.0 * UV.y - clock * 4.0);
	float stream = sin(x * 48.0 + sin(x * 73.0));
	float foam = smoothstep(0.55, 1.0, sin(UV.y * 37.0 - clock * 9.0 + stream * 2.0));
	float edge = 1.0 - smoothstep(0.37, 0.5, abs(x - 0.5));
	ALBEDO = mix(vec3(0.17, 0.61, 0.64), vec3(0.85, 0.99, 1.0), 0.45 + 0.24 * stream + 0.24 * foam);
	if (frozen) ALBEDO = mix(vec3(0.26,0.64,0.97),vec3(0.91,0.98,1.0),smoothstep(-0.6,0.9,stream));
	EMISSION = ALBEDO * 0.26;
	ALPHA = edge * (0.76 + foam * 0.18) * (1.0 - smoothstep(0.42, 1.0, UV.y));
}

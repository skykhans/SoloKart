shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform bool snow;
uniform float seconds;
varying float fade;

void vertex() {
	vec3 span = vec3(32.0, 18.0, 32.0);
	vec3 drop = MODEL_MATRIX[3].xyz - CAMERA_POSITION_WORLD;
	float phase = drop.z * 6.0 + seconds * 1.7;
	drop += seconds * (snow ? vec3(0.9, -2.3, 0.0) : vec3(2.5, -20.0, 0.0));
	if (snow) {
		drop.x += 0.6 * sin(phase);
		drop.z += 0.3 * cos(phase);
	}
	vec3 offset = mod(drop - CAMERA_POSITION_WORLD, span) - span * 0.5;
	float d = length(offset);
	fade = smoothstep(1.4, 3.5, d) * (1.0 - smoothstep(10.0, 16.0, d));
	vec2 size = snow ? vec2(0.085) : vec2(0.017, 0.43);
	vec3 quad = vec3(VERTEX.xy * size, 0.0);
	if (!snow) {
		quad.x -= quad.y * 0.12;
	}
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * offset + quad, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.84, 0.94, 1.0);
	ALPHA = fade * (snow ? 0.88 : 0.42) * (1.0 - smoothstep(0.17, 0.5, length(UV - 0.5)));
}

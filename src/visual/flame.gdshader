shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec3 tint : source_color;
uniform int style;
varying float distance_along;
varying float pulse;

void vertex() {
	float t = VERTEX.z * 0.5;
	float side = sign(VERTEX.x);
	vec2 nozzle = vec2(0.55 * side, 0.4);
	float phase = t * 22.0 - TIME * 19.0;
	pulse = 0.5 + 0.5 * sin(phase);
	distance_along = t;
	vec2 radius = VERTEX.xy - nozzle;
	if (style == 0) {
		radius *= 1.0 + 0.24 * pulse;
		VERTEX.z *= 1.18;
	} else if (style == 1) {
		radius *= 1.0 + t * (1.1 + 1.4 * pulse);
		radius.y += 0.18 * t * t;
		VERTEX.z *= 0.86;
	} else {
		radius += vec2(side * cos(phase * 0.55), sin(phase * 0.55)) * 0.15 * t;
	}
	VERTEX.xy = nozzle + radius;
}

void fragment() {
	float core = 1.0 - smoothstep(0.0, 0.46, distance_along);
	ALBEDO = mix(tint, vec3(1.0, 0.98, 0.9), core + 0.12 * pulse);
	ALPHA = (1.0 - smoothstep(0.44, 1.0, distance_along)) * (0.81 + 0.18 * pulse);
}

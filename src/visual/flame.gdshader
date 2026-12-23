shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec3 tint : source_color;
uniform int style;
varying float distance_along;
varying float filament;

void vertex() {
	float t = VERTEX.z * 0.5;
	float side = sign(VERTEX.x);
	vec2 nozzle = vec2(0.515 * side, 0.39);
	float phase = t * 22.0 - TIME * 19.0;
	float pulse = 0.5 + 0.5 * sin(phase);
	distance_along = t;
	vec2 radius = VERTEX.xy - nozzle;
	float twist = atan(radius.y, radius.x) * 3.0 + side * phase * 0.65;
	filament = sin(twist);
	radius *= 1.0 + 0.36 * t + 0.23 * t * filament;
	radius.x += side * t * t * 0.13;
	if (style == 0) {
		radius *= 1.0 + 0.24 * pulse;
		VERTEX.z *= 1.46;
	} else if (style == 1) {
		radius *= 1.0 + t * (1.1 + 1.4 * pulse);
		radius.y += 0.18 * t * t;
		VERTEX.z *= 0.86;
	} else {
		radius += vec2(side * cos(phase * 0.55), sin(phase * 0.55)) * 0.15 * t;
	}
	radius += t * vec2(0.043*sin(phase*1.73),0.053*sin(phase*1.4+side));
	VERTEX.xy = nozzle + radius;
}

void fragment() {
	float t = distance_along;
	float wave = 0.5 + 0.5 * sin(t * 32.0 - TIME * 24.0);
	float center = smoothstep(0.05, 0.54, abs(dot(NORMAL, VIEW)));
	float core = (1.0 - smoothstep(0.05, 0.74, t)) * (0.4 + 0.6 * center);
	float streak = smoothstep(0.25, 0.88, filament) * smoothstep(0.05, 0.38, t);
	float bands = pow(max(0.0,cos(t*48.0-TIME*29.0+filament*1.24)), 6.0);
	ALBEDO = mix(tint*(1.0+0.6*bands), vec3(1.0, 0.98, 0.9), min(1.0, core + 0.22 * wave * center + 0.46 * streak + 0.18 * bands));
	ALPHA = (1.0 - smoothstep(0.43, 1.0, t)) * (0.36 + 0.34 * center + 0.11 * wave + 0.19 * streak);
}

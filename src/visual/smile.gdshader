shader_type spatial;
render_mode specular_disabled;
#include "illustration.gdshaderinc"
uniform sampler2D skin : source_color;
uniform float eye_y;
uniform float joy;
uniform float gaze;
uniform float focus;

void fragment() {
	// Face projection used by build_characters.gd, with the resting lip at v = 0.777.
	vec2 p = UV - vec2(0.5, 0.777);
	float x = abs(p.x) / 0.112;
	vec2 uv = UV;
	vec2 eye=vec2(abs(uv.x-0.5)-0.21,uv.y-eye_y);
	uv.x -= gaze * (1.0-smoothstep(0.04,0.094,abs(eye.x))) * (1.0-smoothstep(0.022,0.053,abs(eye.y)));
	uv.y += focus * (eye.x*0.18-0.005)*(1.0-smoothstep(0.015,0.064,abs(uv.y-eye_y+0.076)));
	float lip = (1.0 - smoothstep(0.08, 0.15, abs(p.x))) * (1.0 - smoothstep(0.04, 0.09, abs(p.y)));
	uv.y += joy * lip * (0.025 * x * x - 0.012);
	uv.x -= joy * lip * p.x * 0.29;
	vec3 base = texture(skin, uv.x < 0.0 ? vec2(.03) : uv).rgb;
	if (uv.x < 0.0) {
		float jaw_shadow = smoothstep(.005,.075,uv.y);
		base *= mix(vec3(.99,.96,.92),vec3(.81,.62,.68),jaw_shadow);
	}
	base *= mix(vec3(1.0),vec3(.99,.86,.84),lip*.42);
	float opening = max(0.0, 1.0 - x*x) * joy;
	float gap = abs(p.y + 0.038 * x*x - 0.012);
	float mouth = 1.0 - smoothstep(0.016 * opening, 0.016 * opening + 0.006, gap);
	ALBEDO = mix(base, vec3(0.39, 0.068, 0.054), mouth * joy * (1.0 - smoothstep(0.88, 1.0, x)));
	float cel = smoothstep(-0.49,0.07,dot(NORMAL,normalize(vec3(-0.42,0.74,0.51))));
	ALBEDO *= mix(vec3(0.94,0.77,0.81),vec3(1.0),cel);
	EMISSION = skylight(NORMAL,VIEW,ALBEDO,.17) + ALBEDO*vec3(.126,.105,.072);
}

shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, cull_disabled;
void vertex(){ POSITION = vec4(VERTEX.xy * 2.0, -0.9999, 1.0); }
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x = uv.x * 0.96 + 0.02 + 0.017*sin(TIME * 0.15);
	vec2 fit=vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y * 0.5625, 1.0);
	uv=(uv-0.5)*fit/max(fit.x,fit.y)+0.5;
	vec3 c = textureLod(panorama, uv, 0.6+1.7*smoothstep(0.26,0.7,uv.y)).rgb;
	float mist = smoothstep(0.39,0.95,uv.y + 0.05*sin(uv.x*17.0+TIME*0.28));
	ALBEDO = mix(c, vec3(0.96,0.99,1.0), 0.62*mist);
}

shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://src/visual/horizon.gdshaderinc"
varying vec2 coord;
void vertex(){coord=VERTEX.xz;}
void fragment(){
	float wave=sin(coord.x*0.38+TIME*0.58)+sin(coord.y*0.73-TIME*0.49);
	float chop=sin(coord.y*2.2+wave*2.4+sin(coord.x*0.95));
	vec3 sky=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float sun=pow(max(0.0,dot(normalize(vec3(0.406,0.085,-1.0)),sky)),24.0);
	vec3 water=mix(vec3(0.09,0.32,0.39),vec3(0.46,0.53,0.57),1.0-clamp(sky.y*2.2,0.0,1.0));
	float az = atan(sky.x,-sky.z)/TAU;
	vec3 reflection = horizon(az+0.002*wave,sky.y*.42+0.024*chop);
	vec3 surf = mix(water, reflection, 0.53) + vec3(0.064,0.063,0.052)*chop+vec3(1.0,0.51,0.17)*sun*(0.32+0.25*chop);
	ALBEDO = mix(horizon(az,-sky.y),surf,smoothstep(.018,.16,sky.y));
}

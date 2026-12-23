shader_type spatial;
render_mode unshaded;
uniform float pulse;
uniform bool standing;
varying vec2 disk;
void vertex(){ disk=VERTEX.xz; }
float ink(float d, float w){ return 1.0-smoothstep(w,w+max(0.002,fwidth(d)),abs(d)); }
void fragment(){
	float r=length(disk);
	float a=atan(disk.y, disk.x);
	float wave=sin(a*12.0);
	float curls=abs(r-2.23-0.11*wave);
	float line=max(ink(curls,0.008),ink(curls-0.038,0.004));
	line=max(line,max(ink(r-2.68,0.032),ink(abs(r-2.24)-0.22,0.012)));
	line=max(line,max(ink(r-1.81,0.007),ink(r-1.77,0.002)));
	line=max(line,ink(length(vec2(r-2.23,0.22*cos(12.0*a)))-0.045,0.012));
	float vein=sin(9.0*disk.x+sin(disk.y*5.0)+2.7*sin(3.0*disk.y+disk.x));
	vec3 jade=mix(vec3(0.20,0.55,0.55),vec3(0.79,0.94,0.86),0.74-0.16*r+0.047*vein);
	jade*=1.0-0.51*smoothstep(1.96,2.04,r);
	vec3 c=mix(jade,vec3(1.0,0.83,0.46),line);
	if(standing){ c*=0.52+0.48*smoothstep(0.0,0.45,length(disk+vec2(1.18,0.82))); }
	ALBEDO=c+vec3(0.58,1.0,0.98)*exp(-abs(r-pulse*2.9)*14.0)*(1.0-pulse);
}

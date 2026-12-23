shader_type spatial;
render_mode unshaded;
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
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
	vec2 tile = disk * vec2(1.55,2.33);
	tile.x += 0.5 * mod(floor(tile.y),2.0);
	float seed=fract(sin(dot(floor(tile),vec2(17.1,103.81)))*871.0);
	vec2 seam=abs(fract(tile)-0.5);
	float cut=smoothstep(0.491,0.50,max(seam.x,seam.y));
	vec3 jade=mix(vec3(0.45,0.56,0.72),vec3(1.0,0.90,0.76),0.39+0.15*disk.y+0.033*vein+0.092*seed);
	vec2 paint = abs(fract(disk*.28+.25)*2.0-1.0);
	jade *= 0.42+0.69*texture(surfaces,(vec2(1.,0.)+.016+paint*.968)/vec2(3.,2.)).rgb;
	jade *= 1.0-0.21*cut-0.15*smoothstep(1.55,2.2,r);
	jade*=1.0-0.51*smoothstep(1.96,2.04,r);
	vec3 c=mix(jade,mix(vec3(0.68,0.41,0.19),vec3(1.0,0.9,0.52),.62+.38*sin(7.0*a+vein)),line);
	vec2 shadow = disk - vec2(.18,-.13);
	c *= 1.0-.24*(1.0-smoothstep(.36,1.0,length(shadow*vec2(1.19,.72))));
	if(standing){
		vec2 feet = disk+vec2(1.06,0.84);
		float contact = 1.0-smoothstep(.06,.39,length(feet));
		float cast = 1.0-smoothstep(.02,.28,length(feet-vec2(.55,-.36)*clamp(dot(feet,vec2(1.27,-.84)),0.,1.)));
		c *= 1.0-.51*contact-.19*cast;
	}
	ALBEDO=c+vec3(0.58,1.0,0.98)*exp(-abs(r-pulse*2.9)*14.0)*(1.0-pulse);
}

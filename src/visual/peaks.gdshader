shader_type sky;
uniform sampler2D mountains : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color;
uniform bool aurora;
void sky() {
    float azimuth = atan(EYEDIR.x,-EYEDIR.z) / TAU;
    float u = abs(fract(azimuth*2.0 + 0.29)*2.0-1.0);
    float v = clamp(0.44 - EYEDIR.y*0.88, 0., 1.);
    COLOR = texture(mountains,vec2(u,v)).rgb*tint;
    if (aurora) {
        float a = azimuth * TAU;
        float h = EYEDIR.y - 0.16 - 0.065*sin(4.0*a + 1.2*sin(7.0*a));
        float rays = 0.78 + 0.13*sin(79.0*a) + 0.09*sin(115.0*a);
        float veil = smoothstep(-0.025,0.01,h) * exp(-max(h,0.0)*10.0);
        COLOR *= 1.0 - 0.48*smoothstep(0.0,0.29,EYEDIR.y);
        COLOR += vec3(0.04,0.44,0.26) * veil * rays;
    }
}

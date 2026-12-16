shader_type sky;
uniform sampler2D mountains : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color;
uniform bool aurora;
uniform float night;
uniform float lightning;
void sky() {
    float azimuth = atan(EYEDIR.x,-EYEDIR.z) / TAU;
    float u = abs(fract(azimuth*2.0 + 0.29)*2.0-1.0);
    float v = clamp(0.44 - EYEDIR.y*0.88, 0., 1.);
    COLOR = texture(mountains,vec2(u,v)).rgb*tint;
    if (night > 0.0 && EYEDIR.y > 0.0) {
        float high = smoothstep(0.0, 0.36, EYEDIR.y) * night;
        COLOR *= mix(vec3(1.0), vec3(0.24, 0.32, 0.53), high);
        vec2 cell = vec2(azimuth * 720.0, EYEDIR.y * 120.0);
        float seed = fract(sin(dot(floor(cell), vec2(13.71, 71.43))) * 1476.54);
        float star = smoothstep(0.98, 1.0, seed) * (1.0 - smoothstep(0.0, 0.16, length(fract(cell) - 0.5)));
        COLOR += high * star;
    }
    if (lightning > 0.0 && EYEDIR.y > 0.0) {
        float h = EYEDIR.y;
        float path = h * 0.16 + 0.019 * abs(fract(h * 9.0) - 0.5) + 0.009 * abs(fract(h * 31.0) - 0.5)
            + 0.003 * abs(fract(h * 93.0) - 0.5);
        float bolt = abs(fract(azimuth * 4.0 + 0.42 + path) - 0.5);
        COLOR += lightning * vec3(0.56, 0.72, 1.0) * smoothstep(0.01, 0.12, h)
            * (0.8 * (1.0 - smoothstep(0.0, 0.002, bolt)) + 0.22 * exp(-bolt * 18.0));
    }
    if (aurora) {
        float a = azimuth * TAU;
        float h = EYEDIR.y - 0.16 - 0.065*sin(4.0*a + 1.2*sin(7.0*a));
        float rays = 0.78 + 0.13*sin(79.0*a) + 0.09*sin(115.0*a);
        float veil = smoothstep(-0.025,0.01,h) * exp(-max(h,0.0)*10.0);
        COLOR *= 1.0 - 0.48*smoothstep(0.0,0.29,EYEDIR.y);
        COLOR += vec3(0.04,0.44,0.26) * veil * rays;
    }
}

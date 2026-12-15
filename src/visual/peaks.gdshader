shader_type sky;
uniform sampler2D mountains : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color;
void sky() {
    float azimuth = atan(EYEDIR.x,-EYEDIR.z) / TAU;
    float u = abs(fract(azimuth*2.0 + 0.29)*2.0-1.0);
    float v = clamp(0.44 - EYEDIR.y*0.88, 0., 1.);
    COLOR = texture(mountains,vec2(u,v)).rgb*tint;
}

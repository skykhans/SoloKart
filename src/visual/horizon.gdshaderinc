// Two atlases, three hand-painted horizons each. Overlap the ends to close the panorama.
uniform sampler2D mountains : source_color, filter_linear, repeat_disable;
uniform int route;
vec3 horizon(float azimuth, float altitude) {
    float offset = route == 0 ? 0.21 : (route == 2 ? 0.62 : 0.41);
    float u = fract(azimuth * 2.0 + offset) * 0.93;
    float v = (float(route % 3) + clamp(0.64 - altitude * 1.43, 0.012, 0.987)) / 3.0;
    vec3 color = texture(mountains, vec2(u, v)).rgb;
    if (u < 0.07) {
        color = mix(texture(mountains, vec2(u+0.93,v)).rgb, color, smoothstep(0.0, 0.07, u));
    }
    return color;
}

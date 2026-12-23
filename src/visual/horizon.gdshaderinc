// Two atlases, three hand-painted horizons each. Overlap the ends to close the panorama.
uniform sampler2D mountains : source_color, filter_linear, repeat_disable;
uniform int route;
vec3 horizon(float azimuth, float altitude) {
    float offset = route == 0 ? 0.21 : (route == 2 ? 0.62 : (route == 3 ? 0.73 : 0.41));
    float u = fract(azimuth * 2.0 + offset) * 0.93;
    float latitude = (route == 1 ? 0.68 : 0.59) - altitude * 1.58;
    float v = (float(route % 3) + clamp(latitude, 0.012, 0.984)) / 3.0;
    vec3 color = texture(mountains, vec2(u, v)).rgb;
    if (u < 0.07) {
        color = mix(texture(mountains, vec2(u+0.93,v)).rgb, color, smoothstep(0.0, 0.07, u));
    }
    return color;
}

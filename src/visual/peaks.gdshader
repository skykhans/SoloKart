shader_type sky;
#include "res://src/visual/horizon.gdshaderinc"
uniform vec3 tint : source_color;
uniform float night;
uniform float lightning;
void sky() {
    float azimuth = atan(EYEDIR.x,-EYEDIR.z) / TAU;
    float dusk = route == 5 || route == 2 ? night * 0.24 : night;
    vec3 scene = horizon(azimuth, EYEDIR.y);
    vec3 grade = mix(vec3(1.0), tint, 0.19) * mix(vec3(1.), vec3(0.36,0.47,0.78), dusk);
    vec3 haze = mix(vec3(0.8,0.91,1.), scene, 0.42);
    COLOR = mix(scene, haze, smoothstep(0.17, 0.30, -EYEDIR.y)) * grade;
    if (lightning > 0.0 && EYEDIR.y > 0.0) {
        float h = EYEDIR.y;
        float path = h * 0.16 + 0.019 * abs(fract(h * 9.0) - 0.5) + 0.009 * abs(fract(h * 31.0) - 0.5)
            + 0.003 * abs(fract(h * 93.0) - 0.5);
        float bolt = abs(fract(azimuth * 4.0 + 0.42 + path) - 0.5);
        COLOR += lightning * vec3(0.56, 0.72, 1.0) * smoothstep(0.01, 0.12, h)
            * (0.8 * (1.0 - smoothstep(0.0, 0.002, bolt)) + 0.22 * exp(-bolt * 18.0));
    }
}

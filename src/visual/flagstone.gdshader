shader_type spatial;
render_mode cull_disabled;
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://src/visual/horizon.gdshaderinc"
uniform float wet;
uniform float snow;
uniform vec3 sky_tint : source_color = vec3(1.);
void fragment() {
    EMISSION = vec3(0.0);
    vec2 tile = UV * vec2(0.5, 0.85);
    tile.x += 0.5 * mod(floor(tile.y), 2.0);
    float value = texture(aggregate, (floor(tile)+0.5)/256.0).r;
    float grain = texture(aggregate, UV * 0.24).r;
    float moss = texture(aggregate, UV * 0.021).r;
    vec2 seam = min(fract(tile),1.0-fract(tile))*vec2(2.,1.17);
    float gap = min(seam.x,seam.y);
    float aa = max(0.005, fwidth(UV.y)*0.35);
    float grout = smoothstep(0.004,0.02+aa,gap+aa*0.6);
    float relief = smoothstep(0.0,0.04,gap);
    float shade = 0.72+0.17*value+0.12*grain+0.19*moss;
    shade *= mix(0.55,1.,grout) + 0.16*(1.-relief);
    shade *= 1.0 - 0.43*smoothstep(7.,9.2,abs(UV.x));
    vec2 band = vec2((abs(UV.x)-8.6)*1.85,fract(UV.y*0.85)-0.5);
    float diamond = abs(band.x)+abs(band.y);
    float gold = step(8.15,abs(UV.x))*(1.-smoothstep(0.014,0.03+aa,abs(diamond-0.39)));
    ALBEDO = mix(COLOR.rgb,vec3(0.64,0.51,0.27),gold)*shade;
    vec2 marble = abs(fract(UV*vec2(0.047,0.059))*2.0-1.0);
    ALBEDO *= 0.52+0.59*texture(surfaces,(vec2(1.,0.)+.015+marble*.97)/vec2(3.,2.)).rgb;
    ROUGHNESS = 0.79;
    SPECULAR = 0.15;
    if (route == 1 && abs(UV.x) < 7.95) {
        float plank = fract(UV.y * 1.75);
        float fibers = texture(aggregate, UV * vec2(0.031, 0.72)).r;
        float joint = smoothstep(0.0, 0.04 + aa, min(plank, 1.0 - plank) + aa * 0.48);
        vec2 boards = vec2(fract(UV.x * 0.24),fract(UV.y * 0.219));
        vec3 timber = texture(surfaces,(vec2(2.,0.)+.01+boards*.98)/vec2(3.,2.)).rgb;
        ALBEDO = mix(timber,vec3(0.57,0.37,0.31),0.46) * (0.72 + 0.32 * fibers + 0.14 * value) * (0.62 + 0.38 * joint);
    } else if (route == 2 || route == 5) {
        float vein = abs(sin(UV.x * 1.7 + 2.7 * moss + UV.y * 0.37));
        float frost = 1.0 - smoothstep(0.02, 0.085 + aa, vein + aa);
        ALBEDO *= route == 2 ? vec3(1.12, 1.08, 1.06) : vec3(0.63, 0.79, 1.02);
        EMISSION = vec3(0.08, 0.17, 0.24) * frost * smoothstep(2.0, 7.0, abs(UV.x));
        ROUGHNESS = 0.39;
    } else if (route == 4) {
        float line = abs(abs(UV.x) - 6.8 + 0.14 * sin(UV.y * 1.4));
        EMISSION = vec3(0.78, 0.54, 0.16) * (1.0 - smoothstep(0.04, 0.095 + aa, line + aa));
    }
    float tire_path = abs(abs(UV.x)-1.85+0.42*sin(UV.y*0.062));
    float polish = (1.0-smoothstep(0.15,1.2,tire_path)) * grout;
    ROUGHNESS -= 0.14 * polish;
    ALBEDO *= 1.0-0.074*polish;
    if (route == 3) {
        vec2 cell=UV*0.83;
        vec2 petal=(fract(cell)-vec2(value,moss))*vec2(11.,20.);
        ALBEDO=mix(ALBEDO, vec3(1.0,0.58,0.69),smoothstep(5.0,7.5,abs(UV.x))*(1.0-smoothstep(0.42,0.95,length(petal)+aa*6.0)));
    }
    float shade_mask = smoothstep(0.38, 0.68, moss * 0.62 + texture(aggregate, UV * 0.004).r * 0.38);
    ALBEDO *= mix(vec3(1.0), vec3(0.72,0.77,0.92), shade_mask * (0.48 + 0.52*smoothstep(2.,7.,abs(UV.x))));
    if (wet > 0.0 || route == 2 || route == 5) {
        float ripples = texture(aggregate, UV * vec2(0.003, 0.006)).r;
        float pool = wet * smoothstep(0.26, 0.69, ripples * 0.66 + moss * 0.34 + polish*0.09) * grout;
        ALBEDO *= 1.0 - 0.28 * wet;
        ROUGHNESS = mix(0.63, 0.22, pool);
        SPECULAR = mix(0.24, 0.58, pool);
        float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
        vec3 direction = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
        float azimuth = atan(direction.x, -direction.z) / TAU;
        float ripple = texture(aggregate, UV * 0.094 + vec2(0.0, TIME * 0.042)).r;
        direction.y += (grain - 0.5) * 0.021 + (ripple - 0.5) * 0.047;
        vec3 reflection = horizon(azimuth, direction.y) * sky_tint;
        if (route == 2 || route == 5) { pool = 0.24 * grout; ROUGHNESS = 0.38; }
        EMISSION += reflection * vec3(0.57, 0.68, 0.81) * pool * (0.09 + grazing);
    }
    if (snow > 0.0) {
        float bank = smoothstep(4.2, 7.8, abs(UV.x) + 2.3 * (moss - 0.5));
        float frost = snow * smoothstep(0.32, 0.94, bank + 0.46 * moss + 0.18 * grain);
        ALBEDO = mix(ALBEDO, vec3(0.82, 0.91, 1.0) * (0.88 + grain * 0.12), frost);
        ROUGHNESS = 0.93;
    }
    float occlusion = 1.0 - 0.46 * smoothstep(8.38, 9.28, abs(UV.x));
    ALBEDO *= occlusion;
    EMISSION *= occlusion;
}

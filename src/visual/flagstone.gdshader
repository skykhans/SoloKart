shader_type spatial;
render_mode cull_disabled;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wet;
uniform float snow;
void fragment() {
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
    float shade = 0.85+0.10*value+0.10*grain+0.13*moss;
    shade *= mix(0.55,1.,grout) + 0.16*(1.-relief);
    shade *= 1.0 - 0.43*smoothstep(7.,9.2,abs(UV.x));
    vec2 band = vec2((abs(UV.x)-8.6)*1.85,fract(UV.y*0.85)-0.5);
    float diamond = abs(band.x)+abs(band.y);
    float gold = step(8.15,abs(UV.x))*(1.-smoothstep(0.014,0.03+aa,abs(diamond-0.39)));
    ALBEDO = mix(COLOR.rgb,vec3(0.64,0.51,0.27),gold)*shade;
    ROUGHNESS = 0.79;
    SPECULAR = 0.15;
    if (wet > 0.0) {
        float ripples = texture(aggregate, UV * vec2(0.003, 0.006)).r;
        float pool = wet * smoothstep(0.15, 0.84, ripples * 0.7 + moss * 0.3) * grout;
        ALBEDO *= 1.0 - 0.28 * wet;
        ROUGHNESS = mix(0.63, 0.22, pool);
        SPECULAR = mix(0.24, 0.58, pool);
        float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
        EMISSION = vec3(0.11, 0.16, 0.21) * pool * grazing;
    }
    if (snow > 0.0) {
        float bank = smoothstep(4.2, 7.8, abs(UV.x) + 2.3 * (moss - 0.5));
        float frost = snow * smoothstep(0.32, 0.94, bank + 0.46 * moss + 0.18 * grain);
        ALBEDO = mix(ALBEDO, vec3(0.82, 0.91, 1.0) * (0.88 + grain * 0.12), frost);
        ROUGHNESS = 0.93;
    }
}

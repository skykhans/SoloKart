shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 local;
varying vec3 facing;
void vertex() {
    local = VERTEX;
    facing = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 paint(vec2 cell, vec2 uv) {
    return texture(surfaces,(cell + .017 + clamp(uv,0.,1.)*.966)/vec2(3.,2.)).rgb;
}
void fragment() {
    vec3 ink = COLOR.rgb;
    float light = clamp(dot(facing,normalize(vec3(.4,.73,.51)))*.48+.55,0.,1.);
    vec2 uv = vec2(fract(UV.x),UV.y);
    float luminous = 0.0;
    if (UV.x>=6.0) {
        vec2 sail = vec2(min(abs(local.x),abs(local.y))*.38, (length(local.xy)-2.2)/5.9);
        ink = paint(vec2(2.,1.),sail)*1.45;
    } else if (UV.x>=5.0) {
        ink = paint(vec2(1.,1.), vec2(uv.x, abs(fract(uv.y*.5)*2.-1.)));
    } else if (UV.x>=4.0) {
        ink = paint(vec2(0.,1.), uv);
    } else if (UV.x>=3.0) {
        vec3 brocade = paint(vec2(2.,1.), uv);
        vec3 dyed = ink * (.46 + brocade.g);
        ink = mix(dyed,brocade,smoothstep(.28,.75,brocade.r));
        if (COLOR.r>.98 && COLOR.g>.98) { ink=brocade; }
    } else {
        vec2 pos = abs(fract((local.xy + vec2(local.z,0.))*.194)*2.-1.);
        vec3 mottling = paint(vec2(1.,0.),pos);
        ink *= .61 + .46*mottling;
        if (ink.r>.72 && ink.g>.54 && ink.b<.55) { luminous=.21; }
        if (ink.g>.69 && ink.b>.6 && ink.r<.46) { luminous=.35; }
    }
    vec3 light_ink = ink*mix(vec3(.78,.83,1.04),vec3(1.12,1.03,.91),light);
    ALBEDO = light_ink * .73;
    EMISSION = light_ink * (.18+luminous);
    ROUGHNESS = .83;
}

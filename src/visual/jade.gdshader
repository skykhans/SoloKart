shader_type spatial;
render_mode cull_disabled;

varying vec3 local_pos;

void vertex() {
    local_pos = VERTEX;
}

// The rigid assembly stores each part's roughness and metalness in UV.
void fragment() {
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    NORMAL = n;
    float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
    vec3 base = COLOR.rgb;
    ROUGHNESS = UV.x;
    METALLIC = UV.y;
    if (UV.y > 0.4) {
        float sky = smoothstep(-0.18, 0.22, reflect(-VIEW, n).y);
        base *= 0.82 + 0.38 * sky;
        EMISSION = base * (0.13 + 0.24 * rim);
    } else if (UV.x < 0.3) {
        vec3 p = local_pos * 15.0;
        float wave = p.x + 0.7*p.z + sin(p.y + sin(p.z)) + 0.3*sin(3.0*p.y + p.x);
        float vein = smoothstep(0.84, 1.0, sin(wave)) / (1.0 + fwidth(wave));
        base = mix(base, vec3(0.92, 1.0, 0.88), vein * 0.16 + rim * 0.23);
        EMISSION = base * (0.09 + 0.23 * rim);
    } else if (UV.x < 0.45) {
        float strand = local_pos.x * 155.0 + 3.0*sin(local_pos.y*7.0 + local_pos.z*5.0);
        base *= 1.0 + 0.25*sin(strand) / (1.0 + fwidth(strand));
        EMISSION = vec3(0.11, 0.08, 0.06) * rim;
    }
    ALBEDO = base;
}

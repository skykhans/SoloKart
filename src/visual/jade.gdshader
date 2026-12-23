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
    float fill = clamp(dot(n, vec3(-0.46, 0.63, 0.62)), 0.0, 1.0);
    float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
    vec3 base = COLOR.rgb;
    ROUGHNESS = UV.x;
    METALLIC = UV.y;
    if (UV.x > 0.9) {
        float angle = atan(local_pos.y, local_pos.z);
        float tread = angle * 34.0 + abs(local_pos.x) * 14.0;
        float cut = smoothstep(0.52, 0.94, sin(tread)) / (1.0 + fwidth(tread));
        float groove = abs(abs(local_pos.x) - 0.076);
        cut += (1.0 - smoothstep(0.004, 0.012 + fwidth(local_pos.x), groove)) * 0.7;
        base *= 1.0 - cut * 0.42;
        SPECULAR = 0.24;
    } else if (UV.y > 0.4) {
        vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
        float sky = smoothstep(-0.18, 0.22, reflected.y);
        base *= 0.82 + 0.38 * sky;
        float glint = pow(max(0.0, 1.0 - abs(reflected.y - 0.31)), 16.0);
        EMISSION = base * (0.13 + 0.24 * rim + 0.32 * fill) + vec3(0.34, 0.29, 0.19) * glint;
    } else if (UV.x < 0.3) {
        vec3 p = local_pos * 15.0;
        float wave = p.x + 0.7*p.z + sin(p.y + sin(p.z)) + 0.3*sin(3.0*p.y + p.x);
        float vein = smoothstep(0.84, 1.0, sin(wave)) / (1.0 + fwidth(wave));
        base = mix(base, vec3(0.92, 1.0, 0.88), vein * 0.16 + rim * 0.23);
        vec3 reflection = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
        float edge = smoothstep(0.1, 0.42, reflection.y) * (1.0 - smoothstep(0.42, 0.64, reflection.y));
        EMISSION = base * (0.07 + 0.22 * rim + 0.16 * fill) + vec3(0.11, 0.17, 0.16) * edge;
    } else if (UV.x < 0.45) {
        float strand = local_pos.x * 155.0 + 3.0*sin(local_pos.y*7.0 + local_pos.z*5.0);
        base *= 1.0 + 0.25*sin(strand) / (1.0 + fwidth(strand));
        float sheen = pow(max(0.0, 1.0 - abs(n.y - 0.45)), 8.0);
        EMISSION = vec3(0.13, 0.09, 0.065) * (rim + sheen * fill);
    } else if (UV.x < 0.56) {
        float brocade = sin(local_pos.x * 38.0 + sin(local_pos.y * 26.0)) * cos(local_pos.z * 38.0);
        base *= 0.94 + 0.08 * brocade;
        float silk = pow(rim, 1.4) * (0.35 + 0.65 * fill);
        EMISSION = base * (0.04 + 0.18 * silk);
    } else if (abs(UV.x - 0.62) < 0.01) {
        float cel = smoothstep(0.08, 0.55, fill);
        base *= mix(vec3(0.86, 0.72, 0.68), vec3(1.02, 0.99, 0.97), cel);
        EMISSION = base * (0.07 + 0.10 * rim + 0.08 * cel);
    }
    ALBEDO = base;
}

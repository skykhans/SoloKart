shader_type spatial;
render_mode cull_disabled;

varying vec3 local_pos;
uniform sampler2D mountains : source_color, filter_linear_mipmap, repeat_disable;

vec3 panorama(vec3 ray) {
    float u = abs(fract(atan(ray.x, -ray.z) / PI + 0.29) * 2.0 - 1.0);
    return textureLod(mountains, vec2(u, 0.44 - ray.y * 0.88), 2.5).rgb;
}

void vertex() {
    local_pos = VERTEX;
}

// Blender stores roughness and metallic in the two UV channels.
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
        float tread = angle * 28.0 + abs(local_pos.x) * 26.0;
        float detail = 1.0 - smoothstep(0.7, 3.1, fwidth(tread));
        float cut = smoothstep(0.31, 0.82, sin(tread)) * detail;
        float groove = abs(abs(local_pos.x) - 0.076);
        cut += (1.0 - smoothstep(0.004, 0.012 + fwidth(local_pos.x), groove)) * 0.7;
        base *= 1.08 - cut * 0.59 + 0.24 * cos(tread) * detail;
        ROUGHNESS = mix(0.77, 0.96, min(cut, 1.0));
        SPECULAR = 0.24;
    } else if (UV.x > 0.8 && abs(abs(local_pos.x) - 0.236) < 0.002) {
        float ridge = abs(length(local_pos.yz) - 0.369);
        base *= 1.0 + 0.68 * (1.0 - smoothstep(0.002, 0.008, ridge));
    } else if (UV.y > 0.4) {
        vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
        float sky = smoothstep(-0.18, 0.22, reflected.y);
        base *= mix(vec3(0.62, 0.53, 0.47), vec3(1.10, 1.16, 1.22), sky);
        float glint = pow(max(0.0, 1.0 - abs(reflected.y - 0.31)), 16.0);
        EMISSION = base * (0.08 + 0.13 * fill + panorama(reflected) * (0.42 + 0.28 * rim))
            + vec3(0.32, 0.27, 0.17) * glint;
    } else if (UV.x < 0.3) {
        vec3 p = local_pos * 15.0;
        float wave = p.x + 0.7*p.z + sin(p.y + sin(p.z)) + 0.3*sin(3.0*p.y + p.x);
        float vein = smoothstep(0.84, 1.0, sin(wave)) / (1.0 + fwidth(wave));
        base = mix(base, vec3(0.92, 1.0, 0.88), vein * 0.12 + rim * 0.15);
        ROUGHNESS = mix(0.26, 0.14, rim);
        SPECULAR = 0.56;
        vec3 reflection = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
        base *= 0.72 + 0.32 * smoothstep(-0.12, 0.24, reflection.y);
        float edge = smoothstep(0.1, 0.42, reflection.y) * (1.0 - smoothstep(0.42, 0.64, reflection.y));
        float lacquer = smoothstep(0.28, 0.36, reflection.y) * (1.0 - smoothstep(0.36, 0.43, reflection.y));
        METALLIC = 0.38;
        EMISSION = base * (0.04 + 0.13 * fill) + panorama(reflection) * (0.07 + 0.31 * rim + 0.12 * edge + 0.22 * lacquer);
    }
    // Bodywork close to the undertray and inside the wheel arches gets less ambient light.
    float low_panel = (1.0 - smoothstep(0.26, 0.7, local_pos.y)) * smoothstep(0.38, 0.76, abs(local_pos.x));
    float arch = 1.0 - smoothstep(0.29, 0.62, abs(abs(local_pos.z) - 0.94));
    ALBEDO = base * (1.0 - low_panel * (0.17 + 0.32 * arch));
}

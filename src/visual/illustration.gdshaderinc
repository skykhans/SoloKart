// Sky bounce and a thin reflected rim, shared by skin, hair, silk and enamel.
vec3 skylight(vec3 n, vec3 view, vec3 base, float edge) {
    float rim = pow(1.0 - clamp(dot(n,view),0.0,1.0), 3.2);
    float high = smoothstep(-0.42,0.72,n.y);
    vec3 reflected = mix(vec3(.34,.52,.89), vec3(1.0,.78,.46), high);
    return base * vec3(.24,.22,.20) + reflected * edge * rim + vec3(.027,.043,.081)*high;
}

void light() {
    float cosine = dot(NORMAL, LIGHT);
    float wash = .12 + .47*smoothstep(-.34,.25,cosine) + .41*max(0.0,cosine);
    DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * (wash / PI) * ATTENUATION;
}

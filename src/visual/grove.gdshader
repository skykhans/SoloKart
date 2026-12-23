shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D trees : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 cell;
void vertex() {
    vec3 root = MODEL_MATRIX[3].xyz;
    float sway = sin(TIME * 1.4 + dot(root.xz,vec2(0.5,0.3)));
    vec3 right = normalize(cross(vec3(0,1,0),INV_VIEW_MATRIX[2].xyz));
    vec3 offset = right * (VERTEX.x * length(MODEL_MATRIX[0].xyz) + sway * 0.055 * (1.-UV.y));
    offset.y = VERTEX.y * length(MODEL_MATRIX[1].xyz);
    POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(root + offset, 1.0);
    NORMAL = vec3(0., 1., 0.);
    cell = round(COLOR.rg * vec2(2.,1.));
    if (COLOR.b > 0.5) { UV.x = 1.-UV.x; }
}
void fragment() {
    vec4 paint = texture(trees, (cell + 0.006 + 0.988*UV)/vec2(3.,2.));
    ALBEDO = paint.rgb * 0.62;
    EMISSION = paint.rgb * (cell.x == 2.0 ? 0.57 : 0.38);
    ALPHA = paint.a;
    ALPHA_SCISSOR_THRESHOLD = 0.41;
}

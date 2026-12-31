shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
    vec2 p=UV*2.0-1.0;
    float d=length(p*vec2(0.90,0.84));
    float a=(1.0-smoothstep(0.38,1.08,d))*0.56;
    ALBEDO=vec3(0.008,0.012,0.019);
    ALPHA=a;
}

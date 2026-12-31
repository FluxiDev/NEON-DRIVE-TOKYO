shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment(){
 vec2 a=abs(UV*2.-1.);
 float d=length(max(a-vec2(.38,.47),vec2(0.)));
 ALBEDO=vec3(.002,.003,.006);
 ALPHA=(1.-smoothstep(.02,.53,d))*.84;
}

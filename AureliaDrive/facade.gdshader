shader_type spatial;
uniform vec4 tint : source_color = vec4(0.19,0.22,0.26,1.0);
uniform float night : hint_range(0.0,1.0) = 0.2;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p,vec2(41.7,289.1)))*43758.5453); }
void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    float horizontal=abs(wn.x)>abs(wn.z)?wp.z:wp.x;
    vec2 grid=vec2(horizontal/1.65,wp.y/2.75);
    vec2 cell=fract(grid);
    vec2 aa=clamp(fwidth(grid),vec2(0.002),vec2(0.20));
    float pane=smoothstep(0.12-aa.x,0.12+aa.x,cell.x)*(1.0-smoothstep(0.88-aa.x,0.88+aa.x,cell.x))
        *smoothstep(0.20-aa.y,0.20+aa.y,cell.y)*(1.0-smoothstep(0.83-aa.y,0.83+aa.y,cell.y));
    pane*=1.0-step(0.6,abs(wn.y));
    float variation=hash(floor(grid));
    float fresnel=pow(1.0-max(dot(NORMAL,VIEW),0.0),3.0);
    float reflection_band=0.5+0.5*sin(horizontal*0.18+wp.y*0.33);
    vec3 glass=mix(vec3(0.027,0.065,0.095),vec3(0.13,0.22,0.29),variation*0.55+reflection_band*0.35);
    glass=mix(glass,vec3(0.29,0.23,0.22),fresnel*0.48);
    ALBEDO=mix(tint.rgb,glass,pane);
    METALLIC=mix(0.12,0.62,pane);
    ROUGHNESS=mix(0.72,0.19,pane);
    EMISSION=vec3(1.0,0.49,0.20)*pane*step(0.54,variation)*night*0.9;
}

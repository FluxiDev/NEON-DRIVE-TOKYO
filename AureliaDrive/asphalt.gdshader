shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float wetness : hint_range(0.0, 1.0) = 0.3;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
        mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
    vec2 p=world_pos.xz;
    float grain=noise(p*47.0);
    float patchiness=noise(p*0.19)*0.6+noise(p*0.63)*0.4;
    float puddle=smoothstep(0.43,0.70,patchiness)*wetness;
    ALBEDO=mix(vec3(0.043,0.050,0.061)*(0.77+grain*0.32+patchiness*0.18),vec3(0.035,0.044,0.057),puddle);
    ROUGHNESS=mix(0.88-grain*0.12,0.12,puddle);
    METALLIC=0.07+puddle*0.15;
    SPECULAR=0.18;
}

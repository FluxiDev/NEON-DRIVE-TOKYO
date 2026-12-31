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
    float distance_fade=1.0-smoothstep(12.0,65.0,length(VERTEX));
    float grain=mix(0.5,noise(p*47.0),distance_fade);
    float patchiness=noise(p*0.19)*0.6+noise(p*0.63)*0.4;
    float puddle=smoothstep(0.43,0.70,patchiness)*wetness;
    float repair=smoothstep(0.73,0.79,noise(p*0.047+vec2(12.0,3.0)));
    float seam=1.0-smoothstep(0.008,0.030,abs(fract(p.x/6.0+noise(vec2(p.y*0.18,7.0))*0.018)-0.5)*6.0);
    seam*=smoothstep(0.48,0.7,noise(p*0.13))*distance_fade;
    vec3 asphalt=vec3(0.055,0.061,0.070)*(0.82+grain*0.20+patchiness*0.18-repair*0.13-seam*0.28);
    ALBEDO=mix(asphalt,vec3(0.038,0.046,0.057),puddle);
    ROUGHNESS=mix(0.87-grain*0.14,0.13,puddle);
    METALLIC=0.04+puddle*0.10;
    SPECULAR=0.32;
}

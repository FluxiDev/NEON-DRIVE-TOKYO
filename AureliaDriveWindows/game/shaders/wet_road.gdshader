shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
 vec2 p=world_pos.xz;
 float grain=noise(p*95.0);
 float patches=noise(p*.13)*.60+noise(p*.43)*.30+noise(p*1.1)*.10;
 float wet=smoothstep(.43,.64,patches);
 ALBEDO=mix(vec3(.032,.039,.045),vec3(.073,.080,.088),grain*.35+patches*.35)*(1.0-wet*.34);
 ROUGHNESS=mix(.73,.09,wet);
 METALLIC=wet*.12;
 float fade=1.0-smoothstep(.008,.045,length(fwidth(p)));
 NORMAL_MAP=vec3(.5+(grain-.5)*.035*fade,.5+(noise(p*91.0+2.0)-.5)*.035*fade,1.0);
}

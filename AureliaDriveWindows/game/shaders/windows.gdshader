shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float rnd(vec2 p){return fract(sin(dot(p,vec2(23.17,87.31)))*43758.31);}
void fragment(){
 vec2 uv=vec2(wp.x+wp.z,wp.y);
 vec2 id=floor(uv*vec2(.21,.30));
 float r=rnd(id);
 float streak=fract(uv.y*.30);
 vec3 cold=mix(vec3(.055,.105,.15),vec3(.18,.30,.34),r*.55+streak*.25);
 ALBEDO=cold;
 METALLIC=.52;
 ROUGHNESS=.15+r*.13;
 if(r>.91){EMISSION=vec3(.42,.23,.10)*.22;}
}

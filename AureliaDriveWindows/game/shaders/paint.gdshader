shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 pigment : source_color = vec3(1.,.32,.02);
uniform float satin = 0.0;
uniform float water = 1.0;
varying vec3 local;
float hash(vec3 p){
 p=fract(p*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.x+p.y)*p.z);
}
uniform float dent=0.;
void vertex(){
 local=VERTEX;
 VERTEX.z+=dent*smoothstep(2.04,2.29,-VERTEX.z)*(.71+.29*sin(VERTEX.x*31.));
}
void fragment(){
 vec3 N=normalize(NORMAL);
 float rim=pow(1.-clamp(dot(N,VIEW),0.,1.),3.);
 float detail=1.-smoothstep(.002,.012,length(fwidth(local)));
 float flake=hash(floor(local*620.));
 vec2 q=vec2(local.x+.6*local.y,local.z+.83*local.y)*98.;
 float bead=smoothstep(.22,.04,length(fract(q)-.5))*step(.84,hash(vec3(floor(q),8.)))*detail*water;
 ALBEDO=pigment*(.74+.28*rim+.09*detail*flake);
 ROUGHNESS=mix(.205,.51,satin)+detail*(flake-.5)*.064-bead*.09;
 METALLIC=mix(.54,.24,satin);
 SPECULAR=.53;
 CLEARCOAT=mix(.92,.09,satin);
 CLEARCOAT_ROUGHNESS=.10+.36*satin;
 NORMAL=normalize(N+vec3((fract(q)-.5)*bead*.7,0.));
}

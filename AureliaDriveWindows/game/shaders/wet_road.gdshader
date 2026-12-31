shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D mirror_map : source_color,filter_linear,repeat_disable;
uniform bool mirrored=false;
uniform bool ocean=false;
uniform float water=1.;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float sample_g(vec2 p){return texture(grain,p).r;}
float band(float x,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(x));}
void fragment(){
 vec2 p=wp.xz;
 vec2 grid=abs(mod(p+40.,80.)-40.);
 float x=min(grid.x,grid.y);
 float z=max(grid.x,grid.y);
 vec2 axis=grid.x<grid.y?p:p.yx;
 float aa=clamp(length(fwidth(p))*.26,.004,.18);
 float centre=band(x-.125,.054,aa)*smoothstep(10.,10.4,z);
 float stripe=band(x-7.5,.075,aa)*smoothstep(9.7,10.,z);
 stripe+=band(x-3.85,.068,aa)*step(.51,fract((z+2.)/7.9))*smoothstep(12.,12.5,z);
 float crossing=band(z-9.2,1.32,aa)*band(x,7.15,aa)*band(fract((x+.08)/1.01)-.5,.29,aa);
 float stop=band(z-11.49,.18,aa)*band(x-3.85,3.54,aa);
 float erosion=sample_g(p*.29+5.9);
 float micro=sample_g(p*2.8);
 float pebble=sample_g(p*1.01);
 float grooves=sample_g(axis*vec2(.084,.013));
 float pool=sample_g(p*vec2(.010,.012))*.58+sample_g(p*.063)*.26+.16*erosion;
 float ruts=band(abs(mod(x,3.85)-1.925)-.81,.16,.135);
 pool+=.11*smoothstep(5.2,8.,x)-ruts*.047;
 float wet=water*smoothstep(.537,.695,pool);
 float oil=water*smoothstep(.318,.645,pool);
 float worn=smoothstep(.19,.42,erosion*.43+micro*.57);
 float paint=clamp(max(stripe,max(crossing,stop))+centre,0.,1.)*worn;
 vec3 tar=vec3(.035,.044,.058)*(.04+.52*grooves+.62*micro+.53*pebble+.22*erosion-.20*ruts);
 vec3 line=mix(vec3(.64,.665,.665),vec3(.99,.53,.064),step(.08,centre));
 ALBEDO=mix(tar,line,paint*.86)*(1.-.49*oil);
 ROUGHNESS=mix(.81-.20*oil,.29,wet)+paint*.039;
 SPECULAR=.33+.22*wet;
 vec2 grad=vec2(pebble-.5,micro-.5);
 vec2 ripple=vec2(erosion-.5,sample_g(p*.42)-.5);
 float sheen=(.012+.047*oil+.35*wet)*(.99-paint*.5);
 if(ocean){
  vec2 sea_uv=p*vec2(.074,.36);
  ripple=vec2(sample_g(sea_uv+TIME*.019)-.5,sample_g(sea_uv*1.8-TIME*.023)-.5);
  grad=ripple*.84;
  ALBEDO=vec3(.006,.065,.092);
  ROUGHNESS=.175;
  sheen=.69;
 }
 float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 NORMAL_MAP=vec3(.5+grad*(ocean?.52:.16-.12*wet),1.);
 if(mirrored){
  vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
  vec2 tap=uv+(ocean?vec2(.026,.19):vec2(.005,.014))*ripple+grad*.003;
  float blur=.001+(.009-.007*wet);
  vec3 refl=texture(mirror_map,tap).rgb*.5;
  refl+=.25*(texture(mirror_map,tap+vec2(.0,blur)).rgb+texture(mirror_map,tap-vec2(.0,blur)).rgb);
  EMISSION=refl*sheen*(.32+.95*fresnel);
  SPECULAR*=.25;
  ROUGHNESS=max(ROUGHNESS,.29);
 }
}

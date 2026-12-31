shader_type sky;
uniform vec3 sun_dir = vec3(.32,.17,-.93);
uniform int hour = 0;
uniform sampler2D clouds : repeat_enable,filter_linear_mipmap;
void sky(){
 vec3 d=EYEDIR;
 float h=max(.0,d.y);
 float cone=max(0.,dot(d,sun_dir));
 float dist=length(d-sun_dir);
 vec3 top=vec3(.029,.095,.257);
 vec3 mid=vec3(.154,.237,.51);
 vec3 rim=vec3(.91,.294,.13);
 vec3 pink=vec3(1.,.51,.358);
 vec3 shade=vec3(.283,.205,.306);
 vec3 flare=vec3(1.,.47,.138);
 if(hour==1){
  top=vec3(.027,.199,.56); mid=vec3(.186,.486,.926);rim=vec3(.748,.876,1.);
  pink=vec3(1.33,1.35,1.34); shade=vec3(.48,.62,.82); flare=vec3(1.,.885,.65);
 }else if(hour==2){
  top=vec3(.003,.007,.034);mid=vec3(.015,.028,.092);rim=vec3(.113,.087,.189);
  pink=vec3(.099,.118,.185);shade=vec3(.008,.015,.048);flare=vec3(.25,.45,.86)*.19;
 }
 vec3 col=mix(rim,mid,smoothstep(.00,.38,h));
 col=mix(col,top,smoothstep(.25,.84,h));
 vec2 q=d.xz/(max(d.y,.0)+.051)*vec2(.066,.139)+vec2(.243,.59);
 float n=texture(clouds,q).r*.68+texture(clouds,q*2.88).r*.22+texture(clouds,q*7.8).r*.10;
 float cover=smoothstep(.455,.611,n)*smoothstep(.013,.108,h);
 float edge=clamp(1.07-4.1*(n-.46),0.,1.);
 vec3 cloud=mix(shade,pink,edge*.61+.37*cone);
 col=mix(col,cloud,cover*.88);
 col+=flare*(.29*pow(cone,7.)+.76*pow(cone,81.)+.002/(.002+dist*dist))*(1.-cover*.53);
 col+=mix(flare,vec3(1.),.38)*(1.-smoothstep(.021,.023,dist))*(hour==2?1.95:16.);
 if(d.y<0.) col=mix(col,vec3(.039,.052,.082)*(hour==2?.13:1.),smoothstep(0.,.11,-d.y));
 COLOR=col;
}

shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec3 wp;
uniform float lamps=0.4;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float hash(vec2 p){ vec3 a=fract(vec3(p.xyx)*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z); }
void fragment(){
 vec3 n=abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec2 p=vec2(n.z>n.x?wp.x:wp.z,wp.y-.35);
 vec2 q=p/vec2(2.35,3.2);
 vec2 id=floor(q);
 vec2 f=fract(q);
 float pane=hash(id);
 float mask=step(.024, f.x)*step(.021,1.-f.x)*step(.135,f.y)*step(.08,1.-f.y);
 float glow=step(.71,pane);
 float curtains=smoothstep(.43,.51,hash(id+50.))*step(.6,f.x);
 vec3 tint=mix(vec3(.016,.043,.071),vec3(.09,.168,.201),hash(id+2.));
 tint*=.55+.45*f.y;
 tint*=1.-.24*curtains;
 tint+=vec3(.08,.095,.102)*step(.02,f.y)*step(f.y,.044);
 ALBEDO=mix(vec3(.029,.044,.061),tint,mask);
 ROUGHNESS=mix(.43,.117+.058*pane,mask);
 METALLIC=.54*mask;
 float blinds=.75+.25*smoothstep(.15,.16,fract(f.y*17.));
 EMISSION=lamps*mask*(glow*(.46+.48*blinds)*vec3(1.,.51,.205)*(.24+.76*f.y)+vec3(.038,.088,.12)*pane);
}

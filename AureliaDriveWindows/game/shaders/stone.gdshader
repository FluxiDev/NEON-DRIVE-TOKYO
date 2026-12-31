shader_type spatial;
varying vec3 wp;
uniform vec3 dye:source_color;
uniform bool paving=false;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
 vec3 n=abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec2 p=n.y>.6?wp.xz:vec2(n.z>n.x?wp.x:wp.z,wp.y);
 vec2 uv=p*(paving?vec2(1.05,.75):vec2(.205,.3125));
 vec2 cell=abs(fract(uv)-.5);
 float seams=1.-smoothstep(.485,.499,max(cell.x,cell.y));
 float coarse=texture(grain,p*.12).r;
 float sand=texture(grain,p*1.65).r;
 ALBEDO=dye*(.69+.38*coarse+.26*sand)*mix(paving?.61:.82,1.,seams);
 ROUGHNESS=.55+.28*sand;
 NORMAL_MAP=vec3(.5+.13*(sand-.5),.5+.13*(coarse-.5),1.);
}

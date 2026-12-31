extends RefCounted

# A ringed tapered trunk with the same lean as its crown.
static func trunk(lean):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 35:
  var y=j*.24
  for k in 9:
   var quad=[]
   for idx in [0,1,2,3]:
    var a=(k+int(idx>1))*TAU/9
    var u=(y+float(idx%2)*.24)/8.4
    var r=.211-.094*u+.055*pow(1.-u,12)+(.023 if idx%2==1 else 0.)
    quad.append(Vector3(lean*u*u+r*cos(a),u*8.4,r*sin(a)))
   for n in [0,2,1,1,2,3]: st.add_vertex(quad[n])
 st.generate_normals()
 return st.commit()

static func crown(seed_value,lean):
 var r=RandomNumberGenerator.new()
 r.seed=seed_value
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for f in 18:
  var angle=f*2.39996+r.randf_range(-.19,.19)
  var dir=Vector3(cos(angle),0,sin(angle))
  var side=Vector3(-dir.z,0,dir.x)
  var length=r.randf_range(2.65,4.27)*(1.-.37*(f%4)/3.)
  var lift=.27+(f%4)*.26+r.randf_range(-.12,.13)
  var base=Vector3(lean,8.35,0)
  var green=[Color("225539"),Color("669134"),Color("407731"),Color("819c38")][f%4]
  for k in 23:
   var u=float(k)/23
   var a=base+dir*length*u+Vector3.UP*length*(lift*u-.87*u*u)
   var t=u+1./23
   var b=base+dir*length*t+Vector3.UP*length*(lift*t-.87*t*t)
   st.set_color(green.darkened(.22))
   for v in [a-side*.029,a+side*.029,b,b,b+side*.022,a+side*.029]: st.add_vertex(v)
   for s in [-1,1]:
    var blade=(side*s*.77+dir*.50-Vector3.UP*(.24+.56*u))*sin(PI*(u*.87+.08))*r.randf_range(.75,1.11)
    var mid=a+blade*.49+Vector3.UP*.13
    var tip=a+blade
    st.set_color(green.lightened(r.randf_range(0,.15)))
    for v in [a,mid-dir*.077,b,b,mid-dir*.077,mid+dir*.10,mid-dir*.077,tip,mid+dir*.10]: st.add_vertex(v)
 st.generate_normals()
 return st.commit()

static func agave():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for n in 39:
  var a=n*2.39996
  var axis=Vector3(sin(a),0,cos(a))
  var side=Vector3(axis.z,0,-axis.x)
  var u=float(n%7)/7.
  var mid=axis*(.21+.23*u)+Vector3.UP*(.36+.2*u)
  var tip=axis*(.96-.61*u)+Vector3.UP*(.36+u*.88)
  st.set_color([Color("427338"),Color("245f38"),Color("5e963e")][n%3])
  for s in [-1,1]:
   for v in [Vector3.ZERO,mid,mid+side*s*.106-Vector3.UP*.065,mid,tip,mid+side*s*.106-Vector3.UP*.065]: st.add_vertex(v)
 st.generate_normals()
 return st.commit()

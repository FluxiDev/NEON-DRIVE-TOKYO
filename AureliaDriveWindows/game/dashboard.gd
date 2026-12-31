extends Control
# HUD in logical viewport units, scaled by the project's canvas transform.
const MINT=Color("78ffe1")
const GOLD=Color("ff9c54")
const WHITE=Color("f6fbff")
const MUTED=Color("b1c2d0")
const INK=Color(.018,.035,.068,.88)
var g
var bold=SystemFont.new()
var regular=SystemFont.new()
var panel
var header
var initial_hint=0.
var orbit=0.
var readout=0.
var hide_instruments=false
var menu=""

func setup(game):
 g=game
 bold.font_names=PackedStringArray(["Bahnschrift","Arial"])
 bold.font_weight=700
 regular.font_names=PackedStringArray(["Segoe UI","Arial"])
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 header=HBoxContainer.new()
 add_child(header)
 header.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 header.add_theme_constant_override("separation",5)
 header.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 header.offset_right=-24
 header.offset_left=-24
 header.offset_top=23
 header.offset_bottom=60
 action(header,"GARÁZS   G",func():g.open_menu("garage"))
 action(header,"BEÁLLÍTÁSOK",func():g.open_menu("settings"))
 action(header,"MENÜ   ESC",func():g.open_menu("pause"))

func box(col,edge=Color.TRANSPARENT):
 var s=StyleBoxFlat.new()
 s.bg_color=col
 s.set_corner_radius_all(5)
 s.set_border_width_all(1)
 s.border_color=edge
 s.content_margin_left=15
 s.content_margin_right=15
 s.content_margin_top=8
 s.content_margin_bottom=8
 return s

func action(holder,txt,fn,active=false):
 var b=Button.new()
 b.focus_mode=Control.FOCUS_NONE
 b.text=txt
 b.add_theme_font_override("font",bold)
 b.add_theme_font_size_override("font_size",14)
 b.add_theme_stylebox_override("normal",box(MINT if active else Color(.025,.055,.09,.8),Color(1,1,1,.14)))
 b.add_theme_stylebox_override("hover",box(Color("266c6b"),MINT))
 b.add_theme_stylebox_override("pressed",box(Color("19645e")))
 b.add_theme_color_override("font_color",INK if active else WHITE)
 b.add_theme_color_override("font_hover_color",WHITE)
 b.pressed.connect(fn)
 holder.add_child(b)
 return b
func label(holder,txt,sz,color=WHITE):
 var l=Label.new()
 l.text=txt
 l.add_theme_color_override("font_color",color)
 l.add_theme_font_size_override("font_size",sz)
 l.add_theme_font_override("font",bold if sz>18 else regular)
 holder.add_child(l)
 return l
func gap(holder,h):
 var spacer=Control.new()
 spacer.custom_minimum_size.y=h
 holder.add_child(spacer)
func text(p,txt,sz,color=WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,w=-1):
 draw_string(bold,p+Vector2(1,2),txt,align,w,sz,Color(.02,.035,.065,.64))
 draw_string(bold,p,txt,align,w,sz,color)
func marker(p,angle,col):
 var points=PackedVector2Array()
 for v in [Vector2(0,-11),Vector2(8,9),Vector2(0,5),Vector2(-8,9)]: points.append(p+v.rotated(angle))
 draw_colored_polygon(points,col)
func _process(dt):
 if not g:return
 if not g.paused: initial_hint+=dt
 if menu=="garage": orbit+=dt
 readout=lerpf(readout,abs(g.speed),minf(1.,dt*10.))
 queue_redraw()
func _draw():
 if not g: return
 if menu!="":
  for i in 106:
   draw_rect(Rect2(i*5,0,5,size.y),Color(.012,.024,.044,.98*(1.-smoothstep(66.,106.,i))))
  draw_rect(Rect2(0,0,5,size.y),MINT)
  return
 if hide_instruments:return
 var pos=Vector2(28,27)
 for i in 68: draw_rect(Rect2(0,i*2.,size.x,2.),Color(.014,.028,.056,.43*pow(1.-i/68.,1.5)))
 for i in 3:
  var left=pos+Vector2(i*9,0)
  draw_colored_polygon([left+Vector2(7,0),left+Vector2(13,0),left+Vector2(6,23),left+Vector2(0,23)],MINT if i==0 else WHITE)
 text(pos+Vector2(39,22),"NEON DRIVE",26)
 text(pos+Vector2(41,40),"A U R E L I A     /     C O A S T",11,MINT)
 var a=Vector2(112,size.y-112)
 draw_circle(a,84.,INK,true,-1,true)
 for i in range(-4,5):
  var y=(i*80.-g.pos.y)*.71
  var x=(i*80.-g.pos.x)*.71
  if abs(y)<79.:
   var dx=sqrt(79.*79.-y*y)
   draw_line(a+Vector2(-dx,y),a+Vector2(dx,y),Color("506174"),9.,true)
  if abs(x)<79.:
   var dy=sqrt(79.*79.-x*x)
   draw_line(a+Vector2(x,-dy),a+Vector2(x,dy),Color("506174"),9.,true)
 for i in range(-77,78):
  var v=(i/.71)+g.pos.y
  var dy=sqrt(78.*78.-i*i)
  var start=maxf(-dy,(16.-g.pos.x)*.71)
  var finish=minf(dy,(64.-g.pos.x)*.71)
  if start<finish and abs(fposmod(v+40.,80.)-40.)>8.: draw_line(a+Vector2(start,i),a+Vector2(finish,i),Color("205369"),1.)
 for t in g.traffic:
  var pt=(Vector2(t.position.x,t.position.z)-g.pos)*.71
  if pt.length()<76.: draw_circle(a+pt,2.4,WHITE,true,-1,true)
 draw_arc(a,81.,0,TAU,96,Color(1,1,1,.36),1.4,true)
 draw_arc(a,83.,3.86,5.55,42,MINT,2.4,true)
 text(a+Vector2(-5,-66),"N",12,WHITE)
 marker(a,-g.heading,MINT)
 text(Vector2(28,size.y-210),"CORAL BAY" if g.pos.x>-62. and g.pos.x<128. else "DOWNTOWN",17)
 var c=size-Vector2(126,115)
 draw_circle(c,91.,Color(.013,.035,.067,.78),true,-1,true)
 var rpm=850.+fposmod(readout,9.)*560.
 var gear="R" if g.road_speed<-.2 else ("N" if readout<.16 else str(clampi(int(readout/9.)+1,1,7)))
 for i in 54:
  var t=i/54.
  var begin=2.44+4.57*t
  var colour=GOLD if i>45 else MINT
  draw_arc(c,85.,begin,begin+.065,4,colour if t<rpm/7000. else Color(1.,.50 if i>45 else 1.,.30 if i>45 else 1.,.31),6.,true)
 text(c+Vector2(-80,15),"%03d" % roundi(readout*3.6),59,WHITE,HORIZONTAL_ALIGNMENT_CENTER,160)
 text(c+Vector2(-62,38),"K M / H",12,MUTED,HORIZONTAL_ALIGNMENT_CENTER,124)
 text(c+Vector2(-62,-37),"FOKOZAT   "+gear,15,MINT,HORIZONTAL_ALIGNMENT_CENTER,124)
 text(c+Vector2(-71,69),"%d RPM" % (roundi(rpm/10.)*10),13,WHITE,HORIZONTAL_ALIGNMENT_CENTER,142)
 if g.indicator!=0 and sin(g.tick*TAU*1.6)>0.: marker(c+Vector2(g.indicator*51,-41),g.indicator*PI/2,MINT)
 if initial_hint<8. and size.x>940.:
  var hint="W / S    Gáz és fék       A / D    Kormány       C    Kamera       F9    Film"
  draw_style_box(box(Color(.01,.027,.049,.76)),Rect2(size.x/2.-257,size.y-66,514,36))
  text(Vector2(size.x/2.-257,size.y-43),hint,14,WHITE,HORIZONTAL_ALIGNMENT_CENTER,514)

func open(which):
 menu=which
 header.visible=false
 if is_instance_valid(panel):
  remove_child(panel)
  panel.queue_free()
 panel=VBoxContainer.new()
 panel.position=Vector2(36,58)
 panel.custom_minimum_size.x=331
 panel.add_theme_constant_override("separation",9)
 add_child(panel)
 label(panel,"N E O N   D R I V E     /     C O A S T",14,MINT)
 var names={"garage":"Garázs","settings":"Beállítások","pause":"Szünet","credits":"Licencek"}
 label(panel,names[which],39)
 gap(panel,9)
 if which=="pause":
  action(panel,"Vezetés folytatása",g.close_menu,true)
  action(panel,"Garázs",func():g.open_menu("garage"))
  action(panel,"Beállítások",func():g.open_menu("settings"))
  action(panel,"Parti üldözés   /   F9",g.fx.begin)
  action(panel,"Készítők és licencek",func():g.open_menu("credits"))
  action(panel,"Kilépés a játékból",func():get_tree().quit())
  gap(panel,10)
  label(panel,"Space   Kézifék      C   Kamera      F   Fényszóró",14,MUTED)
  label(panel,"Q / E   Irányjelző      R   Visszaállítás      H   HUD",14,MUTED)
 elif which=="settings":
  label(panel,"GRAFIKAI MINŐSÉG",13,MUTED)
  var row=HBoxContainer.new()
  panel.add_child(row)
  for i in 4:
   var j=i
   var btn=action(row,["Low","Medium","High","Ultra"][i],func():g.quality=j;g.apply_quality();open(menu),g.quality==i)
   btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  gap(panel,6)
  label(panel,"NAPSZAK",13,MUTED)
  var time=HBoxContainer.new()
  panel.add_child(time)
  for i in 3:
   var j=i
   var btn=action(time,["Naplemente","Nappal","Éjszaka"][i],func():g.time_mode=j;g.apply_time();open(menu),g.time_mode==i)
   btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  gap(panel,6)
  action(panel,"Útfelület     /     "+("Eső után" if g.wet else "Száraz"),func():g.set_wet(not g.wet);open(menu))
  action(panel,"Teljes képernyő váltása",func():
   var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
   DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
   g.save_prefs())
  action(panel,"Vissza a játékba",g.close_menu,true)
 elif which=="garage":
  var names_paint=["Aurelia Orange","Red Meteor","Yellow Lightning","Stealth Shadow","White Blizzard","Sakura Pulse","Aurora Shift"]
  label(panel,"FÉNYEZÉS",13,MUTED)
  label(panel,names_paint[g.selected],23)
  var row=HBoxContainer.new()
  panel.add_child(row)
  row.add_theme_constant_override("separation",7)
  for i in 7:
   var j=i
   var b=action(row,"",func():g.set_paint(j);open(menu))
   b.tooltip_text=names_paint[i]
   b.custom_minimum_size=Vector2(41,41)
   var s=box(g.COLORS[i],MINT if i==g.selected else Color(.61,.74,.8,.42))
   s.set_border_width_all(4 if i==g.selected else 1)
   b.add_theme_stylebox_override("normal",s)
   b.add_theme_stylebox_override("hover",box(g.COLORS[i].lightened(.28),WHITE))
  gap(panel,16)
  action(panel,"Motorhangolás     /     %d / 5" % g.tune,func():g.tune=(g.tune+1)%6;g.save_prefs();open(menu))
  action(panel,"Ültetés     /     %d mm" % (g.ride*18),func():g.ride=(g.ride+1)%4;g.save_prefs();open(menu))
  action(panel,"Nézetváltás",func():orbit+=PI/.14)
  gap(panel,6)
  action(panel,"Vissza a játékba",g.close_menu,true)
 elif which=="credits":
  label(panel,"Aurelia Drive    /    Godot Engine 4.8",15,MUTED)
  var notice=TextEdit.new()
  notice.editable=false
  notice.custom_minimum_size=Vector2(336,304)
  notice.text=FileAccess.get_file_as_string("res://licenses/GODOT_NOTICE.txt")
  panel.add_child(notice)
  action(panel,"Vissza a menübe",func():g.open_menu("pause"))
func close():
 if is_instance_valid(panel):
  remove_child(panel)
  panel.queue_free()
 panel=null
 menu=""
 header.visible=not hide_instruments
 orbit=0.


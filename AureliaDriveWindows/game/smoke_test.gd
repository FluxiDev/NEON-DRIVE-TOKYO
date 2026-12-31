extends SceneTree
# Automated scene-level regression test. Run with an isolated APPDATA directory.
func _initialize():
 call_deferred("run_test")
func check(condition,description):
 if not condition:
  push_error("FAIL "+description)
  quit(1)
  return false
 print("PASS ",description)
 return true
func run_test():
 var game=load("res://main.tscn").instantiate()
 root.add_child(game)
 await physics_frame
 await physics_frame
 if not check(game.wheels.size()==4 and game.traffic.size()==23 and game.body_mats.size()>=1,"import and traffic"):return
 for w in game.wheels:
  for child in w.get_children():
   if child is MeshInstance3D and child.get_active_material(0) in game.body_mats:
    push_error("Fender attached to wheel")
    quit(1)
    return
 print("PASS fender separation")
 var initial=game.pos
 Input.action_press("accelerate")
 for i in 90: await physics_frame
 Input.action_release("accelerate")
 Input.action_press("left")
 for i in 30: await physics_frame
 Input.action_release("left")
 var left=game.heading
 Input.action_press("right")
 for i in 60: await physics_frame
 Input.action_release("right")
 if not check(initial.distance_to(game.pos)>12 and left>0 and game.heading<left,"throttle and A/D"):return
 for m in ["settings","garage","credits","pause"]:
  game.open_menu(m)
  await process_frame
  if not check(game.dash.panel.get_child_count()>3 and game.paused,m):return
 game.close_menu()
 for q in 4:
  game.quality=q
  game.apply_quality()
 for t in 3:
  game.time_mode=t
  game.apply_time()
 for i in 7:game.set_paint(i)
 game.set_wet(false)
 if not check(game.atmos.road.get_shader_parameter("water")==0.,"dry road"):return
 var p=game.pos
 var v=game.velocity2
 game.fx.begin()
 var top=0.
 var elapsed=0.
 for i in 1130:
  game.fx.sequence(1./60.)
  elapsed+=1./60.
  top=max(top,game.car.position.y)
  if not game.fx.movie:break
 if not check(game.fx.seen_impact and top>1.3 and elapsed>18.49,"F9 impact and jump"):return
 if not check(not game.fx.movie and game.pos==p and game.velocity2==v and game.time_mode==2 and not game.wet and game.selected==6,"restore after film"):return
 game.fx.begin()
 game.fx.sequence(.1)
 game.fx.end()
 if not check(game.ui.visible and not game.fx.cruiser.node.visible and game.pos==p,"cancel film"):return
 var verify=ConfigFile.new()
 if not check(verify.load("user://settings.cfg")==OK and verify.get_value("display","time")==2 and verify.get_value("garage","paint")==6,"saved settings"):return
 print("TEST PASS")
 quit()

extends SceneTree
var game
func _initialize():
 call_deferred("run_test")
func run_test():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 await process_frame
 print("TEST wheels=",game.wheels.size()," paints=",game.body_mats.size()," traffic=",game.traffic.size())
 if game.wheels.size()!=4 or game.body_mats.size()==0:
  push_error("Missing car components")
  quit(1)
  return
 var initial=game.pos
 Input.action_press("accelerate")
 for i in 90: await physics_frame
 Input.action_release("accelerate")
 Input.action_press("left")
 for i in 30: await physics_frame
 Input.action_release("left")
 var left_heading=game.heading
 Input.action_press("right")
 for i in 60: await physics_frame
 Input.action_release("right")
 print("TEST distance=",initial.distance_to(game.pos)," left=",left_heading," right=",game.heading)
 if initial.distance_to(game.pos)<1 or left_heading<=0 or game.heading>=left_heading:
  push_error("Driving controls failed")
  quit(2)
  return
 game.set_paint(2)
 game.quality=3
 game.apply_quality()
 game.open_menu("settings")
 await process_frame
 game.close_menu()
 if DisplayServer.get_name()!="headless":
  for i in 15: await process_frame
  var img=root.get_texture().get_image()
  img.save_png("C:/Users/vilmo/Documents/Codex/AURELIA_DRIVE_WINDOWS/smoke.png")
 print("TEST PASS")
 quit(0)

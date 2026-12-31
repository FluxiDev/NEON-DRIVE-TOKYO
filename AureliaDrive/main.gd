extends Node3D

const CITY = preload("res://city.gd")
const VEHICLE = preload("res://vehicle.gd")
const RAIN = preload("res://rain.gd")
const TIME_ATTACK = preload("res://time_attack.gd")
const MINIMAP = preload("res://minimap.gd")
var city
var car
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var world_env := WorldEnvironment.new()
var rain
var hud := CanvasLayer.new()
var speed_label := Label.new()
var gear_label := Label.new()
var status_label := Label.new()
var panel := PanelContainer.new()
var menu_body := VBoxContainer.new()
var audio := AudioStreamPlayer.new()
var playback: AudioStreamGeneratorPlayback
var phase := 0.0
var menu_open := false
var menu_page := "garage"
var quality := "High"
var time_mode := "Sunset"
var wet := false
var camera_mode := 0
var last_cam_pos := Vector3.ZERO
var camera_ready := false
var cfg := ConfigFile.new()
var rng := RandomNumberGenerator.new()
var traffic
var master_volume := 0.7
var wind_phase := 0.0
var engine_frequency := 48.0
var race
var race_label := Label.new()
var race_detail := Label.new()
var minimap

func _ready() -> void:
    rng.seed = 111
    setup_environment()
    city = CITY.new()
    add_child(city)
    traffic = preload("res://traffic.gd").new()
    add_child(traffic)
    car = VEHICLE.new()
    car.position = Vector3(0,0,22)
    add_child(car)
    race = TIME_ATTACK.new()
    add_child(race)
    add_child(camera)
    camera.current = true
    camera.fov = 64
    camera.near = 0.08
    camera.far = 1600
    setup_ui()
    load_settings()
    apply_environment()
    apply_quality()
    var generator := AudioStreamGenerator.new()
    generator.mix_rate = 22050
    generator.buffer_length = 0.13
    audio.stream = generator
    update_volume()
    add_child(audio)
    audio.play()
    playback = audio.get_stream_playback()
    if "--smoke-test" in OS.get_cmdline_user_args():
        call_deferred("smoke_test")

func smoke_test() -> void:
    await get_tree().process_frame
    var start: Vector3 = car.position
    for i in 120:
        car.step(1.0/60.0,1.0,0.0,0.0,false,city)
        traffic.step(1.0/60.0)
    if car.position.distance_to(start) < 2.0 or car.speed < 3.0 or car.wheels.size() != 4:
        push_error("AURELIA driving smoke test failed")
        get_tree().quit(1)
        return
    car.preset.rims = 1
    car.preset.spoiler = 1
    car.preset.kit = true
    car.apply_preset()
    if not car.kit.visible or not car.lip.visible:
        push_error("AURELIA customization smoke test failed")
        get_tree().quit(1)
        return
    car.reset_at(Vector3(0,0,22),0)
    for i in 60: car.step(1.0/60.0,1.0,1.0,0.0,false,city)
    if car.yaw >= 0:
        push_error("D must steer right")
        get_tree().quit(1)
        return
    car.reset_at(Vector3(0,0,22),0)
    for i in 60: car.step(1.0/60.0,1.0,-1.0,0.0,false,city)
    if car.yaw <= 0:
        push_error("A must steer left")
        get_tree().quit(1)
        return
    race.start()
    for entry in TIME_ATTACK.ROUTE: race.tick(1.0,entry[0])
    if not race.finished or race.index != TIME_ATTACK.ROUTE.size() or race.best <= 0:
        push_error("Time attack completion failed")
        get_tree().quit(1)
        return
    race.stop()
    menu_page = "garage"
    rebuild_menu()
    menu_page = "settings"
    rebuild_menu()
    quality = "Low"
    apply_quality()
    print("AURELIA smoke test passed: driving, A/D, 4 wheels, customization, time attack, menus, graphics")
    get_tree().quit()

func setup_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color("#477daf")
    sky_mat.sky_horizon_color = Color("#ffb78d")
    sky_mat.ground_horizon_color = Color("#ffb78d")
    sky_mat.ground_bottom_color = Color("#65536b")
    sky_mat.sun_angle_max = 18
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.95
    env.fog_enabled = true
    env.fog_light_color = Color("#f0af91")
    env.fog_density = 0.0016
    env.fog_sky_affect = 0.35
    env.glow_enabled = true
    env.glow_intensity = 0.30
    env.ssao_enabled = true
    env.ssr_enabled = true
    world_env.environment = env
    add_child(world_env)
    sun.rotation_degrees = Vector3(-10,172,0)
    sun.light_color = Color("#ffcca0")
    sun.light_energy = 0.95
    sun.light_specular = 0.20
    sun.light_angular_distance = 1.2
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 110
    add_child(sun)

func apply_environment() -> void:
    var env: Environment = world_env.environment
    var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
    match time_mode:
        "Day":
            sky_mat.sky_top_color = Color("#3284c8")
            sky_mat.sky_horizon_color = Color("#c1def2")
            sky_mat.ground_horizon_color = Color("#c1def2")
            sun.rotation_degrees = Vector3(-52,-35,0)
            sun.light_color = Color("#fff1da")
            sun.light_energy = 1.35
            env.fog_light_color = Color("#bfd7e8")
        "Night":
            sky_mat.sky_top_color = Color("#09132c")
            sky_mat.sky_horizon_color = Color("#383b68")
            sky_mat.ground_horizon_color = Color("#383b68")
            sun.rotation_degrees = Vector3(-25,35,0)
            sun.light_color = Color("#a5c5ff")
            sun.light_energy = 0.28
            env.fog_light_color = Color("#333b63")
        _:
            sky_mat.sky_top_color = Color("#477daf")
            sky_mat.sky_horizon_color = Color("#ffb78d")
            sky_mat.ground_horizon_color = Color("#ffb78d")
            sun.rotation_degrees = Vector3(-10,172,0)
            sun.light_color = Color("#ffcca0")
            sun.light_energy = 0.95
            env.fog_light_color = Color("#f0af91")
    if wet: sun.light_energy *= 0.68
    car.wet = wet
    city.set_weather(0.92 if wet else 0.28, 1.0 if time_mode == "Night" else 0.26)
    rain.active = wet
    rain.visible = wet
    rain.queue_redraw()

func apply_quality() -> void:
    var level := ["Low","Medium","High","Ultra"].find(quality)
    if level < 0: level = 2
    var vp := get_viewport()
    vp.scaling_3d_scale = [0.65,0.8,1.0,1.0][level]
    vp.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
    var env: Environment = world_env.environment
    env.ssao_enabled = level >= 2
    env.ssr_enabled = level >= 2
    env.glow_enabled = level >= 1
    sun.shadow_enabled = level >= 1
    sun.directional_shadow_max_distance = [40.0,70.0,110.0,180.0][level]
    for light in car.lamps: light.shadow_enabled = level >= 2

func _physics_process(dt: float) -> void:
    if not car: return
    if menu_open: return
    var throttle := 0.0
    var steer := 0.0
    var brake := 0.0
    var boost := false
    if not menu_open:
        throttle = float(key(KEY_W) or key(KEY_UP)) - float(key(KEY_S) or key(KEY_DOWN))
        steer = float(key(KEY_D) or key(KEY_RIGHT)) - float(key(KEY_A) or key(KEY_LEFT))
        brake = float(key(KEY_SPACE))
        boost = key(KEY_SHIFT)
    car.step(dt, throttle, steer, brake, boost, city)
    race.tick(dt, car.position)
    if race.finished and not cfg.has_section_key("race","best"):
        save_settings()
    elif race.finished and race.best < float(cfg.get_value("race","best",INF)):
        save_settings()
    traffic.step(dt)
    if traffic.near_vehicle(car.position) and absf(car.speed)>0.5:
        car.velocity_2d *= -0.20

func key(k: Key) -> bool:
    return Input.is_physical_key_pressed(k)

func _process(dt: float) -> void:
    if not car: return
    var offset := Vector3(2.9,1.35,4.6)
    var target: Vector3 = car.position + Vector3(0,0.72,-0.25).rotated(Vector3.UP, car.yaw)
    if camera_mode == 1: offset = Vector3(0,1.12,-0.65)
    elif camera_mode == 2: offset = Vector3(3.7,1.35,-4.9)
    var desired: Vector3 = car.position + offset.rotated(Vector3.UP, car.yaw)
    var camera_obstructed: bool = traffic.camera_blocked(desired)
    for i in range(1, 6):
        var sample: Vector3 = car.position.lerp(desired, float(i)/5.0)
        if city.blocked(Vector2(sample.x,sample.z),0.2): camera_obstructed = true
    if camera_obstructed:
        desired = car.position + Vector3(0,1.65,4.0).rotated(Vector3.UP,car.yaw)
    if not camera_ready:
        camera.position = desired
        camera_ready = true
    else:
        camera.position = camera.position.lerp(desired, 1.0-exp(-dt*5.5))
    if camera_mode == 1:
        target = car.position + Vector3(0,1.1,-15).rotated(Vector3.UP,car.yaw)
    camera.look_at(target, Vector3.UP)
    camera.fov = lerpf(camera.fov, 64.0+minf(absf(car.speed)*0.20,11.0),dt*2)
    speed_label.text = "%03d" % roundi(absf(car.speed)*3.6)
    var gear := 1
    for threshold in [12,23,35,48,60]:
        if absf(car.speed)>threshold: gear += 1
    gear_label.text = ("R" if car.speed < -0.5 else str(gear)) + "   /   %04d RPM" % roundi(car.rpm)
    status_label.text = time_mode.to_upper() + ("  /  WET" if wet else "  /  CLEAR") + "   •   " + quality.to_upper()
    if minimap: minimap.update_map(car.position,car.yaw,race.active,race.target(),dt)
    if race.active:
        var delta: Vector3 = race.target() - car.position
        var bearing := wrapf(atan2(delta.x,-delta.z)+car.yaw,-PI,PI)
        var direction := "STRAIGHT" if absf(bearing)<0.35 else ("LEFT" if bearing<0 else "RIGHT")
        race_label.text = "TIME ATTACK  /  %02d of %02d" % [race.index+1, race.ROUTE.size()]
        race_detail.text = "%s  ·  %dm  /  %.2fs" % [direction, roundi(Vector2(delta.x,delta.z).length()),race.elapsed]
    elif race.finished:
        race_label.text = "FINISHED  /  %.2fs" % race.elapsed
        race_detail.text = "BEST  %.2fs  ·  T TO RETRY" % race.best
    else:
        race_label.text = "FREE ROAM"
        race_detail.text = "T  /  START TIME ATTACK"
    fill_audio()

func fill_audio() -> void:
    if not playback: return
    var frames := mini(playback.get_frames_available(), 2048)
    var freq: float = car.rpm / 60.0 * 3.0
    var amp: float = 0.07 + minf(absf(car.speed)/65.0,1.0)*0.10 + absf(car.last_throttle)*0.025
    for i in frames:
        engine_frequency = lerpf(engine_frequency,freq,0.0015)
        phase = fmod(phase + TAU*engine_frequency/22050.0,TAU)
        wind_phase = lerpf(wind_phase,rng.randf()*2.0-1.0,0.12)
        var sample := (sin(phase)*0.48 + sin(phase*2)*0.25 + sin(phase*3)*0.14
            + sin(phase*5)*0.08 + sin(phase*7)*0.05)*amp
        sample += wind_phase * (minf(absf(car.speed)*0.001,0.045)+minf(car.slip*0.22,0.08))
        playback.push_frame(Vector2(sample,sample))

func _unhandled_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo: return
    match event.physical_keycode:
        KEY_TAB:
            menu_open = not menu_open
            panel.visible = menu_open
            if menu_open: rebuild_menu()
            get_viewport().set_input_as_handled()
        KEY_ESCAPE:
            menu_open = not menu_open
            panel.visible = menu_open
            if menu_open: rebuild_menu()
        KEY_C:
            camera_mode = (camera_mode+1)%3
            camera_ready = false
        KEY_F: car.lights_on = not car.lights_on
        KEY_Q: car.indicator = 0 if car.indicator == -1 else -1
        KEY_E: car.indicator = 0 if car.indicator == 1 else 1
        KEY_R:
            wet = not wet
            apply_environment()
            save_settings()
        KEY_T:
            if not menu_open: toggle_race()
        KEY_BACKSPACE:
            if not menu_open: recover_car()

func toggle_race() -> void:
    if race.active:
        race.stop()
    else:
        race.start()
        car.reset_at(race.START,0)
        camera_ready = false

func recover_car() -> void:
    if race.active:
        car.reset_at(race.respawn_position(),race.respawn_yaw())
        race.elapsed += 5.0
    else:
        car.reset_at(Vector3(0,0,22),0)
    camera_ready = false

func style_box(color: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.border_color = border
    s.set_border_width_all(1)
    s.set_corner_radius_all(radius)
    s.content_margin_left = 18
    s.content_margin_right = 18
    s.content_margin_top = 14
    s.content_margin_bottom = 14
    return s

func label(text: String, font_size: int, color: Color) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",color)
    return l

func setup_ui() -> void:
    add_child(hud)
    rain = RAIN.new()
    hud.add_child(rain)
    rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    rain.visible = false
    var top := PanelContainer.new()
    top.add_theme_stylebox_override("panel",style_box(Color(0.025,0.04,0.07,0.82),Color("#677c91")))
    hud.add_child(top)
    top.position = Vector2(26,22)
    var stack := VBoxContainer.new()
    top.add_child(stack)
    stack.add_child(label("NEON DRIVE  /  TOKYO",25,Color("#f5f4ed")))
    stack.add_child(label("AURELIA   •   VEHICLE SHOWCASE",13,Color("#75dbe4")))
    stack.add_child(status_label)
    var race_panel := PanelContainer.new()
    race_panel.add_theme_stylebox_override("panel",style_box(Color(0.025,0.04,0.07,0.82),Color("#677c91")))
    hud.add_child(race_panel)
    race_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    race_panel.offset_left = -360
    race_panel.offset_right = -26
    race_panel.offset_top = 22
    race_panel.offset_bottom = 110
    var race_stack := VBoxContainer.new()
    race_panel.add_child(race_stack)
    race_label.add_theme_font_size_override("font_size",22)
    race_label.add_theme_color_override("font_color",Color("#75dbe4"))
    race_stack.add_child(race_label)
    race_stack.add_child(race_detail)
    var speed_panel := PanelContainer.new()
    speed_panel.add_theme_stylebox_override("panel",style_box(Color(0.02,0.035,0.06,0.84),Color("#7faab5")))
    hud.add_child(speed_panel)
    speed_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    speed_panel.offset_left = -250
    speed_panel.offset_top = -171
    speed_panel.offset_right = -24
    speed_panel.offset_bottom = -26
    var speed_stack := VBoxContainer.new()
    speed_panel.add_child(speed_stack)
    speed_label.add_theme_font_size_override("font_size",52)
    speed_label.add_theme_color_override("font_color",Color("#f1f8ff"))
    speed_stack.add_child(speed_label)
    speed_stack.add_child(label("KM/H",13,Color("#75dbe4")))
    speed_stack.add_child(gear_label)
    minimap = MINIMAP.new()
    hud.add_child(minimap)
    minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    minimap.offset_left = -228
    minimap.offset_right = -24
    minimap.offset_top = -393
    minimap.offset_bottom = -189
    var hint := label("W/S  DRIVE   A/D  STEER   SPACE  DRIFT   SHIFT  BOOST   TAB  MENU\nT  TIME ATTACK   BACKSPACE  RECOVER   C  CAMERA   F  LIGHTS   Q/E  SIGNALS   R  RAIN",15,Color.WHITE)
    hud.add_child(hint)
    hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    hint.offset_left = 27
    hint.offset_bottom = -24
    hint.offset_top = -72
    hint.add_theme_constant_override("outline_size",5)
    hud.add_child(panel)
    panel.add_theme_stylebox_override("panel",style_box(Color(0.025,0.04,0.07,0.96),Color("#537989")))
    panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
    panel.offset_left = 26
    panel.offset_right = 390
    panel.offset_top = -315
    panel.offset_bottom = 315
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(326,570)
    panel.add_child(scroll)
    scroll.add_child(menu_body)
    menu_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    menu_body.add_theme_constant_override("separation",10)
    panel.visible = false

func button(text: String, action: Callable) -> void:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size.y = 34
    b.pressed.connect(action)
    menu_body.add_child(b)

func rebuild_menu() -> void:
    for child in menu_body.get_children():
        menu_body.remove_child(child)
        child.queue_free()
    menu_body.add_child(label("AURELIA  /  STUDIO",22,Color("#75dbe4")))
    var row := HBoxContainer.new()
    menu_body.add_child(row)
    for p in ["garage","drive","settings"]:
        var b := Button.new()
        b.text = p.capitalize()
        b.toggle_mode = true
        b.button_pressed = menu_page == p
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.pressed.connect(change_page.bind(p))
        row.add_child(b)
    if menu_page == "garage":
        menu_body.add_child(label("FACTORY VARIANTS",13,Color("#a8b8c9")))
        for i in 6:
            button(["Red Meteor","Yellow Lightning","Stealth Shadow","White Blizzard","Sakura Pulse","Aurora Shift"][i],set_variant.bind(i))
        menu_body.add_child(label("PAINT FINISH",13,Color("#a8b8c9")))
        for item in [["Titanium teal",Color("#13838f")],["Racing red",Color("#cc1100")],["Lemon yellow",Color("#fff000")],["Stealth black",Color("#1a1a1a")],["Pearl white",Color("#ffffff")],["Sakura",Color("#e57cae")]]:
            button(item[0],set_paint.bind(item[1]))
        for item in [["metallic","Metallic",0.0,1.0],["roughness","Roughness",0.03,1.0],["tint","Window tint",0.0,1.0],["height","Ride height",-0.04,0.07],["engine","Engine stage",0.0,3.0],["brakes","Brake stage",0.0,3.0]]:
            slider(item[0],item[1],item[2],item[3])
        choices("Rims","rims",["Forged","Split","Turbine"])
        choices("Spoiler","spoiler",["GT","Lip","Off"])
        var kit := CheckButton.new()
        kit.text = "Track aero kit"
        kit.button_pressed = car.preset.kit
        kit.toggled.connect(func(on: bool): car.preset.kit=on; car.apply_preset(); save_settings())
        menu_body.add_child(kit)
    elif menu_page == "drive":
        menu_body.add_child(label("BAY DISTRICT  /  TIME ATTACK",16,Color("#75dbe4")))
        menu_body.add_child(label("Eight checkpoints through the city. Recovering adds 5 seconds.",15,Color("#c1cfdb")))
        if race.best > 0: menu_body.add_child(label("Personal best  %.2fs" % race.best,16,Color.WHITE))
        button("End run" if race.active else "Start time attack",func(): toggle_race(); close_menu())
        button("Recover vehicle",func(): recover_car(); close_menu())
    else:
        choices("Graphics","quality",["Low","Medium","High","Ultra"])
        choices("Time of day","time",["Day","Sunset","Night"])
        var weather := CheckButton.new()
        weather.text = "Rain / wet road"
        weather.button_pressed = wet
        weather.toggled.connect(func(on: bool): wet=on; apply_environment(); save_settings())
        menu_body.add_child(weather)
        menu_body.add_child(label("Master volume",14,Color("#c1cfdb")))
        var volume := HSlider.new()
        volume.min_value = 0
        volume.max_value = 1
        volume.step = 0.05
        volume.value = master_volume
        volume.value_changed.connect(func(v: float): master_volume=v; update_volume(); save_settings())
        menu_body.add_child(volume)
        button("Cycle camera",func(): camera_mode=(camera_mode+1)%3; camera_ready=false)
        button("Engine licenses",show_licenses)
    button("Save preset",save_settings)
    button("Close  /  Tab",close_menu)

func change_page(p: String) -> void:
    menu_page = p
    rebuild_menu()

func close_menu() -> void:
    menu_open = false
    panel.visible = false

func show_licenses() -> void:
    var dialog := AcceptDialog.new()
    dialog.title = "Godot Engine licenses"
    dialog.min_size = Vector2i(700,470)
    var tabs := TabContainer.new()
    tabs.custom_minimum_size = Vector2(660,390)
    dialog.add_child(tabs)
    for entry in [["Godot","res://licenses/GODOT-LICENSE.txt"],["Third-party","res://licenses/GODOT-COPYRIGHT.txt"]]:
        var text := TextEdit.new()
        text.name = entry[0]
        text.editable = false
        text.text = FileAccess.get_file_as_string(entry[1])
        tabs.add_child(text)
    add_child(dialog)
    dialog.confirmed.connect(dialog.queue_free)
    dialog.canceled.connect(dialog.queue_free)
    dialog.popup_centered()

func set_paint(c: Color) -> void:
    car.preset.paint = c
    car.apply_preset()
    save_settings()

func set_variant(i: int) -> void:
    var paints := ["#cc1100","#fff000","#1a1a1a","#ffffff","#e57cae","#7567ed"]
    car.preset.paint = Color(paints[i])
    car.preset.metallic = 0.78 if i != 2 else 0.52
    car.preset.roughness = 0.48 if i == 2 else 0.20
    car.preset.rims = [0,1,2,0,1,2][i]
    car.preset.spoiler = [0,0,0,1,1,0][i]
    car.preset.kit = i in [1,2,5]
    car.apply_preset()
    save_settings()
    rebuild_menu()

func update_volume() -> void:
    audio.volume_db = -60.0 if master_volume <= 0 else linear_to_db(master_volume)-14.0

func slider(key_name: String, title: String, low: float, high: float) -> void:
    var l := label(title + "  " + str(snappedf(float(car.preset[key_name]),0.01)),14,Color("#c1cfdb"))
    menu_body.add_child(l)
    var s := HSlider.new()
    s.min_value = low
    s.max_value = high
    s.step = 1 if key_name in ["engine","brakes"] else 0.01
    s.value = float(car.preset[key_name])
    s.value_changed.connect(func(v: float):
        car.preset[key_name]=v
        l.text=title+"  "+str(snappedf(v,0.01))
        car.apply_preset()
        save_settings())
    menu_body.add_child(s)

func choices(title: String, key_name: String, values: Array) -> void:
    menu_body.add_child(label(title,14,Color("#c1cfdb")))
    var opt := OptionButton.new()
    for v in values: opt.add_item(v)
    var index := 0
    if key_name == "quality": index = values.find(quality)
    elif key_name == "time": index = values.find(time_mode)
    else: index = int(car.preset[key_name])
    opt.select(maxi(index,0))
    opt.item_selected.connect(func(i: int):
        if key_name == "quality": quality=values[i]; apply_quality()
        elif key_name == "time": time_mode=values[i]; apply_environment()
        else: car.preset[key_name]=i; car.apply_preset()
        save_settings())
    menu_body.add_child(opt)

func save_settings() -> void:
    cfg.set_value("vehicle","preset",car.preset)
    cfg.set_value("display","quality",quality)
    cfg.set_value("display","time",time_mode)
    cfg.set_value("display","wet",wet)
    cfg.set_value("audio","volume",master_volume)
    cfg.set_value("race","best",race.best)
    cfg.save("user://aurelia.cfg")

func load_settings() -> void:
    if cfg.load("user://aurelia.cfg") != OK: return
    var saved = cfg.get_value("vehicle","preset",{})
    if saved is Dictionary:
        for k in car.preset.keys():
            if saved.has(k): car.preset[k]=saved[k]
        car.apply_preset()
    quality = str(cfg.get_value("display","quality","High"))
    time_mode = str(cfg.get_value("display","time","Sunset"))
    wet = bool(cfg.get_value("display","wet",false))
    master_volume = clampf(float(cfg.get_value("audio","volume",0.7)),0,1)
    if quality not in ["Low","Medium","High","Ultra"]: quality = "High"
    if time_mode not in ["Day","Sunset","Night"]: time_mode = "Sunset"
    race.best = maxf(0,float(cfg.get_value("race","best",0)))

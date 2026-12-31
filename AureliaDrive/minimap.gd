extends Control

var player := Vector3.ZERO
var heading := 0.0
var has_goal := false
var goal := Vector3.ZERO
var refresh_time := 0.0
var font: Font

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    font = ThemeDB.fallback_font

func update_map(p: Vector3, yaw: float, active: bool, target: Vector3, dt: float) -> void:
    player = p
    heading = yaw
    has_goal = active
    goal = target
    refresh_time += dt
    if refresh_time >= 0.08:
        refresh_time = 0
        queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    var scale_px := 1.05
    var bounds := Rect2(Vector2(1,1),size-Vector2(2,2))
    draw_rect(bounds,Color(0.025,0.045,0.075,0.92))
    var half := Vector2(size.x,size.y) / (2*scale_px)
    var origin := Vector2(player.x,player.z)
    var lo := origin-half
    var hi := origin+half
    for ix in range(floori(lo.x/48)-1,ceili(hi.x/48)+1):
        for iz in range(floori(lo.y/64)-1,ceili(hi.y/64)+1):
            var a := (Vector2(ix*48+7,iz*64+9)-origin)*scale_px+center
            var b := a+Vector2(34,46)*scale_px
            var clipped := Rect2(a,b-a).intersection(bounds)
            if clipped.has_area(): draw_rect(clipped,Color("#344757"))
    if has_goal:
        var q := (Vector2(goal.x,goal.z)-origin)*scale_px
        var extent := minf(size.x,size.y)*0.43
        if q.length()>extent: q=q.normalized()*extent
        draw_circle(center+q,5,Color("#ffcc74"))
        draw_arc(center+q,8,0,TAU,24,Color("#ffcc74"),1.5,true)
    var f := Vector2(-sin(heading),-cos(heading))
    var r := Vector2(-f.y,f.x)
    draw_colored_polygon(PackedVector2Array([center+f*10,center-f*6+r*5,center-f*3,center-f*6-r*5]),Color("#75e8df"))
    draw_rect(bounds,Color("#648497"),false,1.5)
    draw_string(font,Vector2(9,18),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#a3e6e5"))
    draw_string(font,Vector2(size.x-66,18),"BAY MAP",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#c1cfdb"))

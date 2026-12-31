extends Control

var active := false
var elapsed := 0.0
func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(dt: float) -> void:
    if active:
        elapsed += dt
        queue_redraw()
func _draw() -> void:
    if not active: return
    for i in 145:
        var x := fposmod(i * 83.71 - elapsed * (35 + i % 27), size.x + 30)
        var y := fposmod(i * 137.31 + elapsed * (400 + i % 9 * 38), size.y + 35)
        draw_line(Vector2(x,y), Vector2(x-3,y+13+i%8), Color(0.69,0.81,0.94,0.23), 1.0, true)

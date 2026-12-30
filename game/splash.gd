extends Control
var t := "Loading"; var p := 0.0; var ta := 1.0; var F: Font = load("res://fonts/b6.woff2"); var FS: Font = load("res://fonts/slab.woff2")
func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func set_p(a: String, b: float) -> void: t = a; p = b; queue_redraw()
func _ta(x: float) -> void: ta = x; queue_redraw()
func done() -> void: var w := create_tween(); w.tween_method(_ta, 1.0, 0.0, .35); w.tween_property(self, "modulate:a", 0.0, .7); w.tween_callback(queue_free)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.055, .05, .045)); var c := size * .5; var w := FS.get_string_size("Firebox", 0, -1, 110).x; draw_string(FS, c + Vector2(-w * .5, -20), "Firebox", 0, -1, 110, Color(.95, .91, .81, ta)); w = F.get_string_size(t, 0, -1, 26).x; draw_string(F, c + Vector2(-w * .5, 50), t, 0, -1, 26, Color(.95, .91, .81, .65 * ta)); draw_rect(Rect2(c.x - 170, c.y + 78, 340, 6), Color(1, 1, 1, .12 * ta)); draw_rect(Rect2(c.x - 170, c.y + 78, 340 * p, 6), Color(.96, .42, .14, ta))

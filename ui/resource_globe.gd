class_name ResourceGlobe
extends Control
## 暗黑风格生命 / 能量球：自绘液面高度、铜色边框与高光。

@export var fill_color: Color = Color(0.75, 0.08, 0.06)
@export var empty_color: Color = Color(0.06, 0.02, 0.02)
@export var title: String = "生命"

var current: float = 1.0
var maximum: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(p_current: float, p_maximum: float) -> void:
	if is_equal_approx(p_current, current) and is_equal_approx(p_maximum, maximum):
		return
	current = p_current
	maximum = p_maximum
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 4.0
	var ratio := clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	draw_circle(c, r + 4.0, Color(0.04, 0.035, 0.03))
	draw_circle(c, r, empty_color)
	var top_y := c.y + r - 2.0 * r * ratio
	var y := int(c.y - r)
	while y <= int(c.y + r):
		if y >= top_y:
			var dy := y - c.y
			var half := sqrt(maxf(r * r - dy * dy, 0.0))
			var shade := lerpf(1.15, 0.5, (y - (c.y - r)) / (2.0 * r))
			draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), Color(fill_color.r * shade, fill_color.g * shade, fill_color.b * shade), 1.0)
		y += 1
	if ratio > 0.01 and ratio < 0.99:
		var dy2 := top_y - c.y
		var half2 := sqrt(maxf(r * r - dy2 * dy2, 0.0))
		draw_line(Vector2(c.x - half2, top_y), Vector2(c.x + half2, top_y), Color(1, 1, 1, 0.35), 1.5)
	draw_circle(c + Vector2(-r * 0.32, -r * 0.42), r * 0.22, Color(1, 1, 1, 0.07))
	draw_arc(c, r + 2.0, 0.0, TAU, 72, Color(0.55, 0.43, 0.26), 3.0, true)
	draw_arc(c, r + 4.5, 0.0, TAU, 72, Color(0.2, 0.16, 0.1), 2.0, true)
	var font := get_theme_default_font()
	var text := "%s %d / %d" % [title, roundi(current), roundi(maximum)]
	var fs := 14
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(c.x - tw * 0.5, c.y + 5)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.88))

class_name HatView
extends Control
## A college cap for the hat ceremony, drawn with shapes (placeholder art).

const COLORS := {"HARBOR TECH": Color8(40, 110, 200), "SUMMIT U": Color8(120, 60, 170),
	"COASTAL STATE": Color8(30, 160, 150), "PINECREST": Color8(40, 130, 70),
	"NORTHGATE": Color8(200, 60, 60), "GRANITE STATE": Color8(120, 120, 130)}

var college := ""
var chosen := false


func _draw() -> void:
	var c := Vector2(size.x / 2, size.y / 2 + 10)
	var col: Color = COLORS.get(college, Style.BLUE)
	if chosen:
		draw_arc(c + Vector2(0, -10), 64, 0, TAU, 40, Style.GOLD, 4)
	var dome := PackedVector2Array()                                # crown: a half circle
	for i in 17:
		var angle := PI + PI * i / 16.0
		dome.append(c + Vector2(cos(angle), sin(angle)) * 44)
	draw_colored_polygon(dome, col)
	draw_rect(Rect2(c.x - 10, c.y - 4, 74, 10), col.darkened(0.3)) # brim
	draw_circle(c + Vector2(0, -44), 5, col.lightened(0.3))        # button on top
	var initials := "".join(Array(college.split(" ")).map(func(w): return w.left(1)))
	draw_string(Style.heading_font, c + Vector2(-8 * initials.length(), -12), initials,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

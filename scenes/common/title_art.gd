class_name TitleArt
extends Control
## Simple drawn art for the title screen: a net, a court, and the state trophy.
## Placeholder shapes until the team's pixel art is ready.

func _draw() -> void:
	var c := Vector2(size.x / 2, size.y - 72)     # everything is drawn above the floor line
	# court floor
	var floor_rect := Rect2(c.x - 300, c.y + 30, 600, 40)
	draw_rect(floor_rect, Color8(150, 92, 48))
	draw_rect(Rect2(floor_rect.position.x, floor_rect.position.y, 600, 4), Color8(230, 230, 240))
	# net posts and net
	for x in [c.x - 220, c.x + 220]:
		draw_rect(Rect2(x - 3, c.y - 40, 6, 74), Color8(170, 178, 196))
	draw_rect(Rect2(c.x - 220, c.y - 40, 440, 4), Color8(240, 240, 248))
	for i in range(0, 440, 10):
		draw_line(Vector2(c.x - 220 + i, c.y - 36), Vector2(c.x - 220 + i, c.y - 6), Color(0, 0, 0, 0.45))
	for j in range(0, 30, 10):
		draw_line(Vector2(c.x - 220, c.y - 36 + j), Vector2(c.x + 220, c.y - 36 + j), Color(0, 0, 0, 0.45))
	# trophy
	var gold := Style.GOLD
	var dark := Color8(200, 140, 40)
	draw_rect(Rect2(c.x - 26, c.y - 70, 52, 30), gold)           # cup
	draw_rect(Rect2(c.x + 10, c.y - 70, 16, 30), dark)
	draw_rect(Rect2(c.x - 6, c.y - 40, 12, 18), dark)           # stem
	draw_rect(Rect2(c.x - 20, c.y - 22, 40, 8), gold)           # base
	draw_arc(Vector2(c.x - 30, c.y - 58), 9, PI * 0.5, PI * 1.5, 12, gold, 4)
	draw_arc(Vector2(c.x + 30, c.y - 58), 9, -PI * 0.5, PI * 0.5, 12, gold, 4)
	draw_circle(Vector2(c.x, c.y - 80), 9, Color8(240, 240, 246))   # volleyball on top
	draw_arc(Vector2(c.x, c.y - 80), 9, 0, TAU, 24, Style.BLUE, 2)

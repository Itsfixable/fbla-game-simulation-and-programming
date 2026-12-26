class_name CourtView
extends Control
## Draws the court from above: your team on the left, the opponent on the right.
## Placeholder shapes (circles with jersey numbers) until the team's pixel art is ready.

var sim: MatchSim
var ball := Vector2.ZERO
var flash_team := -1
var _ball_tween: Tween


func _court() -> Rect2:
	return Rect2(Vector2(20, 16), size - Vector2(40, 32))


## Where each of a team's 6 players stands. Front row near the net, back row behind.
func _spots(team: int) -> Dictionary:
	var c := _court()
	var mid := c.position.x + c.size.x / 2
	var lineup: Array = sim.teams[team].lineup
	var front := lineup.filter(func(p): return p.position != "libero" and p.position != "defender")
	var back := lineup.filter(func(p): return not front.has(p))
	while front.size() > 3:
		back.append(front.pop_back())
	var spots := {}
	var dir := -1.0 if team == 0 else 1.0
	for row in [[front, 70.0], [back, 200.0]]:
		var players: Array = row[0]
		for i in players.size():
			var y := c.position.y + c.size.y * (i + 1) / (players.size() + 1)
			spots[players[i].id] = Vector2(mid + dir * row[1], y)
	return spots


func show_event(event: Dictionary) -> void:
	if sim == null or event.is_empty():
		return
	var player: Dictionary = event.player
	var target := size / 2
	for team in 2:
		var spots := _spots(team)
		if spots.has(player.get("id", "")):
			target = spots[player.id]
	flash_team = event.scorer
	if _ball_tween:
		_ball_tween.kill()
	_ball_tween = create_tween()
	_ball_tween.tween_property(self, "ball", target, 0.25)
	_ball_tween.parallel().tween_method(func(_v): queue_redraw(), 0.0, 1.0, 0.25)
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var c := _court()
	draw_rect(Rect2(Vector2.ZERO, size), Color8(30, 60, 140))              # free zone
	draw_rect(c, Color8(200, 128, 66))                                      # court
	if flash_team >= 0:
		var half := Rect2(c.position + Vector2(c.size.x / 2 * flash_team, 0), Vector2(c.size.x / 2, c.size.y))
		draw_rect(half, Color(1, 0.85, 0.35, 0.18))
	draw_rect(c, Color8(240, 240, 246), false, 3)
	var mid := c.position.x + c.size.x / 2
	for x in [mid - c.size.x / 6, mid + c.size.x / 6]:                     # attack lines
		draw_line(Vector2(x, c.position.y), Vector2(x, c.end.y), Color8(240, 240, 246), 2)
	draw_line(Vector2(mid, c.position.y - 10), Vector2(mid, c.end.y + 10), Color8(20, 20, 30), 6)   # net
	draw_line(Vector2(mid, c.position.y - 10), Vector2(mid, c.end.y + 10), Color8(240, 240, 246), 2)

	var font := Style.heading_font
	for team in 2:
		var spots := _spots(team)
		for p in sim.teams[team].lineup:
			if not spots.has(p.id):
				continue
			var pos: Vector2 = spots[p.id]
			var shirt := Style.BLUE if team == 0 else Color8(214, 60, 60)
			if p.position == "libero":
				shirt = Style.GOLD if team == 0 else Color8(240, 240, 240)
			draw_circle(pos, 19, Color8(10, 14, 28))
			draw_circle(pos, 16, shirt)
			var num := str(p.number)
			var text_color := Style.NAVY if p.position == "libero" else Color.WHITE
			draw_string(font, pos + Vector2(-6 * num.length(), 6), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_color)
			if team == 0:
				var mood_col := Style.mood_color(p.mood)
				draw_rect(Rect2(pos + Vector2(-16, 22), Vector2(32 * p.energy / 100.0, 4)), mood_col)

	if ball != Vector2.ZERO:
		draw_circle(ball, 8, Color8(10, 14, 28))
		draw_circle(ball, 6, Color8(250, 250, 250))
		draw_arc(ball, 6, 0.3, 2.2, 8, Style.BLUE, 2)

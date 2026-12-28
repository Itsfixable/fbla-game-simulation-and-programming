class_name CourtView
extends Control
## Draws the match: crowd, court, net, pixel-art players and the ball, plus "juice"
## (ball arcs, jumping hitters, KILL!/ACE! popups, screen shake, cheering crowd).
## Players are drawn from the small pixel patterns below, so jersey, skin and hair colors
## can change per player without needing separate image files.

const P := 3                     # size of one art pixel on screen
const CROWD_H := 54

# Player facing right. O outline, H hair, S skin, s skin shade, J jersey, j jersey shade,
# W jersey number patch, K shorts, k shoes, . empty
const STAND := [
	"....OOOO....",
	"...OHHHHO...",
	"..OHHHHHHO..",
	"..OHHHHSSO..",
	"..OHHHSSsO..",
	"...OSSSSO...",
	"..OJJJJJJO..",
	".OSJJWWJJSO.",
	".OSJJWWJJSO.",
	".OSjJJJJjSO.",
	"..OKKKKKKO..",
	"..OKKOOKKO..",
	"..OSSOOSSO..",
	"..OSSOOSSO..",
	"..OkkOOkkO..",
	"..OOOOOOOO..",
]
const JUMP := [
	".OS.OOOO.SO.",
	".OSOHHHHOSO.",
	".OSHHHHHHSO.",
	".OSHHHHSSSO.",
	"..OHHHSSsO..",
	"...OSSSSO...",
	"..OJJJJJJO..",
	"..OJJWWJJO..",
	"..OJJWWJJO..",
	"..OjJJJJjO..",
	"..OKKKKKKO..",
	"..OKKOOKKO..",
	"..OSSOOSSO..",
	"...OSOOSO...",
	"...OkOOkO...",
	"...OOOOOO...",
]
const SKINS := [Color8(236, 190, 152), Color8(214, 160, 118), Color8(186, 128, 86),
	Color8(140, 92, 62), Color8(100, 64, 44), Color8(226, 176, 136)]
const HAIRS := [Color8(40, 28, 22), Color8(92, 58, 32), Color8(196, 156, 84), Color8(24, 18, 18),
	Color8(128, 60, 36), Color8(60, 40, 28)]
const CROWD_COLORS := [Color8(61, 123, 255), Color8(255, 212, 92), Color8(220, 220, 230),
	Color8(214, 60, 60), Color8(90, 160, 110), Color8(180, 120, 200)]

var sim: MatchSim
var _time := 0.0
var _ball_from := Vector2.ZERO
var _ball_to := Vector2.ZERO
var _ball_t := 1.0               # 0 -> 1 while the ball flies
var _jumper := ""
var _jump_t := 0.0
var _popup := ""
var _popup_color := Color.WHITE
var _popup_t := 0.0
var _banner := ""
var _banner_t := 0.0
var _shake := 0.0
var _crowd := 0.0
var _flash_team := -1
var _flash_t := 0.0


func _process(delta: float) -> void:
	_time += delta
	_ball_t = minf(_ball_t + delta / 0.4, 1.0)
	_jump_t = maxf(_jump_t - delta / 0.55, 0.0)
	_popup_t = maxf(_popup_t - delta / 1.0, 0.0)
	_banner_t = maxf(_banner_t - delta / 1.8, 0.0)
	_shake = maxf(_shake - delta * 30.0, 0.0)
	_crowd = maxf(_crowd - delta / 1.2, 0.0)
	_flash_t = maxf(_flash_t - delta / 0.6, 0.0)
	queue_redraw()


func _court() -> Rect2:
	return Rect2(Vector2(26, CROWD_H + 14), size - Vector2(52, CROWD_H + 30))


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
	for row in [[front, c.size.x * 0.12], [back, c.size.x * 0.33]]:
		var players: Array = row[0]
		for i in players.size():
			var y := c.position.y + c.size.y * (i + 1) / (players.size() + 1)
			spots[players[i].id] = Vector2(mid + dir * row[1], y)
	return spots


# ---------------------------------------------------------------- reacting to the match
func show_event(event: Dictionary) -> void:
	if sim == null or event.is_empty():
		return
	var player: Dictionary = event.player
	var target := size / 2
	for team in 2:
		var spots := _spots(team)
		if spots.has(player.get("id", "")):
			target = spots[player.id]
	_ball_from = _ball_to if _ball_to != Vector2.ZERO else size / 2
	_ball_to = target + Vector2(0, -26)
	_ball_t = 0.0
	_jumper = player.get("id", "")
	_jump_t = 1.0 if event.kind in ["kill", "block", "ace"] else 0.5
	_flash_team = event.scorer
	_flash_t = 1.0
	var ours: bool = event.scorer == 0
	match event.kind:
		"kill":
			_pop("KILL!", ours)
			_shake = 9.0
			Sfx.play("spike", 0.0, 0.08)
		"ace":
			_pop("ACE!", ours)
			_shake = 7.0
			Sfx.play("spike", -2.0, 0.08)
		"block":
			_pop("BLOCK!", ours)
			_shake = 6.0
			Sfx.play("block", 0.0, 0.08)
		_:
			_pop("ERROR", ours)
			Sfx.play("bump", -3.0, 0.1)
	if ours:
		_crowd = 1.0
		Sfx.play("cheer", -10.0, 0.05)


func banner(text: String) -> void:
	_banner = text
	_banner_t = 1.0


func _pop(text: String, ours: bool) -> void:
	_popup = text
	_popup_color = Style.GOLD if ours else Color8(255, 120, 120)
	_popup_t = 1.0


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	if sim == null:
		return
	var shake_offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake   # cosmetic only
	draw_set_transform(shake_offset)
	_draw_crowd()
	_draw_court()
	var order := []                                   # draw players top to bottom (depth)
	for team in 2:
		var spots := _spots(team)
		for p in sim.teams[team].lineup:
			if spots.has(p.id):
				order.append([spots[p.id], p, team])
	order.sort_custom(func(a, b): return a[0].y < b[0].y)
	for item in order:
		_draw_player(item[0], item[1], item[2])
	_draw_ball()
	draw_set_transform(Vector2.ZERO)
	_draw_popups()


func _draw_crowd() -> void:
	draw_rect(Rect2(0, 0, size.x, CROWD_H), Color8(40, 30, 24))
	for row in 3:
		var y := 12 + row * 15
		draw_rect(Rect2(0, y + 6, size.x, 3), Color8(82, 60, 42))           # bleacher plank
		var x := 6 + (row % 2) * 9
		var i := row * 50
		while x < size.x - 6:
			var col: Color = CROWD_COLORS[(i * 7 + row) % CROWD_COLORS.size()]
			var bounce := 0.0
			if _crowd > 0.0 and (i + row) % 3 != 0:
				bounce = -absf(sin(_time * 14.0 + i)) * 7.0 * _crowd
			var head: Color = SKINS[(i * 5) % SKINS.size()]
			draw_rect(Rect2(x, y + bounce, 9, 6), col)                       # shirt
			draw_rect(Rect2(x + 2, y - 5 + bounce, 5, 5), head)              # head
			if _crowd > 0.3 and (i + row) % 3 == 1:
				draw_rect(Rect2(x - 2, y - 9 + bounce, 2, 6), head)            # arms up!
				draw_rect(Rect2(x + 9, y - 9 + bounce, 2, 6), head)
			x += 18
			i += 1
	draw_rect(Rect2(0, CROWD_H - 3, size.x, 3), Color8(20, 14, 10))


func _draw_court() -> void:
	var c := _court()
	draw_rect(Rect2(0, CROWD_H, size.x, size.y - CROWD_H), Color8(34, 66, 146))     # free zone
	for x in range(0, int(size.x), 6):                                                 # paint texture
		draw_line(Vector2(x, CROWD_H), Vector2(x, size.y), Color8(30, 60, 136), 1)
	draw_rect(c, Color8(206, 140, 78))                                                  # wood court
	var plank := 0
	for y in range(int(c.position.y), int(c.end.y), 9):
		draw_line(Vector2(c.position.x, y), Vector2(c.end.x, y), Color8(176, 110, 58), 1)
		var offset := (plank * 37) % 60
		for x in range(int(c.position.x) + offset, int(c.end.x), 60):
			draw_line(Vector2(x, y), Vector2(x, y + 9), Color8(176, 110, 58), 1)
		plank += 1
	if _flash_t > 0.0 and _flash_team >= 0:
		var half := Rect2(c.position + Vector2(c.size.x / 2 * _flash_team, 0), Vector2(c.size.x / 2, c.size.y))
		draw_rect(half, Color(1, 0.85, 0.35, 0.22 * _flash_t))
	draw_rect(c, Color8(240, 240, 246), false, 3)
	var mid := c.position.x + c.size.x / 2
	for x in [mid - c.size.x / 6, mid + c.size.x / 6]:                                # attack lines
		draw_line(Vector2(x, c.position.y), Vector2(x, c.end.y), Color8(240, 240, 246), 2)
	# net: shadow, mesh, white tape, posts
	draw_rect(Rect2(mid + 4, c.position.y - 6, 6, c.size.y + 12), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(mid - 3, c.position.y - 8, 6, c.size.y + 16), Color8(24, 26, 34))
	for y in range(int(c.position.y - 8), int(c.end.y + 8), 4):
		draw_line(Vector2(mid - 3, y), Vector2(mid + 3, y), Color8(80, 84, 96), 1)
	draw_line(Vector2(mid, c.position.y - 8), Vector2(mid, c.end.y + 8), Color8(240, 240, 246), 2)
	for y in [c.position.y - 12, c.end.y + 12]:
		draw_circle(Vector2(mid, y), 6, Color8(36, 66, 150))
		draw_circle(Vector2(mid, y), 3, Color8(170, 178, 196))


func _draw_player(pos: Vector2, p: Dictionary, team: int) -> void:
	var seed_value := String(p.id).hash()
	var skin: Color = SKINS[abs(seed_value) % SKINS.size()]
	var hair: Color = HAIRS[abs(seed_value / 7) % HAIRS.size()]
	var jersey := Style.BLUE if team == 0 else Color8(214, 60, 60)
	var number_patch := Color.WHITE
	if p.position == "libero":
		jersey = Style.GOLD if team == 0 else Color8(236, 236, 240)
		number_patch = Style.NAVY
	var colors := {"O": Color8(10, 12, 24), "H": hair, "S": skin, "s": skin.darkened(0.2),
		"J": jersey, "j": jersey.darkened(0.25), "W": number_patch, "K": Color8(24, 26, 44),
		"k": Color8(236, 236, 240)}

	var jumping: bool = p.id == _jumper and _jump_t > 0.0
	var lift := sin(_jump_t * PI) * 20.0 if jumping else 0.0
	var bob := float((int(_time * 2.0 + abs(seed_value % 10) * 0.1) % 2) * P) if not jumping else 0.0
	var pattern: Array = JUMP if jumping and _jump_t > 0.15 else STAND
	var w: int = pattern[0].length()
	var top_left := pos - Vector2(w * P / 2.0, pattern.size() * P - 6) - Vector2(0, lift + bob)

	# shadow on the floor (stays down while she jumps)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(pos + Vector2(-14 + lift * 0.2, 4), Vector2(28 - lift * 0.4, 6)), Color(0, 0, 0, 0.28))
	var flip := team == 1                              # the other team faces left
	for row in pattern.size():
		var line: String = pattern[row]
		for col in w:
			var ch := line[w - 1 - col] if flip else line[col]
			if ch == ".":
				continue
			draw_rect(Rect2(top_left + Vector2(col * P, row * P), Vector2(P, P)), colors[ch])
	# jersey number and (for your team) an energy bar colored by mood
	var num := str(p.number)
	var font := Style.heading_font
	var text_pos := pos + Vector2(-4 * num.length(), 22)
	draw_string_outline(font, text_pos, num, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color8(10, 12, 24))
	draw_string(font, text_pos, num, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	if team == 0:
		draw_rect(Rect2(pos + Vector2(-16, 26), Vector2(32, 5)), Color8(10, 12, 24))
		draw_rect(Rect2(pos + Vector2(-15, 27), Vector2(30 * p.energy / 100.0, 3)), Style.mood_color(p.mood))


func _draw_ball() -> void:
	if _ball_to == Vector2.ZERO:
		return
	var t := ease(_ball_t, -1.6)
	var ground := _ball_from.lerp(_ball_to, t)
	var height := sin(t * PI) * 70.0
	draw_rect(Rect2(ground + Vector2(-6, 30), Vector2(12, 4)), Color(0, 0, 0, 0.3))   # ball shadow
	var b := ground - Vector2(0, height)
	draw_circle(b, 9, Color8(10, 12, 24))
	draw_circle(b, 7, Color8(250, 250, 250))
	draw_arc(b, 7, 0.4 + _time * 8.0, 2.2 + _time * 8.0, 8, Style.BLUE, 2)
	draw_arc(b, 7, 3.4 + _time * 8.0, 5.0 + _time * 8.0, 8, Style.GOLD, 2)


func _draw_popups() -> void:
	var font := Style.heading_font
	if _popup_t > 0.0:
		var size_px := int(26 + (1.0 - _popup_t) * 10)
		var alpha := clampf(_popup_t * 3.0, 0.0, 1.0)
		var text_w := font.get_string_size(_popup, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var pos := Vector2(size.x / 2 - text_w / 2, CROWD_H + 60 - (1.0 - _popup_t) * 20)
		draw_string_outline(font, pos, _popup, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 10, Color(0.04, 0.05, 0.1, alpha))
		draw_string(font, pos, _popup, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(_popup_color, alpha))
	if _banner_t > 0.0:
		var alpha := clampf(_banner_t * 2.5, 0.0, 1.0)
		var band := Rect2(0, size.y / 2 - 26, size.x, 52)
		draw_rect(band, Color(0.04, 0.07, 0.16, 0.85 * alpha))
		draw_rect(Rect2(band.position, Vector2(size.x, 3)), Color(Style.GOLD, alpha))
		draw_rect(Rect2(band.position + Vector2(0, 49), Vector2(size.x, 3)), Color(Style.GOLD, alpha))
		var text_w := font.get_string_size(_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(font, Vector2(size.x / 2 - text_w / 2, size.y / 2 + 11), _banner,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Color.WHITE, alpha))

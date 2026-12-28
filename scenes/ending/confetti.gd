class_name Confetti
extends Control
## Falling pixel confetti for the State Champions ending (cosmetic only).

const COLORS := [Color8(255, 212, 92), Color8(61, 123, 255), Color8(240, 240, 246), Color8(214, 60, 60)]
var _bits := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 120:
		_bits.append([Vector2(randf() * 1152, randf() * -648), randf_range(60, 140), randf() * TAU, COLORS[i % COLORS.size()]])


func _process(delta: float) -> void:
	for b in _bits:
		b[0].y += b[1] * delta
		b[0].x += sin(b[2] + b[0].y * 0.02) * 30 * delta
		if b[0].y > size.y + 10:
			b[0] = Vector2(randf() * size.x, -10)
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var flat := absf(sin(b[2] + b[0].y * 0.05))      # pieces "spin" by changing width
		draw_rect(Rect2(b[0], Vector2(6 * flat + 2, 6)), b[3])

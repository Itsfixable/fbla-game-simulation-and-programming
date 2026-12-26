extends Control
## POSTGAME: the result, then the coach's talk (criticize / praise one / cheer).
## Trust decides how each player takes it. Then the captain answers for the team.

var _body: VBoxContainer
var _line: Label
var _typing: Tween


func _ready() -> void:
	Router.current = "postgame"
	var m := GameState.last_match
	var column := Style.screen(self)
	Style.header(column, "AFTER THE MATCH")
	var result := Style.title("VICTORY!" if m.won else "DEFEAT", 40, Style.GOLD if m.won else Style.BAD)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(result)
	var scores := ", ".join(m.set_scores.map(func(s): return "%d-%d" % [s[0], s[1]]))
	var vs := Style.label("vs %s  ·  %s" % [m.opponent, scores], 30)
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(vs)
	var best := GameState.find_player(m.get("best_id", ""))
	if not best.is_empty():
		var potm := Style.label("PLAYER OF THE MATCH: %s (%d points)" % [best.name, m.best_points], 28, Style.GOLD)
		potm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(potm)
	for who in m.injured:
		column.add_child(Style.label("INJURED: %s" % who, 26, Style.BAD))

	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	if m.get("talk_done", false):
		_show_continue("")
	else:
		_show_choices()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


func _show_choices() -> void:
	_clear()
	_body.add_child(Style.title("WHAT DO YOU TELL THE TEAM?", 16))
	_body.add_child(Style.wrap_label("Players who trust you take criticism as a challenge. Players who don't, take it personally.", 24, Style.MUTED))
	var row := HBoxContainer.new()
	_body.add_child(row)
	var first := Style.button("CRITICIZE THE TEAM", _talk.bind("criticize", ""))
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(first)
	var praise := Style.button("PRAISE ONE PLAYER", _show_praise)
	praise.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(praise)
	var cheer := Style.button("CHEER THE TEAM", _talk.bind("cheer", ""))
	cheer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cheer)
	Style.focus(first)


func _show_praise() -> void:
	_clear()
	_body.add_child(Style.title("WHO DO YOU PRAISE?", 16))
	var grid := GridContainer.new()
	grid.columns = 2
	_body.add_child(grid)
	for p in GameState.roster:
		var b := Style.button("%s (trust %d)" % [p.name.to_upper(), p.trust], _talk.bind("praise", p.id), Vector2(500, 40))
		b.add_theme_font_size_override("font_size", Style.size(11))
		grid.add_child(b)
	_body.add_child(Style.button("< BACK", _show_choices, Vector2(0, 40)))


func _talk(kind: String, praised_id: String) -> void:
	var result := GameState.postgame_talk(kind, praised_id)
	GameState.finish_week()            # the week is over once the talk is done
	_show_continue(result.summary, result.captain_line)


## Shows the captain's words letter by letter. Click SKIP to show it all at once.
func _show_continue(summary: String, captain_line := "") -> void:
	_clear()
	if summary != "":
		_body.add_child(Style.label("RESULT: " + summary, 28, Style.GOOD))
	if captain_line != "":
		_line = Style.wrap_label(captain_line, 30, Style.GOLD)
		_line.visible_ratio = 0.0
		_body.add_child(_line)
		_typing = create_tween()
		_typing.tween_property(_line, "visible_ratio", 1.0, 2.0)
	var row := HBoxContainer.new()
	_body.add_child(row)
	if captain_line != "":
		row.add_child(Style.button("SKIP", func(): _typing.kill(); _line.visible_ratio = 1.0, Vector2(140, 52)))
	var next := Style.button("CONTINUE >", _next, Vector2(240, 52))
	row.add_child(next)
	Style.focus(next)


func _next() -> void:
	Router.go("season_end" if GameState.phase == "season_end" else "home")

extends Control
## CALENDAR: the season week by week, with results so far.


func _ready() -> void:
	Router.current = "calendar"
	var column := Style.screen(self)
	Style.header(column, "CALENDAR")

	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation", 40)
	table.add_theme_constant_override("v_separation", 4)
	column.add_child(table)
	for h in ["WEEK", "EVENT", "OPPONENT", "RESULT"]:
		table.add_child(Style.label(h, 24, Style.GOLD))

	var last_week := Tuning.PRACTICE_MATCH_WEEK + Tuning.REGULAR_MATCHES
	for g in GameState.schedule:
		last_week = maxi(last_week, g.week)
	for w in range(1, last_week + 1):
		var color := Style.GOLD if w == GameState.week else (Style.MUTED if w < GameState.week else Style.TEXT)
		var game := _game_on(w)
		table.add_child(Style.label(("> " if w == GameState.week else "  ") + str(w), 26, color))
		if game.is_empty():
			table.add_child(Style.label("Preseason training", 26, color))
			table.add_child(Style.label("-", 26, color))
			table.add_child(Style.label("", 26, color))
			continue
		var kind: String = {"practice": "Practice match", "regular": "Regular season",
			"state": "STATE: " + Tuning.STATE_ROUNDS[game.get("round", 0)]}[game.type]
		table.add_child(Style.label(kind, 26, color))
		table.add_child(Style.label(game.opponent.name + ("  (RIVAL)" if game.opponent.rival else ""), 26, color))
		var result := "-"
		var rcolor := color
		if not game.result.is_empty():
			var sets: Array = game.result.sets
			result = "%s %d-%d" % ["W" if game.result.won else "L", sets[0], sets[1]]
			rcolor = Style.GOOD if game.result.won else Style.BAD
		table.add_child(Style.label(result, 26, rcolor))

	column.add_child(Style.wrap_label("Win %d of the %d regular-season matches to reach the state tournament. Then win %d in a row for the title. The state final is always against your rival." % [Tuning.STATE_QUALIFY_WINS, Tuning.REGULAR_MATCHES, Tuning.STATE_ROUNDS.size()], 24, Style.MUTED))
	Style.spacer(column, true)
	var back := Style.button("< HOME", Router.go.bind("home"), Vector2(160, 52))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(back)
	Style.focus(back)


func _game_on(week: int) -> Dictionary:
	for g in GameState.schedule:
		if g.week == week:
			return g
	return {}

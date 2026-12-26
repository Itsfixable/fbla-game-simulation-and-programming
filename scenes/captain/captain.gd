extends Control
## CAPTAIN: choose how the captain is picked. A leadership decision with a trade-off:
##   TEAM VOTE: the team picks (maybe the popular player, not the best leader). Everyone +5 trust.
##   MERIT: you pick based on leadership. No trust bonus, but you get the leader you want.

var _body: VBoxContainer


func _ready() -> void:
	Router.current = "captain"
	var column := Style.screen(self)
	Style.header(column, "CHOOSE A CAPTAIN")
	column.add_child(Style.wrap_label("Your captain calls the coin toss, speaks for the team after games, and can rally the team when the other side goes on a run. Her chance to rally = her LEADERSHIP x the team's TRUST.", 26, Style.MUTED))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	_show_choice()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


func _show_choice() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_body.add_child(row)
	for option in [["TEAM VOTE", "The players decide. Whoever wins has the team behind her: everyone +5 trust. But the most popular player isn't always the best leader.", _do_vote],
			["MERIT", "You decide, based on leadership. You get exactly the leader you want, but no trust bonus.", _show_merit]]:
		var box := Style.panel(row, true)
		box.add_child(Style.title(option[0], 18))
		box.add_child(Style.wrap_label(option[1], 26))
		var b := Style.button("CHOOSE " + option[0], option[2])
		box.add_child(b)
		if option[0] == "TEAM VOTE":
			Style.focus(b)


## Each player votes for a teammate: leadership matters, but so does luck (popularity).
func _do_vote() -> void:
	var tally := {}
	for voter in GameState.roster:
		var best_id := ""
		var best_score := -1.0
		for p in GameState.roster:
			if p.id == voter.id:
				continue
			var score: float = p.leadership * 0.6 + GameState.rng.randf_range(0, 60)
			if score > best_score:
				best_score = score
				best_id = p.id
		tally[best_id] = tally.get(best_id, 0) + 1
	var winner_id := ""
	for id in tally:
		if winner_id == "" or tally[id] > tally[winner_id]:
			winner_id = id
	_clear()
	_body.add_child(Style.title("THE VOTES ARE IN", 18))
	var ids := tally.keys()
	ids.sort_custom(func(a, b): return tally[a] > tally[b])
	for id in ids:
		var p := GameState.find_player(id)
		_body.add_child(Style.label("%s  -  %d vote%s   (leadership %d)" % [p.name, tally[id], "" if tally[id] == 1 else "s", p.leadership], 26, Style.GOLD if id == winner_id else Style.TEXT))
	var b := Style.button("%s IS YOUR CAPTAIN >" % GameState.find_player(winner_id).name.to_upper(), _confirm.bind(winner_id, "vote"))
	_body.add_child(b)
	Style.focus(b)


func _show_merit() -> void:
	_clear()
	_body.add_child(Style.title("PICK YOUR CAPTAIN", 18))
	var list := GameState.roster.duplicate()
	list.sort_custom(func(a, b): return a.leadership > b.leadership)
	var grid := GridContainer.new()
	grid.columns = 2
	_body.add_child(grid)
	var first := true
	for p in list:
		var b := Style.button("%s · LEAD %d · OVR %d" % [p.name.to_upper(), p.leadership, p.overall], _confirm.bind(p.id, "merit"), Vector2(540, 44))
		b.add_theme_font_size_override("font_size", Style.size(11))
		grid.add_child(b)
		if first:
			Style.focus(b)
			first = false
	_body.add_child(Style.button("< BACK", _show_choice, Vector2(0, 44)))


func _confirm(id: String, method: String) -> void:
	GameState.set_captain(id, method)
	Router.go("home")

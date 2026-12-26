extends Control
## HOME: the hub. Shows what's next, what happened last week, and the team at a glance.
## The NEXT button is the only thing that moves time forward.

var _popup: PanelContainer


func _ready() -> void:
	Router.current = "home"
	var column := Style.screen(self)
	Style.header(column, "HOME")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_build_next_panel(row)
	_build_report_panel(row)

	var nav := HBoxContainer.new()
	column.add_child(nav)
	for item in [["ROSTER", "roster"], ["TRAINING", "training"], ["CALENDAR", "calendar"]]:
		var b := Style.button(item[0], Router.go.bind(item[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(b)
	var tryouts := Style.button("TRYOUT RESULTS", _show_tryout_results)
	tryouts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(tryouts)

	column.add_child(Style.label(_team_line(), 24, Style.MUTED))


# ---------------------------------------------------------------- next up
func _build_next_panel(parent: Node) -> void:
	var box := Style.panel(parent)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(Style.title("THIS WEEK", 16))
	var game := GameState.current_game()
	if game.is_empty():
		if GameState.week <= Tuning.PRESEASON_WEEKS:
			box.add_child(Style.label("PRESEASON TRAINING (week %d of %d)" % [GameState.week, Tuning.PRESEASON_WEEKS], 30))
			box.add_child(Style.wrap_label("No match this week. Build your team's skills, but watch their energy.", 24, Style.MUTED))
		else:
			box.add_child(Style.label("NO MATCH THIS WEEK", 30))
	else:
		var opp: Dictionary = game.opponent
		var kind: String = {"practice": "PRACTICE MATCH (doesn't count)", "regular": "REGULAR SEASON",
			"state": "STATE TOURNAMENT: " + Tuning.STATE_ROUNDS[game.get("round", 0)]}[game.type]
		box.add_child(Style.label(kind, 24, Style.GOLD))
		var vs := "vs %s%s" % [opp.name.to_upper(), "  (RIVAL!)" if opp.rival else ""]
		box.add_child(Style.label(vs, 34))
		box.add_child(Style.label("Scouting report: team overall about %d" % opp.strength, 24, Style.MUTED))
		var lineup := Players.best_lineup(GameState.roster)
		var healthy := GameState.roster.filter(func(p): return Players.can_play(p)).size()
		if healthy < 6:
			box.add_child(Style.wrap_label("WARNING: only %d healthy players. Injured players will have to play hurt. Try REHAB on the roster screen." % healthy, 24, Style.BAD))
		box.add_child(Style.label("Your starting six average %d overall." % _avg_overall(lineup), 24, Style.MUTED))

	var plan := " ".join(GameState.training_week.map(func(a): return Tuning.TRAINING[a].short))
	box.add_child(Style.label("TRAINING PLAN: " + plan, 24))
	Style.spacer(box, true)
	var next := Style.button("PLAY THIS WEEK >" if game.is_empty() else "TRAIN, THEN PLAY THE MATCH >", _on_next, Vector2(0, 64))
	box.add_child(next)
	Style.focus(next)


func _avg_overall(lineup: Array) -> int:
	if lineup.is_empty():
		return 0
	var total := 0
	for p in lineup:
		total += p.overall
	return roundi(float(total) / lineup.size())


# ---------------------------------------------------------------- last week
func _build_report_panel(parent: Node) -> void:
	var box := Style.panel(parent)
	box.custom_minimum_size = Vector2(440, 0)
	box.add_child(Style.title("LAST WEEK", 16))
	var r := GameState.last_report
	if r.is_empty():
		box.add_child(Style.wrap_label("Nothing yet. Set your training plan, then press the big button to play the week.", 24, Style.MUTED))
		return
	var event: Dictionary = r.get("event", {})
	if not event.is_empty():
		box.add_child(Style.label(event.title, 26, Style.WARN))
		box.add_child(Style.wrap_label(event.text, 24))
	var gains := []
	for s in Tuning.SKILLS:
		if r.gains.get(s, 0.0) >= 0.05:
			gains.append("%s +%.1f" % [s.left(3).to_upper(), r.gains[s]])
	box.add_child(Style.wrap_label("TRAINING: " + (", ".join(gains) if gains.size() > 0 else "no real gains"), 24, Style.GOOD))
	if r.mood != 0:
		box.add_child(Style.label("MOOD: everyone %+d (%s)" % [r.mood, "well rested" if r.mood > 0 else "no rest days"], 24, Style.GOOD if r.mood > 0 else Style.BAD))
	for who in r.injured:
		box.add_child(Style.label("INJURED IN TRAINING: " + who, 24, Style.BAD))
	if not GameState.last_match.is_empty():
		var m := GameState.last_match
		var scores := ", ".join(m.set_scores.map(func(s): return "%d-%d" % [s[0], s[1]]))
		box.add_child(Style.label("%s vs %s  (%s)" % ["WON" if m.won else "LOST", m.opponent, scores], 26, Style.GOOD if m.won else Style.BAD))


func _team_line() -> String:
	var injured := GameState.roster.filter(func(p): return p.injury_weeks > 0).size()
	var energy := 0.0
	for p in GameState.roster:
		energy += p.energy
	energy /= max(GameState.roster.size(), 1)
	var cap := GameState.captain()
	return "CAPTAIN: %s   ·   AVG ENERGY %d   ·   INJURED %d   ·   SPEECH CHANCE %d%%   ·   ESC = PAUSE / HANDBOOK" % [
		"none" if cap.is_empty() else cap.name, energy, injured, GameState.speech_chance]


# ---------------------------------------------------------------- actions
func _on_next() -> void:
	var has_match := GameState.play_week()
	if has_match:
		Router.go("match")
		return
	GameState.finish_week()
	Router.go("season_end" if GameState.phase == "season_end" else "home")


## Tryout results: now that they're on your team, you can see how good your scouting was.
func _show_tryout_results() -> void:
	if is_instance_valid(_popup):
		_popup.queue_free()
		return
	_popup = PanelContainer.new()
	_popup.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_popup)
	var box := VBoxContainer.new()
	_popup.add_child(box)
	box.add_child(Style.title("TRYOUT RESULTS: HOW GOOD WAS YOUR SCOUTING?", 14))
	box.add_child(Style.label("Players you signed this season. TRUE = what she really is.", 22, Style.MUTED))
	for p in GameState.prospects:
		if not p.get("signed", false):
			continue
		var paper := Players.overall(p.paper)
		var diff: int = p.overall - paper
		var verdict := "hidden gem!" if diff >= 6 else ("overrated on paper" if diff <= -6 else "about as advertised")
		box.add_child(Style.label("%-22s PAPER %d  TRYOUT %d  TRUE %d   %s" % [p.name, paper, Players.overall(p.tryout), p.overall, verdict], 22,
			Style.GOOD if diff >= 6 else (Style.BAD if diff <= -6 else Style.TEXT)))
	var close := Style.button("CLOSE", func(): _popup.queue_free())
	box.add_child(close)
	Style.focus(close)
	await get_tree().process_frame
	_popup.position = (size - _popup.size) / 2

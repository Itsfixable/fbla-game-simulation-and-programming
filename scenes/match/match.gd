extends Control
## MATCH: AI vs AI. The coach makes the calls: coin toss, timeouts (sub, tactics, speech), speed.
## Every rally is decided by sim/match_sim.gd. This screen only shows what happens.

const RALLY_SECONDS := 1.1

var sim: MatchSim
var game: Dictionary
var speed := 1
var _court: CourtView
var _log: RichTextLabel
var _score: Label
var _sets: Label
var _status: Label
var _timeout_button: Button
var _speed_button: Button
var _skip_button: Button
var _continue_button: Button
var _overlay: CenterContainer
var _timer: Timer


func _ready() -> void:
	Router.current = "match"
	game = GameState.current_game()
	var lineup := Players.best_lineup(GameState.roster)
	var bench := GameState.roster.filter(func(p): return not lineup.has(p) and Players.can_play(p))
	var us := {"name": Tuning.TEAM_NAME, "short": Tuning.TEAM_SHORT, "lineup": lineup, "bench": bench, "tactic": "balanced"}
	var them := MatchSim.build_opponent(game.opponent, GameState.rng)
	sim = MatchSim.new(us, them, GameState.rng, GameState.captain_id)
	_build_ui()
	_timer = Timer.new()
	_timer.timeout.connect(_on_tick)
	add_child(_timer)
	_show_coin_toss()


# ---------------------------------------------------------------- layout
func _build_ui() -> void:
	var column := Style.screen(self, 18)
	column.add_theme_constant_override("separation", 10)

	var top := HBoxContainer.new()
	column.add_child(top)
	var kind: String = {"practice": "PRACTICE MATCH", "regular": "REGULAR SEASON",
		"state": "STATE " + Tuning.STATE_ROUNDS[game.get("round", 0)]}[game.type]
	var title := Style.title(kind, 16)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_sets = Style.label("", 28, Style.MUTED)
	top.add_child(_sets)

	_score = Style.title("", 30, Color.WHITE)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_score)

	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(middle)
	_court = CourtView.new()
	_court.sim = sim
	_court.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_court.custom_minimum_size = Vector2(640, 0)
	middle.add_child(_court)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(400, 0)
	_log.add_theme_stylebox_override("normal", Style.box(Style.PANEL, Color8(44, 70, 140)))
	middle.add_child(_log)

	_status = Style.label("", 24, Style.MUTED)
	column.add_child(_status)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	_timeout_button = Style.button("", _open_timeout, Vector2(250, 52))
	buttons.add_child(_timeout_button)
	_speed_button = Style.button("SPEED 1X", _cycle_speed, Vector2(170, 52))
	buttons.add_child(_speed_button)
	_skip_button = Style.button("SKIP TO RESULT", _skip, Vector2(230, 52))
	buttons.add_child(_skip_button)
	Style.spacer(buttons)
	_continue_button = Style.button("CONTINUE >", _continue, Vector2(220, 52))
	_continue_button.hide()
	buttons.add_child(_continue_button)
	_update_labels()


func _update_labels() -> void:
	var serve0 := "* " if sim.serving == 0 else "  "
	var serve1 := " *" if sim.serving == 1 else "  "
	_score.text = "%s%s  %d  -  %d  %s%s" % [serve0, Tuning.TEAM_SHORT, sim.points[0], sim.points[1],
		sim.teams[1].short, serve1]
	var set_text := "FINAL" if sim.finished else "SET %d" % (sim.set_scores.size() + 1)
	_sets.text = "SETS %d-%d  ·  %s  ·  * = SERVING" % [sim.sets[0], sim.sets[1], set_text]
	_timeout_button.text = "TIMEOUT (%d LEFT)" % sim.timeouts_left
	_timeout_button.disabled = not sim.can_timeout()
	var tactic: String = Tuning.TACTICS[sim.teams[0].tactic].label
	_status.text = "%s vs %s  ·  TACTIC: %s  ·  Bars under your players = energy, colored by mood" % [
		Tuning.TEAM_NAME.to_upper(), sim.teams[1].name.to_upper(), tactic]


func _say(text: String, color := Style.TEXT) -> void:
	_log.append_text("[color=#%s]%s[/color]\n" % [color.to_html(false), text])


# ---------------------------------------------------------------- coin toss
func _show_coin_toss() -> void:
	var cap := GameState.captain()
	var who := "Your captain" if cap.is_empty() else "Captain %s" % cap.name
	var box := _open_overlay("COIN TOSS")
	box.add_child(Style.wrap_label("%s walks to the net for the coin toss. Winner serves first. What does she call?" % who, 26))
	var row := HBoxContainer.new()
	box.add_child(row)
	var heads := Style.button("HEADS", _toss.bind(true), Vector2(180, 52))
	row.add_child(heads)
	row.add_child(Style.button("TAILS", _toss.bind(false), Vector2(180, 52)))
	Style.focus(heads)


func _toss(call_heads: bool) -> void:
	var result := sim.coin_toss(call_heads)
	Sfx.play("coin")
	Sfx.play("whistle", -4.0)
	_close_overlay()
	_say("Coin toss: %s! %s" % ["HEADS" if result.heads else "TAILS",
		"We serve first." if result.won else "%s serves first." % sim.teams[1].name], Style.GOLD)
	_say("Starting six: " + ", ".join(sim.teams[0].lineup.map(func(p): return "#%d %s" % [p.number, Players.short_name(p)])), Style.MUTED)
	_update_labels()
	_start_timer()


func _start_timer() -> void:
	_timer.wait_time = RALLY_SECONDS / speed
	_timer.start()


# ---------------------------------------------------------------- playing
func _on_tick() -> void:
	var event := sim.play_rally()
	if event.is_empty():
		return
	var color := Style.GOOD if event.scorer == 0 else Style.BAD
	_say(event.text, color)
	for line in event.extra:
		_say(line, Style.GOLD)
	_court.show_event(event)
	_update_labels()
	_pop_score()
	if event.set_over and not event.match_over:
		Sfx.play("whistle", -4.0)
		Sfx.play("set_won" if event.scorer == 0 else "groan", -2.0)
		_court.banner("SET %d TO %s" % [sim.set_scores.size(), sim.teams[event.scorer].short])
	elif not event.match_over:
		_check_big_point()
	if event.match_over:
		_finish()
	elif event.set_over:
		_timer.wait_time = RALLY_SECONDS * 2.5 / speed     # short break between sets
	else:
		_timer.wait_time = RALLY_SECONDS / speed


## Bounces the scoreboard a little on every point.
func _pop_score() -> void:
	_score.pivot_offset = _score.size / 2
	var tween := create_tween()
	tween.tween_property(_score, "scale", Vector2(1.12, 1.12), 0.06)
	tween.tween_property(_score, "scale", Vector2.ONE, 0.12)


var _last_banner := ""

## SET POINT / MATCH POINT banners when a team is one point from winning.
func _check_big_point() -> void:
	var text := ""
	for team in 2:
		var p: int = sim.points[team]
		if p >= Tuning.SET_TO - 1 and p > sim.points[1 - team] or p >= Tuning.SET_CAP - 1:
			var kind := "MATCH POINT" if sim.sets[team] == Tuning.SETS_TO_WIN - 1 else "SET POINT"
			text = "%s %s" % [kind, sim.teams[team].short]
	if text != "" and text != _last_banner:
		_court.banner(text)
	_last_banner = text


func _cycle_speed() -> void:
	speed = {1: 2, 2: 4, 4: 1}[speed]
	_speed_button.text = "SPEED %dX" % speed
	if not _timer.is_stopped():
		_timer.wait_time = RALLY_SECONDS / speed


func _skip() -> void:
	_timer.stop()
	while not sim.finished:
		var event := sim.play_rally()
		for line in event.extra:
			if line.begins_with("SET"):
				_say(line, Style.GOLD)
	_court.queue_redraw()
	_update_labels()
	_finish()


func _finish() -> void:
	_timer.stop()
	GameState.record_match(sim)
	var won := sim.winner == 0
	var sets_text := ", ".join(sim.set_scores.map(func(s): return "%d-%d" % [s[0], s[1]]))
	_say("FINAL: %s  (%s)" % ["WE WIN!" if won else "%s wins." % sim.teams[1].name, sets_text], Style.GOLD)
	for who in GameState.last_match.injured:
		_say("INJURY: %s got hurt during the match." % who, Style.BAD)
	_score.text = ("VICTORY!  " if won else "DEFEAT  ") + sets_text
	_court.banner("VICTORY!" if won else "DEFEAT")
	Sfx.play("whistle", -4.0)
	Sfx.play("victory" if won else "defeat")
	if won:
		Sfx.play("cheer", -4.0)
	_score.add_theme_color_override("font_color", Style.GOLD if won else Style.BAD)
	_timeout_button.hide()
	_speed_button.hide()
	_skip_button.hide()
	_continue_button.show()
	Style.focus(_continue_button)


func _continue() -> void:
	Router.go("postgame")


# ---------------------------------------------------------------- timeouts
func _open_overlay(title_text: String) -> VBoxContainer:
	_close_overlay()
	# A full-screen CenterContainer keeps the popup centered whatever its size.
	_overlay = CenterContainer.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var panel := PanelContainer.new()
	_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	panel.add_child(box)
	box.add_child(Style.title(title_text, 18))
	return box


func _close_overlay() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _open_timeout() -> void:
	if not sim.can_timeout():
		return
	_timer.stop()
	var box := _open_overlay("TIMEOUT (%d LEFT)" % sim.timeouts_left)
	box.add_child(Style.label("Calling a timeout also stops the other team's run.", 24, Style.MUTED))
	var sub := Style.button("SUBSTITUTE A PLAYER", _show_sub_out)
	sub.disabled = sim.teams[0].bench.is_empty()
	box.add_child(sub)
	box.add_child(Style.button("CHANGE TACTICS", _show_tactics))
	box.add_child(Style.button("SPEECH (team trust decides if it lands)", _do_speech))
	var cancel := Style.button("NEVER MIND (keeps the timeout)", _resume)
	box.add_child(cancel)
	Style.focus(cancel)


func _resume() -> void:
	_close_overlay()
	_update_labels()
	_start_timer()


func _show_sub_out() -> void:
	var box := _open_overlay("WHO COMES OUT?")
	for i in sim.teams[0].lineup.size():
		var p: Dictionary = sim.teams[0].lineup[i]
		box.add_child(Style.button("#%d %s  ·  %s  ·  %s  ·  energy %d" % [p.number, p.name, p.position.to_upper(),
			Players.mood_name(p), p.energy], _show_sub_in.bind(i), Vector2(0, 40)))
	box.add_child(Style.button("< BACK", _open_timeout, Vector2(0, 40)))


func _show_sub_in(out_index: int) -> void:
	var box := _open_overlay("WHO GOES IN?")
	for j in sim.teams[0].bench.size():
		var p: Dictionary = sim.teams[0].bench[j]
		box.add_child(Style.button("#%d %s  ·  %s  ·  OVR %d  ·  energy %d" % [p.number, p.name, p.position.to_upper(),
			p.overall, p.energy], _do_sub.bind(out_index, j), Vector2(0, 40)))
	box.add_child(Style.button("< BACK", _show_sub_out, Vector2(0, 40)))


func _do_sub(out_index: int, bench_index: int) -> void:
	_say(sim.timeout_sub(out_index, bench_index), Style.GOLD)
	_court.queue_redraw()
	_resume()


func _show_tactics() -> void:
	var box := _open_overlay("TACTICS")
	for key in Tuning.TACTICS:
		var t: Dictionary = Tuning.TACTICS[key]
		var text := "%s  (attack %+d, defense %+d, errors %+d%%)" % [t.label, t.attack, t.defense, roundi(t.error * 100)]
		var b := Style.button(text, _do_tactic.bind(key), Vector2(0, 44))
		b.disabled = key == sim.teams[0].tactic
		box.add_child(b)
	box.add_child(Style.button("< BACK", _open_timeout, Vector2(0, 40)))


func _do_tactic(key: String) -> void:
	_say(sim.timeout_tactic(key), Style.GOLD)
	_resume()


func _do_speech() -> void:
	_say(sim.timeout_speech(), Style.GOLD)
	_court.queue_redraw()
	_resume()

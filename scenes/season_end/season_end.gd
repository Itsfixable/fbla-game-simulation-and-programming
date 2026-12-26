extends Control
## SEASON END: summary, the D1 hat ceremony for recruited seniors, graduation, and what's next.

var _body: VBoxContainer
var _signing_index := 0


func _ready() -> void:
	Router.current = "season_end"
	var column := Style.screen(self)
	var s := GameState.season_end
	Style.header(column, "END OF SEASON %d" % s.season)
	var headline := Style.title(s.summary.to_upper(), 26, Style.GOLD if s.title else Color.WHITE)
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(headline)
	var record := Style.label("Record: %s  ·  Program reputation: %d" % [s.record, GameState.reputation], 28)
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(record)
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	if s.signings.is_empty():
		_show_graduation()
	else:
		_show_signing()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


## The hat ceremony: each recruited senior picks her college's cap.
func _show_signing() -> void:
	_clear()
	var signing: Dictionary = GameState.season_end.signings[_signing_index]
	_body.add_child(Style.title("COLLEGE SIGNING DAY", 18))
	_body.add_child(Style.label("%s has %d Division I offer%s. She reaches for a hat..." % [signing.name,
		signing.offers.size(), "" if signing.offers.size() == 1 else "s"], 28))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	_body.add_child(row)
	var hats := []
	for college in signing.offers:
		var col := VBoxContainer.new()
		row.add_child(col)
		var hat := HatView.new()
		hat.college = college
		hat.custom_minimum_size = Vector2(180, 150)
		col.add_child(hat)
		var name_label := Style.label(college, 26)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_label)
		hats.append(hat)
	var reveal := Style.label("", 30, Style.GOLD)
	reveal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(reveal)
	var next := Style.button("NEXT >", _next_signing, Vector2(220, 52))
	next.hide()
	_body.add_child(next)
	# Short pause for drama, then the pick.
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(reveal):
		return
	for hat in hats:
		hat.chosen = hat.college == signing.choice
		hat.queue_redraw()
	reveal.text = "%s COMMITS TO %s!  (+%d reputation, the team is proud)" % [signing.name.to_upper(), signing.choice, Tuning.RECRUIT_REP]
	next.show()
	Style.focus(next)


func _next_signing() -> void:
	_signing_index += 1
	if _signing_index < GameState.season_end.signings.size():
		_show_signing()
	else:
		_show_graduation()


func _show_graduation() -> void:
	_clear()
	var seniors := GameState.roster.filter(func(p): return p.grade >= 12)
	_body.add_child(Style.title("GRADUATION", 18))
	if seniors.is_empty():
		_body.add_child(Style.label("No seniors this year. The whole team comes back.", 28))
	else:
		_body.add_child(Style.wrap_label("Saying goodbye: " + ", ".join(seniors.map(func(p): return p.name)) + ". Everyone else moves up a grade.", 28))
	_body.add_child(Style.label("CAREER SO FAR:", 26, Style.GOLD))
	for line in GameState.history:
		_body.add_child(Style.label(line, 26, Style.MUTED))
	Style.spacer(_body, true)
	var s := GameState.season_end
	var last: bool = s.title or s.season >= Tuning.SEASONS
	var next := Style.button("SEE HOW IT ENDS >" if last else "ON TO SEASON %d TRYOUTS >" % (s.season + 1), _continue, Vector2(0, 60))
	_body.add_child(next)
	Style.focus(next)


func _continue() -> void:
	GameState.after_season_end()
	Router.go("ending" if GameState.phase == "ending" else "tryouts")

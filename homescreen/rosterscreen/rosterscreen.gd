extends Control
## ROSTER: every player's true stats, mood, energy and trust.
## Actions: team speech, rehab/recovery (costs money), and the training plan.

const HEADERS := ["#", "NAME", "POS", "GR", "OVR", "ATK", "DEF", "SRV", "PAS", "SET", "BLK", "MOOD", "ENERGY", "TRUST", ""]

var _table: GridContainer
var _message: Label
var _speech: Button


func _ready() -> void:
	Router.current = "roster"
	var column := Style.screen(self, 22)
	Style.header(column, "ROSTER")

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_table = GridContainer.new()
	_table.columns = HEADERS.size()
	_table.add_theme_constant_override("h_separation", 14)
	_table.add_theme_constant_override("v_separation", 2)
	scroll.add_child(_table)

	_message = Style.wrap_label("", 24, Style.GOLD)
	column.add_child(_message)

	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	bottom.add_child(Style.button("< HOME", Router.go.bind("home"), Vector2(160, 52)))
	Style.spacer(bottom)
	_speech = Style.button("", _on_speech, Vector2(330, 52))
	bottom.add_child(_speech)
	var train := Style.button("TRAINING PLAN >", Router.go.bind("training"), Vector2(260, 52))
	bottom.add_child(train)
	GameState.roster_changed.connect(_refresh)
	tree_exiting.connect(func(): GameState.roster_changed.disconnect(_refresh))
	_refresh()
	Style.focus(_speech)


func _refresh() -> void:
	for c in _table.get_children():
		c.queue_free()
	for h in HEADERS:
		_table.add_child(Style.label(h, 22, Style.GOLD))
	var list := GameState.roster.duplicate()
	list.sort_custom(func(a, b): return Tuning.POSITION_ORDER.find(a.position) < Tuning.POSITION_ORDER.find(b.position))
	for p in list:
		_add_row(p)
	_add_team_row()
	_speech.text = "TEAM SPEECH (%d%%)" % GameState.speech_chance
	_speech.disabled = GameState.speech_used
	if GameState.speech_used:
		_speech.text = "SPEECH USED THIS WEEK"


func _add_row(p: Dictionary) -> void:
	var captain := " (C)" if p.id == GameState.captain_id else ""
	_cell(str(p.number))
	_cell(p.name + captain, Style.GOLD if captain != "" else Style.TEXT)
	_cell(p.position.left(3).to_upper())
	_cell(str(p.grade))
	_cell(str(p.overall))
	for s in Tuning.SKILLS:
		_cell(str(roundi(p[s])))
	_cell(Players.mood_name(p), Style.mood_color(p.mood))

	var energy_box := HBoxContainer.new()
	energy_box.add_child(Style.bar(p.energy, 100, Style.BAD if p.energy < Tuning.RISK_LINE else Style.BLUE, 60))
	energy_box.add_child(Style.label(Players.health_name(p), 20, Style.BAD if p.injury_weeks > 0 else Style.MUTED))
	_table.add_child(energy_box)
	_cell(str(p.trust))

	if p.injury_weeks > 0:
		_table.add_child(_small_button("REHAB $%d" % Tuning.REHAB_COST, p))
	elif p.energy < 60:
		_table.add_child(_small_button("RECOVER $%d" % Tuning.RECOVERY_COST, p))
	else:
		_table.add_child(Control.new())


func _cell(text: String, color := Style.TEXT) -> void:
	_table.add_child(Style.label(text, 22, color))


func _small_button(text: String, p: Dictionary) -> Button:
	var b := Style.button(text, _on_rehab.bind(p), Vector2(0, 30))
	b.add_theme_font_size_override("font_size", Style.size(10))
	return b


func _add_team_row() -> void:
	var cells := ["", "TEAM AVERAGE", "", "", ""]
	for s in Tuning.SKILLS:
		var total := 0.0
		for p in GameState.roster:
			total += p[s]
		cells.append(str(roundi(total / max(GameState.roster.size(), 1))))
	cells += ["", "", "", ""]
	for c in cells:
		_table.add_child(Style.label(c, 22, Style.MUTED))


func _on_rehab(p: Dictionary) -> void:
	if GameState.rehab(p.id):
		_message.text = "%s is feeling better." % p.name
	else:
		_message.text = "Not enough money for that."


func _on_speech() -> void:
	var result := GameState.team_speech()
	_message.text = result.text
	_message.add_theme_color_override("font_color", Style.GOOD if result.worked else Style.BAD)

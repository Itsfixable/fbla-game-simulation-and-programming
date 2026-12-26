extends Control
## TRAINING: plan the 7 days of the week. Built in code.
## This screen only edits a DRAFT plan. CONFIRM saves it to GameState.
## What each day actually does is decided in sim/training.gd, with numbers from sim/tuning.gd.

const DAY_NAMES := ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
const CARD_W := 112            # width of each day card AND its energy bar
const GAP := 10                # space between day cards

var draft: Array = []          # the plan being edited (not real until Confirm)
var selected := "drills"       # which activity a click will place
var day_buttons: Array[Button] = []
var energy_bars: Array[ProgressBar] = []
var warning_label: Label
var summary_label: Label
var start_energy := 100


func _ready() -> void:
	Router.current = "training"
	draft = GameState.training_week.duplicate()    # start from last week's plan
	start_energy = _team_energy()
	_build_ui()
	refresh()


func _team_energy() -> int:
	if GameState.roster.is_empty():
		return 100
	var total := 0
	for p in GameState.roster:
		total += p.energy
	return roundi(float(total) / GameState.roster.size())


# ---------------------------------------------------------------- building the screen
func _build_ui() -> void:
	var column := Style.screen(self)
	Style.header(column, "TRAINING")
	var game := GameState.current_game()
	var note := "Match at the end of this week vs %s: don't send them in exhausted!" % game.opponent.name if not game.is_empty() else "No match this week: a good time to train hard."
	column.add_child(Style.label(note, 26, Style.MUTED))

	# 7 day cards with an energy bar under each one
	var day_row := _centered_row(column, GAP)
	var bar_row := _centered_row(column, GAP)
	for i in 7:
		var day := Button.new()
		day.custom_minimum_size = Vector2(CARD_W, 76)
		day.pressed.connect(_on_day_pressed.bind(i))
		day_row.add_child(day)
		day_buttons.append(day)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(CARD_W, 70)
		bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
		bar.show_percentage = false
		bar_row.add_child(bar)
		energy_bars.append(bar)

	var legend := Style.label("TEAM ENERGY: starts at %d. Below %d on a hard day = injury risk." % [start_energy, Tuning.RISK_LINE], 24, Style.MUTED)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(legend)
	warning_label = _centered_label(column)
	summary_label = _centered_label(column)

	# Activity picker: only one can be selected at a time (ButtonGroup)
	var picker := _centered_row(column, 12)
	var group := ButtonGroup.new()
	for key in Tuning.TRAINING_ORDER:
		var b := Button.new()
		b.text = Tuning.TRAINING[key].label
		b.tooltip_text = _describe(key)
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(170, 52)
		b.button_pressed = (key == selected)
		b.pressed.connect(func(): selected = key)
		picker.add_child(b)
	var hint := Style.label("Pick an activity, then click the days. Hover an activity to see what it does.", 22, Style.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	Style.spacer(column, true)

	# Bottom row: Back on the left, Confirm pushed to the right by a spacer
	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	bottom.add_child(Style.button("< BACK", _go_home, Vector2(160, 52)))
	Style.spacer(bottom)
	var confirm := Style.button("CONFIRM PLAN >", _on_confirm, Vector2(260, 52))
	bottom.add_child(confirm)
	Style.focus(day_buttons[0])


func _describe(key: String) -> String:
	var plan: Dictionary = Tuning.TRAINING[key]
	var gains = plan.gains
	var what := "each player's position skills" if gains is String else (", ".join(gains.keys()) if gains.size() > 0 else "recovery")
	return "%s: energy %+d, improves %s" % [plan.label, plan.energy, what]


func _centered_row(parent: Node, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _centered_label(parent: Node) -> Label:
	var label := Style.label("", 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


# ---------------------------------------------------------------- reacting to clicks
func _on_day_pressed(i: int) -> void:
	draft[i] = selected
	refresh()


## Redraws everything from the draft so the screen always matches the plan.
func refresh() -> void:
	var line := Training.preview_energy(draft, start_energy)
	var risky_day := -1
	var counts := {}
	for i in 7:
		var activity: String = draft[i]
		counts[activity] = counts.get(activity, 0) + 1
		day_buttons[i].text = "%s\n\n%s" % [DAY_NAMES[i], Tuning.TRAINING[activity].short]
		energy_bars[i].value = line[i]
		var color := Style.BAD if line[i] < Tuning.RISK_LINE else Style.BLUE
		energy_bars[i].add_theme_stylebox_override("fill", Style.box(color, color, 0))
		if line[i] < Tuning.RISK_LINE and Tuning.TRAINING[activity].energy < 0 and risky_day == -1:
			risky_day = i

	if risky_day >= 0:
		warning_label.text = "! %s: HIGH INJURY RISK - ADD A REST DAY" % DAY_NAMES[risky_day]
		warning_label.add_theme_color_override("font_color", Style.BAD)
	else:
		warning_label.text = "Energy stays safe all week."
		warning_label.add_theme_color_override("font_color", Style.GOOD)

	var rest: int = counts.get("rest", 0)
	var mood := "+1 mood (well rested)" if rest >= Tuning.REST_MOOD_DAYS else ("-1 mood (no rest!)" if rest == 0 else "mood unchanged")
	summary_label.text = "Weights x%d   Cardio x%d   Drills x%d   Rest x%d   ->   %s" % [
		counts.get("weights", 0), counts.get("cardio", 0), counts.get("drills", 0), rest, mood]


func _on_confirm() -> void:
	GameState.training_week = draft.duplicate()    # the plan becomes real here
	_go_home()


func _go_home() -> void:
	Router.go("home")

extends Control
## TRYOUTS: pick 6-10 players. Built in code.
## Each card shows two OVERALLs: PAPER (old records, can be way off) and TRYOUT (what you saw).
## Left-click a card to see details and sign her. Right-click a card to flip it (stats on the back).

var tab := "libero"                    # libero first, like the team's plan
var chosen := []                       # ids of prospects the coach has picked
var selected := {}                     # the prospect shown in the details panel
var _grid: GridContainer
var _tabs: HBoxContainer
var _details: VBoxContainer
var _status: Label
var _needs: Label
var _confirm: Button


func _ready() -> void:
	Router.current = "tryouts"
	var column := Style.screen(self, 22)
	Style.header(column, "TRYOUTS")

	var help := Style.label("PAPER = old stats and hype (can be off by %d).  TRYOUT = what you saw (off by %d at most).  Right-click a card to flip it." % [Tuning.PAPER_BIAS, Tuning.TRYOUT_NOISE], 22, Style.MUTED)
	column.add_child(help)

	_tabs = HBoxContainer.new()
	column.add_child(_tabs)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)

	_details = Style.panel(body)
	_details.custom_minimum_size = Vector2(330, 0)

	var bottom := HBoxContainer.new()
	column.add_child(bottom)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(info)
	_status = Style.label("", 26)
	_needs = Style.label("", 24, Style.MUTED)
	info.add_child(_status)
	info.add_child(_needs)
	_confirm = Style.button("CONFIRM ROSTER >", _on_confirm, Vector2(280, 56))
	bottom.add_child(_confirm)

	refresh()


# ---------------------------------------------------------------- drawing
func refresh() -> void:
	_build_tabs()
	_build_cards()
	_build_details()
	_update_status()


func _build_tabs() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	var counts := _team_counts()
	for pos in Tuning.POSITION_ORDER + ["all"]:
		var text: String = pos.to_upper()
		if pos != "all":
			text += " %d/%d" % [counts.get(pos, 0), Tuning.POSITION_MIN[pos]]
		var b := Style.button(text, _set_tab.bind(pos), Vector2(0, 44))
		b.toggle_mode = true
		b.button_pressed = pos == tab
		_tabs.add_child(b)


func _set_tab(pos: String) -> void:
	tab = pos
	refresh()


func _build_cards() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for p in GameState.prospects:
		if p.get("signed", false):
			continue                      # returning players aren't at tryouts
		if tab != "all" and p.position != tab:
			continue
		_grid.add_child(_make_card(p))


func _make_card(p: Dictionary) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(240, 112)
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.add_theme_font_override("font", Style.body_font)
	card.add_theme_font_size_override("font_size", Style.size(22))
	card.text = _front_text(p)
	card.set_meta("flipped", false)
	if chosen.has(p.id):
		for state in ["normal", "hover", "focus"]:
			card.add_theme_stylebox_override(state, Style.box(Color8(60, 52, 20), Style.GOLD, 4))
	card.pressed.connect(func(): selected = p; refresh())
	card.gui_input.connect(_on_card_input.bind(card, p))
	return card


func _on_card_input(event: InputEvent, card: Button, p: Dictionary) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_flip(card, p)


## Your flip animation: squash the card to nothing, swap the text, grow it back.
func _flip(card: Button, p: Dictionary) -> void:
	var to_back: bool = not card.get_meta("flipped")
	card.set_meta("flipped", to_back)
	card.pivot_offset = card.size / 2
	var tween := card.create_tween()
	tween.tween_property(card, "scale:x", 0.0, 0.12)
	tween.tween_callback(func(): card.text = _back_text(p) if to_back else _front_text(p))
	tween.tween_property(card, "scale:x", 1.0, 0.12)


func _front_text(p: Dictionary) -> String:
	var mark := "  [SIGNED]" if chosen.has(p.id) else ""
	return "%s  #%d%s\n%s · GRADE %d\nPAPER OVR %d   TRYOUT OVR %d" % [p.name, p.number, mark,
		p.position.to_upper(), p.grade, Players.overall(p.paper), Players.overall(p.tryout)]


func _back_text(p: Dictionary) -> String:
	var t: Dictionary = p.tryout
	return "TRYOUT: ATK %d  DEF %d  SRV %d\nPAS %d  SET %d  BLK %d\nLEADERSHIP: %s" % [t.attacking,
		t.defense, t.serving, t.passing, t.setting, t.blocking, _leader_word(p.leadership)]


func _leader_word(value: int) -> String:
	if value >= 70:
		return "NATURAL LEADER"
	if value >= 45:
		return "STEADY"
	return "QUIET"


func _build_details() -> void:
	for c in _details.get_children():
		c.queue_free()
	if selected.is_empty():
		_details.add_child(Style.title("SCOUTING REPORT", 14))
		_details.add_child(Style.wrap_label("Click a player card to see her full report.", 24, Style.MUTED))
		_details.add_child(Style.wrap_label("RETURNING: " + _returning_names(), 22, Style.MUTED))
		return
	var p := selected
	_details.add_child(Style.title(p.name.to_upper(), 14))
	_details.add_child(Style.label("#%d · %s · GRADE %d · %s-HANDED" % [p.number, p.position.to_upper(),
		p.grade, "LEFT" if p.hand == "L" else "RIGHT"], 22, Style.MUTED))
	_details.add_child(Style.label("HEIGHT %d in · REACH %d in" % [p.height, p.reach], 22, Style.MUTED))
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation", 26)
	table.add_theme_constant_override("v_separation", 0)
	for h in ["SKILL", "PAPER", "TRYOUT"]:
		table.add_child(Style.label(h, 22, Style.GOLD))
	for s in Tuning.SKILLS:
		table.add_child(Style.label(s.capitalize(), 22))
		table.add_child(Style.label(str(p.paper[s]), 22))
		var diff: int = p.tryout[s] - p.paper[s]
		var col := Style.GOOD if diff > 4 else (Style.BAD if diff < -4 else Style.TEXT)
		table.add_child(Style.label(str(p.tryout[s]), 22, col))
	_details.add_child(table)
	_details.add_child(Style.label("LEADERSHIP: " + _leader_word(p.leadership), 22))
	var signed := chosen.has(p.id)
	var b := Style.button("RELEASE" if signed else "SIGN ($%d)" % Tuning.ROSTER_COST, _toggle_sign.bind(p))
	b.disabled = not signed and _team_size() >= Tuning.ROSTER_MAX
	_details.add_child(b)


func _returning_names() -> String:
	if GameState.roster.is_empty():
		return "none (first season)"
	return ", ".join(GameState.roster.map(func(p): return Players.short_name(p)))


func _toggle_sign(p: Dictionary) -> void:
	if chosen.has(p.id):
		chosen.erase(p.id)
	elif _team_size() < Tuning.ROSTER_MAX:
		chosen.append(p.id)
	refresh()


# ---------------------------------------------------------------- rules
func _team() -> Array:
	var team := GameState.roster.duplicate()
	for p in GameState.prospects:
		if chosen.has(p.id):
			team.append(p)
	return team


func _team_size() -> int:
	return _team().size()


func _team_counts() -> Dictionary:
	return Players.position_counts(_team())


func _update_status() -> void:
	var count := _team_size()
	var cost := GameState.roster_cost(count)
	_status.text = "TEAM %d/%d  ·  ROSTER COST $%d of $%d" % [count, Tuning.ROSTER_MAX, cost, GameState.budget]
	var counts := _team_counts()
	var missing := []
	for pos in Tuning.POSITION_ORDER:
		if counts.get(pos, 0) < Tuning.POSITION_MIN[pos]:
			missing.append("%d more %s" % [Tuning.POSITION_MIN[pos] - counts.get(pos, 0), pos])
	if count < Tuning.ROSTER_MIN:
		missing.append("%d players minimum" % Tuning.ROSTER_MIN)
	if cost > GameState.budget:
		missing.append("over budget")
	_needs.text = "STILL NEED: " + ", ".join(missing) if missing.size() > 0 else "Roster is legal. Fewer players = more money left; more players = subs if someone gets hurt."
	_confirm.disabled = missing.size() > 0


func _on_confirm() -> void:
	GameState.sign_players(chosen)
	Router.go("captain")

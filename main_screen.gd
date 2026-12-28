extends Control
## Title screen: the first thing players see. Everything is built in code below.
## The gym backdrop is pixel art made by tools/art/make_backdrop.py.

var _new_button: Button
var _confirm_new := false


func _ready() -> void:
	Router.current = "title"
	Sfx.menu_music(true)
	var column := Style.screen(self, 24, 0.0)

	var title := Style.title(Tuning.GAME_TITLE, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Style.NAVY)
	column.add_child(title)
	var tagline := Style.label("FOUR SEASONS. ONE SHOT AT STATE.", 30, Color.WHITE)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_constant_override("outline_size", 8)
	tagline.add_theme_color_override("font_outline_color", Style.NAVY)
	column.add_child(tagline)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_child(row)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.box(Color(Style.PANEL, 0.88), Style.BLUE))
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(panel)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(340, 0)
	menu.add_theme_constant_override("separation", 6)
	panel.add_child(menu)

	_new_button = _menu_button(menu, "NEW CAREER", _on_new_game_pressed)
	var cont := _menu_button(menu, "CONTINUE", _on_continue_game_pressed)
	if GameState.has_save():
		var saved := _saved_summary()
		if saved != "":
			cont.text = "CONTINUE (%s)" % saved
	else:
		cont.disabled = true
	_menu_button(menu, "HOW TO PLAY", func(): Router.go("handbook"))
	_toggle(menu, "TEXT SIZE", func(): return "LARGE" if Style.large_text else "NORMAL",
		func(): Style.set_large_text(not Style.large_text))
	_toggle(menu, "SOUND", func(): return "ON" if Sfx.sound_on else "OFF",
		func(): Sfx.set_sound(not Sfx.sound_on))
	_toggle(menu, "MUSIC", func(): return "ON" if Sfx.music_on else "OFF",
		func(): Sfx.set_music(not Sfx.music_on))
	_menu_button(menu, "CREDITS", func(): Router.go("credits"))
	_menu_button(menu, "QUIT", _on_quit_pressed)

	var hint := Style.label("Arrow keys + Enter, or mouse  ·  ESC pauses in game", 24, Color.WHITE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Style.NAVY)
	column.add_child(hint)
	Style.focus(cont if not cont.disabled else _new_button)


func _menu_button(parent: Node, text: String, action: Callable) -> Button:
	var b := Style.button(text, action, Vector2(0, 44))
	parent.add_child(b)
	return b


## A settings button that shows its current value, e.g. "SOUND: ON".
func _toggle(parent: Node, label: String, value: Callable, flip: Callable) -> void:
	var b := _menu_button(parent, "", func(): pass)
	var update := func(): b.text = "%s: %s" % [label, value.call()]
	b.pressed.connect(func(): flip.call(); update.call())
	update.call()


func _saved_summary() -> String:
	var d = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return ""
	return "S%d W%d" % [int(d.get("season", 1)), int(d.get("week", 1))]


func _on_new_game_pressed() -> void:
	# Starting over erases the saved career, so ask once.
	if GameState.has_save() and not _confirm_new:
		_confirm_new = true
		_new_button.text = "OVERWRITE SAVE? AGAIN"
		return
	GameState.new_career()
	Router.go("tryouts")


func _on_continue_game_pressed() -> void:
	if GameState.load_game():
		Router.go_to_phase()


func _on_quit_pressed() -> void:
	get_tree().quit()

extends Control
## Title screen: the first thing players see. Everything is built in code below.

var _new_button: Button
var _confirm_new := false


func _ready() -> void:
	Router.current = "title"
	var column := Style.screen(self, 20)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)

	var art := TitleArt.new()
	art.custom_minimum_size = Vector2(0, 160)
	column.add_child(art)

	var title := Style.title(Tuning.GAME_TITLE, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var tagline := Style.label("FOUR SEASONS. ONE SHOT AT STATE.", 30, Style.MUTED)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tagline)

	var center := CenterContainer.new()
	column.add_child(center)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(460, 0)
	menu.add_theme_constant_override("separation", 6)
	center.add_child(menu)

	_new_button = Style.button("NEW CAREER", _on_new_game_pressed, Vector2(0, 44))
	menu.add_child(_new_button)
	var cont := Style.button("CONTINUE", _on_continue_game_pressed, Vector2(0, 44))
	if GameState.has_save():
		var saved := _saved_summary()
		if saved != "":
			cont.text = "CONTINUE  (%s)" % saved
	else:
		cont.disabled = true
	menu.add_child(cont)
	menu.add_child(Style.button("HOW TO PLAY", func(): Router.go("handbook"), Vector2(0, 44)))
	var text_size := Style.button("", func(): pass, Vector2(0, 44))
	text_size.pressed.connect(func():
		Style.set_large_text(not Style.large_text)
		text_size.text = "TEXT SIZE: %s" % ("LARGE" if Style.large_text else "NORMAL"))
	text_size.text = "TEXT SIZE: %s" % ("LARGE" if Style.large_text else "NORMAL")
	menu.add_child(text_size)
	menu.add_child(Style.button("CREDITS", func(): Router.go("credits"), Vector2(0, 44)))
	menu.add_child(Style.button("QUIT", _on_quit_pressed, Vector2(0, 44)))

	var hint := Style.label("Arrow keys + Enter, or mouse  ·  ESC pauses in game", 22, Style.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	Style.focus(cont if not cont.disabled else _new_button)


func _saved_summary() -> String:
	var d = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return ""
	return "SEASON %d, WEEK %d" % [int(d.get("season", 1)), int(d.get("week", 1))]


func _on_new_game_pressed() -> void:
	# Starting over erases the saved career, so ask once.
	if GameState.has_save() and not _confirm_new:
		_confirm_new = true
		_new_button.text = "OVERWRITE SAVE? PRESS AGAIN"
		return
	GameState.new_career()
	Router.go("tryouts")


func _on_continue_game_pressed() -> void:
	if GameState.load_game():
		Router.go_to_phase()


func _on_quit_pressed() -> void:
	get_tree().quit()

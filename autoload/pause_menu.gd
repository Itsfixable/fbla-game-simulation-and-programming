extends CanvasLayer
## PauseMenu: press ESC on any in-game screen to pause.
## Lives as an autoload so it works everywhere without copying it into every scene.

var _overlay: Control
var _handbook: RichTextLabel
var _text_button: Button


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS      # keeps working while the game is paused
	_build()
	_overlay.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _overlay.visible:
		close()
	elif GameState.career_active and Router.current not in ["title", "credits", "ending", "handbook"]:
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	_handbook.hide()
	_overlay.show()
	get_tree().paused = true
	Style.focus(_overlay.find_child("Resume", true, false))


func close() -> void:
	_overlay.hide()
	get_tree().paused = false


func _build() -> void:
	_overlay = Control.new()
	_overlay.theme = Style.theme      # CanvasLayers don't pass the window's theme down
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var box := Style.panel(center)
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 12)
	var t := Style.title("PAUSED", 28)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var resume := Style.button("RESUME", close)
	resume.name = "Resume"
	box.add_child(resume)
	box.add_child(Style.button("COACH'S HANDBOOK", func(): _handbook.visible = not _handbook.visible))
	_text_button = Style.button("", _toggle_text)
	box.add_child(_text_button)
	var sound := Style.button("", func(): pass)
	sound.pressed.connect(func(): Sfx.set_sound(not Sfx.sound_on); sound.text = "SOUND: %s" % ("ON" if Sfx.sound_on else "OFF"))
	sound.text = "SOUND: %s" % ("ON" if Sfx.sound_on else "OFF")
	box.add_child(sound)
	var music := Style.button("", func(): pass)
	music.pressed.connect(func(): Sfx.set_music(not Sfx.music_on); music.text = "MUSIC: %s" % ("ON" if Sfx.music_on else "OFF"))
	music.text = "MUSIC: %s" % ("ON" if Sfx.music_on else "OFF")
	box.add_child(music)
	box.add_child(Style.button("SAVE & QUIT TO TITLE", _quit_to_title))
	_update_text_button()

	_handbook = RichTextLabel.new()
	_handbook.bbcode_enabled = true
	_handbook.text = HandbookText.bbcode()
	_handbook.custom_minimum_size = Vector2(760, 300)
	box.add_child(_handbook)


func _toggle_text() -> void:
	Style.set_large_text(not Style.large_text)
	_update_text_button()


func _update_text_button() -> void:
	_text_button.text = "TEXT SIZE: %s" % ("LARGE" if Style.large_text else "NORMAL")


func _quit_to_title() -> void:
	GameState.save_game()
	close()
	Router.go("title")

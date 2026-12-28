extends Control
## ENDING: three possible endings, decided in GameState.after_season_end().

const ENDINGS := {
	"champions": ["STATE CHAMPIONS", "The final point drops. The bench empties onto the court. Years from now, a new banner still hangs in the gym with your team's names on it. The athletic director calls it the best hire she ever made."],
	"so_close": ["SO CLOSE", "Four seasons, and you made it all the way to the state final. No title, but the athletic director sees what you built: a program players want to join. She gives you one more year. Not fired... this time."],
	"fired": ["YOU'RE FIRED.", "Four seasons, no state title. The athletic director thanks you for your work and hands you a box for your office. The players you developed will remember you. The trophy case won't."],
}


func _ready() -> void:
	Router.current = "ending"
	var e: Array = ENDINGS.get(GameState.ending, ENDINGS.fired)
	var column := Style.screen(self, 60, 0.55 if GameState.ending == "champions" else 0.75)
	if GameState.ending == "champions":
		var confetti := Confetti.new()
		confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(confetti)
		Sfx.play("victory")
		Sfx.play("cheer", -4.0)
	elif GameState.ending == "fired":
		Sfx.play("defeat")
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Style.title(e[0], 44, Style.GOLD if GameState.ending == "champions" else (Color.WHITE if GameState.ending == "so_close" else Style.BAD))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 12)
	t.add_theme_color_override("font_outline_color", Style.NAVY)
	column.add_child(t)
	var story := Style.wrap_label(e[1], 30)
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(story)
	for line in GameState.history:
		var l := Style.label(line, 26, Style.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(l)
	var hint := Style.label("Three endings: State Champions, So Close, or Fired. Can you find them all?", 24, Style.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	for label in column.get_children():                # dark outline so text reads over the art
		if label is Label and label != t:
			label.add_theme_constant_override("outline_size", 8)
			label.add_theme_color_override("font_outline_color", Style.NAVY)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	var credits := Style.button("CREDITS", Router.go.bind("credits"), Vector2(220, 52))
	row.add_child(credits)
	row.add_child(Style.button("TITLE SCREEN", Router.go.bind("title"), Vector2(260, 52)))
	Style.focus(credits)

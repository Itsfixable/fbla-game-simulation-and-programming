extends Control
## HOW TO PLAY: the Coach's Handbook as its own screen (also inside the ESC pause menu).


func _ready() -> void:
	Router.current = "handbook"
	var column := Style.screen(self)
	column.add_child(Style.title("COACH'S HANDBOOK", 24))
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.text = HandbookText.bbcode()
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(text)
	var back := Style.button("< BACK", Router.go.bind(Router.previous if Router.previous != "handbook" else "title"), Vector2(200, 52))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(back)
	Style.focus(back)

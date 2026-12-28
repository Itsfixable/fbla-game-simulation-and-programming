extends Node
## Style: the game's look (colors, fonts, button styles) in ONE place,
## plus small helpers that build common pieces of UI so every screen matches.
## The theme is put on the root window, so every Button/Label in the game uses it.

const NAVY := Color8(10, 18, 40)
const PANEL := Color8(16, 26, 56)
const PANEL_LIGHT := Color8(26, 42, 86)
const BLUE := Color8(61, 123, 255)
const GOLD := Color8(255, 212, 92)
const TEXT := Color8(234, 238, 248)
const MUTED := Color8(150, 165, 200)
const GOOD := Color8(110, 210, 140)
const BAD := Color8(240, 100, 100)
const WARN := Color8(255, 170, 70)

const SETTINGS_PATH := "user://settings.cfg"

var backdrop: Texture2D
var heading_font: FontFile
var body_font: FontFile
var large_text := false
var theme := Theme.new()


func _ready() -> void:
	backdrop = load("res://art/gym_backdrop.png")
	heading_font = load("res://fonts/PressStart2P.woff2")
	heading_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE   # crisp pixel edges
	body_font = load("res://fonts/VT323.woff2")
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		large_text = cfg.get_value("display", "large_text", false)
	build_theme()


## Accessibility: bigger text everywhere. Saved separately from the career.
func set_large_text(on: bool) -> void:
	large_text = on
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)           # keep the sound settings saved in the same file
	cfg.set_value("display", "large_text", on)
	cfg.save(SETTINGS_PATH)
	build_theme()


func size(base: int) -> int:
	return roundi(base * (1.25 if large_text else 1.0))


func build_theme() -> void:
	theme.clear()                     # same Theme object, so everything using it updates
	theme.default_font = body_font
	theme.default_font_size = size(26)

	theme.set_color("font_color", "Label", TEXT)
	theme.set_font("font", "Button", heading_font)
	theme.set_font_size("font_size", "Button", size(14))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", NAVY)
	theme.set_color("font_hover_pressed_color", "Button", NAVY)
	theme.set_color("font_focus_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color8(105, 115, 145))
	theme.set_stylebox("normal", "Button", box(PANEL_LIGHT, BLUE))
	theme.set_stylebox("hover", "Button", box(Color8(40, 72, 150), BLUE))
	theme.set_stylebox("pressed", "Button", box(GOLD, GOLD))
	theme.set_stylebox("hover_pressed", "Button", box(GOLD, Color.WHITE))
	theme.set_stylebox("disabled", "Button", box(Color8(24, 30, 48), Color8(50, 60, 90)))
	theme.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), GOLD, 3))   # visible keyboard focus

	theme.set_stylebox("panel", "PanelContainer", box(PANEL, Color8(44, 70, 140)))
	theme.set_stylebox("panel", "Panel", box(PANEL, Color8(44, 70, 140)))
	theme.set_stylebox("background", "ProgressBar", box(Color8(20, 28, 50), Color8(44, 70, 140), 1))
	theme.set_stylebox("fill", "ProgressBar", box(BLUE, BLUE, 0))
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_font_size("normal_font_size", "RichTextLabel", size(24))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 10)
	get_tree().root.theme = theme


func box(bg: Color, border: Color, border_width := 2) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(border_width)
	b.content_margin_left = 12
	b.content_margin_right = 12
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	return b


# ---------------------------------------------------------------- building blocks for screens
## Sets up a full-screen page: the gym backdrop (dimmed so text stays readable),
## margins, and a vertical column to fill. dim = 0 shows the art at full strength.
func screen(root: Control, margin := 28, dim := 0.88) -> VBoxContainer:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = backdrop
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST     # crisp pixels
	root.add_child(art)
	var bg := ColorRect.new()
	bg.color = Color(NAVY, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, margin)
	root.add_child(m)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	m.add_child(column)
	return column


## Top bar: page title on the left; season, week and money on the right.
func header(parent: Node, title_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var t := title(title_text, 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	if GameState.career_active:
		row.add_child(label("SEASON %d/%d  ·  WEEK %d  ·  %d-%d" % [GameState.season, Tuning.SEASONS,
			GameState.week, GameState.wins, GameState.losses], 26, MUTED))
		var money := label("$%d" % GameState.budget, 30, GOLD)
		row.add_child(money)
		var update := func(b): money.text = "$%d" % b
		GameState.budget_changed.connect(update)
		money.tree_exiting.connect(func(): GameState.budget_changed.disconnect(update))
	return row


func title(text: String, font_size := 24, color := GOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", heading_font)
	l.add_theme_font_size_override("font_size", size(font_size))
	l.add_theme_color_override("font_color", color)
	return l


func label(text: String, font_size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size(font_size))
	l.add_theme_color_override("font_color", color)
	return l


func wrap_label(text: String, font_size := 26, color := TEXT) -> Label:
	var l := label(text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func button(text: String, on_press: Callable, min_size := Vector2(0, 52)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(on_press)
	return b


func panel(parent: Node, expand := false) -> VBoxContainer:
	var p := PanelContainer.new()
	if expand:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var inner := VBoxContainer.new()
	p.add_child(inner)
	return inner


func spacer(parent: Node, vertical := false) -> Control:
	var s := Control.new()
	if vertical:
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(s)
	return s


func bar(value: float, max_value := 100.0, color := BLUE, width := 120) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = max_value
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = Vector2(width, 14)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("fill", box(color, color, 0))
	return b


func mood_color(mood: int) -> Color:
	return [BAD, WARN, MUTED, GOOD, GOLD][clampi(mood, 0, 4)]


## Keyboard players: put focus on the main button so Enter works right away.
func focus(b: Control) -> void:
	b.call_deferred("grab_focus")

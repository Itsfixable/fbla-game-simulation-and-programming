extends Node
## Sfx: plays sound effects and the menu music. Sounds are made by tools/art/make_sounds.py.
## Every Button in the game clicks automatically (see _on_node_added), so screens don't need to.
## Sound and music can each be turned off (accessibility), and the choice is saved.

const SOUNDS := ["click", "whistle", "bump", "spike", "block", "cheer", "groan", "coin",
	"victory", "defeat", "set_won", "event"]

var sound_on := true
var music_on := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in SOUNDS:
		_streams[s] = load("res://audio/%s.wav" % s)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	var song: AudioStreamWAV = load("res://audio/menu_music.wav")
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = song.data.size() / 2          # 16-bit mono: 2 bytes per sample
	_music.stream = song
	_music.volume_db = -8
	add_child(_music)

	var cfg := ConfigFile.new()
	if cfg.load(Style.SETTINGS_PATH) == OK:
		sound_on = cfg.get_value("audio", "sound_on", true)
		music_on = cfg.get_value("audio", "music_on", true)
	get_tree().node_added.connect(_on_node_added)


## Plays a sound. pitch_spread gives small random variety so repeats don't sound robotic.
func play(sound: String, volume_db := 0.0, pitch_spread := 0.0) -> void:
	if not sound_on or not _streams.has(sound):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound]
			p.volume_db = volume_db
			p.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)   # cosmetic only, not game RNG
			p.play()
			return


func menu_music(on: bool) -> void:
	if on and music_on:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


func set_sound(on: bool) -> void:
	sound_on = on
	_save()


func set_music(on: bool) -> void:
	music_on = on
	menu_music(on and Router.current != "match")
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Style.SETTINGS_PATH)                    # keep the display settings in the same file
	cfg.set_value("audio", "sound_on", sound_on)
	cfg.set_value("audio", "music_on", music_on)
	cfg.save(Style.SETTINGS_PATH)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_click):
		node.pressed.connect(_click)


func _click() -> void:
	play("click", -4.0, 0.05)

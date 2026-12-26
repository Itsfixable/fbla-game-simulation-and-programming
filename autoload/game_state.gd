extends Node
## GameState: the notebook. Everything the game must remember lives here,
## and saving = writing this to user://save.json.
## Pages READ from GameState and call its functions to change it.
## The rules (math, randomness) live in the sim/ scripts, not here and not in pages.

signal budget_changed(new_amount: int)
signal roster_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2

# ---------------------------------------------------------------- the notebook
var career_active := false
var rng := RandomNumberGenerator.new()      # the ONE random generator for all game rules
var season := 1
var week := 1
var budget := Tuning.SEASON_BUDGET:
	set(value):
		budget = maxi(value, 0)
		budget_changed.emit(budget)
var roster := []                            # signed players (Dictionaries, see sim/players.gd)
var prospects := []                         # this season's tryout pool
var training_week := ["drills", "weights", "rest", "drills", "cardio", "drills", "rest"]
var captain_id := ""
var captain_method := ""                    # "vote" or "merit"
var schedule := []                          # this season's games (see sim/season.gd)
var wins := 0
var losses := 0
var speech_chance := Tuning.SPEECH_START
var speech_used := false                    # one team speech per week
var reputation := 0
var next_id := 100
var phase := "title"                        # tryouts, captain, season, season_end, ending
var ending := ""                            # champions, so_close, fired
var last_report := {}                       # what happened last week (shown on home)
var last_match := {}                        # result of the last match (shown on postgame)
var season_end := {}                        # summary + recruiting for the season-end screen
var history := []                           # one line per finished season

#temp data(ts is fake): season 1 tryout pool. TRUE skills; paper/tryout views get made from these.
var playerList := [
	make_player("Emma Johnson",    17, 12, 72, 150, 73, 108,  7, "R", "hitter",   88, 62, 74, 66, 40, 82),
	make_player("Sophia Martinez", 16, 11, 67, 138, 68,  99,  2, "R", "setter",   52, 64, 70, 78, 91, 45),
	make_player("Olivia Brooks",   18, 12, 66, 130, 66,  94,  1, "R", "libero",   30, 94, 60, 92, 55, 20),
	make_player("Ava Thompson",    15, 10, 70, 145, 71, 104, 11, "L", "hitter",   82, 58, 68, 60, 38, 78),
	make_player("Isabella Rivera", 17, 12, 68, 140, 69, 100,  5, "R", "defender", 55, 86, 72, 84, 48, 50),
	make_player("Mia Carter",      16, 11, 73, 158, 75, 110, 14, "R", "hitter",   85, 55, 65, 58, 35, 90),
	make_player("Harper Nguyen",   14,  9, 65, 125, 65,  92,  3, "R", "libero",   28, 88, 58, 86, 50, 18),
	make_player("Abigail Foster",  18, 12, 69, 142, 70, 103,  9, "L", "setter",   58, 66, 76, 74, 89, 52),
	make_player("Emily Sanders",   17, 12, 71, 148, 72, 106, 10, "R", "hitter",   84, 60, 70, 62, 42, 80),
	make_player("Madison Reed",    16, 11, 67, 136, 67,  97,  6, "R", "defender", 50, 84, 66, 82, 46, 44),
	make_player("Chloe Bennett",   15, 10, 72, 152, 74, 107, 12, "R", "hitter",   79, 54, 62, 56, 34, 85),
	make_player("Grace Patel",     17, 12, 66, 132, 66,  95,  4, "R", "setter",   48, 62, 68, 72, 87, 40),
	make_player("Lily Hughes",     14,  9, 68, 134, 68,  98, 15, "L", "defender", 52, 80, 64, 78, 44, 46),
	make_player("Hannah Kim",      16, 11, 70, 144, 71, 103,  8, "R", "hitter",   80, 59, 72, 61, 39, 79),
	make_player("Natalie Cruz",    18, 12, 64, 124, 64,  90, 17, "R", "libero",   25, 91, 55, 90, 48, 15),
	make_player("Ella Murphy",     15, 10, 69, 138, 70, 101, 13, "R", "defender", 56, 82, 70, 80, 45, 52),
	make_player("Jake Williams",   17, 12, 76, 185, 78, 125,  7, "R", "hitter",   90, 60, 78, 62, 38, 86),
	make_player("Ethan Davis",     16, 11, 72, 168, 74, 117,  2, "R", "setter",   55, 68, 72, 76, 92, 50),
	make_player("Lucas Garcia",    18, 12, 69, 155, 70, 108,  1, "R", "libero",   32, 95, 62, 93, 52, 22),
	make_player("Mason Clark",     17, 12, 78, 195, 80, 129, 11, "L", "hitter",   92, 56, 74, 58, 35, 91),
	make_player("Logan Hayes",     16, 11, 73, 172, 74, 118,  5, "R", "defender", 58, 87, 70, 85, 46, 54),
	make_player("Noah Rodriguez",  15, 10, 74, 170, 76, 119, 14, "R", "hitter",   80, 55, 66, 57, 36, 82),
	make_player("Carter Evans",    18, 12, 71, 165, 72, 114,  9, "R", "setter",   54, 70, 74, 77, 90, 48),
	make_player("Owen Mitchell",   14,  9, 66, 135, 67,  96,  3, "R", "libero",   27, 85, 55, 84, 47, 19),
	make_player("Ryan Cooper",     17, 12, 77, 190, 79, 127, 10, "R", "hitter",   89, 61, 80, 63, 40, 88),
	make_player("Dylan Parker",    16, 11, 72, 166, 73, 116,  6, "L", "defender", 57, 83, 68, 81, 44, 52),
	make_player("Caleb Turner",    15, 10, 75, 175, 77, 121, 12, "R", "hitter",   81, 54, 64, 56, 34, 84),
	make_player("Tyler Morgan",    17, 12, 70, 160, 71, 111,  4, "R", "setter",   50, 64, 70, 73, 86, 44),
	make_player("Nathan Brooks",   16, 11, 74, 178, 75, 120, 15, "R", "hitter",   83, 58, 69, 60, 37, 83),
	make_player("Aiden Scott",     15, 10, 70, 158, 71, 110,  8, "R", "defender", 53, 81, 66, 79, 43, 48),
	make_player("Jordan Lee",      18, 12, 68, 150, 69, 105, 17, "R", "libero",   30, 92, 60, 91, 50, 20),
	make_player("Avery Collins",   14,  9, 71, 156, 72, 112, 13, "R", "defender", 55, 80, 65, 77, 45, 50),
]


# ---------------------------------------------------------------- starting
func new_career(seed_value := -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	season = 1
	reputation = 0
	roster = []
	history = []
	ending = ""
	captain_id = ""
	next_id = 100
	career_active = true
	start_season()


func start_season() -> void:
	budget = Tuning.SEASON_BUDGET + reputation * Tuning.REP_BUDGET_BONUS
	week = 1
	wins = 0
	losses = 0
	speech_chance = Tuning.SPEECH_START
	speech_used = false
	last_report = {}
	last_match = {}
	schedule = Season.build_schedule(season, rng)
	if season == 1:
		prospects = []
		for i in playerList.size():
			prospects.append(Players.prepare_prospect(playerList[i], "p%d" % i, rng))
	else:
		prospects = Season.new_prospects(reputation, next_id, rng)
		next_id += prospects.size()
	for p in roster:
		Players.reset_season_stats(p)
	phase = "tryouts"


# ---------------------------------------------------------------- tryouts and captain
func roster_cost(player_count: int) -> int:
	return player_count * Tuning.ROSTER_COST


## Signs the chosen prospects. Returning players stay. Pays the roster cost for everyone.
func sign_players(ids: Array) -> void:
	for p in prospects:
		if ids.has(p.id):
			p.signed = true
			roster.append(p)
	_fix_numbers()
	budget -= roster_cost(roster.size())
	phase = "captain"
	roster_changed.emit()


func set_captain(id: String, method: String) -> void:
	captain_id = id
	captain_method = method
	# A team-vote captain starts with the team behind her; the coach's pick has to earn it.
	for p in roster:
		if method == "vote":
			Players.change_trust(p, 5)
	phase = "season"
	save_game()


func find_player(id: String) -> Dictionary:
	for p in roster:
		if p.id == id:
			return p
	return {}


func captain() -> Dictionary:
	return find_player(captain_id)


# ---------------------------------------------------------------- money
## Returns false (and spends nothing) if we can't afford it.
func spend(amount: int) -> bool:
	if amount > budget:
		return false
	budget -= amount
	return true


func rehab(id: String) -> bool:
	var p := find_player(id)
	if p.is_empty():
		return false
	if p.injury_weeks > 0:
		if not spend(Tuning.REHAB_COST):
			return false
		p.injury_weeks = maxi(p.injury_weeks - Tuning.REHAB_WEEKS, 0)
		Players.change_energy(p, 30)
	else:
		if not spend(Tuning.RECOVERY_COST):
			return false
		Players.change_energy(p, Tuning.RECOVERY_ENERGY)
	roster_changed.emit()
	return true


func team_speech() -> Dictionary:
	if speech_used:
		return {"worked": false, "text": "You already gave a speech this week."}
	var result := Talks.team_speech(roster, speech_chance, rng)
	speech_used = true
	speech_chance = clampi(speech_chance - Tuning.SPEECH_COST_PER_USE, Tuning.SPEECH_MIN, Tuning.SPEECH_MAX)
	roster_changed.emit()
	return result


# ---------------------------------------------------------------- the week
func current_game() -> Dictionary:
	for g in schedule:
		if g.week == week:
			return g
	return {}


func next_game() -> Dictionary:
	for g in schedule:
		if g.week >= week and g.result.is_empty():
			return g
	return {}


## Pressing NEXT: this week's surprise event, then the week of training.
## Returns true if there is a match to play at the end of this week.
func play_week() -> bool:
	var plan := training_week.duplicate()
	var event := Season.roll_event(roster, rng)
	if event.has("budget"):
		budget += event.budget
	for i in event.get("rest_days", 0):
		plan[i] = "rest"
	var report := Training.apply_week(roster, plan, rng)
	report.event = event
	report.week = week
	last_report = report
	roster_changed.emit()
	return not current_game().is_empty()


## Called by the match screen when the final point is scored.
func record_match(sim: MatchSim) -> void:
	var game := current_game()
	var won := sim.winner == 0
	game.result = {"won": won, "sets": sim.sets.duplicate(), "set_scores": sim.set_scores.duplicate()}
	if game.type != "practice":
		if won:
			wins += 1
			reputation += Tuning.WIN_REP
			speech_chance = clampi(speech_chance + Tuning.SPEECH_WIN_BONUS, Tuning.SPEECH_MIN, Tuning.SPEECH_MAX)
		else:
			losses += 1
	# Starters get tired, and tired starters can get hurt.
	var injured := []
	for p in sim.teams[0].lineup:
		Players.change_energy(p, -Tuning.MATCH_ENERGY_COST)
		var risk := Tuning.MATCH_INJURY_CHANCE * (3.0 if Players.health_level(p) == 0 else 1.0)
		if rng.randf() < risk:
			p.injury_weeks = rng.randi_range(1, 3)
			injured.append(p.name)
	for p in roster:
		Players.change_mood(p, 1 if won else -1)
	var best_id := ""
	for id in sim.match_points:
		if best_id == "" or sim.match_points[id] > sim.match_points[best_id]:
			best_id = id
	last_match = {"won": won, "opponent": game.opponent.name, "type": game.type,
		"best_id": best_id, "best_points": sim.match_points.get(best_id, 0),
		"round": game.get("round", -1), "set_scores": sim.set_scores.duplicate(),
		"injured": injured, "talk_done": false}
	roster_changed.emit()


func postgame_talk(kind: String, praised_id: String) -> Dictionary:
	var result := Talks.postgame(kind, roster, last_match.won, praised_id, captain(), rng)
	last_match.talk_done = true
	return result


## Moves to next week, and decides what happens after the regular season / each state round.
func finish_week() -> void:
	for p in roster:
		if p.injury_weeks > 0:
			p.injury_weeks -= 1
	speech_used = false
	var game := current_game()
	week += 1

	var last_regular: int = Tuning.PRACTICE_MATCH_WEEK + Tuning.REGULAR_MATCHES
	if game.is_empty():
		pass
	elif game.type == "regular" and game.week == last_regular:
		if wins >= Tuning.STATE_QUALIFY_WINS:
			schedule.append(Season.state_game(0, week, season, rng))
		else:
			_end_season("Missed the state tournament (%d-%d)." % [wins, losses])
	elif game.type == "state":
		if game.result.won and game.round < Tuning.STATE_ROUNDS.size() - 1:
			schedule.append(Season.state_game(game.round + 1, week, season, rng))
		elif game.result.won:
			reputation += Tuning.STATE_TITLE_REP
			_end_season("STATE CHAMPIONS!")
		else:
			_end_season("Lost in the %s." % Tuning.STATE_ROUNDS[game.round])
	save_game()


func _end_season(summary: String) -> void:
	var title := summary == "STATE CHAMPIONS!"
	var reached_final := false
	for g in schedule:
		if g.type == "state" and g.round == Tuning.STATE_ROUNDS.size() - 1:
			reached_final = true
	var signings := Season.recruit(roster, rng)
	reputation += signings.size() * Tuning.RECRUIT_REP
	season_end = {"season": season, "summary": summary, "record": "%d-%d" % [wins, losses],
		"title": title, "reached_final": reached_final, "signings": signings}
	history.append("Season %d: %s  %s" % [season, season_end.record, summary])
	phase = "season_end"


## After the season-end screen: decide the ending, or start the next season.
func after_season_end() -> void:
	if season_end.title:
		ending = "champions"
	elif season >= Tuning.SEASONS:
		ending = "so_close" if season_end.reached_final else "fired"
	if ending != "":
		phase = "ending"
		career_active = false
		delete_save()
		return
	roster = Season.graduate(roster)
	if find_player(captain_id).is_empty():
		captain_id = ""
	season += 1
	start_season()
	save_game()


# ---------------------------------------------------------------- saving
func to_dict() -> Dictionary:
	var data := {"version": SAVE_VERSION, "rng_seed": str(rng.seed), "rng_state": str(rng.state)}
	for key in SAVED_KEYS:
		data[key] = get(key)
	return data


const SAVED_KEYS := ["season", "week", "budget", "roster", "prospects", "training_week",
	"captain_id", "captain_method", "schedule", "wins", "losses", "speech_chance", "speech_used",
	"reputation", "next_id", "phase", "ending", "last_report", "last_match", "season_end", "history"]


func save_game() -> void:
	if not career_active:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not save: %s" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(to_dict(), "\t"))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY or int(d.get("version", 0)) != SAVE_VERSION:
		push_warning("Save file is missing or from an older version.")
		return false
	for key in SAVED_KEYS:
		if d.has(key):
			set(key, d[key])
	# JSON turns every number into a decimal (12 -> 12.0). Turn whole numbers back.
	for key in ["season", "week", "budget", "wins", "losses", "speech_chance", "reputation", "next_id"]:
		set(key, int(get(key)))
	for p in roster + prospects:
		_fix_player(p)
	for g in schedule:
		g.week = int(g.week)
		g.opponent.strength = int(g.opponent.strength)
		if g.has("round"):
			g.round = int(g.round)
	rng.seed = String(d.rng_seed).to_int()
	rng.state = String(d.rng_state).to_int()
	career_active = true
	roster_changed.emit()
	return true


const INT_KEYS := ["age", "grade", "height", "weight", "wingspan", "reach", "number", "overall",
	"leadership", "mood", "energy", "injury_weeks", "trust"]

func _fix_player(p: Dictionary) -> void:
	for key in INT_KEYS:
		if p.has(key):
			p[key] = int(p[key])
	for view in ["paper", "tryout", "stats"]:
		if p.has(view):
			for k in p[view]:
				p[view][k] = int(p[view][k])


func _fix_numbers() -> void:
	# Two players can't wear the same jersey number.
	var used := {}
	for p in roster:
		while used.has(p.number):
			p.number = (p.number % 20) + 1
		used[p.number] = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# ---------------------------------------------------------------- your original helper
func make_player(name: String, age: int, grade: int, height: int, weight: int,
		wingspan: int, reach: int, number: int, hand: String, position: String,
		attacking: int, defense: int, serving: int, passing: int,
		setting: int, blocking: int) -> Dictionary:
	var overall := roundi((attacking + defense + serving + passing + setting + blocking) / 6.0)
	return {
		"name": name, "age": age, "grade": grade,
		"height": height, "weight": weight, "wingspan": wingspan, "reach": reach,
		"number": number, "hand": hand, "position": position,
		"attacking": attacking, "defense": defense, "serving": serving,
		"passing": passing, "setting": setting, "blocking": blocking,
		"overall": overall,
	}

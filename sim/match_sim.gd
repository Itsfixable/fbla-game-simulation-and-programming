class_name MatchSim
extends RefCounted
## Plays a volleyball match one rally at a time. No UI code here:
## the match screen calls play_rally() on a timer and draws what comes back.
## Team 0 is always the player's team, team 1 is the opponent.
##
## A rally:
##   1. Serve: maybe an ACE or a SERVICE ERROR (server's serving vs receivers' passing)
##   2. Otherwise the receiving team attacks. Each attack ends in a KILL, a BLOCK,
##      an ATTACK ERROR, or a DIG (the other team saves it and attacks back).
##   Odds come from the skills of the players on court, times mood and energy,
##   plus the coach's tactic and the current momentum.

var teams: Array = []          # [ {name, lineup:[6 players], bench:[...], tactic, short} x2 ]
var rng: RandomNumberGenerator
var points := [0, 0]
var sets := [0, 0]
var set_scores: Array = []     # finished sets, e.g. [[11, 8], [9, 11]]
var serving := 0               # which team serves next
var run := [0, 0]              # points in a row
var server_index := [0, 0]     # whose turn to serve on each team
var timeouts_left := Tuning.TIMEOUTS
var opp_timeouts_left := 2
var finished := false
var winner := -1
var captain_id := ""
var match_points := {}         # player id -> points scored this match (your team)


func _init(user_team: Dictionary, opponent_team: Dictionary, random: RandomNumberGenerator,
		captain: String = "") -> void:
	teams = [user_team, opponent_team]
	rng = random
	captain_id = captain


## Builds an opponent's team of 6 made-up players around a strength level.
static func build_opponent(opp: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var lineup := []
	var positions := ["setter", "libero", "hitter", "hitter", "hitter", "defender"]
	for i in positions.size():
		var p := Players.random_prospect("opp%d" % i, positions[i], rng.randi_range(10, 12),
			opp.strength, rng)
		p.mood = rng.randi_range(2, 3) + (1 if opp.get("rival", false) else 0)    # rivals show up fired up
		p.erase("stats")                                      # only your players keep stats
		lineup.append(p)
	return {"name": opp.name, "short": opp.get("short", opp.name.left(3).to_upper()),
		"lineup": lineup, "bench": [], "tactic": "balanced"}


## The captain calls the coin toss: winning it means serving first.
func coin_toss(call_heads: bool) -> Dictionary:
	var heads := rng.randf() < 0.5
	var won := heads == call_heads
	serving = 0 if won else 1
	return {"heads": heads, "won": won}


# ---------------------------------------------------------------- team ratings
func _avg(team: int, skill: String, weight_libero := 1.0) -> float:
	var total := 0.0
	var count := 0.0
	for p in teams[team].lineup:
		var w := weight_libero if p.position == "libero" else 1.0
		total += Players.effective(p, skill) * w
		count += w
	return total / max(count, 1.0)


func _best(team: int, skill: String, how_many: int, skip_libero := true) -> float:
	var values := []
	for p in teams[team].lineup:
		if skip_libero and p.position == "libero":
			continue
		values.append(Players.effective(p, skill))
	values.sort()
	values.reverse()
	var total := 0.0
	for i in min(how_many, values.size()):
		total += values[i]
	return total / max(min(how_many, values.size()), 1)


func _momentum(team: int) -> float:
	return clampf((run[team] - 1) * 2.0, 0.0, 6.0)


func _tactic(team: int) -> Dictionary:
	return Tuning.TACTICS[teams[team].tactic]


## Picks the player who did something, weighted by the skill involved.
func _pick(team: int, skill: String, skip_libero := true) -> Dictionary:
	var choices := []
	var total := 0.0
	for p in teams[team].lineup:
		if skip_libero and p.position == "libero":
			continue
		var w: float = pow(p.get(skill, 50), 2)
		choices.append([p, w])
		total += w
	var roll := rng.randf() * total
	for c in choices:
		roll -= c[1]
		if roll <= 0:
			return c[0]
	return choices[-1][0] if choices.size() > 0 else teams[team].lineup[0]


# ---------------------------------------------------------------- one rally
## Plays one rally and returns what happened:
## {text, scorer, kind, player, set_over, match_over, extra: [messages]}
func play_rally() -> Dictionary:
	if finished:
		return {}
	var s := serving
	var r := 1 - s
	var server := _next_server(s)

	var serve := Players.effective(server, "serving")
	var receive := _avg(r, "passing", 2.0)
	var p_error := clampf(0.09 - (serve - 50) / 600.0 + _tactic(s).error * 0.5, 0.02, 0.18)
	var p_ace := clampf(0.05 + (serve - receive) / 300.0, 0.01, 0.20)
	var roll := rng.randf()
	if roll < p_error:
		return _award(r, "serve_error", server, "Service error by %s" % _tag(server))
	if roll < p_error + p_ace:
		_stat(server, "aces")
		return _award(s, "ace", server, "ACE! %s serves it straight down" % _tag(server))

	# The receiving team attacks first, then the ball goes back and forth.
	var attacker := r
	for exchange in 10:
		var defender := 1 - attacker
		var attack: float = _best(attacker, "attacking", 3) * 0.6 + _best(attacker, "setting", 1) * 0.4 \
			+ _tactic(attacker).attack + _momentum(attacker)
		var block := _best(defender, "blocking", 3)
		var dig := _avg(defender, "defense", 2.0)
		var wall: float = block * 0.5 + dig * 0.5 + _tactic(defender).defense + _momentum(defender)

		var a_err := clampf(0.09 + _tactic(attacker).error, 0.03, 0.2)
		var a_block := clampf(0.07 + (block - 50) / 500.0, 0.02, 0.15)
		var a_kill := clampf(0.36 + (attack - wall) / 160.0, 0.12, 0.65)
		roll = rng.randf()
		if roll < a_err:
			var hitter := _pick(attacker, "attacking")
			return _award(defender, "error", hitter, "Attack error: %s hits it out" % _tag(hitter))
		if roll < a_err + a_block:
			var blocker := _pick(defender, "blocking")
			_stat(blocker, "blocks")
			return _award(defender, "block", blocker, "STUFF BLOCK by %s!" % _tag(blocker))
		if roll < a_err + a_block + a_kill:
			var hitter := _pick(attacker, "attacking")
			_stat(hitter, "kills")
			var text := "KILL! %s puts it away" % _tag(hitter)
			if exchange >= 3:
				text = "Long rally... KILL by %s!" % _tag(hitter)
			return _award(attacker, "kill", hitter, text)
		var digger := _pick(defender, "defense", false)
		_stat(digger, "digs")
		attacker = defender

	var finisher := _pick(attacker, "attacking")
	return _award(attacker, "kill", finisher, "Marathon rally won by %s!" % _tag(finisher))


func _next_server(team: int) -> Dictionary:
	var servers: Array = teams[team].lineup.filter(func(p): return p.position != "libero")
	var p: Dictionary = servers[server_index[team] % servers.size()]
	return p


func _tag(p: Dictionary) -> String:
	return "#%d %s" % [p.get("number", 0), Players.short_name(p)]


func _stat(p: Dictionary, key: String) -> void:
	if key != "digs" and p.has("stats"):
		match_points[p.id] = match_points.get(p.id, 0) + 1
	if p.has("stats"):
		p.stats[key] = p.stats.get(key, 0) + 1
		if key != "digs":
			p.stats.points = p.stats.get("points", 0) + 1


# ---------------------------------------------------------------- scoring
func _award(team: int, kind: String, player: Dictionary, text: String) -> Dictionary:
	var event := {"text": text, "scorer": team, "kind": kind, "player": player,
		"set_over": false, "match_over": false, "extra": []}
	points[team] += 1
	run[team] += 1
	run[1 - team] = 0
	if serving != team:
		server_index[team] += 1          # side-out: the next server steps up
	serving = team

	# Captain's rally: after a run against us, the captain may steady the team.
	if team == 1 and run[1] >= Tuning.CAPTAIN_RUN and run[1] % Tuning.CAPTAIN_RUN == 0:
		event.extra.append(_captain_rally())
	# The opponent's coach calls timeout when we go on a big run.
	if team == 0 and run[0] == 4 and opp_timeouts_left > 0:
		opp_timeouts_left -= 1
		run[0] = 0
		event.extra.append("%s calls TIMEOUT to stop your run." % teams[1].name)

	var lead: int = points[team] - points[1 - team]
	if (points[team] >= Tuning.SET_TO and lead >= 2) or points[team] >= Tuning.SET_CAP:
		event.set_over = true
		sets[team] += 1
		set_scores.append(points.duplicate())
		event.extra.append("SET %d to %s, %d-%d" % [set_scores.size(), teams[team].name,
			points[team], points[1 - team]])
		points = [0, 0]
		run = [0, 0]
		if sets[team] >= Tuning.SETS_TO_WIN:
			finished = true
			winner = team
			event.match_over = true
	return event


func _captain_rally() -> String:
	var captain := _find(captain_id)
	if captain.is_empty():
		return "No captain on the court to steady the team."
	var avg_trust := 0.0
	for p in teams[0].lineup:
		avg_trust += p.get("trust", 50)
	avg_trust /= teams[0].lineup.size()
	# Chance = captain's leadership x how much the team trusts the coach's pick
	var chance: float = captain.leadership / 100.0 * (0.5 + avg_trust / 200.0)
	if rng.randf() < chance:
		run[1] = 0
		for p in teams[0].lineup:
			Players.change_mood(p, 1)
		return "CAPTAIN %s RALLIES THE TEAM! (+1 mood)" % Players.short_name(captain)
	return "Captain %s tries to rally the team, but it doesn't land." % Players.short_name(captain)


func _find(id: String) -> Dictionary:
	for p in teams[0].lineup:
		if p.get("id", "") == id:
			return p
	return {}


# ---------------------------------------------------------------- coach actions (timeouts)
func can_timeout() -> bool:
	return timeouts_left > 0 and not finished


func timeout_sub(out_index: int, bench_index: int) -> String:
	timeouts_left -= 1
	var lineup: Array = teams[0].lineup
	var bench: Array = teams[0].bench
	var going_out: Dictionary = lineup[out_index]
	var coming_in: Dictionary = bench[bench_index]
	lineup[out_index] = coming_in
	bench[bench_index] = going_out
	run[1] = 0
	return "SUB: %s comes in for %s" % [_tag(coming_in), _tag(going_out)]


func timeout_tactic(tactic: String) -> String:
	timeouts_left -= 1
	teams[0].tactic = tactic
	run[1] = 0
	return "TACTICS: team switches to %s" % Tuning.TACTICS[tactic].label


func timeout_speech() -> String:
	timeouts_left -= 1
	run[1] = 0
	var avg_trust := 0.0
	for p in teams[0].lineup:
		avg_trust += p.get("trust", 50)
	avg_trust /= teams[0].lineup.size()
	var chance := clampf(Tuning.TIMEOUT_SPEECH_BASE + (avg_trust - 50) / 200.0, 0.1, 0.9)
	var worked := rng.randf() < chance
	for p in teams[0].lineup:
		Players.change_mood(p, 1 if worked else -1)
	if worked:
		return "SPEECH: it lands. Everyone on court +1 mood."
	return "SPEECH: it falls flat. Everyone on court -1 mood."


## Plays the rest of the match instantly (used by Skip and by the balance bot).
func play_to_end() -> void:
	while not finished:
		play_rally()

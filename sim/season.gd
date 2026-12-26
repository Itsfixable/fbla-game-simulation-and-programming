class_name Season
extends RefCounted
## Season rules: the schedule, opponents, random weekly events, recruiting,
## graduation and new tryout classes. No UI code here.

const SCHOOLS := [
	{"name": "Harbor Creek", "short": "HBC"}, {"name": "Maple Ridge", "short": "MPR"},
	{"name": "Eastfield", "short": "EFD"}, {"name": "Cedar Hollow", "short": "CDH"},
	{"name": "North Point", "short": "NPT"}, {"name": "Lakeview", "short": "LKV"},
	{"name": "Pine Valley", "short": "PNV"}, {"name": "Stonegate", "short": "STG"},
	{"name": "Copper Falls", "short": "CPF"}, {"name": "Silver Lake", "short": "SVL"},
]
const RIVAL := {"name": "Westbrook", "short": "WBK", "rival": true}
const COLLEGES := ["HARBOR TECH", "SUMMIT U", "COASTAL STATE", "PINECREST", "NORTHGATE", "GRANITE STATE"]


# ---------------------------------------------------------------- schedule
## Week numbers: 1-3 training, 4 practice match, 5-9 regular season.
## State tournament weeks get added later, only if the team qualifies.
static func build_schedule(season: int, rng: RandomNumberGenerator) -> Array:
	var base := Tuning.OPP_BASE + (season - 1) * 2
	var pool := shuffled(SCHOOLS, rng)
	var schedule := []
	schedule.append(_game(Tuning.PRACTICE_MATCH_WEEK, "practice", pool[0], base - 8))
	var rival_slot := rng.randi_range(1, Tuning.REGULAR_MATCHES - 1)
	for i in Tuning.REGULAR_MATCHES:
		var week := Tuning.PRACTICE_MATCH_WEEK + 1 + i
		if i == rival_slot:
			schedule.append(_game(week, "regular", RIVAL, base + 8))
		else:
			schedule.append(_game(week, "regular", pool[i + 1], base + rng.randi_range(-6, 6)))
	return schedule


static func state_game(round: int, week: int, season: int, rng: RandomNumberGenerator) -> Dictionary:
	var school: Dictionary = SCHOOLS[rng.randi() % SCHOOLS.size()]
	if round == Tuning.STATE_ROUNDS.size() - 1:
		school = RIVAL                    # the state final is always against the rival
	var g := _game(week, "state", school, Tuning.OPP_STATE[round] + (season - 1))
	g.round = round
	return g


static func _game(week: int, type: String, school: Dictionary, strength: int) -> Dictionary:
	return {"week": week, "type": type, "opponent": {"name": school.name, "short": school.short,
		"strength": strength, "rival": school.get("rival", false)}, "result": {}}


## Shuffles with the game's seeded RNG (Array.shuffle() would use Godot's global one,
## and then the same save could play out differently).
static func shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


# ---------------------------------------------------------------- random weekly events
## Rolls this week's surprise (or nothing). Changes the roster directly and
## returns {title, text, budget, rest_days} for the home screen to show.
static func roll_event(roster: Array, rng: RandomNumberGenerator) -> Dictionary:
	if roster.is_empty() or rng.randf() > Tuning.EVENT_CHANCE:
		return {}
	var healthy := roster.filter(func(p): return Players.can_play(p))
	var roll := rng.randi_range(1, 6)
	match roll:
		1:
			if healthy.is_empty():
				return {}
			var p: Dictionary = healthy[rng.randi() % healthy.size()]
			p.injury_weeks = rng.randi_range(1, 2)
			return {"title": "INJURY AT PRACTICE", "text": "%s rolled an ankle and is out %d week(s). Rehab can speed it up." % [p.name, p.injury_weeks]}
		2:
			for p in roster:
				Players.change_energy(p, -20)
			return {"title": "FLU GOING AROUND", "text": "Half the team is sniffling. Everyone -20 energy."}
		3:
			return {"title": "BOOSTER CLUB DONATION", "text": "The booster club raised money for the team. +$750.", "budget": 750}
		4:
			return {"title": "GYM DOUBLE-BOOKED", "text": "Basketball took the gym. Your first two training days became rest days.", "rest_days": 2}
		5:
			for p in roster:
				Players.change_mood(p, 1)
			return {"title": "TEAM DINNER", "text": "A team pasta night brought everyone closer. Everyone +1 mood."}
		_:
			var lowest: Dictionary = roster[0]
			for p in roster:
				if p.overall < lowest.overall:
					lowest = p
			Players.change_trust(lowest, -10)
			Players.change_mood(lowest, -1)
			return {"title": "PLAYING-TIME COMPLAINT", "text": "%s's parent emailed about playing time. Her trust -10, mood -1." % lowest.name}


# ---------------------------------------------------------------- end of season
## Seniors good enough get D1 offers. Each one picks a college at the hat ceremony.
static func recruit(roster: Array, rng: RandomNumberGenerator) -> Array:
	var signings := []
	for p in roster:
		if p.grade != 12:
			continue
		var score: int = p.overall + mini(p.stats.get("points", 0) / 4, 8)
		if score < Tuning.RECRUIT_OVERALL:
			continue
		var offers := shuffled(COLLEGES, rng)
		var count := clampi(1 + (score - Tuning.RECRUIT_OVERALL) / 5, 1, 3)
		offers = offers.slice(0, count)
		signings.append({"id": p.id, "name": p.name, "offers": offers,
			"choice": offers[rng.randi() % offers.size()]})
	return signings


## Seniors leave; everyone else moves up a grade and starts fresh.
static func graduate(roster: Array) -> Array:
	var staying := []
	for p in roster:
		if p.grade >= 12:
			continue
		p.grade += 1
		p.age += 1
		p.energy = 100
		p.mood = 2
		p.injury_weeks = 0
		Players.reset_season_stats(p)
		staying.append(p)
	return staying


## A new tryout class. Better reputation = better prospects show up.
static func new_prospects(reputation: int, next_id: int, rng: RandomNumberGenerator) -> Array:
	var list := []
	var positions := ["libero", "libero", "setter", "setter", "setter", "defender", "defender", "defender"]
	while positions.size() < Tuning.NEW_PROSPECTS:
		positions.append("hitter")
	for i in positions.size():
		var quality := Tuning.PROSPECT_BASE + mini(reputation, 60) / 4 + rng.randi_range(-6, 10)
		var grade := rng.randi_range(9, 11)
		list.append(Players.random_prospect("p%d" % (next_id + i), positions[i], grade, quality, rng))
	return list

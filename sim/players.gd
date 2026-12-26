class_name Players
extends RefCounted
## Helper functions for player dictionaries. No UI code here.
##
## A player is a plain Dictionary (easy to save as JSON). Keys:
##   name, age, grade, height, weight, wingspan, reach, number, hand, position
##   attacking, defense, serving, passing, setting, blocking   <- TRUE skills (1-99)
##   overall      average of the six skills
##   id           unique text id, e.g. "p17"
##   leadership   1-99, how well she leads as captain
##   mood         0-4  (see Tuning.MOOD_NAMES)
##   energy       0-100
##   injury_weeks 0 = healthy, otherwise weeks until she can play
##   trust        0-100, how much she trusts the coach
##   paper        Dictionary of skills as written on paper (can be way off)
##   tryout       Dictionary of skills as seen at tryouts (close to the truth)
##   stats        this season's kills / aces / blocks / digs / points

const FIRST_NAMES := ["Ava", "Mia", "Zoe", "Nora", "Leah", "Ruby", "Jada", "Maya", "Iris", "Kira",
	"Tessa", "Lena", "Priya", "Rosa", "Hana", "Gwen", "Talia", "Elise", "Sage", "Quinn",
	"Eli", "Theo", "Marcus", "Andre", "Kai", "Diego", "Owen", "Jalen", "Reid", "Felix",
	"Sam", "Rowan", "Ari", "Jesse", "Devin", "Casey", "Malik", "Jonah", "Luis", "Nico"]
const LAST_NAMES := ["Reyes", "Park", "Okafor", "Lindqvist", "Haddad", "Moreno", "Chen", "Walsh",
	"Nakamura", "Bishop", "Ortiz", "Singh", "Kowalski", "Adeyemi", "Fischer", "Tran", "Romero",
	"Hollis", "Duarte", "Kaplan", "Mensah", "Vance", "Ibarra", "Shah", "Lowe", "Petrov"]

# How each position's skills sit relative to the player's base quality
const POSITION_SHAPE := {
	"hitter":   {"attacking": 20, "defense": -5, "serving": 5, "passing": -5, "setting": -20, "blocking": 15},
	"setter":   {"attacking": -5, "defense": 0, "serving": 5, "passing": 5, "setting": 25, "blocking": -10},
	"libero":   {"attacking": -30, "defense": 22, "serving": 0, "passing": 22, "setting": -5, "blocking": -35},
	"defender": {"attacking": -5, "defense": 18, "serving": 2, "passing": 15, "setting": -5, "blocking": -8},
}


# ---------------------------------------------------------------- reading a player
static func overall(skills: Dictionary) -> int:
	var total := 0.0
	for s in Tuning.SKILLS:
		total += skills.get(s, 0)
	return roundi(total / Tuning.SKILLS.size())


static func health_level(p: Dictionary) -> int:
	var e: int = p.get("energy", 100)
	for i in Tuning.HEALTH_CUTOFFS.size():
		if e < Tuning.HEALTH_CUTOFFS[i]:
			return i
	return Tuning.HEALTH_CUTOFFS.size()


static func health_name(p: Dictionary) -> String:
	if p.get("injury_weeks", 0) > 0:
		return "INJURED (%dW)" % p.injury_weeks
	return Tuning.HEALTH_NAMES[health_level(p)]


static func mood_name(p: Dictionary) -> String:
	return Tuning.MOOD_NAMES[p.get("mood", 2)]


static func can_play(p: Dictionary) -> bool:
	return p.get("injury_weeks", 0) == 0


## How well she actually plays a skill today: true skill x mood x energy.
static func effective(p: Dictionary, skill: String) -> float:
	var mood_mult: float = Tuning.MOOD_MULT[p.get("mood", 2)]
	var energy_mult := lerpf(Tuning.ENERGY_SKILL_FLOOR, 1.0, p.get("energy", 100) / 100.0)
	return p.get(skill, 50) * mood_mult * energy_mult


static func short_name(p: Dictionary) -> String:
	var parts: PackedStringArray = String(p.name).split(" ")
	return parts[parts.size() - 1].to_upper()


# ---------------------------------------------------------------- changing a player
static func change_mood(p: Dictionary, amount: int) -> void:
	p.mood = clampi(p.get("mood", 2) + amount, 0, Tuning.MOOD_NAMES.size() - 1)


static func change_trust(p: Dictionary, amount: int) -> void:
	p.trust = clampi(p.get("trust", Tuning.TRUST_START) + amount, 0, 100)


static func change_energy(p: Dictionary, amount: int) -> void:
	p.energy = clampi(p.get("energy", 100) + amount, 0, 100)


static func add_skill(p: Dictionary, skill: String, amount: float) -> void:
	# Skills are stored as decimals while training so small daily gains add up,
	# and shown rounded on screen.
	p[skill] = clampf(p.get(skill, 50) + amount, 1.0, 99.0)
	p.overall = overall(p)


static func reset_season_stats(p: Dictionary) -> void:
	p.stats = {"kills": 0, "aces": 0, "blocks": 0, "digs": 0, "points": 0}


# ---------------------------------------------------------------- creating players
## Turns one of the hand-made playerList entries into a full tryout prospect.
static func prepare_prospect(p: Dictionary, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var out := p.duplicate(true)
	out.id = id
	out.leadership = clampi(rng.randi_range(25, 85) + (out.grade - 9) * 4, 1, 99)
	out.mood = 2
	out.energy = 100
	out.injury_weeks = 0
	out.trust = Tuning.TRUST_START
	out.overall = overall(out)
	reset_season_stats(out)
	_make_views(out, rng)
	return out


## Makes a brand-new random prospect (used for tryouts in seasons 2-4).
## quality is roughly the base skill level (40 = weak, 65 = strong).
static func random_prospect(id: String, position: String, grade: int, quality: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var p := {
		"name": "%s %s" % [FIRST_NAMES[rng.randi() % FIRST_NAMES.size()], LAST_NAMES[rng.randi() % LAST_NAMES.size()]],
		"grade": grade, "age": grade + 5,
		"number": rng.randi_range(1, 20),
		"hand": "L" if rng.randf() < 0.15 else "R",
		"position": position,
	}
	var tall := position == "hitter"
	p.height = rng.randi_range(66, 72) + (4 if tall else 0) - (2 if position == "libero" else 0)
	p.weight = p.height * 2 + rng.randi_range(-8, 12)
	p.wingspan = p.height + rng.randi_range(0, 3)
	p.reach = roundi(p.height * 1.33) + rng.randi_range(-2, 2)
	var shape: Dictionary = POSITION_SHAPE[position]
	for s in Tuning.SKILLS:
		p[s] = clampi(quality + shape[s] + (grade - 9) * 3 + rng.randi_range(-8, 8), 5, 95)
	return prepare_prospect(p, id, rng)


## Paper stats are off by one big bias (some players are hyped, some overlooked).
## Tryout stats are close to the truth. Neither is exact: the coach has to judge.
static func _make_views(p: Dictionary, rng: RandomNumberGenerator) -> void:
	var bias := rng.randi_range(-Tuning.PAPER_BIAS, Tuning.PAPER_BIAS)
	var paper := {}
	var tryout := {}
	for s in Tuning.SKILLS:
		paper[s] = clampi(roundi(p[s]) + bias + rng.randi_range(-3, 3), 1, 99)
		tryout[s] = clampi(roundi(p[s]) + rng.randi_range(-Tuning.TRYOUT_NOISE, Tuning.TRYOUT_NOISE), 1, 99)
	p.paper = paper
	p.tryout = tryout


# ---------------------------------------------------------------- lineups
## Picks the 6 starters: 1 setter, 1 libero, 3 hitters, 1 defender (best OVERALL first),
## skipping injured players. If a position is empty, the best remaining player fills in.
static func best_lineup(roster: Array) -> Array:
	var healthy := roster.filter(func(p): return can_play(p))
	healthy.sort_custom(func(a, b): return a.overall > b.overall)
	var lineup := []
	var need := {"setter": 1, "libero": 1, "hitter": 3, "defender": 1}
	for p in healthy:
		if need.get(p.position, 0) > 0:
			lineup.append(p)
			need[p.position] -= 1
	for p in healthy:
		if lineup.size() >= 6:
			break
		if not lineup.has(p):
			lineup.append(p)
	# Not enough healthy players: injured players have to play hurt (low energy, risky).
	for p in roster:
		if lineup.size() >= 6:
			break
		if not lineup.has(p):
			p.energy = mini(p.energy, 30)
			lineup.append(p)
	return lineup


## Counts players per position, to check tryout requirements.
static func position_counts(roster: Array) -> Dictionary:
	var counts := {"setter": 0, "libero": 0, "hitter": 0, "defender": 0}
	for p in roster:
		counts[p.position] = counts.get(p.position, 0) + 1
	return counts

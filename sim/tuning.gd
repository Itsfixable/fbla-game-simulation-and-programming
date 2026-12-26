class_name Tuning
extends RefCounted
## EVERY game-balance number lives here, and only here.
## The Handbook screen reads these same constants, so the rules players read
## in-game always match the rules the game actually uses.
## To rebalance: change a number here, then run the balance bot (tools/balance_bot.gd).

const GAME_TITLE := "ROAD TO STATE"
const TEAM_NAME := "Ridgeview"           # your school (made up: no real schools)
const TEAM_SHORT := "RDV"

# ---------------------------------------------------------------- career
const SEASONS := 4                     # win state within this many seasons or get fired
const SEASON_BUDGET := 12500           # budget at the start of every season
const REP_BUDGET_BONUS := 50           # extra $ per point of program reputation each season

# ---------------------------------------------------------------- roster
const ROSTER_MIN := 6
const ROSTER_MAX := 10
const ROSTER_COST := 600               # uniform + travel + gear per player, per season
# Minimum players per position so the team can field a legal lineup
const POSITION_MIN := {"setter": 1, "libero": 1, "hitter": 3, "defender": 1}
const POSITION_ORDER := ["libero", "setter", "hitter", "defender"]   # tryout tabs, libero first
const SKILLS := ["attacking", "defense", "serving", "passing", "setting", "blocking"]

# ---------------------------------------------------------------- tryouts
const PAPER_BIAS := 12                 # paper stats can be off by up to this much (old, hyped)
const TRYOUT_NOISE := 5                # tryout stats are off by up to this much (closer to the truth)
const NEW_PROSPECTS := 16              # prospects at tryouts in seasons 2-4

# ---------------------------------------------------------------- calendar (weeks in a season)
const PRESEASON_WEEKS := 3             # training only
const PRACTICE_MATCH_WEEK := 4         # doesn't count toward the record
const REGULAR_MATCHES := 5             # weeks 5-9
const STATE_QUALIFY_WINS := 3          # regular-season wins needed to make the state tournament
const STATE_ROUNDS := ["ROUND OF 16", "QUARTERFINAL", "SEMIFINAL", "STATE FINAL"]   # 4 wins = title

# ---------------------------------------------------------------- mood (0-4) and energy (0-100)
const MOOD_NAMES := ["ENRAGED", "DISTRACTED", "NEUTRAL", "LOCKED IN", "FLOWSTATE"]
const MOOD_MULT := [0.85, 0.93, 1.0, 1.05, 1.12]      # multiplies a player's skills in matches
const HEALTH_NAMES := ["EXHAUSTED", "FATIGUED", "STABLE", "HEALTHY"]
const HEALTH_CUTOFFS := [25, 50, 75]                  # energy below 25 = exhausted, etc.
const ENERGY_SKILL_FLOOR := 0.85                      # at 0 energy a player plays at 85%

# ---------------------------------------------------------------- training (per day)
const TRAINING := {
	"weights": {"label": "WEIGHTS", "short": "WGHT", "energy": -15, "gains": {"attacking": 0.5, "blocking": 0.5, "serving": 0.2}},
	"cardio":  {"label": "CARDIO",  "short": "CRDO", "energy": -10, "gains": {"defense": 0.4, "passing": 0.2}, "max_energy": 2},
	"drills":  {"label": "DRILLS",  "short": "DRLL", "energy": -10, "gains": "position"},
	"rest":    {"label": "REST",    "short": "REST", "energy": 35, "gains": {}},
}
const TRAINING_ORDER := ["weights", "cardio", "drills", "rest"]
const DRILL_GAIN := 0.6                # position-skill gain per drills day
const RISK_LINE := 30                  # energy below this on a training day = injury risk
const TRAINING_INJURY_CHANCE := 0.06   # per player, per hard day spent below RISK_LINE
const REST_MOOD_DAYS := 2              # this many rest days in a week = +1 mood

# ---------------------------------------------------------------- budget actions
const REHAB_COST := 500                # heals 2 weeks of injury and +30 energy
const REHAB_WEEKS := 2
const RECOVERY_COST := 250             # massage/ice for a tired (not injured) player: +35 energy
const RECOVERY_ENERGY := 35

# ---------------------------------------------------------------- team speech (roster screen)
const SPEECH_START := 70               # % chance the speech works
const SPEECH_COST_PER_USE := 10        # every speech lowers the chance by this much
const SPEECH_WIN_BONUS := 10           # every win raises it by this much
const SPEECH_MIN := 20
const SPEECH_MAX := 90

# ---------------------------------------------------------------- matches
const SET_TO := 11                     # sets are played to 11, win by 2
const SET_CAP := 15                    # ...but the set ends at 15 no matter what
const SETS_TO_WIN := 2                 # best of 3
const TIMEOUTS := 3
const MATCH_ENERGY_COST := 15          # starters lose this much energy per match
const MATCH_INJURY_CHANCE := 0.04      # per starter per match, tripled if exhausted
const TACTICS := {
	"balanced":   {"label": "BALANCED",   "attack": 0, "defense": 0, "error": 0.0},
	"aggressive": {"label": "AGGRESSIVE", "attack": 7, "defense": -3, "error": 0.04},
	"defensive":  {"label": "DEFENSIVE",  "attack": -4, "defense": 7, "error": -0.02},
}
const CAPTAIN_RUN := 3                 # after the other team scores this many in a row, the captain may rally
const TIMEOUT_SPEECH_BASE := 0.55      # base chance a timeout speech works (+ team trust bonus)

# ---------------------------------------------------------------- trust (0-100) and post-game talks
const TRUST_START := 50
const PRAISE_TRUST := 10
const CRITICIZE_TRUST := -5
const HIGH_TRUST := 60                 # criticism fires these players up
const LOW_TRUST := 40                  # criticism makes these players angry

# ---------------------------------------------------------------- random weekly events
const EVENT_CHANCE := 0.35

# ---------------------------------------------------------------- recruiting / reputation
const RECRUIT_OVERALL := 68            # seniors at or above this OVERALL can get D1 offers
const RECRUIT_REP := 5                 # reputation gained per committed player
const WIN_REP := 2                     # reputation per match win
const STATE_TITLE_REP := 20

# ---------------------------------------------------------------- opponents
const OPP_BASE := 58                   # typical opponent strength in season 1 (+2 each season)
const OPP_STATE := [62, 66, 70, 74]    # state tournament opponents, round by round
const PROSPECT_BASE := 50              # tryout class quality in seasons 2-4 (+ reputation bonus)

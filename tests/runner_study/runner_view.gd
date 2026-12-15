extends TowerView

const ROOMS := [preload("res://tests/runner_study/art/belfry.png"), DUSK]
const SOFT_LANDING := [26, 26, 27]
const SHORT_LANDING := [19, 18, 0]
const CAST := [
	{
		"name": "Watchmaker",
		"sheet": preload("res://tests/runner_study/art/watchmaker.png"),
		"landing": SOFT_LANDING,
		"blink": 28,
	},
	{
		"name": "Red scarf",
		"sheet": preload("res://tests/runner_study/art/courier.png"),
		"landing": SOFT_LANDING,
		"blink": 28,
	},
	{
		"name": "Bell collar",
		"sheet": BELL_COLLAR,
		"landing": SHORT_LANDING,
		"blink": 28,
	},
	{
		"name": "Original",
		"sheet": preload("res://tests/runner_study/art/cat.png"),
		"landing": SHORT_LANDING,
		"blink": 5,
	},
]

var backdrop := 1:
	set(value):
		backdrop = value
		scenery = ROOMS[backdrop]
var runner := 2
var actor: Dictionary:
	get:
		return CAST[runner]


func change_runner(index: int) -> void:
	runner = index
	cat_sheet = actor.sheet
	land_cells = actor.landing
	blink_cell = actor.blink
	get_window().title = "Clockwork Rebellion    /    %s    /    Tab changes cat" % actor.name
	queue_redraw()


func _pause_controls() -> String:
	return "Tab Cat   B Backdrop"

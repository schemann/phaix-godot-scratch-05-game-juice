extends Node3D
## The test room: enemies walk in one after the other, and the label counts. This file is the same in every step.

const ENEMY := preload("enemy.tscn")
const SPAWN_EVERY := 1.5
const MAX_ENEMIES := 5
const FAR := 9.5          ## Metres from the middle, outside the picture.
const SIDES := [0, 135, 315, 180, 45, 225]   ## Degrees, one enemy after the other. None comes from straight above or below: a wide picture has no room for its fall there.

@export var fight_seed := 3   ## The same seed, the same enemies.

var hits := 0
var defeated := 0
var next_spawn := 0.0
var side := 0
var random := RandomNumberGenerator.new()

@onready var info: Label = $Hud/Info


func _ready() -> void:
	random.seed = fight_seed
	$Player.hit.connect(count)
	side = random.randi_range(0, SIDES.size() - 1)
	spawn(6.0)            # two are on their way already
	spawn(7.5)


func _physics_process(delta: float) -> void:
	next_spawn -= delta
	if next_spawn <= 0.0 and get_tree().get_nodes_in_group("enemies").size() < MAX_ENEMIES:
		next_spawn = SPAWN_EVERY
		spawn(FAR)


func spawn(metres: float) -> void:
	var enemy := ENEMY.instantiate()
	side = (side + 1) % SIDES.size()                            # the next one comes from another side
	enemy.position = Vector3(metres, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(SIDES[side]) + random.randf_range(-0.1, 0.1))
	add_child(enemy)


func count(enemy: CharacterBody3D) -> void:
	hits += 1
	if enemy.health <= 0:
		defeated += 1
	info.text = "Hits %d   Defeated %d" % [hits, defeated]

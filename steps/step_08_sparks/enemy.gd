extends CharacterBody3D
## An enemy: it walks to the player and stops in front of it. Three hits, and it is gone. This file is the same in every step.

const SPEED := 1.8
const ACCELERATION := 30.0
const STOP_AT := 2.6      ## Metres to the player. Closer than that, it steps back.
const KEEP_APART := 4.0   ## Metres to an enemy that is nearer to the player: it waits behind that one ...
const HAS_PLACE := 4.2    ## ... until it is this close to the player itself.

var health := 3

@onready var look: Node3D = $Look
@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	var to_player := player.position - position
	var walk := Vector3.ZERO
	if to_player.length() < STOP_AT - 0.05:
		walk = -to_player.normalized() * SPEED
	elif to_player.length() > STOP_AT and not must_wait():
		walk = to_player.normalized() * SPEED
	velocity = velocity.move_toward(walk, ACCELERATION * delta)
	move_and_slide()
	look.rotation.y = atan2(-to_player.x, -to_player.z)


func must_wait() -> bool:
	var distance := position.distance_to(player.position)
	if distance < HAS_PLACE:
		return false
	for other: CharacterBody3D in get_tree().get_nodes_in_group("enemies"):
		if other.position.distance_to(player.position) < distance and other.position.distance_to(position) < KEEP_APART:
			return true
	return false


func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()

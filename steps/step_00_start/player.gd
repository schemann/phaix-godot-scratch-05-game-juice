extends CharacterBody3D
## The player: it walks, and it swings a sword. These are the rules of the fight, and this file is the same in every step.

signal swung
signal hit(enemy: CharacterBody3D)

const SPEED := 3.0
const DAMAGE := 1
const REACH := 3.0        ## Metres, from the middle of the player to the middle of the enemy: there the sword meets it.
const SWING_TIME := 0.4   ## Seconds from one swing to the next.
const HIT_AT := 0.1       ## Seconds into the swing: the sword points forward and hits.
const HALF_SWING := 1.2   ## The sword turns this far to each side of the front, in radians: as far as strike hits.

var since_swing := 1.0
var side := 1.0

@onready var look: Node3D = $Look
@onready var arm: Node3D = $Look/Arm


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("left", "right", "up", "down")
	velocity = Vector3(input.x, 0.0, input.y) * SPEED
	if input != Vector2.ZERO and since_swing >= 2.0 * HIT_AT:   # the swing ends first, then the player turns
		look.rotation.y = atan2(-input.x, -input.y)
	move_and_slide()
	position = position.clamp(Vector3(-0.25, 0.0, -0.25), Vector3(0.25, 0.0, 0.25))

	var before := since_swing
	since_swing += delta
	if before < HIT_AT - 0.001 and since_swing >= HIT_AT - 0.001:   # six ticks add up to a hair less than 0.1
		strike()
	if since_swing >= SWING_TIME and Input.is_action_pressed("attack"):
		since_swing = 0.0
		side = -side
		swung.emit()
	var swing := minf(since_swing / (2.0 * HIT_AT), 1.0)
	arm.rotation.y = lerpf(HALF_SWING, -HALF_SWING, swing) * side
	arm.scale.z = 1.0 + 0.25 * sin(PI * swing)                   # longest in the middle of the swing, where it hits


## Hits every enemy in reach in front of the player.
func strike() -> void:
	for enemy: CharacterBody3D in get_tree().get_nodes_in_group("enemies"):
		var to_enemy := enemy.position - position
		var in_front := to_enemy.normalized().dot(-look.global_basis.z) > 0.3
		if to_enemy.length() < REACH and in_front:
			enemy.take_damage(DAMAGE)
			hit.emit(enemy)

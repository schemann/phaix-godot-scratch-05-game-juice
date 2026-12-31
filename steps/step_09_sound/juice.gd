extends Node
## The juice: every effect of a hit is in this file. player.gd and enemy.gd never call it, so the fight runs the same without it.

@export var juice_on := true
@export_group("Effects")
@export var hit_flash := true
@export var knockback := true
@export var reaction_and_death := true
@export var hit_stop := true
@export var camera_kick := true
@export var squash_and_stretch := true
@export var sword_trail := true
@export var sparks := true
@export var sound := true
@export_group("Accessibility")
@export_range(0.0, 1.0) var flash_strength := 1.0
@export_range(0.0, 1.0) var kick_strength := 1.0

@onready var player: CharacterBody3D = $"../Player"
@onready var camera: Camera3D = $"../Camera"
@onready var trail: Trail3D = $"../Player/Look/Arm/Trail"


func _ready() -> void:
	player.hit.connect(on_hit)
	player.swung.connect(on_swing)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("juice"):
		juice_on = not juice_on


func on_swing() -> void:
	if not juice_on:
		return
	if squash_and_stretch:
		lunge()
	if sword_trail:
		slash()
	if sound:
		play($Swing)


func on_hit(enemy: CharacterBody3D) -> void:
	if not juice_on:
		return
	var look: Node3D = enemy.get_node("Look")
	if hit_flash:
		flash(look)
	if knockback:
		push(enemy)
	var last_hit: bool = enemy.health <= 0
	if reaction_and_death:
		if last_hit:
			fall_over(look)
		else:
			lean_back(look)
	if hit_stop:
		stop_time(0.16 if last_hit else 0.08)
	if camera_kick:
		if last_hit:
			kick(enemy, 0.07, 0.25, 0.4)      # metres, seconds out, seconds back
		else:
			kick(enemy, 0.026, 0.1, 0.3)
	if squash_and_stretch:
		squash(look)
	if sparks:
		spray(look)
	if sound:
		play($LastHit if last_hit else $Hit)


const HOLD := 0.03          ## Seconds before an effect fades: the first picture of a hit stays for two frames.
const FLASH_TIME := 0.1

func flash(look: Node3D) -> void:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1.5, 1.5, 1.5, flash_strength)
	look.get_node("Body").material_overlay = white
	create_tween().tween_property(white, "albedo_color:a", 0.0, FLASH_TIME).set_delay(HOLD)


const PUSH := 6.5

func push(enemy: CharacterBody3D) -> void:
	enemy.velocity = player.position.direction_to(enemy.position) * PUSH


const LEAN := 0.6

func lean_back(look: Node3D) -> void:
	look.rotation.x = LEAN
	var tween := look.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(look, "rotation:x", 0.0, 0.3).set_delay(HOLD)


const FALL := Vector3(1.2, 0.5, 1.2)

func fall_over(look: Node3D) -> void:
	var away := player.position.direction_to(look.global_position)
	look.reparent(self)
	var tween := look.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(look, "position", look.position + (away + Vector3.UP) * FALL, 0.3)
	tween.tween_property(look, "rotation:x", PI / 2.0, 0.3)
	tween.chain().tween_property(look, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(look.queue_free)


var stops := 0

func stop_time(seconds: float) -> void:
	stops += 1
	Engine.time_scale = 0.0
	await get_tree().create_timer(seconds, true, false, true).timeout
	stops -= 1
	if stops == 0:
		Engine.time_scale = 1.0


var kick_tween: Tween

func kick(enemy: CharacterBody3D, metres: float, out_time: float, back_time: float) -> void:
	var way := player.position.direction_to(enemy.position) * metres * kick_strength
	var view := camera.basis.inverse() * way      # x is right, y is up
	if kick_tween:
		kick_tween.kill()
	kick_tween = create_tween().set_ignore_time_scale().set_trans(Tween.TRANS_SINE)
	kick_tween.tween_property(camera, "h_offset", view.x, out_time).set_ease(Tween.EASE_OUT)
	kick_tween.parallel().tween_property(camera, "v_offset", view.y, out_time).set_ease(Tween.EASE_OUT)
	kick_tween.tween_property(camera, "h_offset", 0.0, back_time)
	kick_tween.parallel().tween_property(camera, "v_offset", 0.0, back_time)


func lunge() -> void:
	var look: Node3D = player.get_node("Look")
	var tween := look.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(look, "scale", Vector3(0.8, 1.25, 0.8), 0.1)
	tween.parallel().tween_property(look, "position", -look.basis.z * 0.5, 0.1)
	tween.tween_property(look, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(look, "position", Vector3.ZERO, 0.2)


func squash(look: Node3D) -> void:
	look.scale = Vector3(1.4, 0.6, 1.4)
	var tween := look.create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(look, "scale", Vector3.ONE, 0.35).set_delay(HOLD)


const SLASH_TIME := 0.22     ## Seconds: the sword moves for 0.2, and then the player can turn.

func slash() -> void:
	trail.emitting = true
	await get_tree().create_timer(SLASH_TIME, true, true).timeout
	trail.emitting = false


const SPARKS := preload("sparks.tscn")

func spray(look: Node3D) -> void:
	var burst: GPUParticles3D = SPARKS.instantiate()
	add_child(burst)
	burst.position = look.global_position + Vector3.UP
	burst.look_at(burst.position + player.position.direction_to(look.global_position))
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func play(sounds: AudioStreamPlayer) -> void:
	sounds.pitch_scale = randf_range(0.9, 1.1)
	sounds.play()

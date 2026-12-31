extends Node
## The juice: every effect of a hit is in this file. player.gd and enemy.gd never call it, so the fight runs the same without it.

@export var juice_on := true
@export_group("Effects")
@export var hit_flash := true
@export var knockback := true
@export_group("Accessibility")
@export_range(0.0, 1.0) var flash_strength := 1.0

@onready var player: CharacterBody3D = $"../Player"


func _ready() -> void:
	player.hit.connect(on_hit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("juice"):
		juice_on = not juice_on


func on_hit(enemy: CharacterBody3D) -> void:
	if not juice_on:
		return
	var look: Node3D = enemy.get_node("Look")
	if hit_flash:
		flash(look)
	if knockback:
		push(enemy)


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

extends SceneTree
## Headless tests of From Scratch 05. They play the fight of tests/fight.gd in the steps' own main.tscn and check the one thing the video promises: the rules of
## the fight never change, and every effect does what its step says. Every figure of docs/plan.md, "Measured", is a MEASURE line of this file.
##
##   godot --headless --path . -s res://tests/run_tests.gd            everything
##   godot --headless --path . -s res://tests/run_tests.gd -- --bodies   only the distances between the bodies
##   godot --headless --path . -s res://tests/run_tests.gd -- --swing    only the sound of the swing against the hit
##   godot --headless --path . -s res://tests/run_tests.gd -- --kick     only the way of the camera
##
## The script starts itself a second time with --fixed-fps 60, so a rendered frame and a physics tick are both exactly 1/60 s and the run does not wait for the
## clock. "PASS ..." and "FAIL ..." are checks, "MEASURE ..." a figure; the exit code is the number of failures.

const Fight := preload("res://tests/fight.gd")
const Bodies := preload("res://tests/bodies.gd")
const STEPS: Array[String] = [
	"step_00_start", "step_01_hit_flash", "step_02_knockback", "step_03_reaction_and_death", "step_04_hit_stop",
	"step_05_camera_kick", "step_06_squash_and_stretch", "step_07_sword_trail", "step_08_sparks", "step_09_sound",
]
const LAST := "step_09_sound"
const SWITCHES: Array[String] = [
	"hit_flash", "knockback", "reaction_and_death", "hit_stop", "camera_kick", "squash_and_stretch", "sword_trail", "sparks", "sound",
]
const RULES: Array[String] = ["player.gd", "enemy.gd", "main.gd", "floor.gdshader"]
const TICK := 1.0 / 60.0
const PIXELS := 1080.0 / 9.3      ## A metre at the player in the 1080p picture (docs/plan.md, "Sizes").

var failures := 0


func _initialize() -> void:
	if not "--child" in OS.get_cmdline_user_args():
		var output: Array = []
		var code := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "res://tests/run_tests.gd", "--", "--child"]) + OS.get_cmdline_user_args(), output, true)
		for chunk: Variant in output:
			printraw(str(chunk))
		if "SCRIPT ERROR" in str(output) or not "DONE failures=" in str(output):
			print("FAIL a script error in the run, or the run did not reach its end")
			code = maxi(code, 1)
		quit(code)
		return
	run_all()


func run_all() -> void:
	print("From Scratch 05 tests, Godot %s" % Engine.get_version_info().string)
	if "--swing" in OS.get_cmdline_user_args():
		check_swing_sounds_before_hit()
		print("DONE failures=%d" % failures)
		quit(failures)
		return
	if "--kick" in OS.get_cmdline_user_args():
		await check_camera_kick()
		print("DONE failures=%d" % failures)
		quit(failures)
		return
	await check_bodies_keep_apart()
	if "--bodies" in OS.get_cmdline_user_args():
		print("DONE failures=%d" % failures)
		quit(failures)
		return
	await check_sword_touches()
	check_rules_never_change()
	check_no_light_warns()
	await check_every_step_runs()
	await check_same_fight()
	await check_flash()
	await check_knockback()
	await check_reaction_and_death()
	await check_hit_stop()
	await check_camera_kick()
	await check_squash_and_stretch()
	await check_sword_trail()
	await check_sparks()
	await check_sound()
	check_swing_sounds_before_hit()
	await check_master_switch()
	print("DONE failures=%d" % failures)
	quit(failures)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + what)


func measure(name: String, value: Variant) -> void:
	print("MEASURE %s %s" % [name, str(value)])


## Plays the fight in a step for some game seconds. switches sets exports of juice.gd first; each_tick(main, game, frame) is called once per tick.
## Returns the hit log ("second:enemy:health"), the rendered frames and the frames in which the game's clock stood still.
func play(step: String, switches: Dictionary = {}, seconds: float = Fight.SECONDS, each_tick: Callable = Callable(), fight_seed: int = 3) -> Dictionary:
	var main: Node3D = (load("res://steps/%s/main.tscn" % step) as PackedScene).instantiate()
	main.set("fight_seed", fight_seed)
	var juice := main.get_node_or_null("Juice")
	for name: String in switches:
		juice.set(name, switches[name])
	root.add_child(main)
	var fight := Fight.new()
	fight.keys = Fight.OTHER_KEYS.get(fight_seed, Fight.KEYS)
	var log: Array[String] = []
	var numbers := {}
	main.get_node("Player").connect("hit", func(enemy: CharacterBody3D) -> void:
		if not numbers.has(enemy.get_instance_id()):
			numbers[enemy.get_instance_id()] = numbers.size() + 1
		log.append("%.3f:%d:%d" % [fight.game, numbers[enemy.get_instance_id()], enemy.get("health")]))
	var frames := 0
	var still := 0
	while fight.game < seconds:
		await physics_frame
		if each_tick.is_valid() and frames > 0:
			each_tick.call(main, fight.game, frames)
		if Engine.time_scale == 0.0:
			still += 1
		fight.play(TICK * Engine.time_scale)
		frames += 1
	Fight.let_go()
	var result := {"log": log, "frames": frames, "still": still, "hits": main.get("hits"), "defeated": main.get("defeated"), "scale": Engine.time_scale}
	main.queue_free()
	Engine.time_scale = 1.0
	await process_frame
	await process_frame
	return result


func only(name: String) -> Dictionary:
	var switches := {}
	for other: String in SWITCHES:
		switches[other] = other == name
	return switches


func without(name: String) -> Dictionary:
	return {name: false}


func enemies(main: Node) -> Array[Node]:
	return main.find_children("*", "CharacterBody3D", false, false).filter(func(node: Node) -> bool: return node.is_in_group("enemies") and not node.is_queued_for_deletion())


## No body runs into another one, and none covers another one in the picture: every tick of the whole fight, in every step with all of its effects on, and in the two other fights.
func check_bodies_keep_apart() -> void:
	for step: String in STEPS:
		for fight_seed: int in ([3, 15, 12] if step in [STEPS[0], LAST] else [3]):
			var bodies := Bodies.new()
			await play(step, {}, Fight.SECONDS, func(main: Node3D, game: float, _frame: int) -> void: bodies.look(main, game), fight_seed)
			measure("bodies.%s.seed_%d" % [step, fight_seed], bodies.text())
			check(bodies.least_floor >= Bodies.LEAST_FLOOR, "%s, seed %d: at least %.2f m of floor between any two bodies (%.2f m)" % [step, fight_seed, Bodies.LEAST_FLOOR, bodies.least_floor])
			check(bodies.least_picture >= Bodies.LEAST_PICTURE, "%s, seed %d: no body covers another one in the picture (%.2f m apart)" % [step, fight_seed, bodies.least_picture])
			check(bodies.least_sword >= Bodies.LEAST_SWORD, "%s, seed %d: the sword stays away from every enemy it does not hit (%.2f m)" % [step, fight_seed, bodies.least_sword])
			check(bodies.least_edge >= Bodies.LEAST_EDGE, "%s, seed %d: a falling enemy is seen as a whole (%s)" % [step, fight_seed, "none falls" if bodies.edge_at == "" else "%.2f m to the edge" % bodies.least_edge])


## A hit is a touch: in the tick of a hit the sword is in the body of the enemy, with nothing on and with everything on.
func check_sword_touches() -> void:
	for step: String in [STEPS[0], LAST]:
		var seen := {"connected": false, "new": [], "hits": 0, "gap": -9.0, "deep": 9.0}
		await play(step, {}, Fight.SECONDS, func(main: Node3D, _game: float, _frame: int) -> void:
			var player: CharacterBody3D = main.get_node("Player")
			if not seen["connected"]:
				seen["connected"] = true
				player.connect("hit", func(enemy: CharacterBody3D) -> void: seen["new"].append(enemy.position))
			for at: Vector3 in seen["new"]:
				var arm: Node3D = player.get_node("Look/Arm")
				var middle := at + Vector3.UP * arm.global_position.y
				var nearest := Geometry3D.get_closest_point_to_segment(middle, arm.global_transform * Bodies.GUARD, arm.global_transform * Bodies.POINT)
				var gap := nearest.distance_to(middle) - 0.5
				seen["hits"] += 1
				seen["gap"] = maxf(seen["gap"], gap)
				seen["deep"] = minf(seen["deep"], gap)
			seen["new"].clear())
		measure("sword.%s" % step, "%d hits, the point of the sword %.2f to %.2f m from the enemy's body (below 0: in it)" % [seen["hits"], seen["deep"], seen["gap"]])
		check(int(seen["hits"]) > 20 and float(seen["gap"]) <= 0.0, "%s: the sword is in the body of the enemy at all %d hits (%.2f m from its side at most, below 0: in it)" % [step, seen["hits"], seen["gap"]])


## The promise of the video, on disk: the files with the rules are the same bytes in every step, and a step's juice.gd only grows.
func check_rules_never_change() -> void:
	for file: String in RULES:
		var first := FileAccess.get_sha256("res://steps/%s/%s" % [STEPS[0], file])
		var same := STEPS.all(func(step: String) -> bool: return FileAccess.get_sha256("res://steps/%s/%s" % [step, file]) == first)
		check(first != "" and same, "%s is the same file in all %d steps" % [file, STEPS.size()])
	var before := PackedStringArray()
	for i: int in range(1, STEPS.size()):
		var lines := FileAccess.get_file_as_string("res://steps/%s/juice.gd" % STEPS[i]).split("\n")
		var kept := true
		var at := 0
		for line: String in before:
			at = lines.find(line, at)
			if at < 0:
				kept = false
				break
			at += 1
		check(kept and lines.size() > before.size(), "%s keeps every line of juice.gd from the step before, in order (%d lines, %d new)" % [STEPS[i], lines.size() - 1, lines.size() - before.size()])
		check("@export var %s := true" % SWITCHES[i - 1] in lines, "%s adds the switch %s" % [STEPS[i], SWITCHES[i - 1]])
		before = lines


## The editor draws a yellow triangle on a light whose scale is not 1, and a rounded basis in main.tscn is enough for that (the films of 2026-12-28 showed it
## on Sun). GDScript cannot ask a node for its warnings, so this repeats the engine's own test from light_3d.cpp.
func check_no_light_warns() -> void:
	for step: String in STEPS:
		var main: Node = (load("res://steps/%s/main.tscn" % step) as PackedScene).instantiate()
		var sun: Light3D = main.get_node("Sun")
		check(sun.scale.is_equal_approx(Vector3.ONE), "%s: Sun shows no warning triangle, its scale is %s" % [step, sun.scale])
		main.free()


func check_every_step_runs() -> void:
	for step: String in STEPS:
		var r := await play(step, {}, 4.0)
		check(r["hits"] > 3 and r["defeated"] > 0, "%s runs: %d hits, %d defeated in 4 s" % [step, r["hits"], r["defeated"]])


## The rules of the fight never change: the same keys and the same seed give the same hits, at the same game second, on the same enemies, with the same
## damage, with nothing, with each effect alone and with everything.
func check_same_fight() -> void:
	var plain := await play(STEPS[0])
	var plain_log: Array = plain["log"]
	measure("fight.hits", plain["hits"])
	measure("fight.defeated", plain["defeated"])
	measure("fight.list", " ".join(plain_log))   # second:enemy:health left, for the takes and tools/sound_levels.py
	check(int(plain["hits"]) >= 30 and int(plain["defeated"]) >= 10, "the fight has %d hits and %d defeated in %.0f s" % [plain["hits"], plain["defeated"], Fight.SECONDS])
	check(int(plain["still"]) == 0, "step 0: the clock never stands still")
	for name: String in SWITCHES:
		var r := await play(LAST, only(name))
		check(r["log"] == plain_log, "%s alone: the same %d hits as with nothing%s" % [name, plain_log.size(), difference(plain_log, r["log"])])
	var everything := await play(LAST)
	check(everything["log"] == plain_log, "everything on: the same %d hits as with nothing%s" % [plain_log.size(), difference(plain_log, everything["log"])])
	check(everything["scale"] == 1.0, "the clock runs again at the end")
	for other: int in Fight.OTHER_KEYS:
		var a := await play(STEPS[0], {}, Fight.SECONDS, Callable(), other)
		var b := await play(LAST, {}, Fight.SECONDS, Callable(), other)
		measure("fight.list.seed_%d" % other, " ".join(a["log"]))
		check(int(a["hits"]) >= 30 and a["log"] == b["log"], "seed %d: the same %d hits with nothing and with everything%s" % [other, a["hits"], difference(a["log"], b["log"])])
	measure("fight.seconds_on_screen.nothing", "%.2f" % (float(plain["frames"]) * TICK))
	measure("fight.seconds_on_screen.everything", "%.2f" % (float(everything["frames"]) * TICK))
	# WCAG 2.2, success criterion 2.3.1: nothing flashes more than three times in any one second.
	var most := 0
	var times: Array[float] = []
	for line: String in plain_log:
		var t := float(line.get_slice(":", 0))
		if times.is_empty() or t > times[-1] + 0.001:
			times.append(t)
	for t: float in times:
		most = maxi(most, times.filter(func(other: float) -> bool: return other >= t and other < t + 1.0).size())
	measure("flash.most_in_one_second", most)
	check(most <= 3, "at most 3 flashes in any second of the fight (%d)" % most)


func difference(a: Array, b: Array) -> String:
	for i: int in maxi(a.size(), b.size()):
		var x: String = a[i] if i < a.size() else "nothing"
		var y: String = b[i] if i < b.size() else "nothing"
		if x != y:
			return " (hit %d: %s, now %s)" % [i + 1, x, y]
	return ""


## Follows the enemy that is hit first, from the tick of its first hit.
class Watch:
	extends RefCounted
	var enemy: CharacterBody3D = null
	var look: Node3D = null
	var hit_game := -1.0
	var hit_frame := -1
	var values: Array[float] = []

	func sees(main: Node3D, game: float, frame: int, health: int) -> bool:
		if hit_game >= 0.0:
			return is_instance_valid(enemy) and enemy.get("health") == health       # until the next hit
		for node: Node in main.get_children():
			if node.is_in_group("enemies"):
				if enemy == null and node.get("health") == health + 1:
					enemy = node
					look = node.get_node("Look")
				if node == enemy and node.get("health") == health:
					hit_game = game
					hit_frame = frame
					return true
		return false


func check_flash() -> void:
	for switches: Dictionary in [only("hit_flash"), without("hit_flash")]:
		var watch := Watch.new()
		await play(LAST, switches, 2.6, func(main: Node3D, game: float, frame: int) -> void:
			if watch.sees(main, game, frame, 2):
				var white: StandardMaterial3D = (watch.look.get_node("Body") as MeshInstance3D).material_overlay
				watch.values.append(white.albedo_color.a if white != null else 0.0))
		if switches["hit_flash"]:
			measure("flash.alpha_at_hit", "%.2f" % watch.values[0])
			var gone := watch.values.find(0.0)
			measure("flash.frames", gone)
			check(watch.values[0] > 0.85 and gone > 0 and gone <= 10, "the enemy is white at the hit and itself again after %d frames" % gone)
		else:
			check(watch.values.size() > 10 and watch.values.max() == 0.0, "hit_flash off: the enemy keeps its colour")
	var soft := Watch.new()
	var switches := only("hit_flash")
	switches["flash_strength"] = 0.25
	await play(LAST, switches, 2.2, func(main: Node3D, game: float, frame: int) -> void:
		if soft.sees(main, game, frame, 2):
			soft.values.append(((soft.look.get_node("Body") as MeshInstance3D).material_overlay as StandardMaterial3D).albedo_color.a))
	check(soft.values.max() <= 0.25 and soft.values.max() > 0.15, "flash_strength 0.25: the flash never covers more than a quarter (%.2f)" % soft.values.max())


func check_knockback() -> void:
	var far := {}
	for on: bool in [true, false]:
		var watch := Watch.new()
		var first := {"at": Vector3.ZERO, "reach": 0.0}
		await play(LAST, only("knockback" if on else ""), 2.42, func(main: Node3D, game: float, frame: int) -> void:
			if watch.sees(main, game, frame, 2):
				if watch.values.is_empty():
					first["at"] = watch.enemy.position
					first["reach"] = main.get_node("Player").REACH
				watch.values.append(watch.enemy.position.distance_to((main.get_node("Player") as Node3D).position)))
		far[on] = watch.values.max() - watch.values[0]
		if on:
			measure("knockback.metres", "%.2f" % far[on])
			measure("knockback.seconds_until_back", "%.2f" % (float(watch.values.find(watch.values.max())) * TICK))
			measure("knockback.farthest_from_player", "%.2f" % watch.values.max())
			var next_swing := watch.values[mini(24, watch.values.size() - 1)]      # a swing takes 0.4 s
			measure("knockback.metres_at_the_next_swing", "%.2f" % next_swing)
			check(next_swing < first["reach"], "a pushed enemy is in reach again when the next swing can start: %.2f m, reach %.2f m" % [next_swing, first["reach"]])
	check(far[true] > 0.5 and far[false] < 0.05, "a hit pushes the enemy %.2f m back, without knockback %.2f m" % [far[true], far[false]])


func check_reaction_and_death() -> void:
	for on: bool in [true, false]:
		var lean := Watch.new()
		await play(LAST, only("reaction_and_death" if on else ""), 2.42, func(main: Node3D, game: float, frame: int) -> void:
			if lean.sees(main, game, frame, 2):
				lean.values.append(rad_to_deg(lean.look.rotation.x)))
		var kill := {"at": -1.0, "seen": 0, "in_group": 0, "angle": 0.0, "bodies": 0, "far": 0.0}
		await play(LAST, only("reaction_and_death" if on else ""), 4.0, func(main: Node3D, game: float, _frame: int) -> void:
			if main.get("defeated") == 1 and kill["at"] < 0.0:
				kill["at"] = game
				kill["bodies"] = enemies(main).size()
			if kill["at"] >= 0.0 and game < kill["at"] + 0.85:
				for node: Node in main.get_node("Juice").get_children():
					if node is Node3D and node.name.begins_with("Look"):
						kill["seen"] += 1
						kill["angle"] = maxf(kill["angle"], rad_to_deg((node as Node3D).rotation.x))
						if node.is_in_group("enemies"):
							kill["in_group"] += 1)
		if on:
			measure("reaction.degrees", "%.0f" % lean.values.max())
			measure("death.frames_seen", kill["seen"])
			measure("death.degrees", "%.0f" % kill["angle"])
			check(lean.values[0] > 15.0 and absf(lean.values[-1]) < 2.0, "a hit enemy leans back %.0f degrees and stands again" % lean.values.max())
			check(int(kill["seen"]) > 25 and int(kill["seen"]) < 36 and float(kill["angle"]) > 88.0, "the last hit: the picture of the enemy falls over (%.0f degrees) and is gone after %d frames" % [kill["angle"], kill["seen"]])
			check(int(kill["in_group"]) == 0, "the falling picture is no enemy any more")
		else:
			check(lean.values.max() < 0.01 and int(kill["seen"]) == 0, "reaction_and_death off: no lean, and the enemy is gone in the tick of the last hit")


func check_hit_stop() -> void:
	for on: bool in [true, false]:
		var stops: Array[int] = []
		var run := {"n": 0, "pose": "", "moved": 0}
		await play(LAST, only("hit_stop" if on else ""), 12.0, func(main: Node3D, _game: float, _frame: int) -> void:
			if Engine.time_scale == 0.0:
				var pose := ""
				for node: Node in main.find_children("*", "Node3D", true, false):
					pose += str((node as Node3D).global_transform)
				if run["n"] > 1 and pose != run["pose"]:
					run["moved"] += 1
				run["pose"] = pose
				run["n"] += 1
			elif run["n"] > 0:
				stops.append(run["n"])
				run["n"] = 0)
		if on:
			measure("hit_stop.frames", stops)
			check(run["moved"] == 0, "nothing in the scene moves while the clock stands still (%d frames with a change)" % run["moved"])
			check(stops.size() >= 3 and stops.min() >= 4 and stops.max() >= 9 and stops.max() <= 11, "a hit stops the clock for %d frames, the last hit for %d" % [stops.min(), stops.max()])
		else:
			check(stops.is_empty(), "hit_stop off: the clock never stands still")


## The way of the camera after every hit, frame by frame: one small push toward the enemy that was hit, as the picture shows it, and one way back. A noise, a tilt, a second push or a
## way that moves the finished video (30 frames a second) by more than 1.7 pixels from one picture to the next fails. The six hits are three each on two enemies, one at the upper left
## and one at the lower right. "alone" has no hit stop, so there the fourth hit comes while the push of the third, the last on its enemy, still runs.
func check_camera_kick() -> void:
	for run: String in ["alone", "with everything", "at half strength", "at strength 0"]:
		var switches := {} if run == "with everything" else only("camera_kick")
		switches["kick_strength"] = {"at half strength": 0.5, "at strength 0": 0.0}.get(run, 1.0)
		var hits: Array[Dictionary] = []
		var still := {"camera": null, "place": Transform3D(), "moved": false}
		await play(LAST, switches, 5.25, func(main: Node3D, _game: float, _frame: int) -> void:
			var camera: Camera3D = main.get_node("Camera")
			if still["camera"] == null:
				still["camera"] = camera
				still["place"] = camera.transform
				var player: CharacterBody3D = main.get_node("Player")
				player.connect("hit", func(enemy: CharacterBody3D) -> void:
					var way := camera.unproject_position(enemy.position) - camera.unproject_position(player.position)
					hits.append({"last": enemy.get("health") == 0, "way": Vector2(way.x, -way.y), "from": Vector2(camera.h_offset, camera.v_offset), "path": [] as Array[Vector2]}))
			still["moved"] = still["moved"] or camera.transform != still["place"]
			if not hits.is_empty():
				hits[-1]["path"].append(Vector2(camera.h_offset, camera.v_offset)))
		var far := {true: 0.0, false: 0.0}
		var turned := 0.0          # degrees between the push and the way to the enemy in the picture
		var both_ways := 0         # frames in which the camera goes back on its way out, or out on its way back
		var frames := {true: 0, false: 0}          # until it stands still
		var at_peak := {true: 0, false: 0}
		var largest := 0.0         # between two pictures of the video, which shows every second frame
		var overtaken := 0         # hits that came while the push before still ran
		for hit: Dictionary in hits:
			var path: Array[Vector2] = hit["path"]
			var from: Vector2 = hit["from"]
			var last: bool = hit["last"]
			var lengths := path.map(func(at: Vector2) -> float: return at.length())
			var most: float = lengths.max()
			var peak := lengths.find(most)
			overtaken += int(from.length() > 0.001)
			far[last] = maxf(far[last], most)
			if most > 0.0:
				turned = maxf(turned, absf(rad_to_deg(path[peak].angle_to(hit["way"]))))
				at_peak[last] = maxi(at_peak[last], peak + 1)
			for i: int in path.size():
				var before: Vector2 = path[i - 1] if i > 0 else from
				if from.length() <= 0.001:
					largest = maxf(largest, path[i].distance_to(path[i - 2] if i > 1 else from))
				if i <= peak and path[i].distance_to(path[peak]) > before.distance_to(path[peak]) + 0.00001 or i > peak and path[i].length() > before.length() + 0.00001:
					both_ways += 1
				if path[i].length() > 0.0005 * float(switches["kick_strength"]):
					frames[last] = maxi(frames[last], i + 2)
		measure("kick.%s" % run.replace(" ", "_"), "%d hits, %.4f m at a hit, %.4f m at a last hit, farthest after %d and %d frames, still after %d and %d, largest step between two pictures at 30 a second %.4f m (%.2f pixels), %.0f degrees off the way to the enemy, %d hits during a push" % [
			hits.size(), far[false], far[true], at_peak[false], at_peak[true], frames[false], frames[true], largest, largest * PIXELS, turned, overtaken])
		measure("kick.%s.first_last_hit_in_millimetres" % run.replace(" ", "_"), " ".join(hits[2]["path"].slice(0, 42).map(func(at: Vector2) -> String: return "%.0f" % (at.length() * 1000.0))))
		check(hits.size() == 6 and not still["moved"], "camera kick %s: the camera's own place and angle never change, only its offsets" % run)
		if run == "at strength 0":
			check(far[true] == 0.0 and far[false] == 0.0, "kick_strength 0: the picture never moves")
			continue
		var strength: float = switches["kick_strength"]
		check(both_ways == 0, "camera kick %s: one way out and one way back at every hit (%d frames against it)" % [run, both_ways])
		check(turned < 10.0, "camera kick %s: it goes the way of the hit in the picture (%.0f degrees off at most)" % [run, turned])
		check(far[false] > 0.022 * strength and far[false] <= 0.026 * strength + 0.0001 and far[true] > 0.06 * strength and far[true] <= 0.07 * strength + 0.0001,
			"camera kick %s: %.4f m at a hit, %.4f m at a last hit" % [run, far[false], far[true]])
		check(largest * PIXELS <= 1.7, "camera kick %s: at most %.2f pixels from one picture of the video to the next" % [run, largest * PIXELS])
		check(at_peak[false] in range(6, 8) and at_peak[true] in range(15, 17), "camera kick %s: farthest after %d frames at a hit, after %d at a last hit, through a hit stop too" % [run, at_peak[false], at_peak[true]])
		check(frames[false] in range(20, 27) and (frames[true] in range(35, 42) or overtaken > 0), "camera kick %s: still again after %d frames at a hit, after %d at a last hit" % [run, frames[false], frames[true]])
	await check_two_kicks()
	await check_hit_during_a_kick()


## One swing can hit two enemies: a last hit and a hit in the same tick. One tween runs, and the camera goes out once and comes back. Two tweens would both set the camera: the shorter one
## ends first, and then the longer one takes the picture out again.
func check_two_kicks() -> void:
	var main: Node3D = (load("res://steps/%s/main.tscn" % LAST) as PackedScene).instantiate()
	root.add_child(main)
	await physics_frame
	await physics_frame
	var two := enemies(main).slice(0, 2)
	var camera: Camera3D = main.get_node("Camera")
	var second := camera.unproject_position((two[-1] as Node3D).position) - camera.unproject_position((main.get_node("Player") as Node3D).position)
	var path: Array[Vector2] = []
	main.get_node("Juice").call("kick", two[0], 0.07, 0.25, 0.4)
	main.get_node("Juice").call("kick", two[1], 0.026, 0.1, 0.3)
	var running := running_tweens()
	for i: int in 45:
		await physics_frame
		path.append(Vector2(camera.h_offset, camera.v_offset))
	var lengths := path.map(func(at: Vector2) -> float: return at.length())
	var largest := 0.0
	var both_ways := 0
	for i: int in range(1, path.size()):
		largest = maxf(largest, path[i].distance_to(path[i - 1]))
		if (lengths[i] - lengths[i - 1]) * (1.0 if i <= lengths.find(lengths.max()) else -1.0) < -0.00001:
			both_ways += 1
	var turned := absf(rad_to_deg(path[lengths.find(lengths.max())].angle_to(Vector2(second.x, -second.y))))
	measure("kick.two_at_once", "%d enemies, %d tween running, %.4f m at most, largest step %.4f m, %.4f m at the end, %.0f degrees off the way to the second one" % [two.size(), running, lengths.max(), largest, lengths[-1], turned])
	check(two.size() == 2 and running == 1 and lengths.max() <= 0.0261 and largest <= 0.0075 and both_ways == 0 and lengths[-1] == 0.0 and turned < 10.0, "two kicks in one tick: one tween runs, the camera goes with the second one, one way out and one way back, not farther than one push")
	main.queue_free()
	await process_frame


## The next hit can come 0.4 seconds after a last one, whose push takes 0.65 seconds: the old tween ends and one tween is left, the camera goes from where it is toward the new enemy and
## comes back to zero.
func check_hit_during_a_kick() -> void:
	var main: Node3D = (load("res://steps/%s/main.tscn" % LAST) as PackedScene).instantiate()
	var juice := main.get_node("Juice")
	var switches := only("camera_kick")
	for name: String in switches:
		juice.set(name, switches[name])
	root.add_child(main)
	await physics_frame
	await physics_frame
	var two := enemies(main).slice(0, 2)
	var camera: Camera3D = main.get_node("Camera")
	var most_tweens := 0
	var path: Array[Vector2] = []
	two[0].set("health", 0)
	juice.call("on_hit", two[0])
	for i: int in 24 + 45:
		if i == 24:
			juice.call("on_hit", two[1])
		most_tweens = maxi(most_tweens, running_tweens())
		await physics_frame
		path.append(Vector2(camera.h_offset, camera.v_offset))
	var left := running_tweens()
	var at_second := path[23]
	var lengths := path.map(func(at: Vector2) -> float: return at.length())
	var peak := 24 + 5          # a hit is farthest after 0.1 seconds, six frames
	var both_ways := 0
	for i: int in range(24, path.size()):
		if i <= peak and path[i].distance_to(path[peak]) > path[i - 1].distance_to(path[peak]) + 0.00001 or i > peak and lengths[i] > lengths[i - 1] + 0.00001:
			both_ways += 1
	measure("kick.second_hit_after_0.4_s", "%.4f m from its place at the second hit, %d tween at most, %d at the end, %d frames against the way, %.4f m at the end" % [at_second.length(), most_tweens, left, both_ways, lengths[-1]])
	check(at_second.length() > 0.01 and most_tweens == 1 and left == 0, "a hit 0.4 seconds after a last hit: the old tween ends, exactly one runs")
	check(both_ways == 0 and lengths[-1] == 0.0, "a hit 0.4 seconds after a last hit: one way out, one way back, and the camera is at zero again")
	main.queue_free()
	await process_frame


func running_tweens() -> int:
	return get_processed_tweens().filter(func(tween: Tween) -> bool: return tween.is_running()).size()


func check_squash_and_stretch() -> void:
	for on: bool in [true, false]:
		var watch := Watch.new()
		var tall := {"most": 0.0, "least": 9.0, "lunge": 0.0, "body": 0.0}
		await play(LAST, only("squash_and_stretch" if on else ""), 2.42, func(main: Node3D, game: float, frame: int) -> void:
			var player: CharacterBody3D = main.get_node("Player")
			var look: Node3D = player.get_node("Look")
			tall["most"] = maxf(tall["most"], look.scale.y)
			tall["lunge"] = maxf(tall["lunge"], look.position.length())
			if watch.sees(main, game, frame, 2):
				watch.values.append(watch.look.scale.y))
		if on:
			measure("squash.enemy_height", "%.2f" % watch.values.min())
			measure("stretch.player_height", "%.2f" % tall["most"])
			measure("stretch.lunge_metres", "%.2f" % tall["lunge"])
			check(watch.values[0] < 0.75 and watch.values.max() > 1.05 and absf(watch.values[-1] - 1.0) < 0.03, "a hit enemy is pressed to %.2f of its height, springs to %.2f and is itself again" % [watch.values.min(), watch.values.max()])
			check(tall["most"] > 1.15 and tall["lunge"] > 0.4, "the player stretches to %.2f and its picture goes %.2f m forward" % [tall["most"], tall["lunge"]])
		else:
			check(watch.values.min() > 0.999 and tall["most"] < 1.001, "squash_and_stretch off: nobody changes shape")


## The trail draws while the sword moves and never while it rests, also when a hit stop holds the swing.
func check_sword_trail() -> void:
	for on: bool in [true, false]:
		var switches := only("sword_trail" if on else "")
		switches["hit_stop"] = true
		var seen := {"slash": 0, "rest": 0, "missing": 0, "stop": 0}
		await play(LAST, switches, 6.0, func(main: Node3D, _game: float, _frame: int) -> void:
			var trail: Trail3D = main.get_node("Player/Look/Arm/Trail")
			var since: float = main.get_node("Player").get("since_swing")
			if trail.emitting:
				seen["slash" if since < 0.21 else "rest"] += 1          # the sword arrives at 0.2; one tick after that the player can turn
				seen["stop"] += int(Engine.time_scale == 0.0)
			elif since > 0.01 and since < 0.16:
				seen["missing"] += 1)
		if on:
			measure("sword_trail.frames", seen)
			check(seen["slash"] > 60 and seen["rest"] == 0 and seen["missing"] == 0 and seen["stop"] > 10, "the trail draws in every swing, through a hit stop too, and never while the sword rests (%s)" % seen)
		else:
			check(seen["slash"] + seen["rest"] == 0, "sword_trail off: no trail")


func check_sparks() -> void:
	for on: bool in [true, false]:
		var seen := {"most": 0, "left": 0, "at": Vector3.ZERO}
		await play(LAST, only("sparks" if on else ""), 4.4, func(main: Node3D, _game: float, _frame: int) -> void:
			var bursts := main.get_node("Juice").find_children("*", "GPUParticles3D", false, false)
			seen["most"] = maxi(seen["most"], bursts.size())
			seen["left"] = bursts.size())
		check((int(seen["most"]) > 0) == on, "sparks %s: %d bursts at once at most" % ["on" if on else "off", seen["most"]])
		if on:
			measure("sparks.bursts_at_once", seen["most"])


func check_sound() -> void:
	for on: bool in [true, false]:
		var heard := {"Swing": {}, "Hit": {}, "LastHit": {}}
		await play(LAST, only("sound" if on else ""), 12.0, func(main: Node3D, _game: float, _frame: int) -> void:
			for name: String in heard:
				var player: AudioStreamPlayer = main.get_node("Juice/" + name)
				if player.playing:
					heard[name][snappedf(player.pitch_scale, 0.0001)] = true)
		for name: String in heard:
			var pitches: Array = heard[name].keys()
			if on:
				check(pitches.size() >= 3 and pitches.min() >= 0.9 and pitches.max() <= 1.1, "%s plays with %d different pitches from %.2f to %.2f" % [name, pitches.size(), pitches.min(), pitches.max()])
			else:
				check(pitches.is_empty(), "sound off: %s never plays" % name)


## The swing is heard before the hit: its loudest 20 ms are over when the sword hits, at every pitch, and it stays clearly quieter than both hits.
func check_swing_sounds_before_hit() -> void:
	var main: Node = (load("res://steps/%s/main.tscn" % LAST) as PackedScene).instantiate()
	var hit_at: float = (load("res://steps/%s/player.gd" % LAST) as GDScript).get_script_constant_map()["HIT_AT"]
	for pitch: float in [0.9, 1.0, 1.1]:
		var swing := loudest(main.get_node("Juice/Swing"), pitch, 0.02)
		measure("sound.swing_loudest_20_ms", "pitch %.1f: %.3f to %.3f s, the hit at %.3f s" % [pitch, swing["from"], swing["to"], hit_at])
		check(swing["to"] <= hit_at, "pitch %.1f: the loudest 20 ms of the swing end at %.3f s, before the hit at %.3f s" % [pitch, swing["to"], hit_at])
	var level: float = loudest(main.get_node("Juice/Swing"), 1.0, 0.1)["level"]
	for name: String in ["Hit", "LastHit"]:
		var louder: float = loudest(main.get_node("Juice/" + name), 1.0, 0.1)["level"] - level
		measure("sound.%s_over_swing" % name, "%.1f dB" % louder)
		check(louder >= 6.0, "%s is %.1f dB louder than the swing, 6 dB at least" % [name, louder])
	main.free()


## Plays a player's sound without a speaker, at 48000 frames a second, and finds its loudest window of some seconds: from, to, and the level in LUFS
## (K-weighting of ITU-R BS.1770, the volume of the player included), as tools/sound_levels.py measures it.
func loudest(player: AudioStreamPlayer, pitch: float, seconds: float) -> Dictionary:
	const RATE := 48000
	var playback := player.stream.instantiate_playback()
	playback.start()
	var heard := playback.mix_audio(pitch * RATE / AudioServer.get_mix_rate(), RATE)
	var gain := db_to_linear(player.volume_db)
	var sums := PackedFloat64Array([0.0])      # the energy up to every frame
	var shelf := [Vector2.ZERO, Vector2.ZERO]
	var high_pass := [Vector2.ZERO, Vector2.ZERO]
	for frame: Vector2 in heard:
		var bright := biquad(frame * gain, shelf, [1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585])
		sums.append(sums[-1] + biquad(bright, high_pass, [1.0, -2.0, 1.0, -1.99004745483398, 0.99007225036621]).length_squared())
	var width := int(seconds * RATE)
	var best := 0
	for i: int in sums.size() - width:
		if sums[i + width] - sums[i] > sums[best + width] - sums[best]:
			best = i
	return {"from": float(best) / RATE, "to": float(best + width) / RATE, "level": -0.691 + 10.0 * log((sums[best + width] - sums[best]) / width) / log(10.0)}


func biquad(x: Vector2, state: Array, c: Array) -> Vector2:
	var y: Vector2 = c[0] * x + state[0]
	state[0] = c[1] * x - c[3] * y + state[1]
	state[1] = c[2] * x - c[4] * y
	return y


## J: everything off and on again while the fight goes on, and nothing of an effect stays behind.
func check_master_switch() -> void:
	var state := {"after": 0, "children": -1}
	var r := await play(LAST, {}, Fight.SECONDS, func(main: Node3D, game: float, _frame: int) -> void:
		var juice := main.get_node("Juice")
		if state["children"] < 0:
			state["children"] = juice.get_child_count()
		if game > 6.0 and game < 6.0 + 1.5 * TICK and juice.get("juice_on"):
			press_juice()
		if game > 12.0 and game < 12.0 + 1.5 * TICK and not juice.get("juice_on"):
			press_juice()
		if game > 7.5 and game < 11.9:
			var camera: Camera3D = main.get_node("Camera")
			if (main.get_node("Player/Look/Arm/Trail") as Trail3D).emitting or juice.get_child_count() > state["children"] or Vector2(camera.h_offset, camera.v_offset).length() > 0.0001 or Engine.time_scale == 0.0:
				state["after"] += 1)
	var plain := await play(STEPS[0])
	check(state["after"] == 0, "J off: no picture, no trail, no spark, no camera kick and no stop is left")
	check(r["log"] == plain["log"], "J off and on in the middle of the fight: the same hits%s" % difference(plain["log"], r["log"]))


func press_juice() -> void:
	var event := InputEventAction.new()
	event.action = "juice"
	event.pressed = true
	Input.parse_input_event(event)

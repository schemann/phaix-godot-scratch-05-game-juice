extends RefCounted
## How close the capsules of the fight come to each other: every drawn body (player, enemies, the falling pictures under Juice) with the scale, lean and lunge it is drawn with;
## how close the sword comes in the picture to an enemy it does not hit; and how much room a falling enemy has to the edge of the picture, the camera kick included.
## tests/run_tests.gd checks the smallest values of the whole fight, tools/find_fight.gd refuses keys that break them.

const LEAST_FLOOR := 0.35       ## Metres between two bodies: there is always floor to see between them.
const LEAST_PICTURE := 0.15     ## The same in the picture, in metres at the player, seen by the game's own camera: no body covers another one.

const LEAST_SWORD := 0.08       ## Nine pixels of floor at 1080p between the sword and an enemy behind or beside the player, and every enemy while the sword rests: a touch would look like a hit that does nothing.
const GUARD := Vector3(0.0, 0.0, -0.77)     ## The sword in the hand, under Look/Arm: from its guard to its point, a line with half the width of the blade around it (sword.tscn, tools/make_steps.py).
const POINT := Vector3(0.0, 0.0, -1.95)     ## The blade is 0.14 m wide to each side of this line and tapers to its tip at 2.09 m.
const LEAST_EDGE := 0.0         ## A falling enemy to the edge of the picture: all of it is seen.

var least_floor := 99.0
var least_picture := 99.0
var floor_at := ""              ## "game second: which two"
var picture_at := ""
var least_sword := 99.0
var sword_at := ""
var least_edge := 99.0
var edge_at := ""


func look(main: Node3D, game: float) -> void:
	var camera: Camera3D = main.get_node("Camera")
	var view := camera.global_transform.affine_inverse()
	var focal := (camera.position.y - 0.6) / camera.global_basis.z.y      # to the middle of the picture, at the height the camera looks at
	var seen_view := camera.get_camera_transform().affine_inverse()      # with the offsets of the camera kick
	var tall := tan(deg_to_rad(camera.fov) / 2.0) * focal
	var bodies: Array[Dictionary] = []
	for mesh: Node in main.find_children("Body", "MeshInstance3D", true, false):
		var at := (mesh as MeshInstance3D).global_transform
		var a := at * Vector3(0.0, -0.5, 0.0)
		var b := at * Vector3(0.0, 0.5, 0.0)
		var va := view * a
		var vb := view * b
		var wide := 0.5 * maxf(at.basis.x.length(), at.basis.z.length())
		var who := "player" if (main.get_node("Player") as Node).is_ancestor_of(mesh) else "falling" if main.has_node("Juice") and main.get_node("Juice").is_ancestor_of(mesh) else "enemy"
		bodies.append({"who": who, "a": a, "b": b, "wide": wide, "pa": Vector2(va.x, va.y) * focal / -va.z, "pb": Vector2(vb.x, vb.y) * focal / -vb.z, "seen": wide * focal / -(va.z + vb.z) * 2.0})
		if who == "falling":
			for end: Vector3 in [seen_view * a, seen_view * b]:
				var room := minf(tall * 16.0 / 9.0 - absf(end.x) * focal / -end.z, tall - absf(end.y) * focal / -end.z) - wide * focal / -end.z
				if room < least_edge:
					least_edge = room
					edge_at = "%.2f s" % game
	look_at_sword(main, game, view, focal, bodies)
	for i: int in bodies.size():
		for j: int in range(i + 1, bodies.size()):
			var x := bodies[i]
			var y := bodies[j]
			var near := Geometry3D.get_closest_points_between_segments(x.a, x.b, y.a, y.b)
			var gap: float = near[0].distance_to(near[1]) - x.wide - y.wide
			if gap < least_floor:
				least_floor = gap
				floor_at = "%.2f s: %s and %s" % [game, x.who, y.who]
			var seen := Geometry2D.get_closest_points_between_segments(x.pa, x.pb, y.pa, y.pb)
			var crossed: bool = Geometry2D.segment_intersects_segment(x.pa, x.pb, y.pa, y.pb) != null
			var apart: float = (0.0 if crossed else seen[0].distance_to(seen[1])) - x.seen - y.seen
			if apart < least_picture:
				least_picture = apart
				picture_at = "%.2f s: %s and %s" % [game, x.who, y.who]


func look_at_sword(main: Node3D, game: float, view: Transform3D, focal: float, bodies: Array[Dictionary]) -> void:
	var player: Node3D = main.get_node("Player")
	var arm: Node3D = player.get_node("Look/Arm")
	var from := view * (arm.global_transform * GUARD)
	var to := view * (arm.global_transform * POINT)
	var pa := Vector2(from.x, from.y) * focal / -from.z
	var pb := Vector2(to.x, to.y) * focal / -to.z
	var rests: bool = player.get("since_swing") > 0.21
	var front: Vector3 = -(player.get("look") as Node3D).global_basis.z.normalized()
	for body: Dictionary in bodies:
		if body.who != "enemy" or not rests and player.position.direction_to(Vector3(body.a.x, 0.0, body.a.z)).dot(front) > 0.3:
			continue
		var near := Geometry2D.get_closest_points_between_segments(pa, pb, body.pa, body.pb)
		var apart: float = (0.0 if Geometry2D.segment_intersects_segment(pa, pb, body.pa, body.pb) != null else near[0].distance_to(near[1])) - 0.14 - body.seen
		if apart < least_sword:
			least_sword = apart
			sword_at = "%.2f s" % game


func fine() -> bool:
	return least_floor >= LEAST_FLOOR and least_picture >= LEAST_PICTURE and least_sword >= LEAST_SWORD and least_edge >= LEAST_EDGE


func text() -> String:
	return "%.2f m of floor at least (%s), %.2f m in the picture (%s), the sword %.2f m from an enemy it does not hit (%s), %s" % [least_floor, floor_at, least_picture, picture_at,
		least_sword, sword_at, "no fall" if edge_at == "" else "a fall %.2f m from the edge of the picture (%s)" % [least_edge, edge_at]]

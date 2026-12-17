extends "res://game/farm_target.gd"

const Art = preload("res://game/art.gd")
enum Kind { TREE, ORCHARD }
const WOOD_YIELD := 3

var kind: Kind
var save_key: String
var title: String
var hits := 0
var ready_day := 0
var intact := Node3D.new()
var stump: Node3D
var trunk_mesh: MeshInstance3D
var bark: TriangleMesh
var fruit: Array[Node3D] = []
var picked := 0
var motion: Tween
var picking_grid: AStarGrid2D

func setup(type: Kind, key: String, label: String, art: Art) -> void:
	kind = type
	save_key = key
	title = label
	add_child(intact)
	if kind == Kind.TREE:
		stump = art.make("tree_stump")
		add_child(stump)
	stand_distance = .98
	_sync_model()

func add_model(model: Node3D, trunk: bool) -> void:
	intact.add_child(model)
	if kind == Kind.TREE and trunk:
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		var lowest := INF
		for part: MeshInstance3D in parts:
			var box := part.global_transform * part.get_aabb()
			if box.position.y < lowest:
				trunk_mesh = part
				lowest = box.position.y
		if trunk_mesh != null:
			bark = trunk_mesh.mesh.generate_triangle_mesh()
	elif kind == Kind.ORCHARD and not trunk:
		for node in model.find_children("Fruit*", "MeshInstance3D", true, false):
			fruit.append(node)
		fruit.sort_custom(func(a: Node3D, b: Node3D): return str(a.name) < str(b.name))
		_sync_model()

func contact_on_bark(from: Vector3) -> Vector3:
	var center := Vector3(global_position.x, from.y, global_position.z)
	if bark != null:
		var hit := bark.intersect_segment(trunk_mesh.to_local(from), trunk_mesh.to_local(center))
		if not hit.is_empty():
			return trunk_mesh.to_global(hit.position)
	return center + (from - center).normalized() * .23

func has_picking_space(point: Vector2, margin: float = 0.0) -> bool:
	var trunk := ground_point()
	for apple in fruit:
		var tip := Vector2(apple.global_position.x,apple.global_position.z)
		# The outer section of each spur hangs at straw-hat height, even
		# after its fruit has been picked. The canopy above it is walkable.
		var start := trunk.lerp(tip,.82)
		var wood := Geometry2D.get_closest_point_to_segment(point,start,tip)
		if point.distance_to(wood) < .39 + margin: return false
		if point.distance_to(tip) < .49 + margin: return false
	return true

func remaining() -> int:
	var count := 0
	for i in fruit.size():
		if has_apple(i):
			count += 1
	return count

func has_apple(i: int) -> bool:
	return i >= 0 and i < fruit.size() and (picked & (1 << i)) == 0

func choose_apple(worker: Vector3, camera: Camera3D = null, pixel := Vector2.INF) -> int:
	var closest := -1
	var best := INF
	var on_screen := -1
	var best_pixels := INF
	for i in fruit.size():
		if not has_apple(i): continue
		var pos := fruit[i].global_position
		var d := pos.distance_squared_to(worker)
		if d < best:
			best = d
			closest = i
		if camera != null and pixel.is_finite():
			var gap := camera.unproject_position(pos).distance_to(pixel)
			var radius := camera.unproject_position(pos + camera.global_basis.x * .24).distance_to(camera.unproject_position(pos))
			if gap <= radius and gap < best_pixels:
				best_pixels = gap
				on_screen = i
	return on_screen if on_screen >= 0 else closest

func pick_apple(i: int, day: int) -> Node3D:
	if not has_apple(i): return null
	var apple := fruit[i].duplicate() as Node3D
	picked |= 1 << i
	ready_day = day + 1
	_sync_model()
	return apple

func available() -> bool:
	return remaining() > 0 if kind == Kind.ORCHARD else ready_day == 0

func hint(day: int) -> String:
	if kind == Kind.ORCHARD:
		var count := remaining()
		return "苹果树 · 还可以摘 %d 个苹果" % count if count > 0 else "今天的苹果摘完了 · 明早再来"
	if ready_day > day:
		var wait := ready_day - day
		return "树桩 · 明天长出新树" if wait == 1 else "树桩 · 再过 %d 天长出新树" % wait
	return "%s · 再砍 %d 下" % [title, 3 - hits] if hits > 0 else "%s · 挥斧砍树" % title

func strike(day: int, worker: Vector3, impact: Vector3) -> bool:
	if kind != Kind.TREE or ready_day > 0: return false
	hits += 1
	var finished := hits == 3
	var away := -to_local(worker)
	away.y = 0
	var axis := Vector3.UP.cross(away.normalized()).normalized()
	if motion: motion.kill()
	intact.rotation = Vector3.ZERO
	motion = create_tween()
	_burst(to_local(impact), Color("#E9B56F"), Vector3(.078,.028,.036), 8)
	if finished:
		hits = 0
		ready_day = day + 2
		stump.show()
		_burst(Vector3.UP * 1.88, Color("#F7B8CD") if title == "樱花树" else Color("#9EBF60"), Vector3(.12,.034,.082), 15)
		motion.tween_property(intact, "quaternion", Quaternion(axis, 1.34), .52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		motion.tween_property(intact, "scale", Vector3.ONE * .02, .18)
		motion.tween_callback(intact.hide)
		_set_pick_volumes()
	else:
		motion.tween_property(intact, "quaternion", Quaternion(axis, .047), .09)
		motion.tween_property(intact, "quaternion", Quaternion(axis, -.016), .13)
		motion.tween_property(intact, "quaternion", Quaternion.IDENTITY, .14)
	return finished

func advance_day(day: int) -> void:
	if ready_day > 0 and day >= ready_day:
		ready_day = 0
		picked = 0
		_sync_model()

func save_state() -> Dictionary:
	if kind == Kind.ORCHARD: return {"picked":picked, "ready_day":ready_day}
	return {"hits":hits, "ready_day":ready_day}

func restore(state: Dictionary, day: int) -> void:
	ready_day = maxi(0, int(state.get("ready_day", 0)))
	if kind == Kind.ORCHARD:
		picked = int(state.get("picked", 0)) & ((1 << fruit.size()) - 1)
		if picked == 0: ready_day = 0
	else:
		hits = 0 if ready_day > 0 else clampi(int(state.get("hits", 0)), 0, 2)
	advance_day(day)
	_sync_model()

func _sync_model() -> void:
	if motion: motion.kill()
	intact.transform = Transform3D.IDENTITY
	if kind == Kind.ORCHARD:
		for i in fruit.size():
			fruit[i].visible = has_apple(i)
	else:
		intact.visible = ready_day == 0
		stump.visible = not intact.visible
	_set_pick_volumes()

func _set_pick_volumes() -> void:
	pick_volumes.clear()
	if kind == Kind.TREE and ready_day > 0:
		add_pick_volume(Vector3(0,.15,0), Vector3(.46,.22,.42))
		return
	add_pick_volume(Vector3(0,1.06,0), Vector3(.43,1.16,.43))
	var width := 1.75 if title == "樱花树" else 1.56
	add_pick_volume(Vector3(0,2.52,0), Vector3(width,.98,1.40))
	for i in fruit.size():
		if has_apple(i):
			add_pick_volume(to_local(fruit[i].global_position), Vector3.ONE * .25)

func _burst(at: Vector3, tint: Color, chip_size: Vector3, count: int) -> void:
	var chip := BoxMesh.new()
	chip.size = chip_size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	chip.material = material
	var flakes := CPUParticles3D.new()
	flakes.emitting = false
	flakes.mesh = chip
	flakes.one_shot = true
	flakes.amount = count
	flakes.lifetime = .58
	flakes.explosiveness = .96
	flakes.direction = Vector3.UP
	flakes.spread = 76.0
	flakes.initial_velocity_min = 1.15
	flakes.initial_velocity_max = 2.65
	flakes.angular_velocity_max = 300
	flakes.scale_amount_min = .56
	flakes.scale_amount_max = 1.25
	flakes.gravity = Vector3.DOWN * 6.0
	add_child(flakes)
	flakes.position = at
	flakes.finished.connect(flakes.queue_free)
	flakes.emitting = true

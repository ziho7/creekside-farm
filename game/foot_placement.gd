extends RefCounted

const WalkSurface = preload("res://game/walk_surface.gd")

class Leg:
	var thigh: int
	var shin: int
	var foot: int
	var rigid_boot: MeshInstance3D
	var sole := PackedVector3Array()
	var hull := ConvexPolygonShape3D.new()
	var height := 0.0
	var clearance := 0.0

var skeleton: Skeleton3D
var legs: Array[Leg] = []
var unadjusted: Dictionary[int, Quaternion] = {}
var initialized := false

func bind(rig: Skeleton3D) -> void:
	skeleton = rig
	if rig == null:
		return
	for suffix in [".L", ".R"]:
		var leg := Leg.new()
		leg.thigh = rig.find_bone("Thigh" + suffix)
		leg.shin = rig.find_bone("Shin" + suffix)
		leg.foot = rig.find_bone("Foot" + suffix)
		if leg.thigh < 0 or leg.shin < 0 or leg.foot < 0:
			legs.clear()
			return
		var rest := rig.get_bone_global_rest(leg.foot)
		# Outline of the boot in the bind pose, from the heel around the wide toe.
		var boot_scale := rest.origin.y / 0.094
		var outline := [Vector2(-.049,-.073), Vector2(.043,-.073), Vector2(.065,-.038),
			Vector2(.084,.045), Vector2(.085,.106), Vector2(.068,.140), Vector2(.042,.155),
			Vector2(-.016,.155), Vector2(-.051,.112), Vector2(-.071,.019), Vector2(-.070,-.029)]
		var mirror := -1.0 if suffix == ".R" else 1.0
		for edge: Vector2 in outline:
			var sole_point := rest.origin + Vector3(edge.x * mirror, -0.094, edge.y) * boot_scale
			leg.sole.append(rest.affine_inverse() * sole_point)
		_build_hull(leg, rest.basis.inverse() * Vector3.UP * 0.023 * boot_scale, rig.global_basis.y.length())
		legs.append(leg)

func bind_rigid(left: MeshInstance3D, right: MeshInstance3D) -> void:
	if not legs.is_empty() or left == null or right == null: return
	for boot in [left, right]:
		var leg := Leg.new()
		leg.rigid_boot = boot
		var box := leg.rigid_boot.get_aabb()
		var mid := box.get_center()
		for edge: Vector2 in [Vector2(-.35,-.5), Vector2(.35,-.5), Vector2(.5,-.33), Vector2(.5,.33),
				Vector2(.34,.5), Vector2(-.34,.5), Vector2(-.5,.33), Vector2(-.5,-.33)]:
			leg.sole.append(Vector3(mid.x + box.size.x * edge.x, box.position.y, mid.z + box.size.z * edge.y))
		_build_hull(leg, Vector3.UP * 0.025, leg.rigid_boot.global_basis.y.length())
		legs.append(leg)

func _build_hull(leg: Leg, thickness: Vector3, scale: float) -> void:
	var points := PackedVector3Array()
	for v in leg.sole:
		points.append(v * scale)
		points.append((v + thickness) * scale)
	leg.hull.margin = 0.001
	leg.hull.points = points

func restore_pose() -> void:
	for index in unadjusted:
		skeleton.set_bone_pose_rotation(index, unadjusted[index])
	unadjusted.clear()

func place(farmer: Node3D, ground: WalkSurface, delta: float) -> void:
	if legs.is_empty():
		farmer.position.y = ground.height_at(farmer.position)
		return
	var weight_sum := 0.0
	var height_sum := 0.0
	var highest := 0.0
	for leg in legs:
		var boot := leg.rigid_boot.global_transform if leg.rigid_boot != null else skeleton.global_transform * skeleton.get_bone_global_pose(leg.foot)
		var lowest := INF
		for local_point in leg.sole:
			lowest = minf(lowest, (boot * local_point).y - farmer.position.y)
		leg.clearance = maxf(0.0, lowest)
		leg.height = ground.support_for(leg.hull, boot, farmer.position.y, lowest) + 0.002
		var weight := 1.0 / (0.012 + leg.clearance)
		height_sum += leg.height * weight
		weight_sum += weight
		highest = maxf(highest, leg.height)
	if legs[0].rigid_boot != null:
		farmer.position.y = highest
		return
	var target := height_sum / weight_sum
	var hip_height := move_toward(farmer.position.y, target, 1.8 * delta) if initialized else target
	farmer.position.y = maxf(hip_height, highest - 0.14)
	initialized = true
	for leg in legs:
		var lift := leg.height - farmer.position.y
		if absf(lift) > 0.001:
			_place_ankle(leg, skeleton.global_basis.inverse() * (Vector3.UP * lift))

func _place_ankle(leg: Leg, offset: Vector3) -> void:
	var hip := skeleton.get_bone_global_pose(leg.thigh)
	var knee := skeleton.get_bone_global_pose(leg.shin)
	var ankle := skeleton.get_bone_global_pose(leg.foot)
	var upper := knee.origin - hip.origin
	var lower := ankle.origin - knee.origin
	var goal := ankle.origin + offset - hip.origin
	var a := upper.length()
	var b := lower.length()
	# At the edge of a step the low foot may run out of reach. Keep its
	# horizontal position so extending the knee cannot pull it into the rim.
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var lateral := goal.slide(up)
	var vertical_reach := sqrt(maxf(0.0, (a + b - 0.0001) ** 2 - lateral.length_squared()))
	goal = lateral + up * clampf(goal.dot(up), -vertical_reach, vertical_reach)
	var direction := goal.normalized()
	var distance := clampf(goal.length(), absf(a - b) + 0.0001, a + b - 0.0001)
	var along := (a*a + distance*distance - b*b) / (2.0 * distance)
	var bend := upper.slide((ankle.origin - hip.origin).normalized()).slide(direction)
	if bend.length_squared() < 0.000001: bend = Vector3.BACK.slide(direction)
	var new_upper := direction * along + bend.normalized() * sqrt(maxf(0.0, a*a - along*along))
	var new_lower := direction * distance - new_upper
	var upper_rot := Quaternion(upper.normalized(), new_upper.normalized()) * hip.basis.get_rotation_quaternion()
	var lower_rot := Quaternion(lower.normalized(), new_lower.normalized()) * knee.basis.get_rotation_quaternion()
	var pelvis := skeleton.get_bone_global_pose(skeleton.get_bone_parent(leg.thigh)).basis.get_rotation_quaternion()
	_rotate(leg.thigh, pelvis.inverse() * upper_rot)
	_rotate(leg.shin, upper_rot.inverse() * lower_rot)
	_rotate(leg.foot, lower_rot.inverse() * ankle.basis.get_rotation_quaternion())

func _rotate(index: int, rotation: Quaternion) -> void:
	unadjusted[index] = skeleton.get_bone_pose_rotation(index)
	skeleton.set_bone_pose_rotation(index, rotation.normalized())

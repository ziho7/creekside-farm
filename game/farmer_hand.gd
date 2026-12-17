extends RefCounted

# Measured on the right hand in the shipped Tripo rig's bind pose.
const REST_POLE := Vector3(-.66,-.67,-.38)
const HANDLE_CENTER := Vector3(-.221022,.374157,-.006832)
const THUMB_AXIS := Vector3(.019803,.138621,.990148)
const PALM_NORMAL := Vector3(.984188,-.177052,.005103)
const OPEN_FINGERS := Vector3(-.176015,-.974391,.139935)

var rig: Skeleton3D
var skin: MeshInstance3D
var shoulder := -1
var elbow := -1
var wrist := -1
var shape := -1
var wrist_rest: Transform3D
var socket: Vector3
var surface := PackedVector3Array()
var grip_weight := 0.0

func bind(model: Node3D, skeleton: Skeleton3D) -> void:
	if skeleton == null: return
	rig = skeleton
	shoulder = rig.find_bone("UpperArm.R")
	elbow = rig.find_bone("Forearm.R")
	wrist = rig.find_bone("RightHand")
	if mini(shoulder,mini(elbow,wrist)) < 0: return
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var index := part.find_blend_shape_by_name("HandleGrip")
		if index < 0 or part.skin == null: continue
		skin = part
		shape = index
		break
	if skin == null: return
	wrist_rest = rig.get_bone_global_rest(wrist)
	socket = wrist_rest.affine_inverse() * HANDLE_CENTER
	var hand_bind := -1
	for i in skin.skin.get_bind_count():
		if skin.skin.get_bind_name(i) == &"RightHand" or skin.skin.get_bind_bone(i) == wrist:
			hand_bind = i
			break
	var to_wrist := wrist_rest.affine_inverse() * rig.global_transform.affine_inverse() * skin.global_transform
	var unique: Dictionary[Vector3,bool] = {}
	for s in skin.mesh.get_surface_count():
		var arrays := skin.mesh.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		if bones.is_empty(): continue
		var stride := bones.size() / vertices.size()
		for i in vertices.size():
			for j in stride:
				if bones[i*stride+j] == hand_bind and weights[i*stride+j] > .86:
					unique[to_wrist*vertices[i]] = true
					break
	surface = PackedVector3Array(unique.keys())

func ready() -> bool:
	return shape >= 0 and not surface.is_empty()

func update_fingers(closed: bool, delta: float) -> void:
	if not ready(): return
	grip_weight = move_toward(grip_weight,1.0 if closed else 0.0,delta*9.5)
	skin.set_blend_shape_value(shape,grip_weight)

func grip_world() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(wrist)*socket)

func _hold_orientation(axis: Vector3, farmer: Node3D) -> Basis:
	var forearm := rig.get_bone_global_pose(wrist).origin-rig.get_bone_global_pose(elbow).origin
	var fingers := forearm.normalized().slide(axis)
	var fallback := (rig.global_basis.inverse()*farmer.global_basis*Vector3(.96,-.08,.25)).slide(axis).normalized().cross(axis)
	if fingers.length_squared() < .0001: fingers = fallback
	var inside := axis.cross(fingers.normalized()).normalized()
	var reference := Basis(PALM_NORMAL,THUMB_AXIS,OPEN_FINGERS)
	return Basis(inside,axis,inside.cross(axis))*reference.transposed()*wrist_rest.basis

func carried_grip(shaft_world: Vector3, farmer: Node3D) -> Vector3:
	var axis := (rig.global_basis.inverse()*shaft_world).normalized()
	return rig.to_global(rig.get_bone_global_pose(wrist).origin+_hold_orientation(axis,farmer)*socket)

func hold(shaft_world: Vector3, farmer: Node3D, grip_target: Vector3, saved: Dictionary[int,Quaternion], pole: Vector3 = REST_POLE) -> void:
	if not ready(): return
	var axis := (rig.global_basis.inverse()*shaft_world).normalized()
	var orientation := _hold_orientation(axis,farmer)
	if grip_target.is_finite():
		var target := rig.to_local(grip_target)
		var upper := rig.get_bone_global_pose(shoulder).origin
		var lower := rig.get_bone_global_pose(elbow).origin
		var upper_length := upper.distance_to(lower)
		var lower_length := lower.distance_to(rig.get_bone_global_pose(wrist).origin)
		# The blade fixes the shaft but leaves one free rotation. Choose the
		# grip that lets the knuckles continue the actual forearm at this point.
		var neutral := orientation
		var costs := PackedFloat32Array()
		var best := 0
		var fingers_in_bone := wrist_rest.basis.inverse()*OPEN_FINGERS
		for i in 32:
			var turn := i*TAU/32
			var candidate := Basis(axis,turn)*neutral
			var reach := target-candidate*socket-upper
			var first := _elbow_offset(reach,upper_length,lower_length,pole)
			var fore := (reach.limit_length(upper_length+lower_length-.0001)-first).normalized()
			var digits := (candidate*fingers_in_bone).normalized()
			var penalty := (1.0-fore.dot(digits)) + .055*(1.0-cos(turn))
			costs.append(penalty)
			if penalty < costs[best]: best = i
		var before := costs[posmod(best-1,32)]
		var after := costs[(best+1)%32]
		var fraction := clampf(.5*(before-after)/maxf(.000001,before+after-2*costs[best]),-.5,.5)
		orientation = Basis(axis,(best+fraction)*TAU/32)*neutral
		_place_wrist(target-orientation*socket,orientation,saved,pole)
	_share_forearm_twist(orientation,saved)
	_rotate_wrist(orientation,saved)

func _share_forearm_twist(orientation: Basis, saved: Dictionary[int,Quaternion]) -> void:
	var fore := rig.get_bone_global_pose(elbow)
	var axis := (rig.get_bone_global_pose(wrist).origin-fore.origin).normalized()
	var lower_q := fore.basis.get_rotation_quaternion()
	var resting := lower_q*rig.get_bone_rest(wrist).basis.get_rotation_quaternion()
	var delta := orientation.get_rotation_quaternion()*resting.inverse()
	if delta.w < 0: delta = -delta
	var turn := clampf(2.0*atan2(Vector3(delta.x,delta.y,delta.z).dot(axis),delta.w),-1.65,1.65)
	if not saved.has(elbow): saved[elbow] = rig.get_bone_pose_rotation(elbow)
	var upper_q := rig.get_bone_global_pose(shoulder).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(elbow,(upper_q.inverse()*Quaternion(axis,turn*.62)*lower_q).normalized())

func stroke(at: Vector3, outward: Vector3, forward: Vector3, weight: float, saved: Dictionary[int,Quaternion]) -> void:
	if not ready() or weight <= 0.0: return
	var normal := (rig.global_basis.inverse()*outward).normalized()
	var joint := rig.get_bone_global_pose(wrist)
	var aim := (rig.to_local(at)-rig.get_bone_global_pose(shoulder).origin).normalized()
	var tangent := (aim*.63 + (rig.global_basis.inverse()*forward).normalized()*.55).slide(normal).normalized()
	if tangent.is_zero_approx(): return
	var facing := -normal
	var reference := Basis(PALM_NORMAL,OPEN_FINGERS,PALM_NORMAL.cross(OPEN_FINGERS))
	var aligned := Basis(facing,tangent,facing.cross(tangent))*reference.transposed()*wrist_rest.basis
	var orientation := joint.basis.orthonormalized().slerp(aligned.orthonormalized(),weight)
	# Use the closest skin vertex of the open hand. The fingertips and thumb
	# stay on the outside of the fur's tangent plane as the wrist turns.
	var local_normal := orientation.transposed()*normal
	var pad := surface[0]
	for p in surface:
		if local_normal.dot(p) < local_normal.dot(pad): pad = p
	var contact := rig.to_local(at+outward*.004)
	var goal := joint.origin.lerp(contact-orientation*pad,weight)
	var gap := (goal + orientation*pad - contact).dot(normal)
	if gap < 0.0: goal -= normal*gap
	_place_wrist(goal,orientation,saved)

func _rotate_wrist(orientation: Basis, saved: Dictionary[int,Quaternion]) -> void:
	var parent := rig.get_bone_global_pose(elbow).basis.orthonormalized().get_rotation_quaternion()
	if not saved.has(wrist): saved[wrist] = rig.get_bone_pose_rotation(wrist)
	rig.set_bone_pose_rotation(wrist,(parent.inverse()*orientation.orthonormalized().get_rotation_quaternion()).normalized())

func _place_wrist(goal: Vector3, orientation: Basis, saved: Dictionary[int,Quaternion], pole: Vector3 = REST_POLE) -> void:
	var upper := rig.get_bone_global_pose(shoulder)
	var lower := rig.get_bone_global_pose(elbow)
	var a := lower.origin-upper.origin
	var b := rig.get_bone_global_pose(wrist).origin-lower.origin
	var reach := goal-upper.origin
	var clipped := reach.normalized()*clampf(reach.length(),absf(a.length()-b.length())+.0001,a.length()+b.length()-.0001)
	var first := _elbow_offset(reach,a.length(),b.length(),pole)
	var second := clipped-first
	var upper_q := Quaternion(a.normalized(),first.normalized())*upper.basis.get_rotation_quaternion()
	var lower_q := Quaternion(b.normalized(),second.normalized())*lower.basis.get_rotation_quaternion()
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(shoulder)).basis.get_rotation_quaternion()
	if not saved.has(shoulder): saved[shoulder] = rig.get_bone_pose_rotation(shoulder)
	if not saved.has(elbow): saved[elbow] = rig.get_bone_pose_rotation(elbow)
	rig.set_bone_pose_rotation(shoulder,(parent.inverse()*upper_q).normalized())
	rig.set_bone_pose_rotation(elbow,(upper_q.inverse()*lower_q).normalized())
	_rotate_wrist(orientation,saved)

func _elbow_offset(reach: Vector3, a: float, b: float, preferred_pole: Vector3) -> Vector3:
	var line := reach.normalized()
	var distance := clampf(reach.length(),absf(a-b)+.0001,a+b-.0001)
	var along := (a*a-b*b+distance*distance)/(2*distance)
	var pole := preferred_pole.slide(line)
	if pole.length_squared() < .001: pole = Vector3.LEFT.slide(line)
	return line*along + pole.normalized()*sqrt(maxf(0.0,a*a-along*along))

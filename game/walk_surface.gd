extends StaticBody3D

const GROUND_LAYER := 1 << 7
const SOIL_TOP := 0.104

var triangles := PackedVector3Array()
var soil_shape := BoxShape3D.new()
var plots: Array[CollisionShape3D] = []
var query := PhysicsRayQueryParameters3D.new()
var sweep := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
	collision_layer = GROUND_LAYER
	collision_mask = 0
	query.collision_mask = GROUND_LAYER
	sweep.collision_mask = GROUND_LAYER
	sweep.margin = 0.001
	sweep.motion = Vector3.DOWN * 2.5
	soil_shape.size = Vector3(1.105, SOIL_TOP, 1.105)

func add_model(model: Node3D) -> void:
	for part in model.find_children("*", "MeshInstance3D", true, false):
		var surface := part as MeshInstance3D
		triangles.append_array(surface.global_transform * surface.mesh.get_faces())

func add_bridge(model: Node3D) -> void:
	# The walking surface is the top of the planks, including the narrow joints.
	var deck := BoxShape3D.new()
	deck.size = Vector3(3.29, 0.14, 1.18)
	_add_shape(deck, model.global_transform.translated_local(Vector3(0, 0.16, 0)))

func build() -> void:
	var ground := ConcavePolygonShape3D.new()
	ground.backface_collision = true
	ground.set_faces(triangles)
	_add_shape(ground, Transform3D.IDENTITY)
	triangles.clear()

func add_plot(center: Vector3) -> void:
	plots.append(_add_shape(soil_shape, Transform3D(Basis.IDENTITY, center + Vector3.UP * SOIL_TOP * 0.5)))

func _add_shape(resource: Shape3D, at: Transform3D) -> CollisionShape3D:
	var part := CollisionShape3D.new()
	part.shape = resource
	part.transform = at
	add_child(part)
	return part

func height_at(point: Vector3) -> float:
	query.from = Vector3(point.x, 1.85, point.z)
	query.to = Vector3(point.x, -0.60, point.z)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return maxf(0.0, hit.position.y) if not hit.is_empty() else 0.0

func support_for(sole: Shape3D, boot: Transform3D, root_y: float, lowest: float) -> float:
	# Sweep the entire sole. A thin raised border can sit between heel and toe.
	boot.origin.y += 1.75 - root_y
	sweep.shape = sole
	sweep.transform = boot.orthonormalized()
	var travel := get_world_3d().direct_space_state.cast_motion(sweep)
	if travel.is_empty() or travel[0] == 1.0:
		return -minf(lowest, 0.0)
	return 1.75 - 2.5 * travel[0] + maxf(0.0, lowest)

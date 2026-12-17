extends Node3D

var stand_distance := 0.78
var pick_volumes: Array[Transform3D] = []

func ground_point() -> Vector2:
	return Vector2(global_position.x, global_position.z)

func add_pick_volume(center: Vector3, radii: Vector3) -> void:
	pick_volumes.append(Transform3D(Basis.from_scale(radii), center).affine_inverse())

func pick_distance(origin: Vector3, direction: Vector3) -> float:
	# Intersect the camera ray with ellipsoids in model space. The same ray
	# parameter is valid for differently scaled trees and for the turning cat.
	var inverse := global_transform.affine_inverse()
	var local_origin := inverse * origin
	var local_direction := inverse.basis * direction
	var nearest := INF
	for volume in pick_volumes:
		var start := volume * local_origin
		var ray := volume.basis * local_direction
		var a := ray.length_squared()
		var b := start.dot(ray)
		var discriminant := b * b - a * (start.length_squared() - 1.0)
		if discriminant >= 0.0:
			var distance := (-b - sqrt(discriminant)) / a
			if distance >= 0.0:
				nearest = minf(nearest, distance)
	return nearest

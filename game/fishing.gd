extends Node3D

signal phase_changed(phase: int)
signal resolved(caught: bool, message: String)

enum Phase { IDLE, CASTING, WAITING, BITE, REELING, LANDING }

const CAST_TIME := 0.48
const BITE_WINDOW := 1.8
const ZONE_HEIGHT := 0.30
const WATER_LEVEL := -0.15
const LANDING_TIME := 2.05

var phase := Phase.IDLE
var elapsed := 0.0
var landing := Vector3.ZERO
var fish_height := 0.0
var zone_center := 0.0
var zone_speed := 0.0
var progress := 0.0
var in_zone := false
var fish_goal := 0.0
var next_turn := 0.0
var bite_delay := 0.0
var rod_tip: Marker3D
var lift_start := Vector3.ZERO
var lift_pitch := 0.0
var line_mesh := ImmediateMesh.new()
var line_material := StandardMaterial3D.new()
@onready var bobber: Node3D = $Float
@onready var ripple: MeshInstance3D = $Ripple
@onready var foam := ripple.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
@onready var catch_model: Node3D = $Catch
@onready var tail := catch_model.find_child("Tail", true, false) as Node3D
@onready var splash: CPUParticles3D = $Splash

func _ready() -> void:
	$Line.mesh = line_mesh
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_material.albedo_color = Color("#FFF3CD")
	ripple.material_override = foam
	for piece in catch_model.find_children("*", "MeshInstance3D", true, false):
		var scales := (piece as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		scales.vertex_color_use_as_albedo = true

func cast(tip: Marker3D, point: Vector2) -> void:
	rod_tip = tip
	landing = Vector3(point.x, WATER_LEVEL, point.y)
	bite_delay = randf_range(1.25, 2.65)
	bobber.position = rod_tip.global_position
	line_mesh.clear_surfaces()
	ripple.hide()
	catch_model.hide()
	splash.hide()
	show()
	_set_phase(Phase.CASTING)

func hook() -> void:
	if phase != Phase.BITE:
		return
	zone_center = 0.34
	zone_speed = 0.0
	fish_height = zone_center
	fish_goal = fish_height
	next_turn = 0.50
	progress = 0.38
	in_zone = true
	_set_phase(Phase.REELING)

func cancel() -> void:
	if phase == Phase.IDLE:
		return
	hide()
	catch_model.hide()
	splash.emitting = false
	rod_tip = null
	_set_phase(Phase.IDLE)

func _set_phase(next: Phase) -> void:
	phase = next
	elapsed = 0.0
	phase_changed.emit(phase)

func advance(delta: float, lifting: bool) -> void:
	elapsed += delta
	match phase:
		Phase.CASTING:
			if elapsed >= CAST_TIME:
				_set_phase(Phase.WAITING)
		Phase.WAITING:
			if elapsed >= bite_delay:
				_set_phase(Phase.BITE)
		Phase.BITE:
			if elapsed >= BITE_WINDOW:
				_escape("鱼松口了，再点溪面抛竿")
		Phase.REELING:
			_reel(delta, lifting)
		Phase.LANDING:
			if elapsed >= LANDING_TIME:
				cancel()

func _reel(delta: float, lifting: bool) -> void:
	zone_speed = clampf(zone_speed + (2.35 if lifting else -1.85) * delta, -0.85, 0.95)
	var edge := ZONE_HEIGHT * 0.5
	zone_center = clampf(zone_center + zone_speed * delta, edge, 1.0 - edge)
	if zone_center == edge or zone_center == 1.0 - edge:
		zone_speed = 0.0
	next_turn -= delta
	if next_turn <= 0.0:
		fish_goal = randf_range(0.60, 0.89) if fish_goal < 0.5 else randf_range(0.20, 0.45)
		next_turn = randf_range(1.3, 2.1)
	fish_height = lerpf(fish_height, fish_goal, 1.0 - exp(-1.55 * delta))
	in_zone = absf(fish_height - zone_center) <= edge
	progress = clampf(progress + (0.23 if in_zone else -0.17) * delta, 0.0, 1.0)
	if progress >= 1.0:
		lift_pitch = rod_pitch()
		lift_start = Vector3(bobber.position.x, WATER_LEVEL - 0.025, bobber.position.z)
		catch_model.position = lift_start
		catch_model.show()
		splash.position = lift_start + Vector3.UP * 0.055
		splash.show()
		splash.restart()
		splash.emitting = true
		_set_phase(Phase.LANDING)
		# The catch belongs to the player even if they skip the lift or close the game.
		resolved.emit(true, "钓到了一条鲫鱼！")
	elif progress <= 0.0:
		_escape("鱼挣脱了，再点溪面抛竿")

func _escape(message: String) -> void:
	cancel()
	resolved.emit(false, message)

func rod_pitch() -> float:
	match phase:
		Phase.CASTING:
			if elapsed < 0.12:
				return lerpf(0.40, -0.60, elapsed / 0.12)
			return lerpf(-0.60, 0.91, smoothstep(0.12, 0.32, elapsed))
		Phase.BITE: return 0.91 + sin(elapsed * 19.0) * 0.07
		Phase.REELING: return 0.60 + fish_height * 0.27 + sin(elapsed * 10.0) * 0.045
		Phase.LANDING:
			var lift := lerpf(lift_pitch, 0.42, smoothstep(0.07, 0.55, elapsed))
			return lift + sin(elapsed * 9.5) * 0.055 * exp(-2.2 * elapsed)
		Phase.WAITING: return 0.91
		_: return 0.40

func update_water(view_direction: Vector3) -> void:
	var tip := rod_tip.global_position
	if phase == Phase.LANDING:
		_lift_fish(tip, view_direction)
		return
	var pos := landing
	var wave := sin(elapsed * 4.8)
	if phase == Phase.CASTING:
		var t := clampf((elapsed - 0.12) / (CAST_TIME - 0.12), 0.0, 1.0)
		pos = tip.lerp(landing, t) + Vector3.UP * (sin(t * PI) * 0.64)
	else:
		var dipping := phase == Phase.BITE or phase == Phase.REELING
		if dipping:
			wave = sin(elapsed * 17.0)
			pos.x += wave * 0.055
		pos.y += wave * (0.045 if dipping else 0.018) - (0.045 if dipping else 0.0)
		var pulse := fmod(elapsed * (1.9 if dipping else 0.85), 1.0)
		ripple.position = Vector3(pos.x, WATER_LEVEL + 0.016, pos.z)
		ripple.scale = Vector3.ONE * lerpf(0.46, 1.85, pulse)
		foam.albedo_color.a = 0.8 * (1.0 - pulse)
		ripple.show()
	bobber.position = pos
	bobber.rotation.z = wave * (0.23 if phase == Phase.BITE else 0.07)
	_draw_line(tip, pos + Vector3.UP * 0.16, view_direction, 0.10)

func _lift_fish(tip: Vector3, view_direction: Vector3) -> void:
	var t := smoothstep(0.06, 0.94, elapsed)
	var outward := (landing - tip).slide(Vector3.UP).normalized()
	var sway := sin((elapsed - 0.72) * 7.0) * exp(-2.2 * maxf(elapsed - 0.72, 0.0))
	var hanging := tip - Vector3.UP * 0.48 + outward * (0.24 + 0.14 * sway)
	var mouth := lift_start.lerp(hanging, t) + Vector3.UP * (0.39 * sin(PI * t))
	var facing := view_direction.slide(Vector3.UP).normalized().slerp(view_direction.normalized(), 0.38)
	var side := Vector3.UP.cross(facing).normalized()
	# Keep the broad side readable from the farm camera as the fish swings by its mouth.
	var wriggle := sin(elapsed * 16.5) * (1.0 - 0.52 * t)
	var tilt := lerpf(0.18, 1.04, t) + wriggle * 0.15 + sway * 0.10 * t
	var profile := Basis(side, facing.cross(side), facing)
	catch_model.basis = (profile * Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, wriggle * 0.19)).scaled(Vector3.ONE * 1.16)
	catch_model.position = mouth
	tail.rotation.y = sin(elapsed * 20.0 + 0.7) * lerpf(0.60, 0.29, t)
	bobber.position = mouth.lerp(tip, 0.45)
	bobber.rotation.z = wriggle * 0.13
	ripple.position = Vector3(lift_start.x, WATER_LEVEL + 0.016, lift_start.z)
	var ring_time := clampf(elapsed / 0.68, 0.0, 1.0)
	ripple.scale = Vector3.ONE * lerpf(0.60, 2.8, ring_time)
	foam.albedo_color.a = 0.82 * (1.0 - ring_time)
	ripple.visible = ring_time < 1.0
	_draw_line(tip, mouth, view_direction, 0.0)

func _draw_line(tip: Vector3, end: Vector3, view_direction: Vector3, sag: float) -> void:
	var side := (end - tip).cross(view_direction).normalized() * 0.012
	line_mesh.clear_surfaces()
	line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, line_material)
	for i in 9:
		var t := float(i) / 8.0
		var point := tip.lerp(end, t) - Vector3.UP * (sin(t * PI) * sag)
		line_mesh.surface_add_vertex(point - side)
		line_mesh.surface_add_vertex(point + side)
	line_mesh.surface_end()

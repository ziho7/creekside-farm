extends "res://game/farm_target.gd"

const Art = preload("res://game/art.gd")
const HEART := preload("res://game/icons/pet_heart.svg")
const HOME := Vector2(-1.72, -1.74)
const BED := Vector2(-2.30, -3.12)
const YARD := [HOME, Vector2(-.44,-2.28), Vector2(-1.08,-3.30), Vector2(-2.18,-1.87)]
const MAX_BOND := 5

var bond := 0
var last_pet_day := 0
var has_bed := false
var body: Node3D
var head: Node3D
var tail: Node3D
var eyes: Array[Node3D] = []
var legs: Array[Node3D] = []
var clock := 0.0
var stride := 0.0
var stop_time := 3.4
var route_index := 0
var destination := HOME
var nuzzle := 0.0
var resting := false
var settling := 0.0
var torso_height := 0.0
var stroke_side := 1.0

func setup(art: Art) -> void:
	var model := art.make("tabby_cat")
	add_child(model)
	body = model.find_child("CatBody", true, false)
	head = model.find_child("CatHead", true, false)
	tail = model.find_child("CatTail", true, false)
	for part in ["CatEyeL", "CatEyeR"]:
		eyes.append(model.find_child(part, true, false))
	for part in ["CatFrontL", "CatFrontR", "CatBackL", "CatBackR"]:
		legs.append(model.find_child(part, true, false))
	torso_height = body.position.y
	position = Vector3(HOME.x, 0, HOME.y)
	rotation.y = .69
	stand_distance = .85
	add_pick_volume(Vector3(0,.36,0), Vector3(.266,.29,.42))
	add_pick_volume(Vector3(0,.58,.25), Vector3(.25,.25,.20))
	add_pick_volume(Vector3(.08,.57,-.39), Vector3(.15,.24,.13))

func hint() -> String:
	return "橘猫「栗子」 · 亲密 %d/%d · 摸摸它" % [bond, MAX_BOND]

func body_clearance(point: Vector2) -> float:
	var local := to_local(Vector3(point.x, global_position.y, point.y))
	return Vector2(local.x, local.z - clampf(local.z,-.24,.27)).length()

func pet_stands() -> Array[Vector2]:
	var stands: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		for ahead: float in [.37, .44, .32]:
			var at := to_global(Vector3(side*.574,0,ahead))
			stands.append(Vector2(at.x, at.z))
	return stands

func begin_stroke(farmer: Vector2) -> void:
	var side := to_local(Vector3(farmer.x, global_position.y, farmer.y)).x
	stroke_side = 1.0 if side >= 0 else -1.0
	stop_time = 2.5

const SKULL_CENTER := Vector3(0,.098,.025)
const SKULL_RADII := Vector3(.229,.199,.181)

func _cheek(stroke: float) -> Vector3:
	return Vector3(stroke_side*(.74-.12*stroke),.36+.026*stroke,.56+.13*stroke).normalized()

func fur_point(stroke: float) -> Vector3:
	return head.to_global(SKULL_CENTER+SKULL_RADII*_cheek(stroke))

func fur_normal(stroke: float) -> Vector3:
	return (head.global_basis*(_cheek(stroke)/SKULL_RADII)).normalized()

func pet(day: int) -> String:
	nuzzle = 1.15
	stop_time = 2.5
	_hearts()
	if last_pet_day == day:
		return "栗子眯着眼，又把头往你手心里蹭了蹭"
	last_pet_day = day
	if bond < MAX_BOND:
		bond += 1
		return "栗子呼噜起来了 · 亲密 %d/%d" % [bond, MAX_BOND]
	return "栗子认得你的脚步声，竖起尾巴来蹭你"

func go_to_bed() -> void:
	has_bed = true
	destination = BED
	stop_time = 0.0
	resting = false

func restore(state: Dictionary, day: int) -> void:
	bond = clampi(int(state.get("bond", 0)), 0, MAX_BOND)
	last_pet_day = clampi(int(state.get("last_pet_day", 0)), 0, day)
	has_bed = bool(state.get("bed", false))
	if has_bed:
		position = Vector3(BED.x, .235, BED.y)
		destination = BED
		rotation.y = .82
		resting = true
		stop_time = 8.5

func advance(delta: float, reserved: bool, farmer: Vector2) -> void:
	clock += delta
	nuzzle = maxf(0.0, nuzzle - delta)
	var moving := false
	if not reserved and nuzzle <= 0.0:
		if stop_time > 0.0:
			stop_time -= delta
			if stop_time <= 0.0:
				route_index = (route_index + 1) % YARD.size()
				destination = BED if has_bed and route_index == 0 else YARD[route_index]
				resting = false
		else:
			var spot := ground_point()
			var next := spot.move_toward(destination, delta * .64)
			if spot.distance_squared_to(destination) > .001:
				moving = true
				var direction := destination - spot
				var away := spot - farmer
				if next.distance_to(farmer) < .72 and away.dot(next-spot) < 0.0:
					var tangent := Vector2(-away.y, away.x).normalized()
					if tangent.dot(direction) < 0: tangent = -tangent
					direction = (tangent + away.normalized()*.28).normalized()
					next = spot + direction * delta * .64
				rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.y), 1.0-exp(-7*delta))
				position.x = next.x
				position.z = next.y
			else:
				resting = has_bed and destination == BED
				stop_time = 9.0 if resting else 3.4
	if resting:
		rotation.y = lerp_angle(rotation.y, .82, 1.0-exp(-4*delta))
	elif not reserved and bond >= 3 and not moving and nuzzle <= 0.0 and ground_point().distance_to(farmer) < 2.8:
		var toward := farmer - ground_point()
		rotation.y = lerp_angle(rotation.y, atan2(toward.x,toward.y), 1.0-exp(-3*delta))
	var bed_lift := .235 * (1.0-smoothstep(.25,.60,ground_point().distance_to(BED))) if has_bed else 0.0
	position.y = bed_lift
	settling = move_toward(settling, 1.0 if resting else 0.0, delta*2.6)
	if moving:
		stride += delta * 11
	var step := cos(stride)*.36 if moving else 0.0
	var rub := sin((1.15-nuzzle)*PI/1.15) if nuzzle > 0 else 0.0
	body.position.y = torso_height - .145*settling + sin(clock*2.6)*.009 + absf(step)*.044
	head.rotation.x = -.32*rub + .21*settling - .09*sin(clock*2.1)
	head.rotation.z = -.15*stroke_side*rub + .06*rub*sin(clock*8.5) + .11*settling
	tail.rotation.y = sin(clock*(8.0 if nuzzle>0 else 2.6))*(.40 if nuzzle>0 else .29) + .55*settling
	tail.rotation.x = .83*settling + .09*cos(clock*3)
	tail.rotation.z = -1.05*settling
	var blink := clampf(absf(fmod(clock+.42,3.8)-.12)/.11, .10, 1.0)
	for eye in eyes:
		eye.scale.y = minf(blink, 1.0 - maxf(.88*rub,.90*settling))
	for i in legs.size():
		legs[i].rotation.x = step * (1.0 if i in [0,3] else -1.0) + settling * (.93 if i < 2 else -.91)

func _hearts() -> void:
	for i in 3:
		var heart := Sprite3D.new()
		heart.texture = HEART
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		heart.pixel_size = .010 if i == 1 else .007
		heart.no_depth_test = true
		heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(heart)
		var offset := Vector3((i-1)*.19, .89+.045*i, .03)
		heart.global_position = global_position + offset
		heart.modulate.a = 0
		var flight := heart.create_tween()
		flight.tween_interval(.14 + .105*i)
		flight.tween_property(heart, "modulate:a", 1.0, .08)
		flight.tween_property(heart, "position", heart.position + Vector3((i-1)*.16,.48,0), .65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		flight.parallel().tween_property(heart, "modulate:a", 0.0, .28).set_delay(.37)
		flight.tween_callback(heart.queue_free)

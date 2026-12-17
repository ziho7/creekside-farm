## Runs the main scene with no access to the player's save.
extends SceneTree

const Farm = preload("res://game/farm.gd")
const Phase = preload("res://game/fishing.gd").Phase
var farm: Farm
var errors := 0
var frames := 0

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--no-save"):
		printerr("Pass -- --no-save to run the playtest.")
		quit(2)
		return
	_run.call_deferred()

func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames > 7200:
		printerr("Timed out after 120 seconds of simulated play.")
		quit(1)
	return false

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS  ", label)
	else:
		printerr("FAIL  ", label)
		errors += 1

func _settle() -> void:
	await physics_frame
	for frame in 1000:
		if farm.waypoints.is_empty() and farm.working_target == null and farm.work_time <= 0:
			return
		await physics_frame
	_check(false, "finish walk and action")
	farm._cancel_path()

func _tile(index: int, tool: int) -> void:
	if farm.tool != tool:
		farm._choose_tool(tool)
	farm._plan_walk(farm._work_spot(index), "tile", index)
	await _settle()

func _visit(target: Node3D) -> void:
	farm._request_visit(farm.targets.find(target))
	await _settle()

func _fish() -> void:
	farm._request_fishing(Vector2(9.1, 2.1))
	await _settle()
	var fishing := farm.fishing
	for frame in 300:
		if fishing.phase == Phase.BITE:
			break
		await physics_frame
	_check(fishing.phase == Phase.BITE, "cast and wait for a bite")
	fishing.hook()
	var pressed := false
	for frame in 720:
		var lift := fishing.phase == Phase.REELING and fishing.fish_height > fishing.zone_center + fishing.zone_speed * 0.22
		if pressed != lift:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_SPACE
			key.pressed = lift
			Input.parse_input_event(key)
			pressed = lift
		if fishing.phase == Phase.IDLE:
			break
		await physics_frame
	_check(farm.fish == 1 and fishing.phase == Phase.IDLE, "reel in one fish")

func _run() -> void:
	seed(102)
	farm = load("res://game/main.tscn").instantiate()
	root.add_child(farm)
	await physics_frame
	_check(not farm.saving and farm.day == 1 and farm.tiles.size() == 36, "new farm and 36 plots")
	_check(farm.chickens.size() == 3 and farm.chickens[0].animations.has_animation("Peck"), "three hens and peck animation")
	_check(farm.grip_bone >= 0 and farm.farmer_anim.has_animation("LandFish"), "tool grip and farmer animation")
	await _tile(19, Farm.HARVEST_TOOL)
	_check(farm.berries == 1 and farm.tiles[19].stage == 1, "pick a strawberry and keep the plant")
	farm._plan_walk(Farm.CRATE + Vector2(0, 0.65), "ship")
	await _settle()
	_check(farm.coins == 12 and farm.berries == 0, "ship the harvest")
	await _tile(35, 0)
	farm._swap_seed()
	farm._swap_seed()
	await _tile(35, 2)
	_check(farm.tiles[35].crop == "白菜", "hoe and sow napa cabbage")
	for day in 2:
		await _tile(35, 1)
		farm.next_day()
	_check(farm.day == 3 and farm.tiles[35].stage == 2, "water and grow for two nights")
	await _tile(35, Farm.HARVEST_TOOL)
	_check(farm.napa == 1 and farm.tiles[35].crop == "", "harvest napa cabbage")
	var tree: Farm.GatherSpot
	var orchard: Farm.GatherSpot
	for spot in farm.gathering:
		if spot.kind == Farm.GatherSpot.Kind.ORCHARD:
			orchard = spot
		elif spot.title == "阔叶树" and spot.position.z > 0:
			tree = spot
	for stroke in 3:
		await _visit(tree)
	_check(farm.wood == 3 and tree.stump.visible, "chop three times")
	await _visit(orchard)
	_check(farm.apples == 1 and orchard.remaining() == 4, "pick a low apple")
	await _visit(farm.bed_site)
	_check(farm.cat.has_bed and farm.wood == 0, "build the cat bed")
	await _visit(farm.cat)
	_check(farm.cat.bond == 1, "pet the cat")
	farm.next_day()
	_check(orchard.remaining() == 5 and tree.stump.visible, "fruit returns first")
	farm.next_day()
	_check(tree.available() and not tree.stump.visible, "tree returns on day two")
	await _fish()
	# The audio mixer runs in real time even when physics runs at --fixed-fps.
	farm.effects.stop()
	farm.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Creekside Farm playtest: ", errors, " failures in ", frames, " physics frames")
	quit(1 if errors else 0)

extends Node3D

const Art = preload("res://game/art.gd")
const HUD = preload("res://game/hud.gd")
const Fishing = preload("res://game/fishing.gd")
const FarmTarget = preload("res://game/farm_target.gd")
const GatherSpot = preload("res://game/gather_spot.gd")
const FarmCat = preload("res://game/farm_cat.gd")
const WalkSurface = preload("res://game/walk_surface.gd")
const FootPlacement = preload("res://game/foot_placement.gd")
const ROD_SCENE := preload("res://game/fishing_rod.tscn")
const SAVE_FILE := "user://creekside_farm_v1.json"
const STEP := 1.1
const WALK_GRID := 0.36
const SPEED := 2.18
const CRATE := Vector2(-3.68,-2.01)
const LOGS := Vector2(-7.69,-2.23)
const DOOR := Vector2(-4.90,-2.35)
const AXE_TOOL := 3
const ROD_TOOL := 5
const HARVEST_TOOL := 4
const CHOP_TIME := .94
const PICK_TIME := 1.24
const PET_TIME := 1.65
const AXE_EDGE := Vector3(.305,.53,0)
const BED_WOOD := 3
const WOOD_PRICE := 4
const APPLE_PRICE := 8
const FISH_PRICE := 15
const FARM_BOUNDS := Rect2(-10.45, -7.2, 22.65, 13.85)
const RIVER_WIDTH := 2.52
const BRIDGE_Z := 0.65
const SEEDS := ["卷心菜","草莓","白菜"]
const MAX_STAGE := {"草莓":3, "卷心菜":2, "白菜":2}
const STAGES := {"草莓":["嫩芽","长叶","开花","成熟"],"卷心菜":["幼苗","展叶","成熟"],"白菜":["出苗","展叶","成熟"]}

var art := Art.new()
var hud := HUD.new()
var fishing: Fishing = preload("res://game/fishing.tscn").instantiate()
var ground := WalkSurface.new()
var feet_placement := FootPlacement.new()
var camera := Camera3D.new()
var farmhouse: Node3D
var scene_objects := Node3D.new()
var farmer := Node3D.new()
var farmer_art: Node3D
var held_tool: Node3D
var farmer_anim: AnimationPlayer
var hand_socket: BoneAttachment3D
var rig: Skeleton3D
var grip_bone := -1
var neutral_grip := Quaternion.IDENTITY
var hand := preload("res://game/farmer_hand.gd").new()
var right_arm := PackedInt32Array()
var action_bones: Dictionary[int, Quaternion] = {}
var stride_length := 0.91
var step_travel := 0.0
var gait_phase := 0.0
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var boot_l: Node3D
var boot_r: Node3D
var ring := Node3D.new()
var day := 1
var seed := "卷心菜"
var tool := 1
var berries := 0
var cabbages := 0
var napa := 0
var coins := 0
var wood := 0
var apples := 0
var fish := 0
var last_wood_day := 0
var tiles: Array[Dictionary] = []
var centers: Array[Vector3] = []
var soils: Array = []
var plants: Array = []
var wet_mats: Dictionary = {}
var chickens: Array[Dictionary] = []
var targets: Array[FarmTarget] = []
var gathering: Array[GatherSpot] = []
var cat := FarmCat.new()
var bed_site := FarmTarget.new()
var bed_sign: Node3D
var bed_basket: Node3D
var effects := AudioStreamPlayer.new()
var hovered_target := -1
var working_target: FarmTarget
var contact_pending := false
var active_apple := -1
var hand_apple: Node3D
var apple_anchor := Vector3.ZERO
var bark_contact := Vector3.ZERO
var chop_grip := Vector3.ZERO
var blocked: Array[Rect2] = []
var navigation := AStarGrid2D.new()
var waypoints := PackedVector2Array()
var queued_action := ""
var queued_index := -1
var time := 0.0
var work_time := 0.0
var walking := false
var selected_tile := -1
var interact_name := ""
var hovered_water := Vector2.ZERO
var cast_point := Vector2.ZERO
var saving := true
var save_dirty := false
var save_timer := 0.0
var closing := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	saving = not OS.get_cmdline_user_args().has("--no-save")
	add_child(scene_objects)
	add_child(ground)
	_lights_and_camera()
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/layout.json"))
	var foliage_batches: Dictionary = {}
	var coop: Node3D
	var ramp: Node3D
	var surfaces: Array[Node3D] = []
	var trees_by_position: Dictionary[Vector2, GatherSpot] = {}
	var crowns: Dictionary[Vector2, String] = {}
	for item: Dictionary in layout.items:
		if str(item.asset).begins_with("crown_"):
			crowns[Vector2(item.x, item.z)] = item.asset
	for element in layout.items:
		var item: Dictionary = element
		if item.asset in ["grass_tuft","white_flowers","gold_flowers"]:
			if not foliage_batches.has(item.asset): foliage_batches[item.asset] = []
			foliage_batches[item.asset].append(item)
			continue
		var model := art.make(str(item.asset),str(item.get("override","")))
		if model == null:
			continue
		var base := Vector2(item.x, item.z)
		var is_trunk: bool = item.asset in ["tree_trunk","timber_trunk","cherry_trunk"]
		if (is_trunk or str(item.asset).begins_with("crown_")) and FARM_BOUNDS.grow(.30).has_point(base):
			if not trees_by_position.has(base):
				var orchard: bool = crowns.get(base, "") == "crown_orchard"
				var title := "苹果树" if orchard else ("樱花树" if crowns.get(base) == "crown_pink" else "阔叶树")
				var key := "tree_%.2f_%.2f" % [base.x, base.y]
				var tree := _add_gathering(GatherSpot.Kind.ORCHARD if orchard else GatherSpot.Kind.TREE, key, title, base)
				tree.scale = Vector3(item.scale[0], item.scale[1], item.scale[2])
				tree.rotation.y = deg_to_rad(item.yaw)
				trees_by_position[base] = tree
			trees_by_position[base].add_model(model, is_trunk)
			continue
		scene_objects.add_child(model)
		model.position = Vector3(float(item.x),float(item.y),float(item.z))
		model.scale = Vector3(float(item.scale[0]),float(item.scale[1]),float(item.scale[2]))
		model.rotation.y = deg_to_rad(float(item.yaw))
		if item.asset in ["rock_a","rock_b"] or (item.asset == "stepping_stone" and item.y < 0):
			art.wet_bank_stone(model)
		if item.asset == "farmhouse":
			farmhouse = model
		elif item.asset == "coop":
			coop = model
		elif item.asset == "ramp":
			ramp = model
		if item.asset in ["terrain", "ramp", "stepping_stone", "bed_rail", "bed_post"]:
			surfaces.append(model)
		elif item.asset == "bridge":
			ground.add_bridge(model)
	_fit_entrance_ramp(coop, ramp)
	for model in surfaces:
		ground.add_model(model)
	ground.build()
	for species in foliage_batches:
		_instance_foliage(species,foliage_batches[species])
	_water_surface()
	add_child(fishing)
	_make_yard()
	_setup_navigation(layout.items)
	for g in layout.grids.size():
		var plot: Dictionary = layout.grids[g]
		for row in int(plot.rows):
			for col in int(plot.cols):
				var crop := "草莓" if g == 0 else ("卷心菜" if row in [0,2] else "")
				var stage := row if g == 0 else (2 if row == 0 else 1 if row == 2 else 0)
				centers.append(Vector3(float(plot.x)+col*STEP,0,float(plot.z)+row*STEP))
				ground.add_plot(centers[-1])
				tiles.append({"crop":crop,"stage":stage,"wet":false,"tilled":not(g==1 and row==3 and col==3)})
				soils.append(null)
				plants.append(null)
	add_child(farmer)
	farmer.position = Vector3(-0.52,0,1.27)
	farmer.rotation.y = 0.76
	farmer.scale = Vector3.ONE*1.08
	farmer_art = art.make("farmer","farmer")
	farmer.add_child(farmer_art)
	farmer_anim = art.animations(farmer_art)
	hand_socket = art.hand_socket(farmer_art)
	var rigs := farmer_art.find_children("*", "Skeleton3D", true, false)
	if not rigs.is_empty():
		rig = rigs[0]
	hand.bind(farmer_art,rig)
	feet_placement.bind(rig)
	if farmer_anim != null:
		farmer_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		art.play_if_available(farmer_anim, ["idle", "stand"], true)
		farmer_anim.advance(0.0)
	if rig != null and farmer_anim != null and farmer_anim.has_animation("WalkCarry"):
		# One authored walk cycle advances 0.60 in the rig's bind-pose units.
		stride_length = 0.60 * rig.global_basis.z.length()
	if hand_socket != null:
		rig = hand_socket.get_parent() as Skeleton3D
		grip_bone = rig.find_bone(hand_socket.bone_name)
		neutral_grip = _grip_pose().basis.get_rotation_quaternion()
		var elbow := rig.find_bone("Forearm.R")
		var shoulder := rig.find_bone("UpperArm.R")
		if elbow >= 0 and shoulder >= 0:
			right_arm = PackedInt32Array([elbow, shoulder])
	arm_l = farmer_art.find_child("FarmerArmL",true,false) as Node3D
	arm_r = farmer_art.find_child("FarmerArmR",true,false) as Node3D
	leg_l = farmer_art.find_child("FarmerLegL",true,false) as Node3D
	leg_r = farmer_art.find_child("FarmerLegR",true,false) as Node3D
	if leg_l != null and leg_r != null:
		shin_l = farmer_art.find_child("FarmerShinL", true, false)
		shin_r = farmer_art.find_child("FarmerShinR", true, false)
		boot_l = farmer_art.find_child("FarmerBootL", true, false)
		boot_r = farmer_art.find_child("FarmerBootR", true, false)
		feet_placement.bind_rigid(boot_l as MeshInstance3D, boot_r as MeshInstance3D)
		stride_length = 0.70 * farmer.scale.z
	_make_chickens()
	_build_marker()
	add_child(hud)
	hud.tool_chosen.connect(_choose_tool)
	hud.sleep_requested.connect(next_day)
	hud.seed_requested.connect(_swap_seed)
	fishing.phase_changed.connect(_on_fishing_phase)
	fishing.resolved.connect(_on_fishing_resolved)
	if saving:
		_load_game()
	for i in tiles.size():
		_refresh_tile(i)
	_set_held_item()
	_sync_hud()
	_update_hover()

func _add_gathering(kind: GatherSpot.Kind, key: String, title: String, at: Vector2) -> GatherSpot:
	var spot := GatherSpot.new()
	scene_objects.add_child(spot)
	spot.position = Vector3(at.x, 0, at.y)
	spot.setup(kind, key, title, art)
	targets.append(spot)
	gathering.append(spot)
	return spot

func _make_yard() -> void:
	scene_objects.add_child(bed_site)
	bed_site.position = Vector3(FarmCat.BED.x, 0, FarmCat.BED.y)
	bed_site.rotation.y = .24
	bed_sign = art.make("cat_sign")
	bed_basket = art.make("cat_bed")
	bed_site.add_child(bed_sign)
	bed_site.add_child(bed_basket)
	_show_bed()
	targets.append(bed_site)
	scene_objects.add_child(cat)
	cat.setup(art)
	targets.append(cat)
	effects.volume_db = -4.0
	add_child(effects)

func _fit_entrance_ramp(coop: Node3D, ramp: Node3D) -> void:
	if coop == null or ramp == null:
		return
	var threshold := coop.find_child("RampAnchor", true, false) as Node3D
	if threshold == null:
		return
	# The reusable ramp's back edge is 0.49 m from its centre and 0.472 m high.
	var forward := threshold.global_basis.z.slide(Vector3.UP).normalized()
	var center := threshold.global_position + forward * 0.49
	var ground_height := ramp.global_position.y
	ramp.global_position = Vector3(center.x, ground_height, center.z)
	ramp.global_rotation.y = atan2(forward.x, forward.z)
	ramp.scale.y = maxf(0.01, threshold.global_position.y - ground_height) / 0.472

func _lights_and_camera() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#B4D3A6")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#D5E7F4")
	environment.ambient_light_energy = 0.47
	var weather := WorldEnvironment.new()
	weather.environment = environment
	add_child(weather)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFEED5")
	sun.light_energy = 0.34
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48.0
	sun.rotation_degrees = Vector3(-46,-37,0)
	add_child(sun)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 12.25
	camera.near = 0.08
	camera.far = 94
	camera.position = Vector3(1.45,17.3,17.6)
	camera.look_at(Vector3(0.25,0.38,-.92),Vector3.UP)
	camera.current = true

func _instance_foliage(species: String, instances: Array) -> void:
	var prototype := art.make(species)
	var meshes := prototype.find_children("*","MeshInstance3D",true,false)
	if meshes.size() != 1:
		prototype.free()
		return
	var mesh_node := meshes[0] as MeshInstance3D
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh_node.mesh
	multi.instance_count = instances.size()
	for i in instances.size():
		var item: Dictionary = instances[i]
		var basis := Basis(Vector3.UP,deg_to_rad(float(item.yaw))).scaled(Vector3(item.scale[0],item.scale[1],item.scale[2]))
		multi.set_instance_transform(i,Transform3D(basis,Vector3(item.x,item.y,item.z))*mesh_node.transform)
	var group := MultiMeshInstance3D.new()
	group.multimesh = multi
	scene_objects.add_child(group)
	prototype.free()

func _water_surface() -> void:
	var water := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(4.25,48)
	water.mesh = surface
	water.position = Vector3(9.28, Fishing.WATER_LEVEL, 0)
	water.material_override = preload("res://game/river_material.tres")
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_objects.add_child(water)

func _setup_navigation(layout_items: Array) -> void:
	blocked = [
		Rect2(3.52,-5.99,2.15,1.72),
		Rect2(-4.17,-2.46,.96,.89),Rect2(-8.46,-3.18,.87,.88),
		Rect2(-8.12,-2.54,.82,.68),Rect2(2.63,-4.86,.98,.66),
		Rect2(1.78,-6.30,.31,4.23),Rect2(6.24,-6.30,.32,4.23),
		Rect2(1.81,-6.36,4.75,.32),Rect2(1.82,-2.36,1.53,.31),
		Rect2(4.22,-2.36,2.29,.31)]
	for item in layout_items:
		if item.asset not in ["tree_trunk", "timber_trunk", "cherry_trunk", "shrub"]:
			continue
		var radius := 0.35 if item.asset == "shrub" else 0.32
		var half_size := Vector2(float(item.scale[0]), float(item.scale[2])) * radius
		blocked.append(Rect2(Vector2(item.x, item.z) - half_size, half_size * 2.0))
	blocked.append(Rect2(FarmCat.BED - Vector2(.45,.32), Vector2(.90,.64)))
	navigation.region = Rect2i(-32,-22,68,44)
	navigation.cell_size = Vector2(WALK_GRID,WALK_GRID)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for x in range(navigation.region.position.x,navigation.region.end.x):
		for y in range(navigation.region.position.y,navigation.region.end.y):
			var id := Vector2i(x,y)
			# Keep the segments between grid waypoints clear of slopes and corners.
			if not _walkable(Vector2(id)*WALK_GRID, WALK_GRID / 3.0):
				navigation.set_point_solid(id,true)

func _river_bank(z: float) -> float:
	return 8.0 + 0.40 * sin(z * 0.67) + 0.23 * sin(z * 1.14 + 0.4)

func _walkable(point: Vector2, clearance: float = 0.0) -> bool:
	if not FARM_BOUNDS.has_point(point):
		return false
	if farmhouse != null:
		var local := farmhouse.to_local(Vector3(point.x,0,point.y))
		var footprint := Vector2(local.x,local.z)
		if Rect2(-2.23,-1.60,4.46,2.95).grow(clearance * 1.5).has_point(footprint) or Rect2(-.35,1.26,1.92,.44).grow(clearance * 1.5).has_point(footprint):
			return false
	var from_bank := point.x - _river_bank(point.y)
	var on_bridge := absf(point.y - BRIDGE_Z) <= 0.47 - clearance
	if not on_bridge and from_bank > -0.10 - clearance and from_bank < RIVER_WIDTH + 0.11 + clearance:
		return false
	for wall in blocked:
		if wall.has_point(point):
			return false
	return true

func _nearest_cell(point: Vector2, grid: AStarGrid2D = null) -> Vector2i:
	if grid == null: grid = navigation
	var step := grid.cell_size.x
	var base := Vector2i((point/step).round())
	var best := base
	var best_distance := INF
	for x in range(-6,7):
		for y in range(-6,7):
			var candidate := base+Vector2i(x,y)
			if not grid.region.has_point(candidate) or grid.is_point_solid(candidate):
				continue
			var distance := (Vector2(candidate)*step).distance_squared_to(point)
			if distance < best_distance:
				best_distance = distance
				best = candidate
	return best

func _plan_walk(target: Vector2, action: String = "", index: int = -1) -> void:
	_cancel_path()
	var a := _nearest_cell(_feet())
	var b := _nearest_cell(target)
	if not navigation.region.has_point(a) or not navigation.region.has_point(b):
		return
	if navigation.is_point_solid(a) or navigation.is_point_solid(b):
		return
	if working_target == null and _feet().distance_to(target) < .80 and action not in ["", "fish", "visit"]:
		_perform(action,index)
		return
	waypoints = navigation.get_point_path(a,b)
	if waypoints.size() > 1:
		waypoints.remove_at(0)
	if not waypoints.is_empty():
		queued_action = action
		queued_index = index

func _cancel_path() -> void:
	waypoints.clear()
	queued_action = ""
	queued_index = -1

func _feet() -> Vector2:
	return Vector2(farmer.position.x,farmer.position.z)

func _move(delta: float) -> void:
	walking = false
	step_travel = 0.0
	if fishing.phase != Fishing.Phase.IDLE or working_target != null:
		return
	var d := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var target := _feet()
	if d.length_squared() > 0.0:
		_cancel_path()
		d = d.normalized()
		var right := Vector2(camera.global_basis.x.x,camera.global_basis.x.z).normalized()
		var forward := Vector2(-right.y,right.x)
		d = right*d.x+forward*d.y
		target += d*SPEED*delta
	elif not waypoints.is_empty():
		target = _feet().move_toward(waypoints[0],SPEED*delta)
		d = target-_feet()
		if target.distance_to(waypoints[0])<.015:
			waypoints.remove_at(0)
	else:
		return
	var old := _feet()
	var pos := old
	if d.length_squared() > 0 and queued_action != "visit":
		var old_gap := cat.body_clearance(old)
		if cat.body_clearance(target) < minf(.43, old_gap):
			var normal := (old-cat.ground_point()).normalized()
			target = old + (target-old).slide(normal)
	if _walkable(Vector2(target.x,pos.y)): pos.x = target.x
	if _walkable(Vector2(pos.x,target.y)): pos.y = target.y
	farmer.position = Vector3(pos.x, farmer.position.y, pos.y)
	step_travel = pos.distance_to(old)
	walking = step_travel > .001
	if walking:
		farmer.rotation.y = lerp_angle(farmer.rotation.y,atan2(d.x,d.y),minf(1,delta*13))
	if waypoints.is_empty() and not queued_action.is_empty():
		var job := queued_action
		var idx := queued_index
		queued_action = ""
		queued_index = -1
		_perform(job,idx)

func _make_chickens() -> void:
	var homes := [Vector2(2.67,-3.43),Vector2(4.36,-2.73),Vector2(5.68,-3.54)]
	for i in homes.size():
		var bird := art.make("hen","hen")
		add_child(bird)
		bird.position = Vector3(homes[i].x,0,homes[i].y)
		var animations := art.animations(bird)
		var phase := float(i)*2.35
		chickens.append({"node":bird,"home":homes[i],"phase":phase,"angle":phase,
			"animations":animations,"head":bird.find_child("HenHead",true,false)})

func _set_held_item() -> void:
	if is_instance_valid(held_tool):
		held_tool.hide()
		held_tool.queue_free()
	held_tool = null
	if tool == ROD_TOOL:
		held_tool = ROD_SCENE.instantiate()
		farmer.add_child(held_tool)
		held_tool.position = Vector3(0.29, 0.48, 0.12)
		_update_held_pose()
		return
	var names := ["hoe","watering_can","","axe","",""]
	if names[tool] == "":
		return
	held_tool = art.make(names[tool])
	farmer.add_child(held_tool)
	var scale_value := 1.0 if tool == AXE_TOOL else (.62 if tool == 1 else .72)
	held_tool.scale = Vector3.ONE*scale_value
	held_tool.position = Vector3(.34,.38,.27) if tool==1 else Vector3(.30,.19,.15)
	_update_held_pose()

func _grip_pose() -> Transform3D:
	return farmer.global_transform.affine_inverse() * rig.global_transform * rig.get_bone_global_pose(grip_bone)

func _update_held_pose() -> void:
	if not is_instance_valid(held_tool):
		return
	if tool == AXE_TOOL:
		held_tool.transform = Transform3D(_axe_basis(), farmer.to_local(hand.grip_world()) if hand.ready() else _palm_local())
		return
	if tool == ROD_TOOL and hand.ready():
		held_tool.transform = Transform3D(Basis(Vector3.RIGHT,fishing.rod_pitch()),farmer.to_local(hand.grip_world()))
		return
	var grip := Vector3(0, 0.35, 0)
	var angles := Vector3.ZERO
	if tool == ROD_TOOL:
		grip = Vector3.ZERO
		angles.x = fishing.rod_pitch()
	elif tool == 1:
		grip = Vector3(-0.39, 0.33, 0)
		angles.y = deg_to_rad(-101.0 if hand_socket != null else -23.0)
		angles.z = -sin(work_time / 0.48 * PI) * .62
	else:
		angles.z = -sin(work_time / 0.48 * PI) * .27
	held_tool.rotation = angles
	if grip_bone >= 0:
		var palm := _grip_pose()
		if work_time == 0.0 and fishing.phase == Fishing.Phase.IDLE:
			var wrist_turn := palm.basis.get_rotation_quaternion() * neutral_grip.inverse()
			var follow := 0.30 if tool == 1 else 0.65
			held_tool.quaternion = Quaternion.IDENTITY.slerp(wrist_turn, follow) * held_tool.quaternion
		var center := palm * Vector3(0, -0.022, 0) if hand_socket.bone_name == &"ToolGrip" else palm.origin
		held_tool.position = center - held_tool.basis * grip
	elif arm_r != null:
		var palm := arm_r.to_global(Vector3(0.294, 0.48, 0.118))
		held_tool.position = farmer.to_local(palm) - held_tool.basis * grip

func _refresh_tile(i: int) -> void:
	var state := tiles[i]
	if soils[i] == null:
		soils[i] = art.make("soil_tile")
		scene_objects.add_child(soils[i])
		soils[i].position = centers[i]
		soils[i].rotation.y = (i%4)*PI*.5
	soils[i].visible = state.tilled
	ground.plots[i].disabled = not state.tilled
	if state.tilled:
		_tint_soil(soils[i],bool(state.wet))
	if is_instance_valid(plants[i]):
		plants[i].hide()
		plants[i].queue_free()
	plants[i] = null
	var name_of_crop := str(state.crop)
	if name_of_crop.is_empty():
		return
	var prefix: String = {"草莓":"strawberry_", "卷心菜":"cabbage_", "白菜":"napa_"}[name_of_crop]
	var model := art.make(prefix+str(state.stage))
	scene_objects.add_child(model)
	model.position = centers[i] + Vector3.UP*.092
	model.rotation.y = sin(i*2.21 + .47)*.52 if name_of_crop == "草莓" else i*1.23
	model.scale = Vector3.ONE*(1.20 if int(state.stage)>0 else 1.07)
	plants[i] = model

func _tint_soil(node: Node, wet: bool) -> void:
	if node is MeshInstance3D:
		var inst := node as MeshInstance3D
		for surface in inst.mesh.get_surface_count():
			var original := inst.mesh.surface_get_material(surface) as StandardMaterial3D
			if original == null: continue
			var id := original.get_instance_id()
			if wet and not wet_mats.has(id):
				var modified := original.duplicate() as StandardMaterial3D
				modified.albedo_color = original.albedo_color.darkened(.39)
				modified.roughness = .41
				wet_mats[id] = modified
			inst.set_surface_override_material(surface,wet_mats[id] if wet else null)
	for child in node.get_children(): _tint_soil(child,wet)

func _build_marker() -> void:
	add_child(ring)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#FFE7A0")
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			for turn in [false,true]:
				var line := MeshInstance3D.new()
				var mesh := BoxMesh.new()
				mesh.size = Vector3(.19,.022,.030) if not turn else Vector3(.030,.022,.19)
				line.mesh = mesh
				line.material_override = material
				line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				line.position = Vector3(sx*(.49 if turn else .41),.113,sz*(.41 if turn else .49))
				ring.add_child(line)
	ring.hide()

func _cursor_ground(point: Vector2 = Vector2.INF, height: float = 0.0) -> Vector2:
	if not point.is_finite(): point=get_viewport().get_mouse_position()
	var hit = Plane(Vector3.UP,height).intersects_ray(camera.project_ray_origin(point),camera.project_ray_normal(point))
	if hit == null: return Vector2(999,999)
	return Vector2(hit.x,hit.z)

func _work_spot(index: int) -> Vector2:
	var center := Vector2(centers[index].x, centers[index].z)
	var closest := center
	var best := INF
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var stand: Vector2=center+direction*.55
		var distance := _feet().distance_squared_to(stand)
		if distance<best and _walkable(stand):
			best=distance
			closest=stand
	return closest

func _tile_at(p: Vector2, radius: float = .55, square: bool = true) -> int:
	var best := -1
	var distance := INF
	for i in centers.size():
		var at := Vector2(centers[i].x,centers[i].z)
		var offset := p-at
		if square and (absf(offset.x)>radius or absf(offset.y)>radius): continue
		var d := offset.length()
		if not square and d>radius:continue
		if d<distance:
			distance=d
			best=i
	return best

func _open_water(p: Vector2) -> bool:
	var from_bank := p.x - _river_bank(p.y)
	return from_bank > 0.08 and from_bank < RIVER_WIDTH - 0.08 and absf(p.y - BRIDGE_Z) > 0.63

func _target_at(screen_point: Vector2) -> int:
	var origin := camera.project_ray_origin(screen_point)
	var ray := camera.project_ray_normal(screen_point)
	var nearest := INF
	var index := -1
	for i in targets.size():
		var distance := targets[i].pick_distance(origin, ray)
		if distance < nearest:
			nearest = distance
			index = i
	return index

func _over_front_door(screen_point: Vector2) -> bool:
	if farmhouse == null: return false
	var origin := farmhouse.to_local(camera.project_ray_origin(screen_point))
	var direction := farmhouse.global_basis.inverse()*camera.project_ray_normal(screen_point)
	var hit = Plane(Vector3.BACK,1.72).intersects_ray(origin,direction)
	if hit == null or hit.y < .27: return false
	# The lower rectangle and semicircular fanlight share a jamb.
	return Vector2(hit.x-.61, maxf(0.0,hit.y-1.57)).length_squared() < .55*.55

func _visit_hint(target: FarmTarget) -> String:
	if target is GatherSpot:
		return (target as GatherSpot).hint(day)
	if target == cat:
		return cat.hint()
	if cat.has_bed:
		return "栗子的猫窝 · 它逛累了会回来打盹"
	return "爪印木牌 · 做猫窝    木材 %d/%d" % [wood, BED_WOOD]

func _update_hover(screen_point: Vector2 = Vector2.INF) -> void:
	if fishing.phase != Fishing.Phase.IDLE:
		return
	if not screen_point.is_finite():
		screen_point = get_viewport().get_mouse_position()
	var p := _cursor_ground(screen_point)
	selected_tile = _tile_at(p)
	hovered_target = _target_at(screen_point)
	interact_name = ""
	if hovered_target >= 0: interact_name = "visit"
	elif p.distance_to(CRATE)<.77: interact_name = "ship"
	elif p.distance_to(LOGS)<.79: interact_name = "wood"
	elif p.distance_to(DOOR)<.78 or _over_front_door(screen_point): interact_name = "sleep"
	elif p.x > 7.1:
		var water := _cursor_ground(screen_point, Fishing.WATER_LEVEL)
		var deck := _cursor_ground(screen_point, 0.24)
		var bridge_center := Vector2(_river_bank(BRIDGE_Z) + 1.23, BRIDGE_Z)
		var on_deck := Rect2(bridge_center - Vector2(1.7, 0.61), Vector2(3.4, 1.22)).has_point(deck)
		if not on_deck and _open_water(water):
			interact_name = "fish"
			hovered_water = water
	var tile_tool := tool != ROD_TOOL
	ring.visible = (selected_tile >= 0 and tile_tool) or hovered_target >= 0
	if hovered_target >= 0:
		ring.position = targets[hovered_target].global_position
		ring.scale = Vector3.ONE * (.72 if targets[hovered_target] == cat else 1.1)
	elif ring.visible:
		ring.scale = Vector3.ONE
		ring.position = centers[selected_tile]
	var nearby := _nearby_target() if interact_name.is_empty() and not ring.visible else -1
	if working_target == cat:
		hud.hint.text = "正在轻抚栗子"
	elif working_target == bed_site:
		hud.hint.text = "给栗子铺好软垫"
	elif working_target is GatherSpot:
		var spot := working_target as GatherSpot
		if not spot.available():
			hud.hint.text = spot.hint(day)
		else:
			hud.hint.text = "挥斧砍树" if spot.kind == GatherSpot.Kind.TREE else "摘下枝头的苹果"
	elif queued_action == "fish":
		hud.hint.text = "正在走向溪边 · 右键取消"
	elif queued_action == "visit":
		hud.hint.text = "正在走近%s · 右键取消" % _target_name(targets[queued_index])
	elif hovered_target >= 0:
		hud.hint.text = _visit_hint(targets[hovered_target])
	elif ring.visible:
		var t := tiles[selected_tile]
		var phase := "待翻地" if not t.tilled else "空耕地"
		if t.crop != "": phase = str(t.crop)+" · "+str(STAGES[t.crop][int(t.stage)])
		if t.wet: phase += " · 已浇水"
		hud.hint.text = phase+"    "+str(HUD.TOOLS[tool])
	elif interact_name != "":
		var shipping := "木箱 · 出售作物、水果、鱼和木材" if cat.has_bed else "木箱 · 出售作物、水果和鱼"
		hud.hint.text = {"ship":shipping,"wood":"柴堆 · 用斧头劈柴","sleep":"农舍 · 休息到明天","fish":"溪流 · 点击抛竿"}[interact_name]
	elif nearby >= 0:
		hud.hint.text = _visit_hint(targets[nearby])
	elif tool == ROD_TOOL:
		hud.hint.text = "点击右侧溪面，或在岸边按 E 抛竿"
	elif tool == AXE_TOOL:
		hud.hint.text = "点击田边的阔叶树砍木材"
	else:
		hud.hint.text = "点击田格使用"+str(HUD.TOOLS[tool]) if tool!=2 else "点击空耕地播下"+seed

	if working_target != null: ring.hide()

func _target_name(target: FarmTarget) -> String:
	if target is GatherSpot:
		return (target as GatherSpot).title
	if target == cat:
		return "栗子"
	return "猫窝" if cat.has_bed else "爪印木牌"

func _input(event: InputEvent) -> void:
	if not is_node_ready() or fishing.phase == Fishing.Phase.IDLE:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: fishing.hook()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed: fishing.cancel()
		else: return
	elif event is InputEventKey:
		match event.physical_keycode:
			KEY_SPACE, KEY_E:
				if event.pressed and not event.echo: fishing.hook()
			KEY_ESCAPE:
				if event.pressed: fishing.cancel()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not is_node_ready(): return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode
		if key>=KEY_1 and key<=KEY_6:
			_choose_tool(key-KEY_1)
		elif key==KEY_Q: _swap_seed()
		elif key==KEY_N: next_day()
		elif key==KEY_E or key==KEY_SPACE: _nearby()
		elif key==KEY_ESCAPE and queued_action in ["fish","visit"]: _cancel_path()
		else: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_path()
			return
		if event.button_index != MOUSE_BUTTON_LEFT:return
		_update_hover(event.position)
		if interact_name=="visit": _request_visit(hovered_target, event.position)
		elif interact_name=="ship":_plan_walk(CRATE+Vector2(0,.65),"ship")
		elif interact_name=="wood":_plan_walk(LOGS+Vector2(0,.65),"wood")
		elif interact_name=="sleep":_plan_walk(DOOR+Vector2(0,.68),"sleep")
		elif interact_name=="fish": _request_fishing(hovered_water)
		elif selected_tile>=0 and tool != ROD_TOOL:
			_plan_walk(_work_spot(selected_tile),"tile",selected_tile)
		else:
			_plan_walk(_cursor_ground(event.position))
		get_viewport().set_input_as_handled()

func _nearby_target() -> int:
	var p := _feet()
	var nearest := -1
	var distance := INF
	for i in targets.size():
		var d := targets[i].ground_point().distance_to(p)
		var preference := .12 if targets[i] == cat else 0.0
		if targets[i] is GatherSpot and (targets[i] as GatherSpot).kind == GatherSpot.Kind.ORCHARD:
			var orchard := targets[i] as GatherSpot
			for node in orchard.fruit:
				var fruit_point := Vector2(node.global_position.x, node.global_position.z)
				d = minf(d, p.distance_to(fruit_point))
		if d < targets[i].stand_distance + .28 and d < distance + preference:
			nearest = i
			distance = d
	if nearest >= 0 and (distance < p.distance_to(CRATE) or p.distance_to(CRATE) >= 1.15):
		return nearest
	return -1

func _nearby() -> void:
	if working_target != null:
		return
	_cancel_path()
	var nearest := _nearby_target()
	if nearest >= 0:
		_request_visit(nearest)
		return
	var p := _feet()
	if p.distance_to(CRATE)<1.15: _perform("ship")
	elif p.distance_to(LOGS)<1.17: _perform("wood")
	elif p.distance_to(DOOR)<.95: _perform("sleep")
	elif tool == ROD_TOOL:
		if absf(p.x - (_river_bank(p.y) + RIVER_WIDTH * 0.5)) > RIVER_WIDTH * 0.5 + 1.55:
			hud.show_feedback("点击右侧溪面，农夫会走到岸边")
			return
		var z := p.y
		if absf(z - BRIDGE_Z) < 1.15:
			z = BRIDGE_Z + (-1.5 if z < BRIDGE_Z else 1.5)
		_request_fishing(Vector2(_river_bank(z) + RIVER_WIDTH * 0.5, z))
	else:
		var i := selected_tile if selected_tile>=0 and p.distance_to(Vector2(centers[selected_tile].x,centers[selected_tile].z))<1.48 else _tile_at(p,1.37,false)
		if i>=0: _perform("tile",i)
		else: hud.show_feedback("走近田格、树或栗子，再按 E")

func _choose_tool(index: int) -> void:
	if index==2 and tool==2:
		_swap_seed()
		return
	_cancel_path()
	_end_target_work()
	fishing.cancel()
	tool=index
	_set_held_item()
	hud.select(tool)
	_update_hover()
	_dirty()

func _swap_seed() -> void:
	_cancel_path()
	_end_target_work()
	fishing.cancel()
	seed = SEEDS[(SEEDS.find(seed)+1) % SEEDS.size()]
	tool=2
	_set_held_item()
	hud.select(tool)
	_sync_hud()
	hud.show_feedback("准备播种"+seed)
	_dirty()

func _perform(action: String, index: int = -1) -> void:
	if action=="visit": _begin_visit(targets[index])
	elif action=="sleep":next_day()
	elif action=="ship":_ship()
	elif action=="fish":
		if tool != ROD_TOOL or not _in_cast_range():
			hud.show_feedback("再靠近溪边一点就能抛竿")
			return
		var direction := cast_point - _feet()
		farmer.rotation.y = atan2(direction.x, direction.y)
		work_time = 0.0
		walking = false
		_update_held_pose()
		fishing.cast(held_tool.get_node("Tip"), cast_point)
	elif action=="wood":
		if tool!=3: hud.show_feedback("选中斧头再来劈柴")
		elif last_wood_day==day: hud.show_feedback("今天的柴已经劈好了")
		else:
			last_wood_day=day
			wood+=1
			work_time=.42
			art.play_if_available(farmer_anim,["chop","harvest","采"])
			hud.show_feedback("收好了一份木柴")
			_sync_hud()
			_dirty()
	elif action=="tile" and index>=0 and index<tiles.size():
		_use_tile(index)

func _request_visit(index: int, pixel := Vector2.INF) -> void:
	if working_target != null: return
	_cancel_path()
	var target := targets[index]
	var point := target.ground_point()
	var stands: Array[Vector2] = []
	var spot := target as GatherSpot
	var orchard := spot != null and spot.kind == GatherSpot.Kind.ORCHARD
	if spot != null:
		if not spot.available():
			hud.show_feedback(spot.hint(day))
			return
		var needed := AXE_TOOL if spot.kind == GatherSpot.Kind.TREE else HARVEST_TOOL
		if tool != needed: _choose_tool(needed)
		if spot.kind == GatherSpot.Kind.ORCHARD:
			active_apple = spot.choose_apple(farmer.global_position, camera, pixel)
			apple_anchor = spot.fruit[active_apple].global_position
			var anchor := Vector2(apple_anchor.x, apple_anchor.z)
			var radial := point.direction_to(anchor)
			for i in 24:
				stands.append(anchor + radial.rotated(i * TAU/24) * .52)
	elif target == cat:
		stands = cat.pet_stands()
	if stands.is_empty():
		var d := _feet().distance_to(point)
		if absf(d - target.stand_distance) < .085:
			_begin_visit(target)
			return
		var radial := point.direction_to(_feet())
		if radial == Vector2.ZERO: radial = Vector2.RIGHT
		for i in 24:
			stands.append(point + radial.rotated(i * TAU / 24.0) * target.stand_distance)
	var camera_side := Vector2(camera.global_basis.x.x, camera.global_basis.x.z).normalized()
	var score := func(stand: Vector2) -> float:
		var side := absf(point.direction_to(stand).dot(camera_side))
		var signed_side := point.direction_to(stand).dot(camera_side)
		var hand_view := -1.18*signed_side if target is GatherSpot and (target as GatherSpot).kind == GatherSpot.Kind.TREE else 0.0
		return _feet().distance_to(stand) - .45 * side - hand_view
	stands.sort_custom(func(a: Vector2, b: Vector2): return score.call(a) < score.call(b))
	for stand in stands:
		if not _walkable(stand, .05) or (orchard and not spot.has_picking_space(stand)): continue
		if _feet().distance_to(stand) < .055 and (not orchard or spot.has_picking_space(_feet())):
			_begin_visit(target)
			return
		if _walk_to_stand(stand, index):
			return
	hud.show_feedback("这边过不去，换个方向靠近试试")

func _walk_to_apple(orchard: GatherSpot, stand: Vector2, index: int) -> bool:
	if orchard.picking_grid == null:
		# Use half-size cells for the narrow passages between the hanging spurs.
		var grid := AStarGrid2D.new()
		grid.cell_size = navigation.cell_size*.5
		grid.region = Rect2i(navigation.region.position*2,navigation.region.size*2)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var crown := Rect2(orchard.ground_point(),Vector2.ZERO)
		for fruit in orchard.fruit:
			crown = crown.expand(Vector2(fruit.global_position.x,fruit.global_position.z))
		crown = crown.grow(.85)
		for x in range(grid.region.position.x,grid.region.end.x):
			for z in range(grid.region.position.y,grid.region.end.y):
				var id := Vector2i(x,z)
				var at := grid.get_point_position(id)
				if not _walkable(at,.055) or (crown.has_point(at) and not orchard.has_picking_space(at,.065)):
					grid.set_point_solid(id)
		orchard.picking_grid = grid
	var grid := orchard.picking_grid
	var end := _nearest_cell(stand,grid)
	var last_step := grid.get_point_position(end)
	if last_step.distance_to(stand) > .36: return false
	for i in range(1,7):
		var at := last_step.lerp(stand,i/6.0)
		if not _walkable(at) or not orchard.has_picking_space(at): return false
	var path := grid.get_point_path(_nearest_cell(_feet(),grid),end)
	if path.is_empty(): return false
	if _feet().distance_to(path[0]) < .04: path.remove_at(0)
	if path.is_empty() or path[-1].distance_to(stand) > .008: path.append(stand)
	waypoints = path
	queued_action = "visit"
	queued_index = index
	return true

func _walk_to_stand(stand: Vector2, index: int) -> bool:
	var spot := targets[index] as GatherSpot
	if spot != null and spot.kind == GatherSpot.Kind.ORCHARD:
		return _walk_to_apple(spot,stand,index)
	var closed: Array[Vector2i] = []
	if targets[index] == cat:
		var center := Vector2i((cat.ground_point()/WALK_GRID).round())
		for x in range(center.x-2,center.x+3):
			for z in range(center.y-2,center.y+3):
				var cell := Vector2i(x,z)
				if navigation.region.has_point(cell) and not navigation.is_point_solid(cell) and cat.body_clearance(Vector2(cell)*WALK_GRID) < .43:
					navigation.set_point_solid(cell, true)
					closed.append(cell)
	var finish := Vector2(_nearest_cell(stand)) * WALK_GRID
	var accessible := finish.distance_to(stand) <= .32
	for i in range(1, 6):
		var step := finish.lerp(stand, i/5.0)
		if not _walkable(step) or (targets[index] == cat and cat.body_clearance(step) < .40):
			accessible = false
	if accessible:
		_plan_walk(stand, "visit", index)
	for cell in closed:
		navigation.set_point_solid(cell, false)
	if not accessible or queued_action != "visit": return false
	if waypoints[-1].distance_to(stand) > .008:
		waypoints.append(stand)
	return true

func _begin_visit(target: FarmTarget) -> void:
	if working_target != null: return
	var look := target.global_position
	var spot := target as GatherSpot
	if spot != null:
		if not spot.available(): return
		if spot.kind == GatherSpot.Kind.ORCHARD:
			if not spot.has_apple(active_apple): return
			look = spot.fruit[active_apple].global_position
		else:
			bark_contact = spot.contact_on_bark(farmer.global_position + Vector3.UP*.70)
			look = bark_contact
	elif target == cat:
		cat.begin_stroke(_feet())
		look = cat.fur_point(0.0)
	elif target == bed_site:
		if cat.has_bed:
			hud.show_feedback("软垫还留着栗子的爪印")
			return
		if wood < BED_WOOD:
			hud.show_feedback("做猫窝还缺 %d 份木材" % (BED_WOOD-wood))
			return
	var toward := Vector2(look.x,look.z) - _feet()
	var angle := .76 if target == cat else (.85 if spot and spot.kind == GatherSpot.Kind.ORCHARD else .21)
	farmer.rotation.y = atan2(toward.x, toward.y) + angle
	walking = false
	working_target = target
	contact_pending = true
	if spot and spot.kind == GatherSpot.Kind.TREE:
		var bark_local := farmer.to_local(bark_contact)
		var swing := (bark_local - Vector3(-.23,.67,.16)).normalized()
		chop_grip = bark_local - swing * AXE_EDGE.length()
		work_time = CHOP_TIME
	elif spot != null:
		work_time = PICK_TIME
	elif target == cat:
		work_time = PET_TIME
	else:
		work_time = .82
	if target == bed_site:
		art.play_if_available(farmer_anim, ["harvest"])
		if farmer_anim != null: farmer_anim.speed_scale = .62
	else:
		art.play_if_available(farmer_anim, ["idle"], true)
	if is_instance_valid(held_tool) and (target == cat or target == bed_site): held_tool.hide()

func _contact_target() -> void:
	contact_pending = false
	if working_target is GatherSpot:
		var spot := working_target as GatherSpot
		if spot.kind == GatherSpot.Kind.TREE:
			_sound(preload("res://assets/sounds/wood_knock.wav"))
			if spot.strike(day, farmer.global_position, bark_contact):
				wood += GatherSpot.WOOD_YIELD
				hud.show_feedback("收好木材 ×%d" % GatherSpot.WOOD_YIELD)
			else:
				hud.show_feedback(spot.hint(day))
		else:
			hand_apple = spot.pick_apple(active_apple, day)
			if hand_apple != null:
				farmer.add_child(hand_apple)
				hand_apple.global_transform = spot.fruit[active_apple].global_transform
				apples += 1
				_sound(preload("res://assets/sounds/apple_pluck.wav"))
				hud.show_feedback("摘到一个苹果 · 背包 %d 个" % apples)
	elif working_target == cat:
		hud.show_feedback(cat.pet(day))
		_sound(preload("res://assets/sounds/cat_purr.wav"))
	elif working_target == bed_site:
		wood -= BED_WOOD
		cat.go_to_bed()
		_show_bed()
		hud.show_feedback("猫窝做好了，栗子过来试它的新软垫了")
		_sound(preload("res://assets/sounds/wood_knock.wav"))
	_sync_hud()
	_dirty()

func _end_target_work() -> void:
	if working_target == null: return
	working_target = null
	contact_pending = false
	work_time = 0.0
	if is_instance_valid(hand_apple):
		hand_apple.hide()
		hand_apple.queue_free()
		hand_apple = null
	if farmer_anim != null: farmer_anim.speed_scale = 1.0
	if is_instance_valid(held_tool): held_tool.show()

func _sound(stream: AudioStream) -> void:
	effects.stream = stream
	effects.pitch_scale = randf_range(.94,1.06)
	effects.play()

func _show_bed() -> void:
	bed_sign.visible = not cat.has_bed
	bed_basket.visible = cat.has_bed
	bed_site.pick_volumes.clear()
	if cat.has_bed:
		bed_site.add_pick_volume(Vector3(0,.13,0), Vector3(.62,.15,.47))
	else:
		bed_site.add_pick_volume(Vector3(0,.32,-.06), Vector3(.34,.39,.27))

func _in_cast_range() -> bool:
	var feet := _feet()
	var from_center := absf(feet.x - (_river_bank(feet.y) + RIVER_WIDTH * 0.5))
	return from_center <= RIVER_WIDTH * 0.5 + 1.55 and feet.distance_to(cast_point) <= 3.65

func _request_fishing(water: Vector2) -> void:
	_end_target_work()
	if tool != ROD_TOOL:
		_choose_tool(ROD_TOOL)
	var z := clampf(water.y, FARM_BOUNDS.position.y - 0.8, FARM_BOUNDS.end.y + 0.75)
	var bank := _river_bank(z)
	cast_point = Vector2(clampf(water.x, bank + 0.68, bank + RIVER_WIDTH - 0.68), z)
	if _in_cast_range():
		_cancel_path()
		_perform("fish")
		return
	var shore_z := clampf(z, FARM_BOUNDS.position.y + 0.35, FARM_BOUNDS.end.y - 0.35)
	var east_side := _feet().x > _river_bank(_feet().y) + RIVER_WIDTH * 0.5
	var west := Vector2(_river_bank(shore_z) - 0.83, shore_z)
	var east := west + Vector2(RIVER_WIDTH + 1.66, 0)
	_plan_walk(east if east_side else west, "fish")
	if queued_action.is_empty():
		_plan_walk(west if east_side else east, "fish")
	if queued_action.is_empty():
		hud.show_feedback("这段溪岸被挡住了，点另一处水面试试")

func _on_fishing_phase(phase: int) -> void:
	hud.set_fishing_phase(phase)
	match phase:
		Fishing.Phase.CASTING:
			ring.hide()
			art.play_if_available(farmer_anim, ["cast", "water"])
		Fishing.Phase.WAITING:
			art.play_if_available(farmer_anim, ["fishhold", "idle"], true)
		Fishing.Phase.LANDING:
			art.play_if_available(farmer_anim, ["landfish", "fishhold"])
		Fishing.Phase.IDLE:
			_update_hover()

func _on_fishing_resolved(caught: bool, message: String) -> void:
	if caught:
		fish += 1
		_sync_hud()
		_dirty()
	hud.show_feedback(message)

func _use_tile(index: int) -> void:
	var t := tiles[index]
	var at := centers[index]
	var delta_to := at-farmer.position
	if delta_to.length_squared()>.01: farmer.rotation.y = atan2(delta_to.x,delta_to.z)
	match tool:
		0:
			if t.tilled: hud.show_feedback("这格土已经翻好了"); return
			t.tilled = true
			hud.show_feedback("土松好了，可以播种")
		1:
			if not t.tilled: hud.show_feedback("先用锄头翻土"); return
			if t.wet: hud.show_feedback("这格土今天已经浇过水"); return
			t.wet=true
			_droplets(at)
		2:
			if not t.tilled: hud.show_feedback("先用锄头翻土"); return
			if t.crop!="":hud.show_feedback("这一格已经种了"+str(t.crop)); return
			t.crop=seed
			t.stage=0
			hud.show_feedback("种下了"+seed)
		3:
			hud.show_feedback("点击田边的阔叶树砍木材，或去农舍左边劈柴")
			return
		4:
			if t.crop=="":hud.show_feedback("这里还没有作物"); return
			if int(t.stage)<int(MAX_STAGE[t.crop]):hud.show_feedback("作物还在长，浇水后休息到明天"); return
			if t.crop=="草莓":
				berries+=1
				t.stage=1
				hud.show_feedback("摘到一份草莓，植株还会再结果")
			else:
				if t.crop == "白菜":
					napa += 1
					_lift_napa(index)
					hud.show_feedback("收获一棵白菜")
				else:
					cabbages += 1
					hud.show_feedback("收获一颗卷心菜")
				t.crop = ""
				t.stage = 0
	work_time=.48
	if tool == 1: art.play_if_available(farmer_anim,["water","浇"])
	elif tool in [0,2,4]: art.play_if_available(farmer_anim,["harvest","pick","采"])
	_refresh_tile(index)
	if tool == 2:
		_sow_seeds(at)
		var sprout := plants[index] as Node3D
		sprout.hide()
		sprout.create_tween().tween_callback(sprout.show).set_delay(.25)
	_sync_hud()
	_dirty()

func _sow_seeds(at: Vector3) -> void:
	var grain := SphereMesh.new()
	grain.radius = .027
	grain.height = .078
	grain.radial_segments = 8
	grain.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#E6C381")
	grain.material = mat
	var hand_pos := farmer.to_global(_palm_local())
	for i in 4:
		var seed_grain := MeshInstance3D.new()
		seed_grain.mesh = grain
		scene_objects.add_child(seed_grain)
		seed_grain.global_position = hand_pos
		var finish := at+Vector3(cos(i*2.4)*.105,.115,sin(i*2.4)*.105)
		var arc := seed_grain.create_tween()
		arc.tween_property(seed_grain,"global_position",hand_pos.lerp(finish,.46)+Vector3.UP*.13,.10+i*.012)
		arc.tween_property(seed_grain,"global_position",finish,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		arc.tween_callback(seed_grain.queue_free)

func _lift_napa(index: int) -> void:
	var head := plants[index] as Node3D
	if not is_instance_valid(head): return
	plants[index] = null
	var end := farmer.to_global(Vector3(-.19,.46,.20))
	var lift := head.create_tween()
	lift.tween_property(head,"position",head.position+Vector3.UP*.23,.15).set_trans(Tween.TRANS_SINE)
	lift.tween_property(head,"global_position",end,.27).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lift.parallel().tween_property(head,"scale",Vector3.ONE*.06,.17).set_delay(.10)
	lift.tween_callback(head.queue_free)

func _droplets(at: Vector3) -> void:
	var start := held_tool.to_global(Vector3(.49,.442,0)) if is_instance_valid(held_tool) else farmer.to_global(Vector3(.45,.64,.38))
	var material := StandardMaterial3D.new()
	material.albedo_color=Color("#B8E7EF")
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := SphereMesh.new()
	mesh.radius=.026
	mesh.height=.075
	mesh.radial_segments=8
	mesh.rings=4
	for j in range(14):
		var finish:=at+Vector3(sin(j*2.4)*.13,.14,cos(j*2.4)*.13)
		var delay:=create_tween()
		delay.tween_interval(j*.020)
		delay.tween_callback(_release_drop.bind(start,finish,mesh,material))

func _release_drop(fallback: Vector3, finish: Vector3, mesh: SphereMesh, material: StandardMaterial3D) -> void:
	var start := fallback
	if tool == 1 and is_instance_valid(held_tool):
		start = held_tool.to_global(Vector3(.49,.442,0))
	var drop := MeshInstance3D.new()
	drop.mesh = mesh
	drop.material_override = material
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drop)
	drop.global_position = start
	var middle := start.lerp(finish,.42) + Vector3.UP*.19
	var tween := drop.create_tween()
	tween.tween_property(drop,"global_position",middle,.125)
	tween.tween_property(drop,"global_position",finish,.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(drop.queue_free)

func _ship() -> void:
	var sale:=berries*12+cabbages*8+napa*8+fish*FISH_PRICE+apples*APPLE_PRICE
	if cat.has_bed:
		sale += wood * WOOD_PRICE
	if sale==0:
		hud.show_feedback("木箱等着装今天的收成")
		return
	coins+=sale
	berries=0
	cabbages=0
	napa=0
	fish=0
	if cat.has_bed:
		wood = 0
	apples = 0
	_sync_hud()
	_dirty()
	hud.show_feedback("卖出收成，收到 %d 枚金币" % sale)

func next_day() -> void:
	_cancel_path()
	_end_target_work()
	fishing.cancel()
	day+=1
	for spot in gathering:
		spot.advance_day(day)
	if cat.has_bed:
		cat.go_to_bed()
	var grew:=0
	for i in tiles.size():
		var t:=tiles[i]
		if t.wet and t.crop!="" and int(t.stage)<int(MAX_STAGE[t.crop]):
			t.stage=int(t.stage)+1
			grew+=1
		t.wet=false
		_refresh_tile(i)
	_sync_hud()
	hud.show_feedback("春日清晨 · %d 株作物长大了" % grew if grew>0 else "新的一天，去田边看看吧")
	_dirty()
	_save_game()

func _sync_hud() -> void:
	hud.sync(day,seed,berries,cabbages,coins,wood,fish,apples,napa)
	hud.select(tool)

func _dirty() -> void:
	save_dirty=true
	save_timer=.45

func _save_game() -> void:
	if not saving or not save_dirty:return
	var trees := {}
	for spot in gathering:
		trees[spot.save_key] = spot.save_state()
	var state := {"version":2,"day":day,"tool":tool,"seed":seed,"berries":berries,"cabbages":cabbages,"napa":napa,"coins":coins,
		"wood":wood,"fish":fish,"last_wood":last_wood_day,"tiles":tiles,"x":farmer.position.x,"z":farmer.position.z,
		"apples":apples,"gathering":trees,"cat":{"bond":cat.bond,"last_pet_day":cat.last_pet_day,"bed":cat.has_bed}}
	var temp := SAVE_FILE+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return
	file.store_string(JSON.stringify(state))
	file.flush()
	file.close()
	var err:=DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(SAVE_FILE))
	if err==OK:save_dirty=false

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_FILE):return
	var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
	if not data is Dictionary or int(data.get("version",0)) not in [1,2]:return
	var data_tiles=data.get("tiles",[])
	if not data_tiles is Array or data_tiles.size()!=tiles.size():return
	for entry in data_tiles:
		if not entry is Dictionary or not entry.has_all(["crop","stage","wet","tilled"]):return
		if entry.crop!="" and not MAX_STAGE.has(entry.crop):return
	for i in tiles.size():
		var src:Dictionary=data_tiles[i]
		tiles[i]={"crop":str(src.crop),"tilled":bool(src.tilled),"wet":bool(src.wet),
			"stage":clampi(int(src.stage),0,int(MAX_STAGE.get(src.crop,0)))}
	day=maxi(1,int(data.get("day",1)))
	seed=str(data.get("seed","卷心菜"))
	if not MAX_STAGE.has(seed):seed="卷心菜"
	tool=int(data.get("tool",1))
	if tool < 0 or tool >= HUD.TOOLS.size(): tool = HARVEST_TOOL
	berries=maxi(0,int(data.get("berries",0)))
	cabbages=maxi(0,int(data.get("cabbages",0)))
	napa=maxi(0,int(data.get("napa",0)))
	coins=maxi(0,int(data.get("coins",0)))
	wood=maxi(0,int(data.get("wood",0)))
	apples=maxi(0,int(data.get("apples",0)))
	if int(data.version) == 1:
		coins += maxi(0,int(data.get("copper",0))) * 10
		_dirty()
	fish=maxi(0,int(data.get("fish",0)))
	last_wood_day=int(data.get("last_wood",0))
	var deposits = data.get("gathering", {})
	if deposits is Dictionary:
		for spot in gathering:
			var entry = deposits.get(spot.save_key, {})
			if entry is Dictionary:
				spot.restore(entry, day)
	var pet = data.get("cat", {})
	if pet is Dictionary:
		cat.restore(pet, day)
	_show_bed()
	var p:=Vector2(float(data.get("x",-.52)),float(data.get("z",1.27)))
	if _walkable(p):farmer.position=Vector3(p.x,0,p.y)

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or not is_node_ready() or closing:
		return
	closing = true
	save_dirty = true
	_save_game()
	if effects.playing:
		get_tree().paused = true
		effects.stop()
		# Give the audio mixer time to release the playing sample before shutdown.
		await get_tree().create_timer(.10, true, false, true).timeout
	get_tree().quit()

func _exit_tree() -> void:
	effects.stop()

func _physics_process(delta: float) -> void:
	feet_placement.restore_pose()
	for bone in action_bones:
		rig.set_bone_pose_rotation(bone, action_bones[bone])
	action_bones.clear()
	_move(delta)
	if fishing.phase != Fishing.Phase.IDLE:
		var lifting := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E)
		fishing.advance(delta, lifting)
	work_time = maxf(0.0, work_time - delta)
	if working_target != null and work_time <= 0.0: _end_target_work()
	cat.advance(delta, working_target == cat or (queued_action == "visit" and targets[queued_index] == cat), _feet())
	_animate_farmer(delta)
	feet_placement.place(farmer, ground, delta)
	hand.update_fingers((tool == AXE_TOOL or tool == ROD_TOOL) and is_instance_valid(held_tool) and held_tool.visible,delta)
	_pose_interaction()
	_update_held_pose()
	if working_target != null and contact_pending:
		var contact_time := .48
		if working_target == cat: contact_time = PET_TIME * .67
		elif working_target is GatherSpot:
			contact_time = CHOP_TIME * .40 if (working_target as GatherSpot).kind == GatherSpot.Kind.TREE else PICK_TIME * .49
		if work_time <= contact_time: _contact_target()
	if is_instance_valid(hand_apple):
		var held := farmer.to_global(_palm_local()+_apple_offset(farmer.to_local(apple_anchor)))
		var follow := smoothstep(.51,.64,1.0-work_time/PICK_TIME)
		hand_apple.global_position = apple_anchor.lerp(held,follow)
		var size := (working_target as GatherSpot).global_basis.x.length()
		hand_apple.global_basis = hand_apple.global_basis.orthonormalized().scaled(Vector3.ONE * size * lerpf(.06,1.0,smoothstep(.0,.16,work_time)))

func _apple_offset(branch: Vector3) -> Vector3:
	# Pick from the near, lower side of the apple and keep that contact
	# as the detached fruit settles into the open palm.
	return Vector3(branch.x,0,branch.z).normalized()*.119 + Vector3.UP*.066

func _palm_local() -> Vector3:
	if grip_bone >= 0:
		return _grip_pose() * Vector3(0,-.022,0)
	if arm_r != null: return farmer.to_local(arm_r.to_global(Vector3(.294,.48,.118)))
	return Vector3(-.25,.51,.15)

func _offset_bone(label: String, axis: Vector3, angle: float) -> void:
	if rig == null: return
	var bone := rig.find_bone(label)
	if bone < 0: return
	action_bones[bone] = rig.get_bone_pose_rotation(bone)
	var joint := rig.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var local_axis := (rig.global_basis.inverse() * farmer.global_basis * axis).normalized()
	rig.set_bone_pose_rotation(bone, (parent.inverse()*Quaternion(local_axis,angle)*joint).normalized())

func _reach_hand(target: Vector3, weight: float) -> void:
	if right_arm.is_empty():
		if arm_r != null:
			var shoulder := Vector3(.224,.73,.009)
			var start := Vector3(.294,.48,.118)-shoulder
			var end := arm_r.get_parent_node_3d().to_local(farmer.to_global(target))-shoulder
			var turn := Basis(Quaternion.IDENTITY.slerp(Quaternion(start.normalized(),end.normalized()),weight))
			arm_r.transform = Transform3D(turn, shoulder-turn*shoulder)
		return
	var elbow := right_arm[0]
	var shoulder := right_arm[1]
	var upper := rig.get_bone_global_pose(shoulder)
	var lower := rig.get_bone_global_pose(elbow)
	var hand := rig.to_local(farmer.to_global(_palm_local()))
	var goal := hand.lerp(rig.to_local(farmer.to_global(target)),weight)-upper.origin
	var first := lower.origin-upper.origin
	var second := hand-lower.origin
	var a := first.length()
	var b := second.length()
	var axis := goal.normalized()
	var distance := clampf(goal.length(),absf(a-b)+.0001,a+b-.0001)
	var along := (a*a-b*b+distance*distance)/(2.0*distance)
	var pole := (first - axis * first.dot(axis))
	if pole.length_squared() < .00008:
		pole = (rig.global_basis.inverse() * farmer.global_basis * Vector3(-.7,-.7,-.3)).slide(axis)
	var next_upper := axis*along + pole.normalized()*sqrt(maxf(0,a*a-along*along))
	var next_lower := axis*distance-next_upper
	var upper_q := Quaternion(first.normalized(),next_upper.normalized())*upper.basis.get_rotation_quaternion()
	var lower_q := Quaternion(second.normalized(),next_lower.normalized())*lower.basis.get_rotation_quaternion()
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(shoulder)).basis.get_rotation_quaternion()
	action_bones[shoulder] = rig.get_bone_pose_rotation(shoulder)
	action_bones[elbow] = rig.get_bone_pose_rotation(elbow)
	rig.set_bone_pose_rotation(shoulder,(parent.inverse()*upper_q).normalized())
	rig.set_bone_pose_rotation(elbow,(upper_q.inverse()*lower_q).normalized())

func _axe_windup() -> Basis:
	var handle := Vector3(-.21,.50,-.84).normalized()
	var blade := Vector3(.05,.93,.40).slide(handle).normalized()
	return Basis(blade, handle, blade.cross(handle))

func _axe_basis() -> Basis:
	var handle := Vector3(-.46,.60,.63).normalized()
	var blade := Vector3(.14,-.65,.78).slide(handle).normalized()
	var carrying := Basis(blade,handle,blade.cross(handle))
	var spot := working_target as GatherSpot
	if spot == null or spot.kind != GatherSpot.Kind.TREE: return carrying
	var phase := 1.0-work_time/CHOP_TIME
	var direction := (farmer.to_local(bark_contact)-chop_grip).normalized()
	var tangent := Vector3.DOWN.slide(direction).normalized()
	blade = (direction*AXE_EDGE.x + tangent*AXE_EDGE.y).normalized()
	handle = (direction*AXE_EDGE.y - tangent*AXE_EDGE.x).normalized()
	var hit := Basis(blade,handle,blade.cross(handle))
	var raised := _axe_windup()
	var swing := smoothstep(.38,.60,phase)
	return carrying.slerp(raised,smoothstep(0,.33,phase)).slerp(hit,swing).slerp(carrying,smoothstep(.72,1,phase))

func _pose_interaction() -> void:
	if working_target == cat:
		var t := 1.0-work_time/PET_TIME
		var weight := smoothstep(.01,.30,t)*(1.0-smoothstep(.78,1.0,t))
		var stroke := .5-.5*cos(clampf((t-.29)/.48,0,1)*TAU)
		_offset_bone("Spine",Vector3.RIGHT,.245*weight)
		_offset_bone("Head",Vector3.RIGHT,.14*weight)
		var fur := cat.fur_point(stroke)
		if hand.ready():
			hand.stroke(fur,cat.fur_normal(stroke),cat.head.global_basis.z,weight,action_bones)
		else:
			_reach_hand(farmer.to_local(fur),weight)
		return
	var spot := working_target as GatherSpot
	if spot == null:
		if is_instance_valid(held_tool) and held_tool.visible and hand.ready() and tool in [ROD_TOOL,AXE_TOOL]:
			var shaft := _axe_basis().y if tool == AXE_TOOL else Basis(Vector3.RIGHT,fishing.rod_pitch()).y
			hand.hold(farmer.global_basis*shaft,farmer,Vector3.INF,action_bones)
		return
	if spot.kind == GatherSpot.Kind.ORCHARD:
		var t := 1.0-work_time/PICK_TIME
		var reach := smoothstep(0,.44,t)
		var lower := smoothstep(.53,.94,t)
		_offset_bone("Chest",Vector3.RIGHT,.055*reach*(1.0-lower))
		_offset_bone("Head",Vector3(.74,0,.67).normalized(),-.13*reach*(1.0-lower))
		var branch := farmer.to_local(apple_anchor)
		var offset := _apple_offset(branch)
		var palm := (branch-offset).lerp(Vector3(-.26,.61,.22),lower)
		_reach_hand(palm,reach*(1.0-smoothstep(.92,1.0,t)))
		return
	var t := 1.0-work_time/CHOP_TIME
	var lift := smoothstep(0,.33,t)
	var cut := smoothstep(.38,.60,t)
	var release := smoothstep(.72,1.0,t)
	var brace := lift*(1.0-release)
	_offset_bone("Spine",Vector3.UP,(-.30+.51*cut)*brace)
	_offset_bone("Chest",Vector3.RIGHT,(-.09+.28*cut)*brace)
	_offset_bone("UpperArm.L",Vector3.RIGHT,(.38-.54*cut)*brace)
	var shaft := _axe_basis().y
	if hand.ready():
		var neutral := farmer.to_local(hand.carried_grip(farmer.global_basis*shaft,farmer))
		var target := neutral.lerp(Vector3(-.29,.895,.045),lift).lerp(chop_grip,cut).lerp(neutral,release)
		var pole := hand.REST_POLE.lerp(Vector3(-.89,.58,-.25),brace)
		hand.hold(farmer.global_basis*shaft,farmer,farmer.to_global(target),action_bones,pole)
	else:
		var palm := _palm_local().lerp(Vector3(-.29,.895,.045),lift)
		_reach_hand(palm.lerp(chop_grip,cut),1.0-release)

func _joint_turn(joint: Vector3, angle: float) -> Transform3D:
	var swing := Basis(Vector3.RIGHT, angle)
	return Transform3D(swing, joint - swing * joint)

func _pose_handmade_leg(thigh: Node3D, shin: Node3D, boot: Node3D, x: float, phase: float) -> float:
	var upper := -0.46 * cos(phase) if walking else 0.0
	var bend := 0.12 + 1.13 * maxf(0.0, -sin(phase)) ** 1.6 if walking else 0.0
	thigh.transform = _joint_turn(Vector3(x, 0.43, 0), upper)
	if shin == null or boot == null: return 0.0
	shin.transform = thigh.transform * _joint_turn(Vector3(x, 0.285, 0.006), bend)
	var roll := 0.40 * maxf(0.0, -cos(phase + 0.24)) if walking else 0.0
	boot.transform = shin.transform * _joint_turn(Vector3(x, 0.15, 0), roll - upper - bend)
	return minf((boot.transform * Vector3(x, 0.028, -0.073)).y, (boot.transform * Vector3(x, 0.028, 0.162)).y)

func _animate_farmer(delta: float) -> void:
	if farmer_anim != null:
		if work_time == 0.0 and fishing.phase == Fishing.Phase.IDLE:
			if walking and farmer_anim.has_animation("Walk"):
				var clip := &"WalkCarry" if held_tool != null and farmer_anim.has_animation("WalkCarry") else &"Walk"
				var animation := farmer_anim.get_animation(clip)
				if farmer_anim.current_animation != clip:
					var switching_grip := farmer_anim.current_animation in [&"Walk", &"WalkCarry"]
					animation.loop_mode = Animation.LOOP_LINEAR
					farmer_anim.play(clip, 0.13)
					if switching_grip: farmer_anim.seek(gait_phase * animation.length)
					else: gait_phase = 0.0
				var fraction := step_travel / stride_length
				gait_phase = fposmod(gait_phase + fraction, 1.0)
				farmer_anim.advance(fraction * animation.length)
				return
			art.play_if_available(farmer_anim, ["walk","run","走"] if walking else ["idle","stand","待机"], true)
		farmer_anim.advance(delta)
		return
	gait_phase = fposmod(gait_phase + step_travel / stride_length, 1.0)
	var phase := gait_phase * TAU
	var gait := cos(phase) if walking else 0.0
	if leg_l != null and leg_r != null:
		var left := _pose_handmade_leg(leg_l, shin_l, boot_l, -0.116, phase)
		var right := _pose_handmade_leg(leg_r, shin_r, boot_r, 0.116, phase + PI)
		farmer_art.position.y = -minf(left, right)
	if arm_l != null:
		arm_l.transform = _joint_turn(Vector3(-0.224, 0.73, 0.009), gait * 0.36)
	if arm_r != null:
		var pitch := -gait * (0.13 if held_tool != null else 0.36) - sin(work_time / 0.48 * PI) * 0.50
		if fishing.phase != Fishing.Phase.IDLE: pitch = -0.66
		arm_r.transform = _joint_turn(Vector3(0.224, 0.73, 0.009), pitch)

func _process(delta: float) -> void:
	time+=delta
	_update_hover()
	if fishing.phase != Fishing.Phase.IDLE:
		fishing.update_water(camera.global_basis.z)
		hud.update_fishing(fishing, camera.unproject_position(fishing.bobber.global_position), camera.unproject_position(farmer.global_position))
	for chicken in chickens:
		var f:=float(chicken.phase)
		var node:=chicken.node as Node3D
		var home:Vector2=chicken.home
		var moving := fmod(time+f,6.8)<3.6
		if moving:
			chicken.angle = float(chicken.angle)+delta*.75
		var a := float(chicken.angle)
		var bounce := absf(sin(time*4.1+f))*.012 if moving and chicken.animations==null else 0.0
		node.position=Vector3(home.x+sin(a)*.32,bounce,home.y+cos(a)*.20)
		node.rotation.y=atan2(cos(a)*.32,-sin(a)*.20)
		art.play_if_available(chicken.animations,["walk","走","idle"] if moving else ["peck","啄","idle"],true)
		if chicken.head!=null and not moving:
			(chicken.head as Node3D).rotation.x=maxf(0,sin(time*2.6+f))*.25
	if save_dirty and saving:
		save_timer-=delta
		if save_timer<=0:_save_game()

extends RefCounted

var scenes: Dictionary = {}
var finished_meshes: Dictionary = {}
var finishes: Dictionary = {}
var configurations: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/tripo_settings.json"))
var creek_materials: Dictionary = {}

func make(asset_name: String, optional_name: String = "") -> Node3D:
	var optional_path := "res://assets/tripo/%s.glb" % optional_name
	if not optional_name.is_empty() and ResourceLoader.exists(optional_path):
		var custom := _instance(optional_path)
		if custom != null:
			return _fit(custom, configurations.get(optional_name, {}))
	var handmade := _instance("res://assets/farm/%s.glb" % asset_name)
	if handmade != null:
		_apply_materials(handmade, asset_name)
	return handmade

func _apply_materials(node: Node, asset_name: String) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		if asset_name == "crown_pink":
			instance.extra_cull_margin = 0.6
		var mesh := instance.mesh
		if mesh != null and not finished_meshes.has(mesh.get_instance_id()):
			finished_meshes[mesh.get_instance_id()] = true
			for i in mesh.get_surface_count():
				var raw := mesh.surface_get_material(i) as StandardMaterial3D
				if raw == null: continue
				var key := raw.resource_name
				if (asset_name == "terrain" and key in ["sand","earth"]) or (asset_name == "stream_detail" and key.begins_with("Creek Gravel")):
					mesh.surface_set_material(i, _creek_material(raw))
					continue
				var wood := key in ["timber","wood","board","lightwood","deepwood","bark","bark2","end"]
				var painted := key in ["plaster","roof","tile","tile2","tile3","stone","stone2","stone3","hay","leaf","leaf2","leaf3","leaf4","pink","pink2","pink3"]
				var ground := asset_name=="terrain" and key in ["grass","dirt"]
				var vertex_painted := key in ["Orchard paint", "Orchard apple skin", "Strawberry skin", "Napa leaves"]
				var sakura := key in ["Sakura petals", "Sakura petals underleaf"]
				if not (ground or wood or painted or vertex_painted or sakura): continue
				if ground: key="meadow"
				if not finishes.has(key):
					var material := ShaderMaterial.new()
					if sakura:
						material.shader = preload("res://game/sakura.gdshader")
						material.set_shader_parameter("sprigs", raw.albedo_texture)
						material.set_shader_parameter("tint", Color("#E8C6D5") if key == "Sakura petals underleaf" else Color("#FFF3FC"))
					elif vertex_painted:
						material.shader = preload("res://game/orchard.gdshader")
						material.set_shader_parameter("roughness", raw.roughness)
					elif ground:
						material.shader = preload("res://game/meadow.gdshader")
					else:
						material.shader = preload("res://game/painted.gdshader")
						material.set_shader_parameter("tint",raw.albedo_color)
						material.set_shader_parameter("grain",1.0 if wood else 0.0)
					finishes[key]=material
				mesh.surface_set_material(i,finishes[key])
	for child in node.get_children():
		_apply_materials(child,asset_name)

func wet_bank_stone(model: Node3D) -> void:
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var surface := part.get_active_material(i) as StandardMaterial3D
			if surface != null:
				part.set_surface_override_material(i, _creek_material(surface))

func _creek_material(raw: StandardMaterial3D) -> ShaderMaterial:
	if not creek_materials.has(raw):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://game/creek_bed.gdshader")
		mat.set_shader_parameter("light_field", preload("res://assets/creek/sun_on_water.png"))
		mat.set_shader_parameter("tint",raw.albedo_color)
		if raw.albedo_texture:
			mat.set_shader_parameter("pigment",raw.albedo_texture)
		mat.set_shader_parameter("bed_sand",1.0 if raw.resource_name == "sand" else 0.0)
		mat.set_shader_parameter("soil_bank",raw.resource_name == "earth")
		creek_materials[raw] = mat
	return creek_materials[raw]

func _instance(path: String) -> Node3D:
	if not scenes.has(path):
		scenes[path] = load(path)
	var packed := scenes.get(path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate() as Node3D

func _mesh_bounds(node: Node, parent_transform: Transform3D, boxes: Array[AABB]) -> void:
	var relative := parent_transform
	if node is Node3D:
		relative = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		boxes.append(relative * (node as MeshInstance3D).get_aabb())
	for child in node.get_children():
		_mesh_bounds(child, relative, boxes)

func _fit(model: Node3D, spec: Dictionary) -> Node3D:
	var origin := Node3D.new()
	var align := Node3D.new()
	align.add_child(model)
	align.rotation.y = deg_to_rad(float(spec.get("yaw", 0.0)))
	origin.add_child(align)
	var boxes: Array[AABB] = []
	_mesh_bounds(align, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		return origin
	var bounds := boxes[0]
	for box in boxes.slice(1):
		bounds = bounds.merge(box)
	var extent := bounds.size.y if spec.get("axis", "height") == "height" else maxf(bounds.size.x, bounds.size.z)
	var factor := float(spec.get("meters", 1.0)) / maxf(extent, 0.00001)
	align.scale = Vector3.ONE * factor
	var center := bounds.get_center()
	align.position = -Vector3(center.x, bounds.position.y, center.z) * factor
	return origin

func animations(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := animations(child)
		if found != null:
			return found
	return null

func hand_socket(model: Node3D) -> BoneAttachment3D:
	for node in model.find_children("*","Skeleton3D",true,false):
		var skeleton := node as Skeleton3D
		var grip_index := skeleton.find_bone("ToolGrip")
		if grip_index == -1:
			for index in skeleton.get_bone_count():
				var original := skeleton.get_bone_name(index)
				var clean := str(original).to_lower().replace("_","").replace(".","").replace("-","")
				if clean.ends_with("righthand") or clean.ends_with("handr") or clean.ends_with("handright") or clean.ends_with("wristr") or clean.ends_with("rightwrist") or clean.ends_with("右手"):
					grip_index = index
					break
		if grip_index >= 0:
			var attachment := BoneAttachment3D.new()
			skeleton.add_child(attachment)
			attachment.bone_name = skeleton.get_bone_name(grip_index)
			return attachment
	return null

func play_if_available(player: AnimationPlayer, hints: Array, repeat: bool = false) -> bool:
	if player == null:
		return false
	for hint in hints:
		for clip in player.get_animation_list():
			if str(clip).to_lower().contains(str(hint)):
				var animation := player.get_animation(clip)
				if repeat and animation.loop_mode == Animation.LOOP_NONE:
					animation.loop_mode = Animation.LOOP_LINEAR
				if player.current_animation != clip or not player.is_playing():
					player.play(clip, 0.12)
				return true
	return false

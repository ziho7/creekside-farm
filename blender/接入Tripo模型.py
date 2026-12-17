"""Place the game-ready Tripo models in the editable Blender farm layout."""
import json
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


def import_asset(path, spec, library):
    collection = bpy.data.collections.new("Tripo · " + path.stem)
    collection["farm_slot"] = path.stem
    library.children.link(collection)
    objects_before = set(bpy.data.objects)
    collections_before = set(bpy.data.collections)
    actions_before = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(path))
    imported = set(bpy.data.objects) - objects_before
    rig = next((obj for obj in imported if obj.type == "ARMATURE"), None)
    if rig:
        # The game fits the bind-pose mesh once, before it starts playing the idle clip.
        rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    yaw = math.radians(spec.get("yaw", 0.0))
    rotation = Matrix.Rotation(yaw, 4, "Z")
    corners = [
        rotation @ obj.matrix_world @ Vector(corner)
        for obj in imported if obj.type == "MESH" for corner in obj.bound_box
    ]
    low = Vector(tuple(min(point[i] for point in corners) for i in range(3)))
    high = Vector(tuple(max(point[i] for point in corners) for i in range(3)))
    dimensions = high - low
    extent = dimensions.z if spec["axis"] == "height" else max(dimensions.x, dimensions.y)
    scale = spec["meters"] / extent
    root = bpy.data.objects.new(path.stem + " · 地面中心", None)
    root.empty_display_size = 0.12
    collection.objects.link(root)
    root.rotation_euler.z = yaw
    root.scale = (scale,) * 3
    root.location = -scale * Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    for obj in imported:
        for previous in list(obj.users_collection):
            previous.objects.unlink(obj)
        collection.objects.link(obj)
        if obj.parent is None:
            obj.parent = root
    for previous in set(bpy.data.collections) - collections_before:
        if not previous.all_objects:
            bpy.data.collections.remove(previous)
    if rig:
        rig.data.pose_position = "POSE"
        actions = set(bpy.data.actions) - actions_before
        for action in actions:
            action.use_fake_user = True
            if "idle" in action.name.lower():
                rig.animation_data.action = action
                if len(action.slots) == 1:
                    rig.animation_data.action_slot = action.slots[0]
        for track in rig.animation_data.nla_tracks:
            track.mute = True
    return collection


def align_ramp(coop, ramp):
    anchor = next((obj for obj in coop.instance_collection.objects
                   if obj.name.split(".")[0] == "RampAnchor"), None)
    if anchor is None:
        return
    transform = coop.matrix_world @ anchor.matrix_world
    threshold = transform.translation
    forward = transform.to_3x3() @ Vector((0, -1, 0))
    forward.z = 0
    forward.normalize()
    ramp.location.x = threshold.x + forward.x * 0.49
    ramp.location.y = threshold.y + forward.y * 0.49
    ramp.rotation_euler.z = math.atan2(forward.x, -forward.y)
    ramp.scale.z = max(0.01, threshold.z - ramp.location.z) / 0.472


def link_assets(game_dir):
    game = Path(game_dir)
    settings = json.loads((game / "game" / "tripo_settings.json").read_text(encoding="utf-8"))
    models = {slot: game / "assets" / "tripo" / (slot + ".glb") for slot in settings}
    if not any(path.is_file() for path in models.values()):
        return
    scene = bpy.context.scene
    layer = bpy.context.view_layer
    layout = bpy.data.collections["农场布局"]
    previous_active = layer.active_layer_collection
    layer.active_layer_collection = layer.layer_collection
    library = bpy.data.collections.new("Tripo 模型库")
    scene.collection.children.link(library)
    assets = {
        slot: import_asset(path, settings[slot], library)
        for slot, path in models.items() if path.is_file()
    }
    coop = None
    ramp = None
    for obj in layout.objects:
        previous = obj.instance_collection
        if previous is None:
            continue
        slot = previous.get("farm_slot", previous.name)
        if slot in assets:
            obj.instance_collection = assets[slot]
        if slot == "farmer":
            obj.scale = (1.08,) * 3
        if slot == "coop":
            coop = obj
        elif slot == "ramp":
            ramp = obj
    scene.frame_set(scene.frame_current)
    layer.update()
    if coop is not None and ramp is not None:
        align_ramp(coop, ramp)
    bpy.ops.object.select_all(action="DESELECT")
    layer.objects.active = None
    layer.active_layer_collection = previous_active
    layer.layer_collection.children[library.name].exclude = True
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.type = "MATERIAL"
    bpy.ops.file.pack_all()

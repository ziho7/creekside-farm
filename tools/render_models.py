"""Render catalog thumbnails from the distributed GLBs with Blender 5.2."""
from pathlib import Path
import math
import sys

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "media" / "models"
OUT.mkdir(parents=True, exist_ok=True)


def render(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=str(path))
    scene.frame_set(0)
    graph = bpy.context.evaluated_depsgraph_get()
    points = []
    for obj in scene.objects:
        if obj.type != "MESH" or not obj.visible_get():
            continue
        mesh = obj.evaluated_get(graph)
        transform = mesh.matrix_world
        points.extend(transform @ v.co for v in mesh.data.vertices)

    azimuth, elevation = 29, 24
    if path.stem == "farmer":
        azimuth, elevation = 18, 8
    elif path.stem == "hen":
        azimuth, elevation = 45, 15
    elif path.stem in ("terrain", "stream_detail", "soil_tile", "cat_bed"):
        elevation = 52
    azimuth, elevation = map(math.radians, (azimuth, elevation))
    view = Vector((math.sin(azimuth), -math.cos(azimuth), math.tan(elevation))).normalized()
    orientation = (-view).to_track_quat("-Z", "Y")
    projected = [orientation.inverted() @ p for p in points]
    lo = Vector(min(p[i] for p in projected) for i in range(3))
    hi = Vector(max(p[i] for p in projected) for i in range(3))
    size = max(hi.x - lo.x, (hi.y - lo.y) * 4 / 3) * 1.19
    target = orientation @ ((hi + lo) / 2)
    bpy.ops.object.camera_add(location=target + view * size * 3)
    scene.camera = camera = bpy.context.object
    camera.rotation_euler = orientation.to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = size
    camera.data.clip_start = size * 0.001
    camera.data.clip_end = size * 30

    floor = min(p.z for p in points)
    bpy.ops.mesh.primitive_plane_add(size=size * 25, location=(target.x, target.y, floor - 0.002 * size))
    backdrop = bpy.data.materials.new("Paper")
    backdrop.diffuse_color = (0.96, 0.87, 0.64, 1)
    bpy.context.object.data.materials.append(backdrop)
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.color = (0.84, 0.87, 0.92)
    for offset, power, radius in [((-1.6, -2, 3.1), 215, 2.2), ((1.5, 2, 2.4), 135, 1.9)]:
        pos = target + Vector(offset) * size
        bpy.ops.object.light_add(type="AREA", location=pos)
        lamp = bpy.context.object
        lamp.rotation_euler = (target - pos).to_track_quat("-Z", "Y").to_euler()
        lamp.data.energy = power * size ** 2
        lamp.data.shape = "DISK"
        lamp.data.size = radius * size

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.resolution_percentage = 100
    scene.render.resolution_x, scene.render.resolution_y = 432, 324
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 92
    scene.render.filepath = str(OUT / f"{path.parent.name}-{path.stem}.jpg")
    bpy.ops.render.render(write_still=True)


selected = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for group in ("tripo", "farm"):
    for model in sorted((ROOT / "assets" / group).glob("*.glb")):
        if not selected or f"{group}/{model.stem}" in selected:
            render(model)

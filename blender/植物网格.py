"""Mesh and vertex paint shared by the fruit trees and strawberry plants."""
import math

import bpy
from mathutils import Vector


UP = Vector((0, 0, 1))
SUN = Vector((-.45, -.45, .78)).normalized()


def rgb(code):
    return Vector(tuple(int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)))


def blend(a, b, amount):
    return a.lerp(b, max(0, min(1, amount)))


def axes(normal):
    seed = UP if abs(normal.z) < .93 else Vector((0, 1, 0))
    side = seed.cross(normal).normalized()
    return side, normal.cross(side)


class PaintedMesh:
    def __init__(self):
        self.points = []
        self.tints = []
        self.faces = []

    def point(self, position, tint):
        self.points.append(tuple(position))
        self.tints.append((*tint, 1.0))
        return len(self.points) - 1

    def join(self, first, second):
        for i in range(len(first)):
            j = (i + 1) % len(first)
            self.faces.append((first[i], first[j], second[j], second[i]))

    def finish(self, name, collection, material):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        mesh.update()
        colours = mesh.color_attributes.new(name="CanopyPaint", type="BYTE_COLOR", domain="POINT")
        colours.data.foreach_set("color_srgb", [v for rgba in self.tints for v in rgba])
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
        return obj


def stem(mesh, path, radii, dark, light):
    previous = None
    # A shared frame keeps the facets continuous around each bend.
    across, _ = axes((path[-1] - path[0]).normalized())
    for k, (point, radius) in enumerate(zip(path, radii)):
        tangent = (path[min(k + 1, len(path) - 1)] - path[max(0, k - 1)]).normalized()
        other = tangent.cross(across).normalized()
        side = other.cross(tangent)
        ring = []
        for i in range(6):
            a = i * math.tau / 6
            n = side * math.cos(a) + other * math.sin(a)
            ring.append(mesh.point(point + n * radius, blend(dark, light, .36 + .51 * n.dot(SUN))))
        if previous:
            mesh.join(previous, ring)
        previous = ring
    mesh.faces.append(tuple(previous))


def paint_material(name, roughness=.86):
    existing = bpy.data.materials.get(name)
    if existing:
        return existing
    material = bpy.data.materials.new(name)
    material.diffuse_color = (1, 1, 1, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    colours = material.node_tree.nodes.new("ShaderNodeVertexColor")
    colours.layer_name = "CanopyPaint"
    material.node_tree.links.new(colours.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Specular IOR Level"].default_value = .22
    return material

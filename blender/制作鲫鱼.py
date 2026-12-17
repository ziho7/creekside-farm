"""Editable crucian carp. The mouth is the line attachment and Tail pivots at the tail stock."""
import math

import bpy
import bmesh
from mathutils import Vector


def colour(hex_rgb):
    values = [int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v < 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values) + (1,)


class FishMesh:
    def __init__(self):
        self.points, self.faces, self.colours = [], [], []

    def point(self, xyz, tint):
        x, y, z = xyz
        self.points.append((x, -z, y))
        self.colours.append(colour(tint))
        return len(self.points) - 1

    def join_rings(self, rings):
        width = len(rings[0])
        for a, b in zip(rings, rings[1:]):
            for i in range(width):
                j = (i + 1) % width
                self.faces.append((a[i], a[j], b[j], b[i]))
        self.faces.extend([tuple(reversed(rings[0])), tuple(rings[-1])])

    def body(self, sections):
        rings = []
        for x, center, height, depth in sections:
            ring = []
            for i in range(24):
                a = i * math.tau / 24
                y = math.sin(a)
                palette = [(0.78, "537F78"), (0.42, "79A79B"), (0.04, "B0CBAC"),
                           (-0.48, "E5D59F"), (-1.01, "F8E9BE")]
                tint = next(t for level, t in palette if y >= level)
                ring.append(self.point((x, center + height*y, depth*math.cos(a)), tint))
            rings.append(ring)
        self.join_rings(rings)

    def fin(self, outline, thickness, root_tint, edge_tint):
        rings = []
        for side in (-1, 1):
            rings.append([self.point((x, y, z + side*thickness), root_tint if basal else edge_tint)
                          for x, y, z, basal in outline])
        self.join_rings(rings)

    def bead(self, center, radii, tint):
        rings = []
        for j in range(9):
            a = -math.pi*0.5 + math.pi * (0.002 + 0.996*j/8)
            ring = []
            for i in range(14):
                b = i*math.tau/14
                normal = (math.cos(a)*math.cos(b), math.sin(a), math.cos(a)*math.sin(b))
                ring.append(self.point(tuple(c + r*n for c, r, n in zip(center, radii, normal)), tint))
            rings.append(ring)
        self.join_rings(rings)

    def object(self, name, material, collection, pivot=(0, 0, 0)):
        mesh = bpy.data.meshes.new(name)
        origin = Vector((pivot[0], -pivot[2], pivot[1]))
        mesh.from_pydata([Vector(p) - origin for p in self.points], [], self.faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        colors = mesh.color_attributes.new(name="Flank colour", type="FLOAT_COLOR", domain="POINT")
        for sample, tint in zip(colors.data, self.colours):
            sample.color = tint
        for face in mesh.polygons:
            face.use_smooth = True
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
        obj.location = origin
        return obj


def build_carp(library):
    coll = bpy.data.collections.new("crucian_carp")
    library.children.link(coll)
    mat = bpy.data.materials.new("鲫鱼 · 青金鳞")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    vertex = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    vertex.layer_name = "Flank colour"
    mat.node_tree.links.new(vertex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Metallic"].default_value = 0.12
    bsdf.inputs["Roughness"].default_value = 0.42
    body = FishMesh()
    body.body([(0, 0, .012, .018), (-.036, .009, .055, .043), (-.103, .018, .103, .074),
               (-.192, .023, .136, .086), (-.289, .018, .143, .088), (-.388, .012, .111, .069),
               (-.459, .006, .066, .048), (-.504, .006, .035, .028), (-.527, .006, .028, .018)])
    body.fin([(-.161,.124,0,1),(-.218,.207,0,0),(-.255,.224,0,0),(-.3,.191,0,0),
              (-.353,.16,0,0),(-.412,.117,0,0),(-.438,.074,0,1),(-.307,.129,0,1)],
             .009, "759483", "C4A96E")
    body.fin([(-.317,-.104,0,1),(-.358,-.171,0,0),(-.423,-.144,0,0),(-.399,-.083,0,1)],
             .007, "BFA375", "DDA76D")
    for s in (-1, 1):
        body.fin([(-.159,-.006,s*.081,1),(-.183,-.04,s*.104,1),(-.249,-.081,s*.126,0),
                  (-.232,-.039,s*.117,0),(-.187,.004,s*.088,1)], .005, "9D9F75", "D8A772")
        body.bead((-.077,.037,s*.064), (.032,.033,.015), "F1C569")
        body.bead((-.073,.038,s*.077), (.019,.022,.012), "293F3B")
        body.bead((-.066,.047,s*.086), (.006,.006,.004), "FFF6D7")
        for row, (y, width) in enumerate([(.063,.082),(.027,.087),(-.01,.084)]):
            for col in range(3):
                x = -.189 - .039*col - .015*(row%2)
                body.bead((x, y, s*width), (.009,.004,.0026), "CFDABA")
    body.bead((-.005,-.006,0),(.014,.012,.024),"CBB385")
    fish = body.object("CarpBody", mat, coll)
    tail = FishMesh()
    tail.fin([(-.477,.043,0,1),(-.55,.036,0,1),(-.625,.091,0,0),(-.711,.125,0,0),
              (-.696,.061,0,0),(-.65,.005,0,0),(-.70,-.075,0,0),(-.703,-.106,0,0),
              (-.618,-.078,0,0),(-.549,-.026,0,1),(-.477,-.029,0,1)], .012, "91A587", "D99D67")
    tail.object("Tail", mat, coll, (-.483,.006,0)).parent = fish
    return coll

"""Build the rigid, poseable tabby and the gathering props for Creekside Farm.

Run in Blender's background mode with --python and this file's path.
Coordinates below are in Godot space, with +Y up and +Z toward the face.
"""
import math
import random
import struct
import wave
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector


OUT = Path(__file__).resolve().parents[1] / "assets" / "farm"
PALETTE = {
    "ginger": "E99949", "honey": "F2AE65", "stripe": "B76032", "cream": "FFF0CF",
    "ear": "ECA09A", "nose": "A95750", "eye": "383B31", "iris": "92AC78",
    "glint": "FFFAE5", "whisker": "D6AC83", "teal": "559D98", "seam": "AED5BA",
    "wood": "A16946", "wood_light": "CE9361", "wood_dark": "80533A", "ring": "BD885B",
    "cut": "F0C78F", "bark": "A8673D", "bark_light": "BC8150",
    "copper_light": "F2AA69",
}


def colour(code):
    values = [int(code[k:k + 2], 16) / 255 for k in (0, 2, 4)]
    return tuple(v / 12.92 if v < .04045 else ((v + .055) / 1.055) ** 2.4 for v in values) + (1,)


def material(key):
    name = "Creek " + key
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = colour(PALETTE[key])
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    shiny = key in ("copper", "copper_light", "metal", "edge", "eye")
    bsdf.inputs["Roughness"].default_value = .38 if shiny else .83
    bsdf.inputs["Metallic"].default_value = .28 if shiny and key != "eye" else 0
    return mat


def to_blender(p):
    return (p[0], -p[2], p[1])


class Part:
    """One rigid mesh, with a shared origin for all its painted pieces."""
    def __init__(self):
        self.points, self.faces, self.surfaces = [], [], []

    def face(self, indices, tint, smooth=False):
        self.faces.append(indices)
        self.surfaces.append((tint, smooth))

    def stack(self, rings, tint, smooth=False, caps=None):
        start = len(self.points)
        width = len(rings[0])
        for ring in rings:
            self.points.extend(to_blender(p) for p in ring)
        for j in range(len(rings) - 1):
            for i in range(width):
                a = start + j * width + i
                b = start + j * width + (i + 1) % width
                self.face((a, b, b + width, a + width), tint(j, i) if callable(tint) else tint, smooth)
        ends = caps or ((tint(0, 0), tint(len(rings) - 2, 0)) if callable(tint) else (tint, tint))
        self.face(tuple(reversed(range(start, start + width))), ends[0])
        end = start + (len(rings) - 1) * width
        self.face(tuple(range(end, end + width)), ends[1])

    def oval(self, p, r, tint, segments=24, latitudes=14):
        rings = []
        for j in range(latitudes + 1):
            lat = (j / latitudes - .5) * math.pi * .998
            rings.append([(p[0] + r[0] * math.cos(lat) * math.cos(i * math.tau / segments),
                           p[1] + r[1] * math.sin(lat),
                           p[2] + r[2] * math.cos(lat) * math.sin(i * math.tau / segments))
                          for i in range(segments)])
        self.stack(rings, tint, True)

    def tube(self, points, radii, tint, sides=10, smooth=True):
        points = list(map(Vector, points))
        rings = []
        for j, (p, radius) in enumerate(zip(points, radii)):
            axis = (points[min(j + 1, len(points) - 1)] - points[max(0, j - 1)]).normalized()
            guide = Vector((1, 0, 0)) if abs(axis.x) < .85 else Vector((0, 0, 1))
            u = axis.cross(guide).normalized()
            v = axis.cross(u)
            rings.append([p + radius * (u * math.cos(i * math.tau / sides) +
                                        v * math.sin(i * math.tau / sides)) for i in range(sides)])
        self.stack(rings, tint, smooth)

    def object(self, name, at=(0, 0, 0), parent=None):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        colours = list(dict.fromkeys(tint for tint, _ in self.surfaces))
        for tint in colours:
            mesh.materials.append(material(tint))
        for face, (tint, smooth) in zip(mesh.polygons, self.surfaces):
            face.material_index = colours.index(tint)
            face.use_smooth = smooth
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = parent
        obj.location = to_blender(at)
        return obj


def cat():
    body = Part()
    def coat(j, i):
        angle = (i + .5) * math.tau / 48
        z = math.cos(((j + .5) / 24 - .5) * math.pi) * math.sin(angle)
        if j < 8 or (z > .74 and j < 16):
            return "cream"
        return "ginger"
    body.oval((0, .005, -.025), (.205, .21, .355), coat, 48, 24)
    # Tapered ribbons follow the curved back continuously down both flanks.
    for stripe, arc in [(-.62,1.72),(-.24,2.00),(.16,1.83),(.49,1.52)]:
        ribbon = []
        for step in range(33):
            t = step/16 - 1
            a = arc*t
            mid = stripe + .115*math.sin(abs(a)*1.9) - .032*abs(t)
            width = .071*(1-abs(t)**1.8) + .002
            section = []
            for edge, lift in [(-1,.003),(1,.003),(1,-.003),(-1,-.003)]:
                z = mid+width*edge
                circle = math.sqrt(1-z*z)
                section.append(((.205+lift)*circle*math.sin(a), .005+(.21+lift)*circle*math.cos(a),
                                -.025+(.355+lift)*z))
            ribbon.append(section)
        body.stack(ribbon, "stripe", True)
    body.oval((0, .055, .18), (.177, .22, .152), "cream")
    torso = body.object("CatBody", (0, .335, 0))
    head = Part()
    head.oval((0, .098, .025), (.229, .199, .181), "honey", 32, 20)
    for side in (-1, 1):
        x = side
        ear_base = [(x*.049,.218,-.021), (x*.217,.189,-.013), (x*.181,.192,.078), (x*.079,.216,.090)]
        ear_tip = (x*.18,.395,-.025)
        head.stack([ear_base, [tuple(v*.035+t*.965 for v,t in zip(p,ear_tip)) for p in ear_base]], "ginger")
        pts = [(x*.087,.235,.068),(x*.185,.222,.053),(x*.176,.350,-.002)]
        head.stack([pts, [(a,b,c+.008) for a,b,c in pts]], "ear")
        head.oval((x*.068,.050,.175), (.089,.064,.058), "cream")
        for j in range(2):
            head.tube([(x*.143,.083-j*.031,.175),(x*.184,.103-j*.033,.143),
                       (x*.214,.130-j*.034,.094)], [.008,.013,.004], "stripe", 7)
            head.tube([(x*.082,.055-j*.015,.226),(x*.180,.049-j*.019,.222),
                       (x*.276,.063-j*.032,.211)], [.0045,.004,.0012], "whisker", 6)
        head.tube([(x*.05,.287,.059),(x*.048,.270,.106),(x*.053,.23,.15)],
                  [.007,.014,.004], "stripe", 8)
    nose = [(-.031,.085,.232),(.031,.085,.232),(0,.061,.243)]
    head.stack([nose, [(x,y,z+.012) for x,y,z in nose]], "nose")
    skull = head.object("CatHead", (0,.111,.228), torso)
    for side, suffix in [(-1,"L"),(1,"R")]:
        eye = Part()
        eye.oval((0,0,0),(.042,.055,.020),"eye")
        eye.oval((0,-.003,.013),(.030,.039,.012),"iris")
        eye.oval((0,.003,.023),(.014,.033,.006),"eye")
        eye.oval((-.011,.019,.027),(.009,.009,.005),"glint",12,8)
        eye.object("CatEye"+suffix,(side*.105,.143,.172),skull)
    tail = Part()
    path = [(0,0,0),(.013,.045,-.062),(.027,.125,-.111),(.052,.208,-.14),
            (.079,.291,-.145),(.108,.352,-.124),(.134,.392,-.082),
            (.156,.401,-.031),(.17,.383,.011),(.177,.36,.033)]
    bands = ["ginger","stripe","ginger","ginger","stripe","ginger","stripe","cream","cream"]
    tail.tube(path,[.064,.069,.063,.058,.054,.051,.047,.043,.033,.012],
              lambda j,i: bands[j],16)
    tail.object("CatTail",(0,.045,-.30),torso)
    for front, z in [("Front",.17),("Back",-.213)]:
        for side, suffix in [(-1,"L"),(1,"R")]:
            leg = Part()
            leg.oval((0,-.053,0),(.078,.130,.087) if front=="Back" else (.060,.117,.060),"ginger")
            leg.tube([(0,-.09,0),(0,-.158,.007),(0,-.210,.020)],[.058,.046,.044],
                     lambda j,i: "honey" if j==0 else "cream",14)
            leg.oval((0,-.214,.042),(.058,.040,.077),"cream",16,10)
            leg.object("Cat"+front+suffix,(side*.118,-.080,z),torso)


def hoop(x, y, z, rx, rz, n, turn=0):
    return [(x+rx*math.cos(i*math.tau/n+turn), y, z+rz*math.sin(i*math.tau/n+turn)) for i in range(n)]


def stump():
    p = Part()
    rings = [hoop(0,y,0,r,r*.94,13,.1) for y,r in [(.005,.42),(.11,.33),(.29,.286),(.32,.27)]]
    for ring in rings:
        for j,(x,y,z) in enumerate(ring):
            ring[j] = (x*(1+.12*math.sin(j*5.4)),y+.012*math.cos(j*1.5),z)
    p.stack(rings, lambda j,i: "bark_light" if i%4==1 else "bark",caps=("bark","cut"))
    for radius in [.10,.195]:
        p.stack([hoop(.017,.333,-.004,radius,radius*.86,18),
                 hoop(.017,.334,-.004,radius-.012,(radius-.012)*.86,18)],"ring",caps=("cut","cut"))
    for j in range(5):
        a=j*math.tau/5
        p.tube([(.22*math.cos(a),.116,.22*math.sin(a)),(.33*math.cos(a),.055,.33*math.sin(a)),
                (.46*math.cos(a),.022,.46*math.sin(a))],[.10,.078,.025],"bark",8)
    p.object("CutStump")


def cat_place(built):
    p=Part()
    if built:
        rings=[]
        for h,r in [(.034,.84),(.085,.97),(.24,1),(.254,.94),(.165,.87)]:
            ring=hoop(0,h,0,.60*r,.45*r,28)
            rings.append([(x,y-(.067*max(z/.45,0) if h>.16 else 0),z) for x,y,z in ring])
        p.stack(rings,lambda j,i: "wood_dark" if j==0 else "wood_light" if j==2 or i%4==0 else "wood")
        p.oval((0,.178,0),(.519,.096,.377),"teal",32,14)
        for j in range(26):
            a=j*math.tau/26
            p.tube([(.431*math.cos(a),.226,.307*math.sin(a)),
                    (.431*math.cos(a+.095),.227,.307*math.sin(a+.095))],[.007,.007],"seam",6)
        for side in [-1,1]:
            p.oval((side*.47,.124,.265),(.025,.023,.018),"copper_light",10,6)
    else:
        p.tube([(0,.005,-.11),(0,.64,-.11)],[.041,.039],"wood_dark",8)
        plaque=[(-.25,.32,-.13),(.22,.32,-.13),(.27,.40,-.13),(.245,.625,-.13),
                (-.17,.66,-.13),(-.265,.59,-.13)]
        p.stack([plaque,[(x,y,z+.095) for x,y,z in plaque]],"wood_light")
        p.oval((0,.443,-.028),(.08,.056,.013),"wood_dark",18,12)
        for x,y in [(-.108,.513),(-.048,.554),(.037,.558),(.106,.52)]:
            p.oval((x,y,-.027),(.029,.039,.011),"wood_dark",12,8)
        for x,z in [(-.12,.10),(.056,.15)]:
            p.tube([(x-.12,.052,z),(x+.21,.058,z+.13)],[.046,.05],"wood_light",7)
    p.object("QuiltedBasket" if built else "PawSign")


def build_assets():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in [("tabby_cat",cat),("tree_stump",stump),
                       ("cat_bed",lambda: cat_place(True)),("cat_sign",lambda: cat_place(False))]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        make()
        bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                                  export_animations=False,export_cameras=False,export_lights=False)

    audio_dir = OUT.parent / "sounds"
    audio_dir.mkdir(exist_ok=True)
    rng = random.Random(18)
    for name, duration in [("wood_knock", .26), ("apple_pluck", .30), ("cat_purr", .94)]:
        samples = bytearray()
        low_noise = 0.0
        for i in range(round(duration * 22050)):
            t = i / 22050
            noise = rng.uniform(-1, 1)
            low_noise += .09 * (noise - low_noise)
            if name == "wood_knock":
                v = .53*math.sin(math.tau*173*t)*math.exp(-28*t)
                v += (.30*math.sin(math.tau*377*t)+.26*noise)*math.exp(-56*t)
            elif name == "apple_pluck":
                # The stem pops once, followed by a short, softer brush of leaves.
                v = .35*math.sin(math.tau*(610*t-890*t*t))*math.exp(-66*t)
                v += .20*(noise-low_noise)*math.exp(-95*t)
                v += .15*(noise-low_noise)*math.exp(-((t-.095)/.048)**2)
            else:
                pulse = (.50+.50*math.sin(math.tau*(26*t+.13*math.sin(6*t))))**2
                v = (.26*math.sin(math.tau*109*t)+.72*low_noise)*(.19+.81*pulse)*math.sin(math.pi*t/duration)**.65
            envelope = min(1, t/.003, (duration-t)/.018)
            samples.extend(struct.pack("<h", round(26000*v*envelope)))
        with wave.open(str(audio_dir/(name+".wav")), "wb") as stream:
            stream.setparams((1,2,22050,0,"NONE","not compressed"))
            stream.writeframes(samples)


if __name__ == "__main__":
    build_assets()

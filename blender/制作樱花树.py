"""A spreading spring cherry. Each flowering spray grows from a modelled branch."""
import math
import random
from pathlib import Path

import bpy
from mathutils import Vector
from 植物网格 import UP, SUN, PaintedMesh, axes, blend, paint_material, rgb


# Positions and radii of the leader and its seven forks, from the roots toward the tips.
LIMBS = (
    ((.00,.03,-.055,.285),(-.08,.035,.20,.230),(-.17,.05,.65,.196),(-.10,.03,.99,.171),
     (.055,.035,1.30,.148),(.035,.10,1.60,.118),(-.16,.20,1.96,.096),
     (-.32,.26,2.32,.067),(-.26,.26,2.58,.049),(-.45,.23,2.85,.018)),
    ((-.12,.035,.94,.153),(-.37,.018,1.24,.132),(-.68,-.07,1.50,.102),
     (-.89,-.14,1.77,.077),(-1.18,-.09,1.91,.048),(-1.39,-.13,2.08,.017)),
    ((.01,.03,1.24,.143),(.28,-.04,1.45,.122),(.52,-.17,1.78,.096),
     (.83,-.25,1.82,.079),(1.08,-.36,1.94,.050),(1.38,-.42,2.14,.017)),
    ((.018,.09,1.55,.101),(.29,.24,1.82,.090),(.54,.38,2.10,.073),
     (.78,.43,2.38,.045),(.98,.52,2.54,.017)),
    ((-.16,.20,1.96,.078),(-.20,-.02,2.16,.062),(-.44,-.33,2.34,.045),(-.53,-.61,2.39,.016)),
    ((-.68,-.07,1.50,.085),(-.72,.17,1.67,.068),(-.91,.44,1.91,.055),
     (-.84,.61,2.22,.041),(-1.09,.71,2.43,.014)),
    ((.28,.24,1.82,.072),(.26,.48,2.04,.058),(.12,.70,2.25,.041),(.10,.80,2.49,.014)),
    ((.51,-.16,1.77,.069),(.49,-.42,1.88,.051),(.59,-.60,1.92,.036),(.73,-.76,1.84,.012)),
)

# Flowering laterals are placed at named forks, leaving open windows between the limbs.
# Each row gives a limb, joint, offset to its spray, half-spread, and number of twig tips.
FANS = (
    (0,-1,(-.12,.02,.095),.35,5), (0,-3,(.22,-.09,.23),.33,4),
    (0,-3,(-.37,-.14,.12),.33,4), (1,-1,(-.04,-.07,.08),.33,4),
    (1,-2,(-.12,-.28,.10),.29,3), (1,-3,(.02,.13,.32),.31,3),
    (2,-1,(.02,-.08,.07),.31,4), (2,-2,(.08,.14,.25),.32,4),
    (2,-3,(-.06,-.20,.14),.27,3), (3,-1,(.07,.05,.13),.37,4),
    (3,-2,(-.12,-.08,.28),.34,4), (4,-1,(-.06,-.04,.11),.34,4),
    (5,-1,(-.04,.06,.14),.33,4), (6,-1,(.02,.09,.15),.33,4),
    (7,-1,(.02,-.07,.005),.27,3),
    (0,-4,(.22,-.10,.21),.27,3), (4,-2,(.09,-.14,.13),.28,3),
)

# Opaque bounds and the stem base in the 1254-square RGBA atlas, in image pixels.
SPRAYS = ((12,32,571,592,279,586), (612,73,1240,592,764,586),
          (31,683,601,1157,348,1151), (640,652,1216,1157,884,1150))
BARK, BARK_LIGHT = rgb("63433F"), rgb("AA8064")
LENTICEL, BUD, BUD_TIP = rgb("BC987D"), rgb("99566C"), rgb("D88799")


def spline(a, b, c, d, t):
    return .5*((2*b) + (-a+c)*t + (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t)


def branch(mesh, knots, rng, sides=9, markings=False):
    points = [Vector(k[:3]) for k in knots]
    radii = [k[3] for k in knots]
    path, widths = [], []
    for i in range(len(points)-1):
        steps = max(2, math.ceil((points[i+1]-points[i]).length/.092))
        for j in range(steps):
            t = j/steps
            path.append(spline(points[max(i-1,0)],points[i],points[i+1],points[min(i+2,len(points)-1)],t))
            widths.append((1-t)*radii[i]+t*radii[i+1])
    path.append(points[-1])
    widths.append(radii[-1])
    normal, _ = axes((path[1]-path[0]).normalized())
    turn = rng.uniform(0, math.tau)
    previous = []
    for i, (p, radius) in enumerate(zip(path,widths)):
        tangent = (path[min(i+1,len(path)-1)]-path[max(0,i-1)]).normalized()
        across = tangent.cross(normal).normalized()
        normal = across.cross(tangent).normalized()
        ring = []
        flute_depth = .043 + .054*min(1, radius/.20)
        for k in range(sides):
            a = math.tau*k/sides
            radial = normal*math.cos(a) + across*math.sin(a)
            flute = flute_depth*math.sin(5*a+turn+.08*i) + .019*math.cos(3*a-.12*i)
            shade = .47 + .34*radial.dot(SUN) + .17*math.sin(a*5+.12*i+turn) + .065*math.sin(3*a-.16*i)
            ring.append(mesh.point(p+radial*radius*(1+flute),blend(BARK,BARK_LIGHT,shade)))
        if previous:
            mesh.join(previous,ring)
        previous=ring
        if markings and radius>.046 and i%2==0:
            # Slender transverse lenticels are characteristic of cherry bark.
            for k in range(2 if radius>.16 else 1):
                a = rng.uniform(0,math.tau)
                center = p + tangent*rng.uniform(-.018,.018)
                half_angle = rng.uniform(.14,.40)
                height = rng.uniform(.003,.007)
                strip = []
                for j in range(5):
                    u = j/2-1
                    phi = a + u*half_angle
                    rr = radius*(1.010+flute_depth*math.sin(5*phi+turn+.08*i)+.019*math.cos(3*phi-.12*i))
                    surface = center + rr*(normal*math.cos(phi)+across*math.sin(phi))
                    tint = blend(BARK_LIGHT,LENTICEL,.30+.36*(1-abs(u)))
                    h = height*(1.03-abs(u))
                    strip.append((mesh.point(surface-tangent*h,tint),mesh.point(surface+tangent*h,tint)))
                mesh.faces.extend((a0,b0,b1,a1) for (a0,a1),(b0,b1) in zip(strip,strip[1:]))
    mesh.faces.append(tuple(previous))


def bud(mesh, base, axis, size):
    side, across = axes(axis)
    previous = []
    for h,w,tint in ((0,.16,BARK),(.24,.39,BUD),(.67,.47,BUD_TIP),(.94,.20,BUD_TIP),(1,.025,BUD_TIP)):
        ring = []
        for k in range(7):
            a = math.tau*k/7
            ring.append(mesh.point(base + size*(axis*h + w*(side*math.cos(a)+across*math.sin(a))),tint))
        if previous:
            mesh.join(previous,ring)
        previous=ring
    mesh.faces.append(tuple(previous))


def petal_material(image, shaded):
    name = "Sakura petals underleaf" if shaded else "Sakura petals"
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    shader = mat.node_tree.nodes.get("Principled BSDF")
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.extension = "CLIP"
    tint = mat.node_tree.nodes.new("ShaderNodeMixRGB")
    tint.blend_type = "MULTIPLY"
    tint.inputs[0].default_value = 1
    tint.inputs[2].default_value = (.79,.61,.66,1) if shaded else (1,1,1,1)
    mat.node_tree.links.new(tex.outputs["Color"],tint.inputs[1])
    mat.node_tree.links.new(tint.outputs["Color"],shader.inputs["Base Color"])
    # A threshold creates a glTF MASK material with depth-writing, shadow-casting petals.
    cut = mat.node_tree.nodes.new("ShaderNodeMath")
    cut.operation = "GREATER_THAN"
    cut.inputs[1].default_value = .43
    mat.node_tree.links.new(tex.outputs["Alpha"],cut.inputs[0])
    mat.node_tree.links.new(cut.outputs[0],shader.inputs["Alpha"])
    shader.inputs["Roughness"].default_value = .84
    shader.inputs["Specular IOR Level"].default_value = .14
    return mat


class FlowerSprays:
    def __init__(self):
        self.points, self.uvs, self.faces, self.slots = [], [], [], []
        self.pivots, self.normals = [], []

    def add(self, root, normal, kind, size, slant, shaded, rng):
        x0,y0,x1,y1,xb,yb = SPRAYS[kind]
        stem_x, stem_y = (xb-x0)/(x1-x0), (y1-yb)/(y1-y0)
        normal = normal.normalized()
        farm_view = Vector((.05,-.74,.67)).normalized()
        angle = normal.angle(farm_view)
        if angle > 1.03:
            normal = normal.slerp(farm_view, (angle-1.03)/angle)
        height_axis = (UP-normal*normal.z).normalized()
        side = height_axis.cross(normal).normalized()
        vertical = height_axis*math.cos(slant) + side*math.sin(slant)
        width_axis = vertical.cross(normal).normalized()
        width = size*(x1-x0)/(y1-y0)
        mirrored = rng.random() < .5
        root_u = 1-stem_x if mirrored else stem_x
        twist = rng.uniform(-.24,.24)
        # Store the twig attachment in a second UV set. Two 11-bit words survive half-float
        # mesh compression; the first UV set and base colour stay usable in any glTF viewer.
        qx = round((root.x+2)*255/4)
        qh = round((root.z-1.25)*127/2.2)
        qz = round((-root.y+1.5)*127/3)
        assert 0 <= qx <= 255 and 0 <= qh <= 127 and 0 <= qz <= 127
        pivot_uv = ((qx*8 + qz%8)/2048, 1-(qh*16 + qz//8)/2048)
        start = len(self.points)
        for j in range(5):
            v = j/4
            for i in range(5):
                u = i/4
                bend = size*(.15*math.sin(math.pi*v)*(1-1.3*(u-root_u)**2)+twist*(u-root_u)*v*v)
                p = root + width_axis*width*(u-root_u) + vertical*size*(v-stem_y) + normal*bend
                self.points.append(tuple(p))
                self.pivots.append(pivot_uv)
                self.normals.append(tuple(normal))
                atlas_u = 1-u if mirrored else u
                self.uvs.append(((x0+(x1-x0)*atlas_u)/1254, 1-(y1-(y1-y0)*v)/1254))
        for j in range(4):
            for i in range(4):
                a = start+5*j+i
                self.faces.append((a,a+1,a+6,a+5))
                self.slots.append(int(shaded))

    def finish(self, collection, materials):
        mesh = bpy.data.meshes.new("Flowering cherry sprays")
        mesh.from_pydata(self.points,[],self.faces)
        mesh.update()
        uv = mesh.uv_layers.new(name="Spray atlas")
        for loop in mesh.loops:
            uv.uv[loop.index].vector = self.uvs[loop.vertex_index]
        pivots = mesh.uv_layers.new(name="Twig attachments")
        for loop in mesh.loops:
            pivots.uv[loop.index].vector = self.pivots[loop.vertex_index]
        mesh.uv_layers.active_index = 0
        for material in materials:
            mesh.materials.append(material)
        mesh.polygons.foreach_set("material_index",self.slots)
        mesh.polygons.foreach_set("use_smooth",[True]*len(self.faces))
        mesh.normals_split_custom_set_from_vertices(self.normals)
        obj=bpy.data.objects.new(mesh.name,mesh)
        collection.objects.link(obj)


def build_cherry(library, atlas_path):
    wood_col=bpy.data.collections.new("cherry_trunk")
    crown=bpy.data.collections.new("crown_pink")
    library.children.link(wood_col)
    library.children.link(crown)
    wood, buds, flowers = PaintedMesh(), PaintedMesh(), FlowerSprays()
    rng=random.Random(7429)
    for i, limb in enumerate(LIMBS):
        branch(wood,limb,rng,14 if i==0 else 10,markings=True)
    for i in range(6):
        a = math.tau*i/6+rng.uniform(-.27,.27)
        direction=Vector((math.cos(a),math.sin(a),0))
        toe=direction*rng.uniform(.30,.44)
        branch(wood,[(.0,.03,.14,.103),(*(direction*.20+UP*.065),.073),
                     (*(toe-UP*.014),.017)],rng,8)
    for fan_index,(limb,joint,offset,spread,count) in enumerate(FANS):
        anchor=Vector(LIMBS[limb][joint][:3])
        center=anchor+Vector(offset)
        radial=Vector((center.x,center.y,0)).normalized()
        side=UP.cross(radial).normalized()
        fan_tilt=rng.uniform(-.16,.23)
        for j in range(count):
            u=2*j/(count-1)-1+rng.uniform(-.10,.10)
            end=center+side*(spread*u)+radial*rng.uniform(.07,.19)+UP*(.09*(1-u*u)+rng.uniform(-.10,.11))
            elbow=anchor.lerp(end,.54) + UP*(.085+rng.uniform(-.03,.02))
            branch(wood,[(*anchor,.022),(*elbow,.016),(*end,.0055)],rng,6)
            bearing=(radial + side*(u*.67)).normalized()
            slant = u*.66 + fan_tilt + rng.uniform(-.42,.42)
            if limb in (1,2,7) and j%3==0:
                slant += .50 if slant>=0 else -.50
            # Full bunches belong to the forks and more open blossoms are at their outer tips.
            base=elbow.lerp(end,.21)
            cross=UP.cross(bearing)
            # A growing tip carries an upper fan, a hanging side spray and an outward-facing
            # bunch at different depths. A crown holds its volume from across the stream.
            upper=UP + bearing*.34 + cross*rng.uniform(-.45,.45)
            front=Vector((.12,-.70,.80)) + bearing*.30 + cross*rng.uniform(-.26,.26)
            outer=bearing + UP*rng.uniform(.67,1.22) + cross*rng.uniform(-.51,.51)
            inner=elbow.lerp(end,.62) - UP*.025 + cross*.06
            flowers.add(base,upper,0 if j%3 else 2,rng.uniform(.42,.57),
                        slant*.72+.63,(fan_index+j)%3==0,rng)
            flowers.add(inner,front,(0,1,3,0,2)[(fan_index+j)%5],rng.uniform(.39,.52),
                        -.61+slant,False,rng)
            kind=(1,2,0,3,2,0,3)[(2*fan_index+j)%7]
            flowers.add(end,outer,kind,rng.uniform(.32,.46),slant-.25,False,rng)
            if j%2==0:
                back=Vector((-.10,.78,.90)) + bearing*.35 - cross*.28
                flowers.add(elbow+UP*.025,back,0,rng.uniform(.42,.56),slant+.18,True,rng)
            if (j+fan_index)%3==0:
                tip=elbow+side*(.13 if j%2 else -.13)+UP*rng.uniform(.055,.11)
                branch(wood,[(*elbow,.010),(*tip,.0035)],rng,6)
                bud(buds,tip,(UP+side*.61).normalized(),rng.uniform(.042,.064))
    wood.finish("Cherry trunk and boughs",wood_col,paint_material("Orchard paint"))
    buds.finish("Cherry buds",crown,paint_material("Orchard paint"))
    image=bpy.data.images.load(str(Path(atlas_path).resolve()),check_existing=True)
    image.name = "Sakura sprigs"
    image.pack()
    flowers.finish(crown,[petal_material(image,False),petal_material(image,True)])
    return [wood_col,crown]

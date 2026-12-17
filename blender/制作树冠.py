"""Apple tree crowns for Creekside Farm, in Blender's Z-up coordinates."""
import math
import random

import bpy
from mathutils import Vector
from 植物网格 import UP, SUN, PaintedMesh, axes, blend, paint_material, rgb, stem


GOLDEN_ANGLE = math.pi * (3 - math.sqrt(5))

# Each envelope belongs to one of the apple tree’s fruit-bearing forks.
APPLE_FORKS = (
    (-.96, -.10, 2.15, .43, .49, .40), (-.64, -.65, 2.12, .53, .44, .37),
    (.03, -.78, 2.36, .52, .48, .39), (.73, -.59, 2.08, .49, .47, .38),
    (.96, .15, 2.37, .47, .50, .40), (.51, .69, 2.31, .48, .48, .42),
    (-.24, .73, 2.44, .53, .48, .42), (-.85, .49, 2.39, .45, .46, .39),
    (-.44, -.22, 2.72, .51, .50, .44), (.35, .05, 2.78, .53, .52, .41),
    (-.15, .23, 3.01, .44, .43, .31),
)
WOOD_DARK, WOOD_LIGHT = rgb("725037"), rgb("A67D4D")


def twig(mesh, path, radii):
    stem(mesh, path, radii, WOOD_DARK, WOOD_LIGHT)


GREEN = (rgb("294E37"), rgb("598844"), rgb("ACC459"))


def blade(mesh, start, direction, normal, length, width, curve, light, palette, rng):
    side = normal.cross(direction).normalized()
    bend = rng.uniform(-.13, .13)
    twist = rng.uniform(-.23, .23)
    left_width = rng.uniform(.89, 1.10)
    middle = blend(palette[0], palette[1], light * 1.28)
    middle = blend(middle, palette[2], (light - .68) * .96)
    base = blend(palette[0], middle, .39)
    tip_tint = blend(middle, palette[2], .07 + light * .41)
    root = mesh.point(start, base)
    previous = []
    for t, span in ((.20, .67), (.44, 1.0), (.69, .89), (.87, .47)):
        wave = math.sin(math.pi * t)
        spine = start + length * (direction * t + side * (bend * t*t) + normal * (.19 * wave - curve * t*t))
        shade = blend(base, middle, t/.41) if t < .41 else blend(middle, tip_tint, (t - .40)*1.35)
        row = []
        for u in (-1, -.07, 0, .07, 1):
            width_here = width * span * (left_width if u < 0 else 1)
            fold = width * span * (.22 * (1 - abs(u)) + twist * u * t)
            tint = blend(shade, palette[0], .13*max(0, -u * side.dot(SUN)))
            if u == 0:
                tint = blend(tint, palette[2], .33*wave)
            row.append(mesh.point(spine + side * u * width_here + normal * fold, tint))
        if previous:
            for j in range(4):
                mesh.faces.append((previous[j], row[j], row[j + 1], previous[j + 1]))
        else:
            mesh.faces.extend((root, row[j], row[j + 1]) for j in range(4))
        previous = row
    end = mesh.point(start + length * (direction + bend * side - normal * curve), tip_tint)
    mesh.faces.extend((previous[j], end, previous[j + 1]) for j in range(4))


def leaves(mesh, junction, normal, size, light, palette, rng, count):
    side, across = axes(normal)
    phase = rng.uniform(0, math.tau)
    shoot = junction + size * ((side*math.cos(phase) + across*math.sin(phase))*.33 + normal*.13)
    twig(mesh, [junction, shoot], [.008, .003])
    for k in range(count):
        age = k / (count - 1)
        a = phase + GOLDEN_ANGLE*k + rng.uniform(-.33, .33)
        direction = side * math.cos(a) + across * math.sin(a)
        length = size * (1.08 - .22*age) * rng.uniform(.79, 1.12)
        blade(mesh, junction.lerp(shoot, age), direction, normal, length,
              length * rng.uniform(.24, .31), rng.uniform(.14, .38),
              light + rng.uniform(-.13, .08) + .08*age, palette, rng)


RED_DARK, RED, RED_LIGHT = rgb("8A3340"), rgb("C54142"), rgb("E7815E")

# Reach, sideways offset and height of pendant fruit on each fork.
FRUIT_SPURS = (
    ((.45,-.18,.26), (.38,.18,-.14)), ((.44,-.08,.33),),
    ((.49,.16,.43), (.42,-.17,-.05)), ((.48,.16,.22), (.41,-.13,-.12)),
    ((.55,.03,.19),), ((.44,-.14,.32), (.50,.20,-.09)),
    ((.50,-.09,.14),), ((.50,-.10,.27),), ((.48,.16,.34),), ((.49,-.13,.34),), (),
)


def apple(mesh, wood, anchor, radius, rng, harvestable=False):
    if harvestable:
        stem_end = anchor + Vector((rng.uniform(-.034,.034), rng.uniform(-.023,.023), -rng.uniform(.065,.082)))
    else:
        stem_end = anchor + Vector((rng.uniform(-.05,.05), rng.uniform(-.03,.03), -rng.uniform(.08,.14)))
    center = stem_end - UP * radius * .78
    twig(wood, [anchor, anchor.lerp(stem_end, .50) + Vector((.018, 0, 0)), stem_end],
         [.011, .010, .008])
    previous = []
    turn = rng.uniform(0, math.tau)
    smile = rng.uniform(-.06, .10)
    for h, width in ((-.80,.06),(-.88,.34),(-.75,.60),(-.45,.86),(-.05,.98),
                     (.35,1),(.68,.86),(.88,.65),(.91,.39),(.77,.06)):
        ring = []
        for i in range(20):
            a = math.tau * i / 20
            lobes = math.cos(5*a + turn)
            radial = Vector((math.cos(a), math.sin(a), 0))
            around = radius * width * (1 + .035 * lobes * abs(h) + .018 * math.sin(3*a + turn))
            point = center + around * radial + UP * radius * (h + .055 * lobes * abs(h)**3)
            tint = blend(RED_DARK, RED, .53 + .34 * radial.dot(SUN) + .31*h + smile)
            tint = blend(tint, RED_LIGHT, .12 + .25 * radial.dot(SUN) + .15 * h + .05 * math.sin(7*a))
            shoulder = max(0, math.cos(a - turn))**10 * math.exp(-((h-.57)/.23)**2)
            tint = blend(tint, RED_LIGHT, .31*shoulder)
            if harvestable:
                tint = blend(tint, rgb("F46750"), .20 + .12*max(0, h))
                tint = blend(tint, rgb("FFC38B"), .20*shoulder)
            ring.append(mesh.point(point, tint))
        if previous:
            mesh.join(previous, ring)
        else:
            mesh.faces.append(tuple(reversed(ring)))
        previous = ring
    mesh.faces.append(tuple(previous))
    return center


def sheltered(point, other_forks):
    for x, y, z, rx, ry, rz in other_forks:
        if ((point.x-x)/rx)**2 + ((point.y-y)/ry)**2 + ((point.z-z)/rz)**2 < .54:
            return True
    return False


def build_apple(library, style="green"):
    material = paint_material("Orchard paint")
    collection = bpy.data.collections.new("crown_" + style)
    library.children.link(collection)
    wood, foliage, ornaments = PaintedMesh(), PaintedMesh(), PaintedMesh()
    forks = APPLE_FORKS
    rng = random.Random(517)
    for index, (x, y, z, rx, ry, rz) in enumerate(forks):
        center = Vector((x, y, z))
        root = Vector((x * .48, -.015, 1.44 + .18 * (1 - min(1, abs(x)))))
        crook = Vector((x * .77, y * .56, z - .48))
        twig(wood, [root, crook, center], [.078, .054, .026])
        neighbours = forks[:index] + forks[index+1:]
        radial = Vector((x, y if index < 8 else -.85, 0)).normalized()
        side = UP.cross(radial)
        anchors = [center + radial*r + side*w + UP*h for r, w, h in FRUIT_SPURS[index]]
        count = 16
        spin = rng.uniform(0, math.tau)
        for k in range(count):
            h = -.80 + 1.78 * (k + rng.uniform(.24,.74)) / count
            a = spin + GOLDEN_ANGLE * k + rng.uniform(-.14,.14)
            radial = math.sqrt(1 - h*h)
            outward = Vector((math.cos(a)*radial, math.sin(a)*radial, h))
            tip = center + Vector((rx*outward.x, ry*outward.y, rz*outward.z)) * rng.uniform(.84,1.03)
            if sheltered(tip, neighbours) or any((tip - anchor + UP*.08).length < .19 for anchor in anchors):
                continue
            elbow = center.lerp(tip, .57) - UP * .08
            twig(wood, [center, elbow, tip], [.022,.015,.007])
            light = .47 + .42*(tip.z - 2.37) + .24*outward.dot(SUN) + .08*math.cos(index*2.5) + rng.uniform(-.09,.09)
            normal = (outward*.62 + UP*.90).normalized()
            leaves(foliage, tip, normal, rng.uniform(.29,.39), light, GREEN, rng, rng.randint(5,7))
        for anchor in (anchors if style == "green" else []):
            twig(wood, [center, center.lerp(anchor,.58) - UP*.057, anchor], [.026,.017,.009])
            apple(ornaments, wood, anchor, rng.uniform(.128,.162), rng)
            normal = ((anchor - center).normalized()*.48 + UP).normalized()
            leaves(foliage, anchor, normal, .19, .56, GREEN, rng, 2)
    if style == "orchard":
        # The low spurs bear separate fruit with a pivot at the flesh, so the
        # hand can actually detach and carry each apple during the harvest.
        for i, degrees in enumerate((-88, -20, 55, 138, 204)):
            angle = math.radians(degrees)
            radial = Vector((math.cos(angle), math.sin(angle), 0))
            side = UP.cross(radial)
            tip = radial * (1.23 + .07 * (i % 2)) + UP * (1.09 + .025 * (i % 3))
            path = [radial*.45 + UP*1.76, radial*.80 + side*.08 + UP*1.66,
                    radial*1.05 + side*.07 + UP*1.48, tip]
            twig(wood, path, [.050, .039, .021, .009])
            leaves(foliage, path[2], (UP + side*.45).normalized(), .195, .58, GREEN, rng, 4)
            fruit = PaintedMesh()
            fruit_stem = PaintedMesh()
            center = apple(fruit, fruit_stem, tip, .119 + .009*(i % 2), rng, True)
            leaf_axis = (radial*.73 + side*.48 + UP*.25).normalized()
            leaf_normal = (UP - leaf_axis*UP.dot(leaf_axis)).normalized()
            blade(fruit_stem, tip - UP*.025, leaf_axis, leaf_normal, .15, .042, .15, .79, GREEN, rng)
            # Keep the fruit stem attached to the hand-held apple after picking.
            for mesh, label, finish in [(fruit, "Fruit%02d" % i, paint_material("Orchard apple skin", .41)),
                                        (fruit_stem, "Stem%02d" % i, material)]:
                mesh.points = [Vector(v) - center for v in mesh.points]
                obj = mesh.finish(label, collection, finish)
                obj.location = center
                if mesh is fruit:
                    fruit_object = obj
                else:
                    obj.parent = fruit_object
                    obj.location = (0, 0, 0)
    wood.finish("Apple branches", collection, material)
    foliage.finish("Apple leaves", collection, material)
    if ornaments.points:
        ornaments.finish("Apples", collection, paint_material("Orchard apple skin", .41))
    if style == "timber":
        for obj in collection.objects:
            obj.location.z += .29
    return collection


def build_timber_trunk(library):
    """Clear, gently tapered bole below the first spreading limbs of the wood tree."""
    collection = bpy.data.collections.new("timber_trunk")
    library.children.link(collection)
    skin, limbs = PaintedMesh(), PaintedMesh()
    bark, warm, sunlit = rgb("6E4934"), rgb("A27149"), rgb("CA9861")
    sections = [(0,.315),(.10,.295),(.26,.249),(.52,.216),(.92,.197),
                (1.19,.174),(1.49,.144),(1.78,.110),(2.03,.078),(2.22,.035)]
    def surface(z, r, angle):
        root = (.5+.5*math.cos(angle*5+.35))**3 * math.exp(-7*z)
        ridge = 1 + .52*root + .033*math.sin(7*angle+.6*z)
        center = Vector((.031*math.sin(2.2*z), .018*math.sin(2.6*z), z))
        return center + Vector((math.cos(angle)*r*ridge, math.sin(angle)*r*ridge, 0))
    previous = []
    for z,r in sections:
        ring = []
        for j in range(26):
            a = math.tau*j/26
            radial = Vector((math.cos(a), math.sin(a), 0))
            tint = blend(bark, warm, .51+.29*math.sin(a*7+.25*z)+.16*math.cos(a*11))
            tint = blend(tint, sunlit, .14+.24*radial.dot(SUN)+.08*z)
            ring.append(skin.point(surface(z,r,a), tint))
        if previous:
            skin.join(previous,ring)
        previous=ring
    skin.faces.append(tuple(previous))
    rng=random.Random(4551)
    for j in range(7):
        a=math.tau*j/7+.18
        radial=Vector((math.cos(a),math.sin(a),0))
        start=1.20+.07*(j%4)
        stem(limbs, [UP*start,radial*.21+UP*(start+.18),
                     radial*.45+UP*(start+.46),radial*.74+UP*(2.00+.09*(j%3))],
             [.113,.102,.064,.025], bark, warm)
    # Tapered vertical creases follow the actual sapwood surface.
    for j in range(27):
        az=rng.uniform(0,math.tau); lo=rng.uniform(.10,1.39); hi=min(1.76,lo+rng.uniform(.12,.43))
        previous=[]
        for k in range(7):
            t=k/6; z=lo+(hi-lo)*t
            i=next(i for i in range(1,len(sections)) if sections[i][0]>=z)
            h0,r0=sections[i-1];h1,r1=sections[i]
            r=r0+(r1-r0)*(z-h0)/(h1-h0)
            a=az+.024*math.sin(3.6*t+j)
            width=.003+.023*math.sin(t*math.pi)
            row=[skin.point(surface(z,r+.0018,a+e*width),blend(bark,warm,.17+.26*t)) for e in [-1,1]]
            if previous:skin.faces.append((previous[0],previous[1],row[1],row[0]))
            previous=row
    skin.finish("Clear bole",collection,paint_material("Orchard paint"))
    limbs.finish("High forks",collection,paint_material("Orchard paint"))
    return collection

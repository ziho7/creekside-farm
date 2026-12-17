"""Four growth stages of an upright woodland strawberry, rooted at the soil surface."""
import bisect
import math
import random

import bpy
from mathutils import Vector
from 植物网格 import UP, SUN, PaintedMesh, axes, blend, paint_material, rgb, stem


MOSS, LEAF, FRESH = rgb("305E37"), rgb("649D46"), rgb("ADCA63")
STALK, STALK_LIGHT = rgb("547733"), rgb("9CAC58")
IVORY, WHITE = rgb("D0C39C"), rgb("F4F0DA")
POLLEN, GOLD = rgb("D79732"), rgb("F6CA62")
RED, BLUSH, SHADOW = rgb("CD3B36"), rgb("EB7051"), rgb("8E2B3D")
GREEN_TIP, GREEN_SKIN = rgb("CFD367"), rgb("93AD47")
PIP, PIP_LIGHT = rgb("C5904E"), rgb("F4D78C")


def v(x, y, z):
    return Vector((x, y, z))


def flat(angle):
    return v(math.cos(angle), math.sin(angle), 0)


def stalk(mesh, points, radii):
    path, widths = [points[0]], [radii[0]]
    for i in range(1, len(points)-1):
        for j in (i-1, i+1):
            path.append(points[i].lerp(points[j], .23))
            widths.append(radii[i]*.77 + radii[j]*.23)
    path.append(points[-1])
    widths.append(radii[-1])
    stem(mesh, path, [r*.80 for r in widths], STALK, STALK_LIGHT)


def leaflet(mesh, base, direction, length, width, rise, tone, serrated=True):
    side = UP.cross(direction).normalized()
    turn = .10 * math.sin(direction.x*5 + direction.y*4)
    root = mesh.point(base, blend(MOSS, LEAF, .35 + tone*.25))
    previous = []
    steps = 15 if serrated else 7
    for i in range(1, steps):
        t = i / steps
        arch = math.sin(math.pi*t)
        saw = serrated and i % 2 == 0 and 2 <= i <= steps-2
        span = width * arch**.71 * (.76 + .45*t) * (.89 if saw else 1)
        row = []
        for u in (-1, -.53, -.065, 0, .065, .53, 1):
            lateral = abs(u)
            # The lateral veins branch from the midrib toward each tooth.
            along = t + .105*arch*lateral + (.012 if saw else -.008)*lateral**2
            p = base + direction*(length*along) + side*(u*span + length*turn*t*t)
            fold = (1-lateral)*width*.22*arch + .09*width*u*direction.x
            p += UP*(rise*along + length*.17*arch + fold)
            tint = blend(MOSS, LEAF, .32 + .53*tone + .26*t - .12*lateral)
            tint = blend(tint, FRESH, .13*t + .10*tone + .11*max(0,side.dot(SUN)*u))
            if u == 0:
                tint = blend(tint, FRESH, .45*arch + .11)
            elif serrated and i % 3 == 0 and lateral == .53:
                tint = blend(tint, FRESH, .24*arch)
            row.append(mesh.point(p, tint))
        if previous:
            mesh.faces.extend((previous[j], row[j], row[j+1], previous[j+1]) for j in range(6))
        else:
            mesh.faces.extend((root, row[j], row[j+1]) for j in range(6))
        previous = row
    tip = mesh.point(base + direction*length + side*length*turn + UP*rise, blend(LEAF, FRESH, .32 + tone*.37))
    mesh.faces.extend((previous[j], tip, previous[j+1]) for j in range(6))


def trifoliate(mesh, root, angle, reach, height, length, tone):
    direction = flat(angle)
    end = root + direction*reach + UP*height
    middle = root + direction*(reach*.36) + UP*(height*.57)
    stalk(mesh, [root, middle, end], [.013, .011, .008])
    for offset, scale in ((-1.10,.79), (0,1), (1.18,.82)):
        heading = flat(angle+offset)
        base = end + heading*length*.105
        stalk(mesh, [end, base], [.0055, .004])
        leaflet(mesh, base, heading, length*scale, length*scale*.42,
                -.038*scale if height > .12 else .026, tone + .08*math.sin(angle+offset))


def calyx(mesh, cap, up, size, spin):
    side, across = axes(up)
    for k in range(6):
        a = spin + math.tau*k/6
        d = side*math.cos(a) + across*math.sin(a)
        w = up.cross(d)
        length = size * (1.04 if k % 2 else .82)
        root = mesh.point(cap, MOSS)
        mid = cap + length*(d*.43 + up*.14)
        left = mesh.point(mid-w*length*.21, LEAF)
        right = mesh.point(mid+w*length*.21, LEAF)
        ridge = mesh.point(mid+up*length*.065, blend(LEAF,FRESH,.53))
        tip = mesh.point(cap + length*(d - .28*up), blend(LEAF,FRESH,.37))
        mesh.faces.extend(((root,left,ridge),(root,ridge,right),(left,tip,ridge),(ridge,tip,right)))


def flower(mesh, center, normal, size, spin):
    side, across = axes(normal)
    calyx(mesh, center-normal*.007, normal, size*.60, spin+.65)
    for k in range(5):
        angle = spin + math.tau*k/5
        d = side*math.cos(angle) + across*math.sin(angle)
        w = normal.cross(d)
        middle = mesh.point(center + size*(.55*d + .07*normal), WHITE)
        border = []
        for forward, spread in ((.04,0),(.35,-.27),(.68,-.34),(.91,-.26),(1.00,-.09),
                                (.99,.11),(.89,.27),(.66,.34),(.30,.24)):
            p = center + size*(d*forward + w*spread + normal*(.09*forward*forward + .16*abs(spread)))
            border.append(mesh.point(p, blend(IVORY,WHITE,.16+forward*.82)))
        mesh.faces.extend((middle,border[i],border[(i+1)%len(border)]) for i in range(len(border)))
    crown = mesh.point(center+normal*size*.30, GOLD)
    edge = []
    for k in range(12):
        angle = math.tau*k/12
        r = size*(.22 if k%2 else .255)
        edge.append(mesh.point(center+r*(math.cos(angle)*side+math.sin(angle)*across)+normal*size*.10,
                               POLLEN if k%2 else GOLD))
    mesh.faces.extend((crown,edge[i],edge[(i+1)%len(edge)]) for i in range(len(edge)))


# Width measured from the calyx to the pointed end. Both green and red fruits
# retain their conical shoulders as they grow out from the same truss.
PROFILE = ((0,.11),(.018,.50),(.075,.82),(.17,.98),(.28,1),(.43,.92),
           (.59,.79),(.73,.60),(.84,.43),(.93,.27),(.978,.14),(1,.035))
LEVELS = tuple(row[0] for row in PROFILE)


def fruit_width(t):
    section = min(bisect.bisect_right(LEVELS,t), len(PROFILE)-1)
    a, wa = PROFILE[section-1]
    b, wb = PROFILE[section]
    return wa + (wb-wa)*(t-a)/(b-a)


def strawberry(mesh, foliage, cap, down, length, radius, ripe, seed):
    rng = random.Random(seed)
    up = -down
    side, across = axes(up)
    spin = rng.uniform(0, math.tau)
    seeds = []
    for row, (t, count) in enumerate(((.15,10),(.28,12),(.41,12),(.55,10),(.69,9),(.81,7),(.91,4))):
        for k in range(count):
            seeds.append((t+rng.uniform(-.013,.013), spin + math.tau*(k+(row%2)*.5)/count + rng.uniform(-.042,.042)))

    def surface(t, angle, indent=0):
        radial = side*math.cos(angle) + across*math.sin(angle)
        lobe = 1 + .036*math.cos(5*angle+spin)*(1-t)**2 + .018*math.sin(3*angle-.4)
        point = cap + down*(length*t) + radial*(radius*fruit_width(t)*lobe - indent)
        return point + side*(radius*.12*t*t)

    # Rings include extra samples on the shoulders, where the calyx sits in a dent.
    levels = sorted(set([i/36 for i in range(37)]+[.018,.075,.978]))
    previous = []
    for t in reversed(levels):
        ring = []
        nearby = [(sy,sa) for sy,sa in seeds if abs(t-sy)<.115]
        for k in range(48):
            a = math.tau*k/48
            well = 0.0
            for sy, sa in nearby:
                da = (a-sa+math.pi)%math.tau-math.pi
                if abs(da)<.38:
                    well = max(well, math.exp(-((t-sy)/.041)**2 - (da/.132)**2))
            if ripe:
                sunlight = (side*math.cos(a) + across*math.sin(a)).dot(SUN)
                tint = blend(SHADOW, RED, .68 + .31*sunlight - .19*t)
                tint = blend(tint, BLUSH, .23 + .22*sunlight - .17*t + .04*math.sin(5*a+t))
            else:
                tint = blend(GREEN_SKIN, GREEN_TIP, .18+.61*t+.12*math.cos(a-spin))
            tint = blend(tint, SHADOW if ripe else LEAF, well*.36)
            ring.append(mesh.point(surface(t,a,radius*.047*well), tint))
        if previous:
            mesh.join(previous,ring)
        else:
            mesh.faces.append(tuple(reversed(ring)))
        previous = ring
    mesh.faces.append(tuple(previous))
    for sy, sa in seeds:
        along = (surface(sy+.003,sa)-surface(sy-.003,sa)).normalized()
        across_seed = (surface(sy,sa+.012)-surface(sy,sa-.012)).normalized()
        outward = along.cross(across_seed).normalized()
        at = surface(sy,sa,radius*.016)
        center = mesh.point(at+outward*radius*.020, PIP_LIGHT if ripe else GREEN_TIP)
        loop = []
        for k in range(8):
            a = math.tau*k/8
            p = at + across_seed*(radius*.029*math.cos(a)) + along*(length*.026*math.sin(a))
            loop.append(mesh.point(p, PIP if ripe else blend(GREEN_SKIN,GREEN_TIP,.67)))
        mesh.faces.extend((center,loop[(i+1)%8],loop[i]) for i in range(8))
    calyx(foliage,cap+up*.003,up,radius*.79,spin)


def fruit_stalk(mesh, root, fork, cap):
    top = fork.lerp(cap,.60) + UP*.070
    stalk(mesh, [root, root.lerp(fork,.54)+UP*.032, fork], [.011,.009,.008])
    stalk(mesh, [fork, top, cap+UP*.012, cap], [.008,.0075,.006,.005])


def build_strawberries(library):
    matte = paint_material("Orchard paint")
    skin = paint_material("Strawberry skin", .36)
    result = []
    for stage in range(4):
        coll = bpy.data.collections.new("strawberry_"+str(stage))
        library.children.link(coll)
        plant, fruit = PaintedMesh(), PaintedMesh()
        root = v(.004,-.003,-.006)
        crown = v(.006,.001,.033 if stage else .083)
        stalk(plant,[root,crown],[.019 if stage else .010,.012 if stage else .008])
        if stage == 0:
            for angle, size in ((.42,.122), (3.61,.113)):
                leaflet(plant,crown,flat(angle),size,size*.31,.060,.85,serrated=False)
            leaflet(plant,crown+UP*.003,flat(2.05),.046,.018,.058,.74)
        else:
            scale = .74 if stage == 1 else 1.0
            for angle, reach, height, size, shade in (
                    (-.32,.113,.209,.186,.62), (3.51,.114,.190,.191,.47),
                    (1.68,.088,.245,.169,.77), (2.55,.104,.120,.131,.34)):
                trifoliate(plant,crown,angle,reach*scale,height*scale,size*scale,shade)
            if stage >= 2:
                trifoliate(plant,crown,-1.39,.045,.225,.162,.66)
                trifoliate(plant,crown,.92,.062,.115,.142,.31)
                bloom = v(.009,-.043,.351) if stage == 2 else v(.023,-.019,.365)
                stalk(plant,[crown,v(-.021,-.018,.173),bloom],[.011,.008,.006])
                flower(plant,bloom,v(.11,-.44,.89).normalized(),.082 if stage == 2 else .071,.36)
                left = v(-.137,-.211,.244)
                fork = v(-.055,-.098,.270)
                fruit_stalk(plant,crown,fork,left)
                strawberry(fruit,plant,left,v(-.14,-.06,-1).normalized(),
                           .184 if stage == 3 else .137, .097 if stage == 3 else .073,stage == 3,47)
                if stage == 2:
                    second = v(.14,.050,.296)
                    stalk(plant,[crown,v(.051,.041,.183),second],[.009,.007,.005])
                    flower(plant,second,v(.38,-.22,.91).normalized(),.055,1.05)
                else:
                    right = v(.148,-.181,.286)
                    fruit_stalk(plant,crown,v(.050,-.119,.273),right)
                    strawberry(fruit,plant,right,v(.12,-.09,-1).normalized(),.212,.107,True,78)
        plant.finish("Strawberry foliage "+str(stage),coll,matte)
        if fruit.faces:
            fruit.finish("Strawberry fruit "+str(stage),coll,skin)
        result.append(coll)
    return result

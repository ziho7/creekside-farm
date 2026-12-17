"""Creekside cottage. Dimensions are in metres, in the farm builder's (x, z, height) order."""
import math
import random
import struct
import tempfile
import zlib
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Vector

def linear(code):
    values = (int(code[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple(v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in values) + (1,)

def painted_grain(kind):
    """Seamless pigment and tool marks shared by several material colours."""
    size = 256
    v, u = np.mgrid[:size, :size] / size * math.tau
    cloud = (.45*np.sin(2*u+3*v+.86*np.sin(v)) + .31*np.cos(4*u-v+.8*np.sin(2*v))
             + .24*np.sin(7*v-3*u+np.sin(u)))
    grit = np.random.default_rng(128).normal(0, 1, u.shape)
    if kind == "Timber":
        curl = 1.5*np.sin(u+.6*np.sin(3*v)) + .7*np.sin(2*u-2*v)
        annual = (.5+.5*np.cos(10*v+curl+cloud*1.85))**8
        fibre = (.5+.5*np.sin(30*v+2*curl+cloud*3))**10
        tone = 239 + cloud*9 - annual*25 - fibre*8 + grit*1.3
    elif kind == "Clay":
        slip = np.sin(19*v+2*np.sin(2*u)+cloud)*np.sin(3*u-v)
        tone = 239 + cloud*13 + slip*3.3 + grit*2.1
    elif kind == "Masonry":
        grain = (.5+.5*np.sin(8*u+3*v+1.5*np.cos(3*u-v)))**7
        tone = 235 + cloud*19 - grain*7 + grit*3
    else:
        tone = 244 + cloud*7 + grit*1.8
    pixels = np.round(np.clip(tone, 0, 255)).astype("uint8")
    def chunk(kind, data):
        return struct.pack(">I",len(data)) + kind + data + struct.pack(">I",zlib.crc32(kind+data))
    raw = b"".join(b"\0"+row.tobytes() for row in pixels)
    png = (b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR", struct.pack(">2I5B",size,size,8,0,0,0,0))
           + chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / ("Cottage_"+kind+".png")
        path.write_bytes(png)
        img = bpy.data.images.load(str(path))
        img.pack()
        img.filepath_raw = "//"+path.name
        img.packed_files[0].filepath = img.filepath_raw
    return img

FINISHES = {
    "Oak":("AA7954","Timber"), "Heartwood":("845D47","Timber"), "Cut oak":("CCA175","Timber"),
    "Door":("418984","Timber"), "Door light":("579A91","Timber"), "Shade":("534840",None),
    "Limewash":("F5E0BA","Lime"), "Granite":("A39A88","Masonry"), "Sunstone":("C8B59B","Masonry"),
    "Slate":("8C8C82","Masonry"), "Clay":("CA7049","Clay"), "Rose clay":("CB7757","Clay"),
    "Old clay":("B55E40","Clay"), "Apricot clay":("DA845A","Clay"), "Ridge":("CA7049","Clay"),
    "Iron":("545C54",None), "Brass":("D2A159",None), "Pane":("708F89",None),
    "Sky pane":("AAC2B0",None), "Lamplight":("FFE1A0",None), "Honey glass":("EDBC72",None),
    "Leaf shadow":("54804E",None), "Leaf":("719749",None), "Leaf tip":("9BB759",None),
    "Petal":("FFF3D6",None), "Coral petal":("E29A88",None), "Pollen":("EEB753",None),
}
TILES = ("Clay","Clay","Rose clay","Old clay","Apricot clay")

def make_materials(mats):
    images = {kind:painted_grain(kind) for kind in ("Timber","Clay","Masonry","Lime")}
    for name,(code,kind) in FINISHES.items():
        mat = bpy.data.materials.new("Cottage · "+name)
        mat.use_nodes = True
        tint = linear(code)
        mat.diffuse_color = tint
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = tint
        bsdf.inputs["Roughness"].default_value = .54 if kind=="Clay" else .8 if kind else .63
        if kind:
            tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
            tex.image = images[kind]
            mix = mat.node_tree.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1
            a,b = (next(s for s in mix.inputs if s.identifier == key) for key in ("A_Color","B_Color"))
            b.default_value = tint
            mat.node_tree.links.new(tex.outputs["Color"],a)
            mat.node_tree.links.new(next(s for s in mix.outputs if s.identifier=="Result_Color"),bsdf.inputs["Base Color"])
        if name in ("Brass","Iron"):
            bsdf.inputs["Metallic"].default_value = .44
            bsdf.inputs["Roughness"].default_value = .48
        if name in ("Lamplight","Honey glass"):
            bsdf.inputs["Emission Color"].default_value = tint
            bsdf.inputs["Emission Strength"].default_value = .36
        mats[name] = mat

def paint_uvs(obj):
    mesh = obj.data
    uv = mesh.uv_layers.new(name="Brush direction")
    for f in mesh.polygons:
        kind = FINISHES[mesh.materials[f.material_index].name.split(" · ")[-1]][1]
        if not kind:
            continue
        coords = [mesh.vertices[i].co for i in f.vertices]
        normal = f.normal
        if kind == "Timber":
            axes = [b-a for a,b in zip(coords,coords[1:]+coords[:1])]
            axis = max(axes,key=lambda edge:edge.length_squared).normalized()
            largest = max(range(3),key=lambda j:abs(axis[j]))
            if axis[largest]<0:
                axis = -axis
            other = normal.cross(axis)
            for loop, p in zip(f.loop_indices,coords):
                uv.data[loop].uv = (p.dot(axis)*.82, p.dot(other)*1.28)
        else:
            i,j = ((0,1) if abs(normal.z)>.58 else ((0,2) if abs(normal.y)>abs(normal.x) else (1,2)))
            for loop,p in zip(f.loop_indices,coords):
                uv.data[loop].uv = (p[i]*.74, p[j]*.74)

def roof(g, cx, cz, width, front, back, eave, peak, columns, rows, rng, across=False):
    def point(u,v,h):
        return (cx+v,cz+u,h) if across else (cx+u,cz+v,h)
    for sign,run in [(1,front),(-1,back)]:
        def height(d):
            return peak + (eave-peak)*d/run
        g.face([point(-width/2,0,peak),point(width/2,0,peak),point(width/2,sign*run,eave),
                point(-width/2,sign*run,eave)],[(0,1,2,3)],"Heartwood",up=True)
        g.beam(point(-width/2,sign*run,eave-.035),point(width/2,sign*run,eave-.035),.118,.13,"Heartwood")
        for end in (-width/2,width/2):
            g.beam(point(end,0,peak-.045),point(end,sign*run,eave-.045),.108,.145,"Oak")
        pitch=width/columns
        for row in range(rows):
            half_offset = .14 if row%2 else 0
            for col in range(-1,columns+1):
                left=max(-width/2,-width/2+(col+half_offset)*pitch)+.006
                right=min(width/2,-width/2+(col+1+half_offset)*pitch)-.006
                if right-left<.065: continue
                begin=max(0,(row-.085)*run/rows)
                end=min(run+.015,(row+1.13)*run/rows) + rng.uniform(-.016,.016)
                rise=rng.uniform(-.011,.011)
                mat=rng.choice(TILES)
                rings=[]
                for t,inset in [(0,.016),(.10,0),(.87,0),(.98,.015),(1,.038)]:
                    d=begin+(end-begin)*t
                    ring=[]
                    for j in range(8):
                        a=j/7
                        u=left+inset+(right-left-2*inset)*a
                        # Barrelled tiles break the light along the lip of each course.
                        crown=.094*math.sin(math.pi*a)**.77 + .034*math.sin(math.pi*a*2)
                        h=height(d)+.052+rise+.075*t+crown-(.020 if t==1 else 0)
                        ring.append(point(u,sign*d,h))
                    rings.append(ring)
                verts=[p for r in rings for p in r]
                faces=[(r*8+j,r*8+j+1,(r+1)*8+j+1,(r+1)*8+j) for r in range(len(rings)-1) for j in range(7)]
                g.face(verts,faces,mat,up=True,smooth=True)
                edge=rings[-1]
                bottom=[(x,z,h-.055) for x,z,h in edge]
                g.face(edge+bottom,[(j,j+1,9+j,8+j) for j in range(7)],mat)
                for j in (0,7):
                    edge=[r[j] for r in rings]
                    g.face(edge+[(x,z,h-.052) for x,z,h in edge],[(k,k+1,k+6,k+5) for k in range(4)],mat)
    for j in range(columns):
        start=-width*.5+width*j/columns
        length=width/columns
        rings=[]
        for t,r in [(0,.140),(.10,.150),(.85,.142),(1.035,.157)]:
            rings.append([point(start+t*length,.94*r*math.cos(a*math.pi/10),peak+.078+r*math.sin(a*math.pi/10)) for a in range(11)])
        g.face([p for ring in rings for p in ring],[(k*11+a,k*11+a+1,(k+1)*11+a+1,(k+1)*11+a) for k in range(3) for a in range(10)],"Ridge",up=True,smooth=True)
        end=rings[-1]
        inner=[(x,z,h-.027) for x,z,h in end]
        g.face(end+inner,[(a,a+1,a+12,a+11) for a in range(10)],"Apricot clay")

def tripo_porch(collection, game):
    path=game/"assets"/"tripo"/"coop.glb"
    if not path.is_file():
        return False
    previous=set(bpy.data.objects)
    previous_collections=set(bpy.data.collections)
    bpy.ops.import_scene.gltf(filepath=str(path))
    objects=set(bpy.data.objects)-previous
    model=next(o for o in objects if o.type=="MESH")
    bm=bmesh.new()
    bm.from_mesh(model.data)
    # Cut only the tiled roof from the textured Tripo shell. Bisecting both
    # eaves first preserves the UVs and gives the porch a clean timber soffit.
    h=.795
    for sign in (-1,1):
        bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.000001,
                               plane_co=(0,0,h),plane_no=(sign*.67,0,1))
    faces=[f for f in bm.faces if f.calc_center_median().z+.67*abs(f.calc_center_median().x)<h-.000001]
    bmesh.ops.delete(bm,geom=faces,context="FACES")
    for v in bm.verts:
        x,y,z=v.co
        v.co=(.61+2.22*x, -1.23+2.03*y, 2.15+2.02*(z-.515))
    bm.to_mesh(model.data)
    bm.free()
    # Keep Tripo's painted seams and highlights, and fire the porch to the same
    # terracotta colour as the new pantiles. Only the imported copy is edited.
    tex=next(n for n in model.data.materials[0].node_tree.nodes if n.type=="TEX_IMAGE" and n.image)
    img=tex.image
    rgba=np.empty(len(img.pixels),dtype=np.float32)
    img.pixels.foreach_get(rgba)
    rgb=rgba.reshape(-1,4)[:,:3]
    luminance=rgb@np.array([.213,.715,.072],dtype=np.float32)
    rgb[:]=(.75*rgb+.25*luminance[:,None])*np.array([.94,1.04,1.07],dtype=np.float32)
    with tempfile.TemporaryDirectory() as tmp:
        file=Path(tmp)/(Path(img.name).stem+".jpg")
        img.filepath_raw=str(file)
        img.pixels.foreach_set(rgba)
        img.update()
        img.file_format="JPEG"
        img.save()
        data=file.read_bytes()
        img.pack(data=data,data_len=len(data))
        img.filepath_raw="//"+file.name
        img.packed_files[0].filepath=img.filepath_raw
    model.name="门廊 · Tripo 弧瓦"
    for col in list(model.users_collection):
        col.objects.unlink(model)
    collection.objects.link(model)
    for obj in objects-{model}:
        bpy.data.objects.remove(obj,do_unlink=True)
    for col in set(bpy.data.collections)-previous_collections:
        if not col.all_objects: bpy.data.collections.remove(col)
    return True

def arch(g,x,z,base,spring,r,depth,mat):
    outline=[(x-r,base),(x+r,base)]+[(x+r*math.cos(j*math.pi/20),spring+r*math.sin(j*math.pi/20)) for j in range(21)]
    n=len(outline)
    verts=[(xx,z+offset,hh) for offset in (0,depth) for xx,hh in outline]
    g.face(verts,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],mat)

def torus_front(g,x,z,h,r,minor,mat):
    verts=[]
    for j in range(24):
        a=math.tau*j/24
        for k in range(7):
            b=math.tau*k/7
            verts.append((x+(r+minor*math.cos(b))*math.cos(a),z+minor*math.sin(b),h+(r+minor*math.cos(b))*math.sin(a)))
    g.face(verts,[(j*7+k,j*7+(k+1)%7,((j+1)%24)*7+(k+1)%7,((j+1)%24)*7+k) for j in range(24) for k in range(7)],mat,smooth=True)

def window(g,x,z,h,width,shutters=True):
    g.box((x,z,h),(width+.15,.13,.94),"Heartwood",.032)
    for side in (-1,1):
        for row in (-1,1):
            g.box((x+side*width*.218,z+.078,h+row*.18),(width*.41,.034,.325),"Pane" if row<0 else "Sky pane",.015)
    g.box((x,z+.106,h),(.050,.042,.78),"Cut oak",.012)
    g.box((x,z+.108,h),(width-.02,.04,.052),"Cut oak",.012)
    for side in (-1,1):
        g.box((x+side*(width*.5+.022),z+.089,h),(.085,.078,.89),"Oak",.017)
    g.box((x,z+.095,h+.47),(width+.24,.16,.10),"Oak")
    g.box((x,z+.11,h-.47),(width+.25,.22,.105),"Cut oak")
    if shutters:
        for side in (-1,1):
            xx=x+side*(width*.5+.214)
            g.box((xx,z+.009,h),(.259,.07,.82),"Door",.021)
            for j in range(5):
                g.box((xx,z+.057,h-.267+j*.123),(.214,.038,.062),"Door light",.013,Euler((.22,0,0)))
    g.box((x,z+.218,h-.62),(width+.17,.31,.19),"Oak")
    g.box((x,z+.226,h-.512),(width+.24,.36,.056),"Cut oak",.014)
    g.box((x,z+.224,h-.484),(width+.11,.23,.025),"Shade",.012)

def ivy_leaf(g,p,dx,dz,dh,w,mat):
    x,z,h=p
    side=Vector((-dh,0,dx)).normalized()*w
    mid=Vector((x,z,h))+Vector((dx,dz,dh))*.51
    coords=[p,tuple(mid+side),tuple(mid+Vector((0,.032,.008))),tuple(mid-side),(x+dx,z+dz,h+dh)]
    g.face(coords,[(0,1,2),(0,2,3),(1,4,2),(2,4,3)],mat,smooth=True)

def blossom(g,x,z,h,scale,coral=False):
    for p in range(5):
        a=math.tau*p/5+.2
        g.ball((x+math.cos(a)*scale*.54,z+math.sin(a)*scale*.28,h+math.sin(a)*scale*.41),
               (scale*.47,scale*.26,scale*.40),"Coral petal" if coral else "Petal",seg=9,rings=5)
    g.ball((x,z+.014,h+.009),(scale*.24,scale*.19,scale*.23),"Pollen",seg=8,rings=5)

def flowers_and_vine(g,rng):
    leafcols=["Leaf shadow","Leaf","Leaf tip","Leaf"]
    for x,z,h,w in [(-1.04,1.24,1.38,.92),(1.74,1.24,1.40,.46)]:
        for j in range(31 if w>.5 else 17):
            xx=x+rng.uniform(-w*.54,w*.54)
            zz=z+.22+rng.uniform(-.07,.11)
            hh=h-.49
            dx=rng.uniform(-.12,.12)
            ivy_leaf(g,(xx,zz,hh),dx,.09,rng.uniform(.13,.24),.074,rng.choice(leafcols))
            if j%3==0:
                blossom(g,xx+dx*.4,zz+.075,hh+rng.uniform(.13,.24),rng.uniform(.070,.092),j%4==0)
    path=[(-1.97,1.34,.30),(-2.00,1.37,.72),(-1.91,1.39,1.12),(-2.01,1.37,1.57),
          (-1.87,1.39,1.97),(-1.58,1.47,2.12),(-1.10,1.53,2.14),(-.76,1.54,2.20)]
    for i,(a,b) in enumerate(zip(path,path[1:])):
        g.rod(a,b,.025 if i<3 else .017,"Heartwood",.014,7)
        for j in range(5):
            t=(j+.15)/5
            p=Vector(a).lerp(Vector(b),t)
            s=1 if (i+j)%2 else -1
            dx=s*rng.uniform(.075,.20)
            dh=rng.uniform(-.13,.07)
            tip=p+Vector((dx,.06,dh))
            g.rod(tuple(p),tuple(tip),.011,"Leaf shadow",.006,6)
            ivy_leaf(g,tuple(tip),dx*.8,.038,dh-.065,rng.uniform(.054,.08),rng.choice(leafcols))
            ivy_leaf(g,tuple(tip),-dx*.46,.052,.105,.049,rng.choice(leafcols))
            if (i*5+j)%4==2: blossom(g,tip.x,tip.y+.045,tip.z+.016,.107)

def build_cottage(library,game,mesh_type,mats):
    make_materials(mats)
    g=mesh_type()
    col=bpy.data.collections.new("farmhouse")
    library.children.link(col)
    rng=random.Random(412)
    # Low limestone skirt and a projecting, gabled entrance.
    g.box((0,-.12,.225),(4.28,2.75,.45),"Slate",.055)
    g.box((0,-.12,1.22),(4.19,2.66,1.72),"Limewash",.045)
    g.box((.61,1.27,1.19),(1.72,.56,1.75),"Limewash",.04)
    g.face([(-.32,1.55,2.02),(1.54,1.55,2.02),(.61,1.55,2.83)],[(0,1,2)],"Limewash")
    for side in (-1,1):
        x=side*2.09
        g.face([(x,-1.45,2.02),(x,1.21,2.02),(x,-.20,3.17)],[(0,1,2)],"Limewash")
        g.box((x,-.12,2.02),(.15,2.76,.13),"Oak")
        for z in (-1.41,1.17):
            g.box((x,z,1.17),(.15,.16,1.72),"Heartwood")
            g.beam((x,z,2.04),(x,-.20,3.13),.11,.12,"Oak")
    for row in range(2):
        for j in range(10):
            x=-1.95+j*.427
            if -.12<x<1.34: continue
            g.box((x,1.26,.12+row*.205),(.406,.17,.193),rng.choice(["Sunstone","Granite","Granite"]),.028)
    g.box((0,1.24,2.03),(4.27,.17,.18),"Heartwood")
    for x in (-2.02,-.29,1.48,2.04):
        z=1.56 if x in (-.29,1.48) else 1.25
        g.box((x,z,1.22),(.112,.15,1.67),"Oak",.021)
    for side in (-1,1):
        g.beam((.61,1.62,2.85),(.61+side*.94,1.62,2.16),.11,.14,"Heartwood")
        g.beam((.61,1.64,2.19),(.61+side*.49,1.64,2.50),.068,.078,"Oak")
    g.box((.61,1.61,2.50),(.10,.15,.64),"Oak")
    g.box((.61,1.62,2.18),(1.90,.16,.12),"Oak")
    roof(g,0,-.22,4.82,1.83,1.52,2.06,3.27,12,5,rng)
    if not tripo_porch(col,game):
        roof(g,.61,1.23,1.53,1.05,1.05,2.17,2.97,4,3,rng,across=True)
    for x in [-2.15,-1.72,-1.26,-.79,1.83,2.16]:
        g.beam((x,1.18,1.86),(x,1.56,2.03),.074,.10,"Oak")
    # Chimney bricks overlap at the corners and leave a visible open flue.
    cx,cz=-1.48,.03
    g.box((cx,cz,3.12),(.43,.47,.82),"Slate",.018)
    for j in range(5):
        h=2.87+j*.175
        for half in (-1,1):
            if j%2:
                g.box((cx+half*.115,cz,h),(.213,.51,.158),rng.choice(["Granite","Sunstone"]),.022)
            else:
                g.box((cx,cz+half*.133,h),(.49,.25,.158),rng.choice(["Granite","Slate","Sunstone"]),.022)
    for s in (-1,1):
        g.box((cx+s*.215,cz,3.675),(.14,.57,.15),"Sunstone",.023)
        g.box((cx,cz+s*.215,3.677),(.33,.14,.15),"Granite",.022)
    g.box((cx,cz,3.657),(.31,.31,.025),"Shade",.004)
    # Door fanlight, plank seams and hand-forged ring.
    x=.61
    arch(g,x,1.565,.31,1.58,.55,.09,"Heartwood")
    arch(g,x,1.66,.34,1.57,.455,.046,"Door")
    for j in range(5):
        xx=x+(j-2)*.17
        g.box((xx,1.712,.96),(.156,.026,1.20),"Door light" if j in (0,3) else "Door",.012)
    arch(g,x,1.715,1.535,1.575,.344,.025,"Cut oak")
    arch(g,x,1.742,1.565,1.58,.292,.017,"Honey glass")
    for a in (45,90,135):
        end=(x+.291*math.cos(math.radians(a)),1.77,1.58+.29*math.sin(math.radians(a)))
        g.beam((x,1.77,1.57),end,.027,.034,"Oak",.006)
    g.box((x,1.77,1.556),(.72,.048,.043),"Oak",.009)
    for h in (.64,1.31):
        g.box((x-.32,1.74,h),(.23,.04,.057),"Iron",.014)
        g.ball((x-.24,1.766,h),(.017,.017,.017),"Brass",seg=8,rings=5)
    g.ball((x+.254,1.75,1.13),(.065,.044,.068),"Iron",seg=14,rings=8)
    torus_front(g,x+.254,1.802,1.068,.078,.017,"Brass")
    for j in range(3):
        for k in range(3):
            g.box((x+(k-1)*.421,1.65+j*.197,.256-j*.081),(.412,.39,.19-j*.045),
                  ["Granite","Sunstone","Granite"][(k+j)%3],.032)
    window(g,-1.04,1.24,1.38,.92)
    window(g,1.74,1.24,1.40,.46,False)
    # Small casement beneath the orchard-facing gable.
    g.box((-2.11,-.15,1.25),(.10,.91,.86),"Oak",.026)
    for side in (-1,1):
        for row in (-1,1):
            g.box((-2.18,-.15+side*.193,1.25+row*.173),(.040,.33,.29),"Pane" if row<0 else "Sky pane",.012)
    g.box((-2.20,-.15,.79),(.19,1.04,.087),"Cut oak",.014)
    # Lantern is visible from above through the open bracket and capped amber glass.
    lx=1.34
    g.beam((lx,1.56,1.87),(lx,1.90,1.89),.047,.046,"Iron",.009)
    g.rod((lx,1.88,1.86),(lx,1.88,1.77),.018,"Iron",sides=8)
    g.box((lx,1.879,1.57),(.182,.147,.228),"Lamplight",.024)
    for dx in (-.092,.092):
        for dz in (-.072,.072): g.rod((lx+dx,1.88+dz,1.45),(lx+dx,1.88+dz,1.69),.014,"Iron",sides=6)
    g.box((lx,1.88,1.44),(.216,.176,.041),"Brass",.01)
    g.rod((lx,1.88,1.688),(lx,1.88,1.783),.154,"Iron",.046,4)
    flowers_and_vine(g,rng)
    model=g.object("主屋 · 陶瓦、橡木与春藤",col)
    paint_uvs(model)
    return col

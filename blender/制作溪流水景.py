"""Submerged cobbles and marginal plants for the farm's existing creek."""
import math
import random
import bpy
from mathutils import Euler

def build_creek_scenery(library, mesh_type, mats, bank):
    colours={"Gravel sage":"8B9E88","Gravel sand":"C0B18C","Gravel slate":"6D8B8A",
             "Gravel warm":"AB927D","Rush stem":"798D51","Rush blade":"84AA57",
             "Rush sun":"ACC16C","Rush seed":"966E48"}
    for name,code in colours.items():
        mat=bpy.data.materials.new("Creek "+name)
        srgb=[int(code[j:j+2],16)/255 for j in (0,2,4)]
        colour=tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in srgb)+(1,)
        mat.diffuse_color=colour
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value=colour
        shader.inputs["Roughness"].default_value=.80
        mats[name]=mat
    g=mesh_type()
    rng=random.Random(2383)
    stones=["Gravel sage","Gravel sand","Gravel slate","Gravel warm"]
    for group in range(86):
        z=rng.uniform(-17,17)
        side=1 if group%2 else -1
        edge=bank(z)+(0 if side==1 else 2.52)
        center=edge+side*rng.uniform(.26,1.02)
        for j in range(rng.randint(3,7)):
            x=center+rng.uniform(-.28,.28)
            zz=z+rng.uniform(-.34,.34)
            shore=min(x-bank(zz),bank(zz)+2.52-x)
            if shore<.17: continue
            r=rng.uniform(.056,.16)*(1.48 if j==0 else 1)
            y=-.442+r*.20
            g.ball((x,zz,y),(r,r*rng.uniform(.65,1.2),r*rng.uniform(.44,.72)),rng.choice(stones),
                   Euler((rng.uniform(-.22,.22),rng.uniform(-.18,.18),rng.uniform(0,math.tau))),seg=9,rings=5)
    # Stocky patches leave the bridge approaches and casting lanes open.
    for z,side in [(-7.15,1),(-5.04,-1),(-3.17,1),(-.94,-1),(2.82,1),(4.42,-1),(6.65,1)]:
        edge=bank(z)+(0 if side==1 else 2.52)
        for j in range(8):
            a=rng.uniform(0,math.tau)
            x=edge+side*rng.uniform(-.21,.13)
            zz=z+rng.uniform(-.24,.24)
            foot=-.075 if side*(x-edge)>.015 else -.01
            h=rng.uniform(.22,.51)
            dx,dz=math.cos(a),math.sin(a)
            w=rng.uniform(.022,.041)
            left=(-dz*w,dx*w)
            spine=[(x,zz,foot),(x+dx*.044,zz+dz*.044,foot+h*.45),
                   (x+dx*.12,zz+dz*.12,foot+h*.82),(x+dx*.22,zz+dz*.22,foot+h)]
            pts=[]
            for k,(xx,v,yy) in enumerate(spine):
                taper=(.35,1,.70,.025)[k]
                pts.extend([(xx+left[0]*taper,v+left[1]*taper,yy),(xx+.009*dx,v+.009*dz,yy+.004),
                            (xx-left[0]*taper,v-left[1]*taper,yy)])
            g.face(pts,[(k*3,k*3+1,k*3+4,k*3+3) for k in range(3)],"Rush blade",smooth=True)
            g.face(pts,[(k*3+1,k*3+2,k*3+5,k*3+4) for k in range(3)],"Rush sun",smooth=True)
            if j in (1,5):
                top=foot+rng.uniform(.43,.68)
                g.rod((x,zz,foot),(x+dx*.065,zz+dz*.065,top),.011,"Rush stem",.007,7)
                g.ball((x+dx*.065,zz+dz*.065,top-.017),(.019,.019,.069),"Rush seed",seg=8,rings=5)
    col=bpy.data.collections.new("stream_detail")
    library.children.link(col)
    g.object("溪床卵石与岸边灯心草",col)
    return col

def preview_water(mat, game):
    """Editable Blender counterpart to the game shader, using the same two packed maps."""
    mat.use_nodes=True
    mat.diffuse_color=(.08,.42,.43,.67)
    nodes=mat.node_tree.nodes
    nodes.clear()
    link=mat.node_tree.links.new
    def node(kind, label, x, y):
        n=nodes.new(kind)
        n.label=label
        n.location=(x,y)
        return n
    def texture(label, name, xy_scale, offset, row):
        mapping=node("ShaderNodeVectorMath",label+"坐标",-740,row)
        mapping.operation="MULTIPLY_ADD"
        link(position,mapping.inputs[0])
        mapping.inputs[1].default_value=(*xy_scale,0)
        mapping.inputs[2].default_value=(*offset,0)
        image=node("ShaderNodeTexImage",label,-500,row)
        image.image=bpy.data.images.load(str(game/"assets"/"creek"/name),check_existing=True)
        image.image.colorspace_settings.name="Non-Color"
        image.image.pack()
        link(mapping.outputs[0],image.inputs[0])
        channels=node("ShaderNodeSeparateColor",label+"通道",-210,row)
        link(image.outputs["Color"],channels.inputs[0])
        return channels, mapping
    def ramp(label, signal, stops, row):
        n=node("ShaderNodeValToRGB",label,25,row)
        for i,(at,rgba) in enumerate(stops):
            item=n.color_ramp.elements[i] if i<2 else n.color_ramp.elements.new(at)
            item.position=at
            item.color=rgba
        link(signal,n.inputs[0])
        return n
    position=node("ShaderNodeNewGeometry","世界坐标",-1000,420).outputs["Position"]
    field,_=texture("卵石水线","stone_waterlines.png",(.2,1/48),(-1.35,.5),440)
    light,drift=texture("流动日光","sun_on_water.png",(.30,.24),(0,0),-110)
    for axis,rate in [(0,.009),(1,.032)]:
        drift.inputs[2].driver_add("default_value",axis).driver.expression=f"frame*{rate}/24"
    colour=ramp("浅滩与深水",field.outputs["Blue"],[
        (0,(.19,.60,.45,.40)),(.55,(.033,.35,.36,.68)),(1,(.019,.19,.24,.79))],480)
    edge=ramp("石边的亮沫",field.outputs["Red"],[
        (.46,(0,0,0,1)),(.511,(.72,.72,.72,1)),(.542,(.26,.26,.26,1)),(.557,(0,0,0,1))],190)
    shine=node("ShaderNodeMath","水纹亮度",350,100)
    shine.operation="MULTIPLY_ADD"
    link(light.outputs["Red"],shine.inputs[0])
    shine.inputs[1].default_value=.19
    link(edge.outputs["Color"],shine.inputs[2])
    mix=node("ShaderNodeMixRGB","水光",605,430)
    link(shine.outputs[0],mix.inputs[0])
    link(colour.outputs["Color"],mix.inputs[1])
    mix.inputs[2].default_value=(.76,.89,.76,1)
    bump=node("ShaderNodeBump","微波法线",605,5)
    bump.inputs["Strength"].default_value=.10
    bump.inputs["Distance"].default_value=.020
    link(light.outputs["Red"],bump.inputs["Height"])
    bsdf=node("ShaderNodeBsdfPrincipled","清溪",890,430)
    link(mix.outputs[0],bsdf.inputs["Base Color"])
    link(colour.outputs["Alpha"],bsdf.inputs["Alpha"])
    link(bump.outputs[0],bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value=.32
    link(bsdf.outputs[0],node("ShaderNodeOutputMaterial","材质",1230,430).inputs["Surface"])

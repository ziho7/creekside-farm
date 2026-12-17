"""Build the editable assets and layout for Creekside Farm in Blender."""
import bpy
import bmesh
import json
import math
import os
import random
import runpy
import sys
from pathlib import Path
from functools import lru_cache
from mathutils import Matrix, Vector, Euler

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "blender"))
from 制作草莓 import build_strawberries
from 制作白菜 import build_napa
from 制作树冠 import build_apple, build_timber_trunk
from 制作樱花树 import build_cherry
from 制作溪畔农舍 import build_cottage
from 制作溪流水景 import build_creek_scenery, preview_water
from 制作溪流光纹 import bake_maps

GAME = ROOT
ASSETS = GAME / "assets" / "farm"
ASSETS.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
world = bpy.context.scene
library = bpy.data.collections.new("可编辑模型库")
world.collection.children.link(library)
layout_col = bpy.data.collections.new("农场布局")
world.collection.children.link(layout_col)
colors = {
    "grass":"8DBF64","grass2":"9FC76E","edge":"77A353","dirt":"DDB57C","sand":"E2C59B",
    "soil":"97603D","soil2":"AD7449","soil3":"815537","earth":"AD8861","stone":"A6AAA0","stone2":"B4B2A6","stone3":"929E9C",
    "cream":"F5E6BD","plaster":"F0DDB0","timber":"A26B3F","wood":"BE8650","board":"D29B61","lightwood":"E0AE74","end":"DED095",
    "deepwood":"765139","dark":"483E31","teal":"478579","teal2":"61A597","glass":"758E88",
    "axe_cheek":"8299A3","axe_bevel":"D8E5DC","roof":"C96842","tile":"D8794B","tile2":"E28A59","tile3":"BC5C3E","iron":"606E6C","steel":"95A9A6",
    "water":"70B9BF","can":"68ACC9","can2":"A1CEDE","creamshirt":"F5E5BB","blue":"477BA0","blue2":"578DA8",
    "skin":"EAB992","hair":"654934","boots":"855737","hat":"DFC27A","band":"588FA9",
    "leaf":"639E49","leaf2":"79B44E","leaf3":"97C65B","leaf4":"507E43","cabbage":"6DA848","cab2":"9EC85D","cab3":"BBD775","vein":"BDDB84",
    "pink":"ED9BAB","pink2":"F6B6C2","pink3":"F9CED5","rose":"CF869E","petal":"FFF6DC","pollen":"E7BF55",
    "fruit":"CE4741","fruit2":"EA6450","seed":"FCDB96","bark":"9B6D48","bark2":"B58B5D",
    "hay":"DFBA63","hay2":"E9CB79","rope":"B18A4A","white":"FAF4DF","feather":"E5E3CC",
    "comb":"D75D49","beak":"E6AA54","black":"3D3F36","greenbag":"759E70","glow":"F6CA71",
}
def lin(v):
    s=int(v,16)/255
    return s/12.92 if s <= .04045 else ((s+.055)/1.055)**2.4
mats={}
for n,value in colors.items():
    rgb=tuple(lin(value[i:i+2]) for i in (0,2,4))+(1,)
    m=bpy.data.materials.new(n)
    m.diffuse_color=rgb
    m.use_nodes=True
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=rgb
    bs.inputs["Roughness"].default_value=.81
    if n in ("iron","steel","can","can2"): bs.inputs["Roughness"].default_value=.42
    if n=="glow":
        bs.inputs["Emission Color"].default_value=rgb
        bs.inputs["Emission Strength"].default_value=.45
    mats[n]=m
def gd(pt):
    x,z,h=pt
    return Vector((x,-z,h))
def template(bm):
    bm.verts.ensure_lookup_table()
    bm.verts.index_update()
    data=([v.co.copy() for v in bm.verts],[tuple(v.index for v in f.verts) for f in bm.faces])
    bm.free()
    return data
@lru_cache(None)
def soft_box(w,d,h,r):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts: v.co=Vector((v.co.x*w,v.co.y*d,v.co.z*h))
    if r:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(r,min(w,d,h)*.43),segments=3,affect="EDGES",profile=.5)
    return template(bm)
@lru_cache(None)
def ball_template(seg=14,rings=9):
    bm=bmesh.new()
    bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=rings,radius=1)
    return template(bm)
@lru_cache(None)
def cone_template(a,b,h,sides):
    bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=sides,radius1=a,radius2=b,depth=h)
    return template(bm)
class Mesh:
    def __init__(self):
        self.v=[];self.f=[];self.mi=[];self.smooth=[];self.names=[]
    def mat(self,name):
        if name not in self.names:self.names.append(name)
        return self.names.index(name)
    def add(self,shape,mat,loc=(0,0,0),scale=None,rot=None,smooth=False):
        points,faces=shape
        m=self.mat(mat)
        offset=len(self.v); disp=gd(loc)
        tr=Matrix.Identity(3) if rot is None else rot.to_matrix()
        if scale:tr=tr @ Matrix.Diagonal(Vector(scale))
        self.v.extend([tuple(tr@v+disp) for v in points])
        self.f.extend([tuple(offset+i for i in face) for face in faces])
        self.mi.extend([m]*len(faces));self.smooth.extend([smooth]*len(faces))
    def box(self,p,size,mat,r=.025,rot=None):
        self.add(soft_box(*[round(t,4) for t in size],round(r,4)),mat,p,rot=rot)
    def ball(self,p,s,mat,rot=None,seg=14,rings=9):
        self.add(ball_template(seg,rings),mat,p,(s[0],s[1],s[2]),rot,True)
    def rod(self,p1,p2,r,mat,r2=None,sides=10):
        a,b=gd(p1),gd(p2); v=b-a
        if v.length<.0001:return
        mid=tuple((x+y)*.5 for x,y in zip(p1,p2))
        self.add(cone_template(round(r,4),round(r if r2 is None else r2,4),round(v.length,4),sides),mat,mid,rot=v.to_track_quat("Z","Y"),smooth=True)
    def beam(self,p1,p2,w,d,mat,r=.022):
        a,b=gd(p1),gd(p2);v=b-a
        mid=tuple((x+y)*.5 for x,y in zip(p1,p2))
        self.box(mid,(w,d,v.length),mat,r,v.to_track_quat("Z","Y"))
    def face(self,verts,faces,mat,up=False,smooth=False):
        offset=len(self.v);m=self.mat(mat)
        pp=[gd(p) for p in verts];self.v.extend([tuple(v) for v in pp])
        for f in faces:
            f=list(f)
            if up and (pp[f[1]]-pp[f[0]]).cross(pp[f[2]]-pp[f[0]]).z<0:f.reverse()
            self.f.append(tuple(offset+i for i in f));self.mi.append(m);self.smooth.append(smooth)
    def object(self,name,collection):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.v,[],self.f);mesh.update()
        for n in self.names:mesh.materials.append(mats[n])
        for face,mat,smooth in zip(mesh.polygons,self.mi,self.smooth):
            face.material_index=mat;face.use_smooth=smooth
        obj=bpy.data.objects.new(name,mesh);collection.objects.link(obj)
        return obj
modules={}
def asset(name,parts):
    col=bpy.data.collections.new(name);library.children.link(col)
    if isinstance(parts,Mesh):parts={name:parts}
    for label,mesh in parts.items():mesh.object(label,col)
    modules[name]=col
def ry(deg):return Euler((0,math.radians(deg),0))
def rx(deg):return Euler((math.radians(deg),0,0))
def yaw(deg):return Euler((0,0,math.radians(deg)))
def leaf(g,center,angle,length,width,rise,mat,curve=.0):
    x,z,h=center; a=math.radians(angle)
    coords=[];faces=[]
    for i in range(7):
        t=i/6
        w=width*(math.sin(math.pi*t)**.8) + .007
        dist=length*t
        yy=h+rise*t+curve*math.sin(math.pi*t)
        for j in [-1,0,1]:
            coords.append((x+math.cos(a)*dist-math.sin(a)*w*j,z+math.sin(a)*dist+math.cos(a)*w*j,yy+(.03*math.sin(math.pi*t) if j==0 else 0)))
        if i:
            k=3*i
            faces.extend([(k-3,k,k+1,k-2),(k-2,k+1,k+2,k-1)])
    g.face(coords,faces,mat,up=True,smooth=True)
def flower(g,x,z,h,sz,pink=False):
    for i in range(5):
        a=math.tau*i/5
        g.ball((x+sz*.52*math.cos(a),z+sz*.52*math.sin(a),h),(sz*.57,sz*.45,sz*.21),"pink2" if pink else "petal",yaw(-i*72),8,5)
    g.ball((x,z,h+sz*.12),(sz*.32,sz*.32,sz*.24),"pollen",seg=8,rings=5)
def export_asset(name, collection):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=collection.objects[0]
    bpy.ops.export_scene.gltf(filepath=str(ASSETS/(name+".glb")),export_format="GLB",use_selection=True,
                              export_yup=True,export_animations=False,export_cameras=False,export_lights=False)

options = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if "--creek-only" not in options:
    modules["farmhouse"] = build_cottage(library, GAME, Mesh, mats)
    if "--house-only" in options:
        export_asset("farmhouse", modules["farmhouse"])
        sys.exit(0)

def bank(z):return 8.0+.40*math.sin(z*.67)+.23*math.sin(z*1.14+.4)
modules["stream_detail"] = build_creek_scenery(library, Mesh, mats, bank)
if "--creek-only" in options:
    export_asset("stream_detail",modules["stream_detail"])
    layout_path=GAME/"game"/"layout.json"
    if layout_path.is_file():
        bake_maps(GAME,json.loads(layout_path.read_text(encoding="utf-8")))
    sys.exit(0)

def make_soil():
    g=Mesh()
    g.box((0,0,.033),(1.105,1.105,.112),"soil",.05)
    rr=random.Random(9)
    for n in range(24):
        x,z=rr.uniform(-.49,.49),rr.uniform(-.49,.49);s=rr.uniform(.025,.07)
        g.ball((x,z,.090),(s,s*.75,.014),rr.choice(["soil","soil2","soil3"]),seg=7,rings=4)
    asset("soil_tile",g)
def crop_cabbage(stage):
    g=Mesh()
    if stage==0:
        for j in range(4):leaf(g,(0,0,.015),j*91+8,.15,.048,.095,"leaf2",.028)
    else:
        for k in range(8):
            a=math.tau*k/8
            base=.13 if stage==2 else .045
            length=.27 if stage==2 else .225
            h=.17 if stage==2 else .10
            col=["cabbage","leaf2","cab2"][k%3]
            leaf(g,(math.cos(a)*base,math.sin(a)*base,.016),k*45+2,length,.125 if stage==2 else .085,h*.40,col,.115 if stage==2 else .09)
            g.rod((math.cos(a)*base,math.sin(a)*base,.045),(math.cos(a)*(base+length*.72),math.sin(a)*(base+length*.72),h*.4+.10),.009,"vein",.003,6)
        if stage==2:
            g.ball((0,0,.181),(.226,.219,.205),"cab2",seg=19,rings=12)
            for k in range(8):
                a=k*math.tau/8
                g.ball((math.cos(a)*.129,math.sin(a)*.129,.19),(.11,.08,.172),["cabbage","cab2","cab3"][k%3],yaw(-k*45),14,9)
            g.ball((0,0,.33),(.116,.117,.072),"cab3")
        else:g.ball((0,0,.107),(.10,.09,.07),"cab2")
    asset("cabbage_"+str(stage),g)
make_soil()
for i in range(3):crop_cabbage(i)
for cabbage in build_napa(library):
    modules[cabbage.name] = cabbage
for strawberry in build_strawberries(library):
    modules[strawberry.name] = strawberry

def roof(g,w,d,eave,peak,ox=0,oz=0,small=False):
    half=w/2;diff=peak-eave; slope=math.atan2(diff,half);slant=math.hypot(half,diff)
    for sign in (-1,1):
        rot=Euler((0,sign*slope,0))
        g.box((ox+sign*half*.50,oz,(eave+peak)/2),(slant,d,.13),"roof",.045,rot)
        courses=4 if small else 6
        along=5 if small else 10
        for r in range(courses):
            dist=half*(r+.52)/courses
            for j in range(along):
                zz=oz-d/2+(j+.5)*d/along
                col=["tile","tile","roof","tile","tile2"][(j*5+r*7+j*r)%5]
                g.box((ox+sign*dist,zz,peak-diff*dist/half+.077),(slant/courses+.053,d/along-.015,.115 if not small else .08),col,.04,rot)
        for j in range(along+1):
            zz=oz-d/2+j*d/along
            g.rod((ox+sign*.02,zz,peak+.107),(ox+sign*half,zz,eave+.107),.044 if small else .067,"tile",sides=9)
        for zz in (oz-d/2,oz+d/2):g.beam((ox,zz,peak-.04),(ox+sign*half,zz,eave-.04),.105,.115,"lightwood")
    g.rod((ox,oz-d/2-.04,peak+.064),(ox,oz+d/2+.04,peak+.064),.095 if not small else .074,"tile",sides=12)
def coop():
    g=Mesh()
    for x in (-.86,.86):
        for z in (-.62,.62):g.box((x,z,.25),(.19,.19,.50),"deepwood")
    g.box((0,0,.42),(1.98,1.49,.20),"deepwood",.04)
    g.box((0,-.05,1.04),(1.86,1.28,1.08),"timber")
    g.box((0,.67,1.04),(1.82,.10,1.12),"wood")
    for i in range(9):g.box((-.84+i*.21,.76,1.03),(.185,.06,1.13),"board" if i%3 else "wood",.014)
    g.box((0,.811,.88),(.64,.06,.78),"dark",.03)
    for x in (-.365,.365):g.box((x,.86,.90),(.105,.10,.85),"lightwood")
    g.box((0,.86,1.32),(.84,.14,.12),"lightwood")
    for z in (-.66,.66):g.face([(-.96,z,1.55),(.96,z,1.55),(0,z,2.17)],[(0,1,2) if z>0 else (2,1,0)],"wood")
    roof(g,2.17,1.77,1.55,2.25,small=True);asset("coop",g)
    g=Mesh();g.beam((0,-.49,.44),(0,.49,.036),.63,.085,"board")
    for j in range(5):
        z=-.41+j*.19;h=.24-z*.40
        g.box((0,z,h+.035),(.65,.066,.065),"lightwood",.014)
    asset("ramp",g)
coop()
def built_props():
    g=Mesh();g.box((0,0,.41),(.88,.77,.77),"wood",.04)
    for j in range(4):g.box((-.32+j*.212,0,.824),(.198,.79,.071),"board" if j%2==0 else "lightwood",.013)
    for x in (-.405,.405):
        for z in (-.355,.355):g.box((x,z,.42),(.095,.09,.83),"lightwood")
    for h in (.12,.65):g.box((0,.387,h),(.88,.065,.088),"lightwood",.014)
    g.beam((-.32,.432,.20),(.32,.432,.60),.085,.05,"board",.012)
    asset("shipping_crate",g)
    g=Mesh()
    g.rod((0,0,.04),(0,0,.43),.32,"wood",.39,18);g.rod((0,0,.43),(0,0,.86),.39,"board",.32,18)
    for h,r in [(.15,.35),(.62,.374),(.82,.345)]:g.rod((0,0,h),(0,0,h+.048),r,"iron",sides=20)
    g.rod((0,0,.858),(0,0,.88),.319,"end",sides=18);asset("barrel",g)
    g=Mesh()
    for i,(x,h) in enumerate([(-.25,.15),(0,.15),(.24,.15),(-.12,.35),(.12,.35)]):
        off=.075*math.sin(i);g.rod((x,-.33+off,h),(x,.31+off,h),.14,"bark",.119,10)
        g.rod((x,.30+off,h),(x,.327+off,h),.115,"end",sides=10)
    asset("logs",g)
    g=Mesh();g.box((0,0,.42),(.17,.17,.84),"wood",.034)
    g.box((0,0,.86),(.205,.205,.088),"lightwood",.022);asset("fence_post",g)
    g=Mesh()
    for h in (.26,.60):g.box((0,0,h),(1,.095,.135),"board",.018)
    asset("fence_rail",g)
    g=Mesh();g.box((0,0,.11),(1,.105,.19),"wood",.021)
    g.box((0,0,.20),(1,.112,.038),"board",.012);asset("bed_rail",g)
    g=Mesh();g.box((0,0,.128),(.145,.145,.258),"lightwood",.026);asset("bed_post",g)
    g=Mesh()
    for i in range(10):
        x=-1.49+i*.33
        g.box((x,0,.16),(.315,1.18,.14),"board" if i%3 else "lightwood",.035)
    for x in (-1.55,1.55):
        for z in (-.55,.55):g.box((x,z,.24),(.16,.17,.57),"wood",.034)
    for z in (-.40,.40):g.box((0,z,.055),(3.4,.14,.16),"timber",.018)
    asset("bridge",g)
built_props()
def tools():
    g=Mesh();g.rod((0,0,.055),(0,0,.41),.245,"can",.21,20)
    g.rod((0,0,.403),(0,0,.44),.221,"can2",sides=20)
    g.rod((0,0,.433),(0,0,.444),.166,"dark",sides=18)
    g.rod((.16,0,.13),(.45,0,.40),.078,"can",.055,12)
    g.rod((.422,0,.37),(.49,0,.442),.063,"can2",.115,14)
    pts=[(-.16,0,.33),(-.31,0,.44),(-.38,0,.41),(-.40,0,.23),(-.24,0,.16)]
    for p,q in zip(pts,pts[1:]):g.rod(p,q,.033,"can2")
    asset("watering_can",g)
    g=Mesh()
    g.rod((0,0,.025),(0,0,.80),.035,"wood",.045)
    g.box((.085,0,.78),(.24,.115,.10),"iron")
    g.box((.18,0,.72),(.075,.22,.165),"steel",.02,ry(-12))
    asset("hoe",g)
    build_axe()

def build_axe():
    # Grip is at the origin. In the game the cutting edge is at (.305,.53,0).
    g=Mesh()
    haft = [(-.026,0,-.165),(-.013,0,-.12),(0,0,.00),(.025,0,.19),(.020,0,.37),(0,0,.56)]
    radii = [.048,.043,.035,.032,.039,.046]
    for i,(a,b) in enumerate(zip(haft,haft[1:])):
        g.rod(a,b,radii[i],"wood" if i>0 else "deepwood",radii[i+1],14)
    for height in [-.105,-.076,-.047]:
        g.rod((-.008,0,height),(-.006,0,height+.010),.041,"timber",.041,14)
    # A poll, flared forged cheeks and polished bevel give the hatchet a broad side silhouette.
    profile=[(-.107,.448),(-.107,.578),(.039,.608),(.142,.615),(.254,.672),
             (.292,.618),(.305,.530),(.282,.422),(.236,.368),(.145,.431),(.053,.451)]
    inner=[(.252,.669),(.287,.618),(.299,.530),(.276,.422),(.237,.375)]
    shoulder=[(.187,.622),(.217,.590),(.231,.522),(.218,.459),(.186,.417)]
    for sign in [-1,1]:
        g.face([(x,sign*.035,h) for x,h in profile], [tuple(range(len(profile))) if sign<0 else tuple(reversed(range(len(profile))))], "axe_cheek")
        for i in range(4):
            pts=[(x,sign*d,h) for (x,h),d in [(shoulder[i],.047),(inner[i],.039),(inner[i+1],.039),(shoulder[i+1],.047)]]
            g.face(pts,[(0,1,2,3) if sign<0 else (3,2,1,0)],"axe_bevel")
        g.ball((.002,sign*.038,.522),(.022,.009,.022),"end",seg=12,rings=8)
    for i,(x,h) in enumerate(profile):
        xx,hh=profile[(i+1)%len(profile)]
        g.face([(x,-.035,h),(xx,-.035,hh),(xx,.035,hh),(x,.035,h)],[(0,3,2,1)],"axe_bevel" if 4<=i<=7 else "axe_cheek")
    asset("axe",g)

tools()

def farmer():
    parts={};g=Mesh()
    g.ball((0,0,.60),(.247,.165,.26),"creamshirt")
    g.ball((0,.02,.47),(.23,.17,.19),"blue")
    g.box((0,.135,.62),(.31,.085,.25),"blue",.044)
    for x in (-.115,.115):
        g.beam((x,.15,.66),(x,.095,.81),.045,.032,"blue2",.01)
        g.ball((x,.177,.70),(.022,.015,.022),"glow",seg=8,rings=5)
    g.ball((0,0,.99),(.277,.238,.276),"skin",seg=20,rings=14)
    g.ball((0,-.068,1.06),(.285,.218,.240),"hair")
    for x in (-.26,.26):g.ball((x,.017,.965),(.056,.058,.074),"skin")
    for i in range(6):
        x=(i-2.5)*.079
        g.ball((x,.151,1.126+.016*(i%3)),(.083,.069,.066),"hair")
    for x in (-.097,.097):
        g.ball((x,.215,1.014),(.035,.020,.043),"black")
        g.ball((x-.009,.234,1.031),(.010,.008,.011),"petal",seg=7,rings=5)
    g.ball((0,.236,.965),(.039,.034,.027),"skin")
    g.rod((-.029,.224,.920),(.032,.224,.919),.008,"dark",sides=7)
    g.ball((0,-.005,1.207),(.37,.305,.051),"hat",seg=24,rings=9)
    g.ball((0,-.01,1.274),(.246,.218,.133),"hat",seg=20,rings=10)
    g.rod((0,-.012,1.219),(0,-.012,1.252),.238,"band",.23,20)
    parts["FarmerBody"]=g
    for sign,label in ((-1,"L"),(1,"R")):
        g=Mesh();x=sign*.116
        g.rod((x,.006,.28),(x,0,.43),.09,"blue",.10,12)
        parts["FarmerLeg"+label]=g
        g=Mesh()
        g.rod((x,0,.165),(x,.006,.285),.077,"blue",.088,12)
        g.ball((x,.006,.285),(.088,.083,.06),"blue")
        parts["FarmerShin"+label]=g
        g=Mesh()
        g.box((x,.04,.118),(.195,.307,.18),"boots",.06)
        parts["FarmerBoot"+label]=g
        g=Mesh();x=sign*.224
        g.rod((x,.009,.73),(x+sign*.062,.042,.600),.079,"creamshirt",.061)
        g.rod((x+sign*.060,.043,.61),(x+sign*.072,.116,.49),.054,"skin",.046)
        g.ball((x+sign*.070,.118,.48),(.056,.059,.061),"skin")
        parts["FarmerArm"+label]=g
    asset("farmer",parts)
def hen():
    body=Mesh()
    body.ball((0,0,.30),(.225,.32,.207),"white",seg=18,rings=12)
    for s in (-1,1):
        body.ball((s*.192,0,.32),(.064,.177,.12),"feather",rx(-16))
        body.rod((s*.082,.015,.042),(s*.082,.007,.17),.022,"beak",sides=8)
        for j in (-1,1):body.rod((s*.082,.012,.035),(s*.082+j*.039,.095,.030),.012,"beak",.006,7)
    for j in (-1,0,1):body.ball((j*.064,-.255,.43+(.045 if j==0 else 0)),(.07,.120,.153),"white",rx(-26))
    head=Mesh()
    head.ball((0,.206,.46),(.141,.146,.151),"white")
    for j in range(3):head.ball((0,.13+j*.048,.59+(.026 if j==1 else 0)),(.034,.049,.059),"comb")
    head.ball((0,.327,.405),(.048,.043,.058),"comb")
    head.rod((0,.312,.462),(0,.42,.445),.059,"beak",.005,7)
    for s in (-1,1): head.ball((s*.107,.288,.503),(.023,.022,.025),"black",seg=9,rings=6)
    asset("hen",{"HenBody":body,"HenHead":head})
farmer();hen()
def nature():
    g=Mesh()
    trunk=[(0,0,0),(-.05,-.015,.68),(.08,.015,1.35),(.04,0,1.85)]
    for i in range(3):g.rod(trunk[i],trunk[i+1],[.27,.205,.14][i],"bark",[.21,.15,.095][i],12)
    for j in range(5):
        a=j*math.tau/5+.2;p=(math.cos(a)*.51,math.sin(a)*.47,1.60+.09*(j%3));q=(p[0]*1.42,p[1]*1.4,1.91+.10*(j%2))
        g.rod((.02,0,1.08+.08*(j%3)),p,.13,"bark",.087,10);g.rod(p,q,.091,"bark",.046,9)
    asset("tree_trunk",g)
    modules["timber_trunk"] = build_timber_trunk(library)
    for style in ["green", "timber", "orchard"]:
        modules["crown_"+style] = build_apple(library, style)
    for part in build_cherry(library, ROOT / "blender" / "樱花枝簇.png"):
        modules[part.name] = part
    for idx,name in enumerate(("rock_a","rock_b","stepping_stone")):
        g=Mesh();rands=random.Random(34+idx)
        shape=[(.50,.41,.49),(.62,.34,.25),(.38,.28,.093)][idx]
        vertices,faces=ball_template(11,7)
        verts=[]
        for v in vertices:
            vv=v.copy(); factor=1+.055*math.sin(v.x*11+v.y*8+idx)
            vv.x*=factor;vv.y*=factor
            vv.z=max(-.68,vv.z)*(.98+.1*vv.x)
            verts.append(vv)
        g.add((verts,faces),["stone3","stone","stone2"][idx],(0,0,shape[2]*.67),shape,rot=yaw(idx*26),smooth=True)
        asset(name,g)
    g=Mesh();g.box((0,0,.33),(.90,.58,.65),"hay",.115)
    for xx in (-.25,.25):
        g.box((xx,0,.345),(.045,.596,.68),"rope",.025)
    for j in range(21):
        x=-.399+(j%10)*.084;z=.27 if j%2==0 else -.27;h=.105+.105*(j%5)
        g.rod((x-.06,z,h),(x+.075,z+.012,h+.025),.014,"hay2",.007,6)
    asset("hay_bale",g)
    g=Mesh()
    for j in range(9):
        a=j*math.tau/9
        g.ball((math.cos(a)*.24,math.sin(a)*.22,.21+(j%3)*.055),(.22,.18,.19),["leaf","leaf2","leaf4"][j%3],yaw(j*33))
    for j in range(10):leaf(g,(0,0,.15),j*36,.45,.10,.10,"leaf3" if j%3 else "leaf",.20)
    asset("shrub",g)
    g=Mesh()
    for j in range(11):
        a=j*137;rr=.06*(j%3)
        leaf(g,(math.cos(a)*rr,math.sin(a)*rr,0),a,.105+.04*(j%3),.027+.004*(j%4),.14+.038*(j%4),["leaf2","leaf3","leaf"][j%3],.014)
    asset("grass_tuft",g)
    for name,yellow in (("white_flowers",False),("gold_flowers",True)):
        g=Mesh()
        for j in range(3):
            a=j*2.35;x,z=.12*math.cos(a),.095*math.sin(a);h=.16+.06*j
            g.rod((x*.7,z*.7,0),(x,z,h),.012,"leaf")
            leaf(g,(x*.8,z*.8,.035),j*114,.109,.033,.067,"leaf2",.015)
            if not yellow:flower(g,x,z,h,.056)
            else:
                for k in range(5):g.ball((x+.03*math.cos(k*math.tau/5),z+.03*math.sin(k*math.tau/5),h),(.035,.031,.019),"pollen",seg=7,rings=5)
        asset(name,g)
nature()
def path_ribbon(g,points,width,mat):
    verts=[]
    for i,(x,z) in enumerate(points):
        a=points[max(i-1,0)];b=points[min(i+1,len(points)-1)]
        dx=b[0]-a[0];dz=b[1]-a[1];L=math.hypot(dx,dz)
        nx,nz=-dz/L*width*.5,dx/L*width*.5
        verts.extend([(x+nx,z+nz,.010),(x-nx,z-nz,.010)])
    g.face(verts,[(i*2,i*2+1,i*2+3,i*2+2) for i in range(len(points)-1)],mat,up=True)
def terrain():
    g=Mesh()
    for i in range(100):
        z=-24+i*.48;q=z+.48;l1,l2=bank(z),bank(q);r1,r2=l1+2.52,l2+2.52
        for u,v,uu,vv,mat,h in [(-32,l1,-32,l2,"grass",0),(r1,32,r2,32,"grass",0),(l1+.18,r1-.18,l2+.18,r2-.18,"sand",-.45)]:
            g.face([(u,z,h),(v,z,h),(vv,q,h),(uu,q,h)],[(0,1,2,3)],mat,up=True)
        for x1,x2,sign in [(l1,l2,1),(r1,r2,-1)]:
            g.face([(x1,z,.003),(x2,q,.003),(x2+sign*.22,q,-.45),(x1+sign*.22,z,-.45)],[(0,1,2,3) if sign==1 else (3,2,1,0)],"earth")
    path_ribbon(g,[(-6.0,-2.15),(-5.10,-1.41),(-3.40,-1.12),(-.55,-1.12),(1.50,-1.26),(4.50,-1.16),(6.12,-.71),(7.2,.24),(8.15,.69)],1.12,"dirt")
    path_ribbon(g,[(-.52,-1.45),(-.49,-.15),(-.51,2),(-.49,4.10),(-.20,5.48),(.56,7.4),(.45,13)],1.17,"dirt")
    path_ribbon(g,[(10.70,.69),(12.55,.77),(15.21,.33),(18.4,-.55)],1.09,"dirt")
    path_ribbon(g,[(-7.26,4.52),(-5.8,4.60),(-3.78,4.64),(-.53,4.58),(2.32,4.53),(4.81,4.45)],.62,"dirt")
    asset("terrain",g)
terrain()
placed=[]
def place(n,x,z,h=0,s=(1,1,1),angle=0,external=""):
    placed.append({"asset":n,"x":round(x,4),"z":round(z,4),"y":round(h,4),"scale":[round(i,4) for i in s],"yaw":angle,"override":external})
def add_fence(x1,z1,x2,z2):
    dx=x2-x1;dz=z2-z1;length=math.hypot(dx,dz);steps=max(1,round(length/.98))
    for i in range(steps):
        f=i/steps;fx=(i+.5)/steps
        place("fence_post",x1+dx*f,z1+dz*f)
        place("fence_rail",x1+dx*fx,z1+dz*fx,s=(length/steps,1,1),angle=-math.degrees(math.atan2(dz,dx)))
    place("fence_post",x2,z2)
def add_bed(a,z,cols,rows,step):
    left=a-step/2-.07;right=a+(cols-.5)*step+.07;top=z-step/2-.07;bot=z+(rows-.5)*step+.07
    for zz in (top,bot):place("bed_rail",(left+right)/2,zz,s=(right-left,1,1))
    for xx in (left,right):
        place("bed_rail",xx,(top+bot)/2,s=(bot-top,1,1),angle=90)
        for zz in (top,bot):place("bed_post",xx,zz)
place("terrain",0,0)
place("stream_detail",0,0)
# The local door at (.62, 1.67) meets the original stone path.
place("farmhouse",-6.0538,-3.9072,angle=20)
place("barrel",-8.10,-2.73);place("logs",-7.69,-2.23,angle=-19)
place("shipping_crate",-3.68,-2.01,angle=-5)
place("coop",4.58,-5.19,external="coop");place("ramp",4.58,-3.94)
place("hay_bale",3.08,-4.53,angle=-13,external="hay_bale")
add_fence(1.95,-6.20,6.40,-6.20);add_fence(1.95,-6.20,1.95,-2.20)
add_fence(6.40,-6.20,6.40,-2.20);add_fence(1.95,-2.20,3.20,-2.20);add_fence(4.35,-2.20,6.40,-2.20)
place("bridge",bank(.65)+1.23,.65,.005)
trees = [(-8.4,3.58,1.05,"timber",0), (-.80,-5.64,1.16,"orchard",-33),
         (-9.51,-6.56,1.20,"pink",-47), (7.50,6.00,1.09,"pink",0),
         (13.4,-4.85,1.13,"green",68), (-10.6,-1.6,.9,"timber",111), (8.7,-9.1,1.0,"green",-82)]
for x, z, size, style, angle in trees:
    if style == "pink":
        place("cherry_trunk", x, z, s=(size,)*3, angle=angle)
    elif style == "timber":
        place("timber_trunk", x, z, s=(size,)*3, angle=angle)
    else:
        place("tree_trunk", x, z, s=(size,)*3, angle=angle, external="tree_trunk")
    place("crown_"+style, x, z, s=(size,)*3, angle=angle)
grids=[(-6.24,.05,5,4),( .73,.05,4,4)]
for x,z,c,r in grids:add_bed(x,z,c,r,1.10)
rng=random.Random(9082)
for i in range(51):
    z=rng.uniform(-8.5,7.4);side=i%3==0;xx=bank(z)+(2.49 if side else 0)+rng.uniform(-.17,.16)
    if abs(z-.65)<.86:continue
    n="rock_a" if i%3!=1 else "rock_b";s=rng.uniform(.45,1.09)
    place(n,xx,z,-.18-.12*s,s=(s,s*.87,s),angle=rng.randrange(360),external=n)
for j,(x,z) in enumerate([(-4.95,-1.87),(-4.35,-1.40),(-3.72,-1.15),(-3.10,-1.25),(-.61,4.67),(-.30,5.13),(-.02,5.52),(6.31,-.59),(6.83,-.15),(9.5,4.12),(-7.32,1.58)]):
    ss=.82+.12*(j%3)
    h=-.21 if bank(z)<x<bank(z)+2.52 else .015
    place("stepping_stone",x,z,h,s=(ss,ss,ss),angle=j*47,external="stepping_stone")
for x,z in [(-10.05,2.25),(-10.5,4.91),(-8.8,-5.31),(-9,-.66),(1.15,-6.85),(6.82,-6.40),(7.27,3.85),(10.85,-2.2),(11.9,3.2),(-7.2,5.8),(-2.02,-6.65)]:
    ss=rng.uniform(.78,1.53);place("shrub",x,z,s=(ss,ss,ss),angle=rng.randrange(360),external="shrub")
for i in range(370):
    x=rng.uniform(-13.5,13);z=rng.uniform(-9,8.3)
    if bank(z)-.16<x<bank(z)+2.66:continue
    if (-8.25<x<-2.53 and -6.35<z<-1.22) or (-7.09<x<4.93 and -.79<z<4.92) or (1.46<x<6.68 and -6.6<z<-1.85):continue
    if abs(z+1.13)<.87 or (abs(x+.42)<.80 and z>4):continue
    if 5.0<x<11.10 and -.90<z<1.42:continue
    typ="grass_tuft" if i%4 else ("gold_flowers" if i%12==0 else "white_flowers")
    ss=rng.uniform(.72,1.53);place(typ,x,z,s=(ss,ss,ss),angle=rng.randrange(360))
    for j in range(2 if i%3 else 4):
        u,v=x+rng.uniform(-.32,.32),z+rng.uniform(-.24,.24)
        if bank(v)-.06<u<bank(v)+2.54:continue
        size=rng.uniform(.44,.91)
        place("grass_tuft",u,v,s=(size,size,size),angle=rng.randrange(360))
layout={"items":placed,"grids":[{"x":x,"z":z,"cols":c,"rows":r} for x,z,c,r in grids],"step":1.10}
(GAME/"game"/"layout.json").write_text(json.dumps(layout,ensure_ascii=False,separators=(",",":")),encoding="utf-8")
# Export each reusable model on its own ground-centered origin.
bpy.context.view_layer.objects.active=None
modules["crucian_carp"] = runpy.run_path(str(ROOT/"blender"/"制作鲫鱼.py"))["build_carp"](library)
for name,col in modules.items():
    export_asset(name,col)
bake_maps(GAME,layout)
# Collection instances keep the editable Blender scene and the game on the same layout.
def instance(name,x,z,h=0,scale=(1,1,1),ang=0):
    obj=bpy.data.objects.new(name,None);layout_col.objects.link(obj)
    obj.instance_type="COLLECTION";obj.instance_collection=modules[name]
    obj.location=gd((x,z,h));obj.scale=(scale[0],scale[2],scale[1])
    obj.rotation_euler[2]=math.radians(ang)
for it in placed:instance(it["asset"],it["x"],it["z"],it["y"],it["scale"],it["yaw"])
for gi,(x,z,cols,rows) in enumerate(grids):
    for row in range(rows):
        for col in range(cols):
            xx,zz=x+col*1.1,z+row*1.1
            instance("soil_tile",xx,zz)
            crop=("strawberry_"+str(row) if gi==0 else ("cabbage_"+str(2 if row in (0,2) else 0) if row!=1 else ""))
            if gi == 0:
                angle = math.degrees(math.sin((row*cols+col)*2.21 + .47)*.52)
                scale = 1.07 if row == 0 else 1.20
                instance(crop, xx, zz, .092, scale=(scale,)*3, ang=angle)
            elif crop:
                instance(crop,xx,zz,.099,ang=col*42)
instance("farmer",-.52,1.3,ang=40)
for xx,zz in [(2.65,-3.61),(4.40,-2.8),(5.72,-3.52)]:instance("hen",xx,zz,ang=xx*39)
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.layer_collection.children[library.name].exclude=True
preview_col=bpy.data.collections.new("取景与水面")
world.collection.children.link(preview_col)
water_mesh=Mesh()
water_mesh.face([(7.18,-24,-.15),(11.42,-24,-.15),(11.42,24,-.15),(7.18,24,-.15)],[(0,1,2,3)],"water",up=True)
water_mesh.object("溪流水面",preview_col)
preview_water(mats["water"],GAME)
camera_data=bpy.data.cameras.new("游戏斜俯视")
camera_data.type="ORTHO";camera_data.ortho_scale=21.78
camera=bpy.data.objects.new("游戏斜俯视",camera_data);preview_col.objects.link(camera)
camera.location=gd((1.45,17.6,17.3));camera.rotation_euler=(gd((.25,-.92,.38))-camera.location).to_track_quat("-Z","Y").to_euler()
world.camera=camera
sun_data=bpy.data.lights.new("春日阳光","SUN");sun_data.energy=2.0;sun_data.angle=math.radians(12)
sun=bpy.data.objects.new("春日阳光",sun_data);preview_col.objects.link(sun)
sun.location=(-7,-8,12);sun.rotation_euler=(Vector((0,0,0))-sun.location).to_track_quat("-Z","Y").to_euler()
world.world=bpy.data.worlds.new("春日天空");world.world.color=(.32,.38,.42)
world.render.resolution_x=1280;world.render.resolution_y=720;world.render.resolution_percentage=100
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            space=area.spaces.active;space.region_3d.view_distance=20;space.region_3d.view_location=(0,1,0)
            space.region_3d.view_rotation=(Vector((0,1,.15))-Vector((1,-16,17))).to_track_quat("-Z","Y")
            space.region_3d.view_perspective="ORTHO";space.shading.color_type="MATERIAL";space.overlay.show_overlays=False
world.render.engine="CYCLES";world.cycles.samples=24;world.cycles.use_denoising=True
runpy.run_path(str(ROOT/"blender"/"接入Tripo模型.py"))["link_assets"](GAME)
# Keep the distributable scene independent of the machine that built it.
output = ROOT / "blender" / "溪畔农场.blend"
for image in bpy.data.images:
    if image.packed_file and image.filepath and not image.filepath.startswith("//"):
        image.filepath_raw = bpy.path.relpath(image.filepath, start=str(output.parent))
    for packed in image.packed_files:
        if image.filepath:
            packed.filepath = image.filepath
for screen in bpy.data.screens:
    for area in screen.areas:
        for space in area.spaces:
            if space.type == "FILE_BROWSER" and space.params:
                space.params.directory = b"//"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(output), relative_remap=False, compress=True)
print("CREEKSIDE_BUILD_OK",len(modules),len(placed))

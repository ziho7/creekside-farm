"""Bake seamless refracted sunlight and a waterline distance field from the placed Tripo rocks."""
import json
import math
import struct
import zlib
from pathlib import Path

import numpy as np

WATER_LEVEL=-.15
# World rectangle of the bank field, shared with river.gdshader.
FIELD_X=(6.75,11.75)
FIELD_Z=(-24.0,24.0)

def write_png(path, channels):
    pixels=np.round(np.clip(channels,0,1)*255).astype("uint8")
    height,width=pixels.shape[:2]
    def chunk(kind,data):
        return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data))
    header=struct.pack(">2I5B",width,height,8,2,0,0,0)
    scanlines=b"".join(b"\0"+row.tobytes() for row in pixels)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)+chunk(b"IDAT",zlib.compress(scanlines,9))+chunk(b"IEND",b""))

def sunlight():
    # Count where a sheet of parallel rays lands after crossing a rippled surface.
    size=256
    fine=1024
    y,x=np.mgrid[:fine,:fine]/fine
    u,v=math.tau*x,math.tau*y
    sheet=(.51*np.sin(3*u+v+.62*np.cos(2*v-u)) + .34*np.cos(u-4*v+.57*np.sin(u+v))
           + .20*np.sin(4*u-3*v+.70*np.cos(u-2*v))+.068*np.cos(6*v+2*u))
    gradx=(np.roll(sheet,-1,1)-np.roll(sheet,1,1))*fine*.5
    grady=(np.roll(sheet,-1,0)-np.roll(sheet,1,0))*fine*.5
    xx=(x+.0041*gradx)*size
    yy=(y+.0041*grady)*size
    ix,iy=np.floor(xx).astype(int),np.floor(yy).astype(int)
    fx,fy=xx-ix,yy-iy
    density=np.zeros(size*size)
    for dx,wx in ((0,1-fx),(1,fx)):
        for dy,wy in ((0,1-fy),(1,fy)):
            indices=((iy+dy)%size)*size+(ix+dx)%size
            density+=np.bincount(indices.ravel(),weights=(wx*wy).ravel(),minlength=size*size)
    density=density.reshape(size,size)/(fine/size)**2
    for axis in (0,1):
        density=.60*density+.20*(np.roll(density,1,axis)+np.roll(density,-1,axis))
    light=np.clip((density-.64)/2.65,0,1)**.84
    v,u=np.mgrid[:size,:size]/size*math.tau
    broad=.50+.19*np.sin(u+v+.8*np.sin(2*v))+.14*np.cos(2*u-v)+.11*np.cos(3*v+u+.7*np.sin(2*u))
    fleck=.5+.18*np.cos(5*u-3*v+1.4*np.sin(2*u+v))+.16*np.sin(6*v+2*u)+.13*np.sin(3*u+3*v+np.sin(v))
    return np.stack((light,broad,fleck),axis=2)

def stone_mesh(path, spec, fitted):
    with path.open("rb") as f:
        f.seek(12)
        doc=json.loads(f.read(struct.unpack("<II",f.read(8))[0]))
        f.read(8)
        blob=f.read()
    def accessor(i):
        acc=doc["accessors"][i]; view=doc["bufferViews"][acc["bufferView"]]
        dtype=np.dtype({5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}[acc["componentType"]])
        cols={"SCALAR":1,"VEC3":3}[acc["type"]]
        return np.ndarray((acc["count"],cols),dtype,buffer=blob,
                          offset=view.get("byteOffset",0)+acc.get("byteOffset",0),
                          strides=(view.get("byteStride",dtype.itemsize*cols),dtype.itemsize))
    triangles=[]
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            xyz=accessor(primitive["attributes"]["POSITION"])
            triangles.append(xyz[accessor(primitive["indices"]).reshape(-1,3)])
    faces=np.concatenate(triangles).astype(float)
    if fitted:
        lo,hi=faces.min((0,1)),faces.max((0,1))
        faces-=[(lo[0]+hi[0])*.5,lo[1],(lo[2]+hi[2])*.5]
        faces*=spec["meters"]/max(hi[0]-lo[0],hi[2]-lo[2])
    return faces

def hull(points):
    ordered=sorted(set(map(tuple,np.round(points,5))))
    if len(ordered)<3: return []
    def half(items):
        out=[]
        for p in items:
            while len(out)>=2:
                a,b=out[-2:]
                if (b[0]-a[0])*(p[1]-a[1])>(b[1]-a[1])*(p[0]-a[0]): break
                out.pop()
            out.append(p)
        return out
    return half(ordered)[:-1]+half(reversed(ordered))[:-1]

def banks(game, layout):
    height,width=2048,256
    xs=FIELD_X[0]+(np.arange(width)+.5)*(FIELD_X[1]-FIELD_X[0])/width
    zs=FIELD_Z[0]+(np.arange(height)+.5)*(FIELD_Z[1]-FIELD_Z[0])/height
    distance=np.ones((height,width))
    wake=np.zeros_like(distance)
    meshes={}
    settings=json.loads((game/"game/tripo_settings.json").read_text())
    for item in layout["items"]:
        name=item["asset"]
        if name not in ("rock_a","rock_b","stepping_stone") or item["x"]<6.9: continue
        if name not in meshes:
            tripo=game/"assets/tripo"/(name+".glb")
            meshes[name]=stone_mesh(tripo if tripo.is_file() else game/"assets/farm"/(name+".glb"),settings[name],tripo.is_file())
        tris=meshes[name]*np.array(item["scale"])
        level=WATER_LEVEL-item["y"]
        crossings=[]
        for i in range(3):
            a,b=tris[:,i],tris[:,(i+1)%3]
            valid=(a[:,1]-level)*(b[:,1]-level)<0
            if valid.any():
                a,b=a[valid],b[valid]
                cut=a+(b-a)*((level-a[:,1])/(b[:,1]-a[:,1]))[:,None]
                crossings.extend(cut[:,[0,2]])
        if len(crossings)<3:continue
        angle=math.radians(item["yaw"])
        # Godot yaw rotates +Z toward +X.
        rot=np.array([[math.cos(angle),-math.sin(angle)],[math.sin(angle),math.cos(angle)]])
        poly=np.array(hull(np.array(crossings)@rot)) + [item["x"],item["z"]]
        x0,z0=poly.min(0); x1,z1=poly.max(0)
        l,r=xs.searchsorted([x0-.90,x1+.90]); t,b=zs.searchsorted([z0-.90,z1+1.50])
        x,z=np.meshgrid(xs[l:r],zs[t:b])
        signed=np.full(x.shape,10.0);inside=np.ones(x.shape,dtype=bool)
        for a,c in zip(poly,np.roll(poly,-1,axis=0)):
            vx,vz=c-a
            k=np.clip(((x-a[0])*vx+(z-a[1])*vz)/(vx*vx+vz*vz),0,1)
            signed=np.minimum(signed,np.hypot(x-a[0]-k*vx,z-a[1]-k*vz))
            inside&=(vx*(z-a[1])-vz*(x-a[0])>=0)
        signed[inside]*=-1
        distance[t:b,l:r]=np.minimum(distance[t:b,l:r],signed)
        down=np.maximum(0,z-z1+.09)
        center=(x0+x1)*.5+.07*np.sin(down*3+item["z"])
        fan=(x1-x0)*.49+.17*down+.065
        plume=np.exp(-((x-center)/fan)**2*1.7-down*2.1)*np.clip((z-z0)/max(.08,z1-z0),0,1)
        wake[t:b,l:r]=np.maximum(wake[t:b,l:r],plume)
    bank=8+.40*np.sin(zs*.67)+.23*np.sin(zs*1.14+.4)
    across=xs[None,:]-bank[:,None]
    shore=np.minimum(across,2.52-across)-.075
    depth=np.clip((np.minimum(shore,.23+np.maximum(0,distance)*1.30)-.04)/1.04,0,1)
    depth=depth*depth*(3-2*depth)
    return np.stack((.5+distance/1.6,wake,depth),axis=2)

def bake_maps(game, layout):
    out=game/"assets/creek"
    out.mkdir(parents=True,exist_ok=True)
    write_png(out/"sun_on_water.png",sunlight())
    write_png(out/"stone_waterlines.png",banks(game,layout))

if __name__=="__main__":
    game=Path(__file__).resolve().parents[1]
    bake_maps(game,json.loads((game/"game/layout.json").read_text()))

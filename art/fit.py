"""Does the ship clip the spice works? Tests the real meshes against each other: docked, rising, and flying off in every direction.
Run after changing a model: Blender -b -P art/fit.py [-- shiphall]   Heights must match DECK, HANG and RISE in game/scripts/desertview.gd."""
import bpy, os, sys, math
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
A=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"game","assets"); DECK,HANG,RISE=18.0,15.4,36.0
bpy.ops.wm.read_factory_settings(use_empty=True)
for f in("kit.glb","machines.glb"): bpy.ops.import_scene.gltf(filepath=os.path.join(A,f))
def get(n): o=next(o for o in bpy.data.objects if o.name.split(".")[0]==n); M=o.matrix_world; return [M@v.co for v in o.data.vertices],[p.vertices[:] for p in o.data.polygons]
works=get((sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "spiceworks")+"_lod0"); ship=get("carrier_lod0"); rig=get("harvester_lod0"); W=BVHTree.FromPolygons(*works); bad=0
def hits(part,x,y,z,yaw):
    M=Matrix.Translation((x,y,z))@Matrix.Rotation(yaw,4,"Z"); return BVHTree.FromPolygons([M@v for v in part[0]],part[1]).overlap(W),M
def test(what,x,y,z,yaw):
    global bad
    for nm,p,dz in(("ship",ship,0),("harvester",rig,-HANG)):
        o,M=hits(p,x,y,z+dz,yaw)
        if o:
            bad+=1; c=[sum(((M@p[0][i]) for i in p[1][a]),Vector())/len(p[1][a]) for a,b in o]; print("CLIP %s: %s, %d faces, x %.0f..%.0f y %.0f..%.0f z %.1f..%.1f"%(what,nm,len(o),min(q.x for q in c),max(q.x for q in c),min(q.y for q in c),max(q.y for q in c),min(q.z for q in c),max(q.z for q in c)))
o=BVHTree.FromPolygons(*ship).overlap(BVHTree.FromPolygons([v+Vector((0,0,-HANG)) for v in rig[0]],rig[1])); c=[sum((ship[0][i] for i in ship[1][a]),Vector())/len(ship[1][a]) for a,_ in o]; c=[q for q in c if q.z>.2] # below that are the claws, which are meant to grip
for q in sorted({(round(q.x),round(q.y),round(q.z)) for q in c}): print("CLIP ship in its harvester near",q); bad+=1
for yaw in(0,math.pi):
    test("docked",0,0,DECK,yaw)
    for h in range(1,int(RISE)+1): test("rising %d m"%h,0,0,DECK+h,yaw)
for a in range(24):
    for far in range(4,60,4): t=a/24*math.tau; test("flying off",math.cos(t)*far,math.sin(t)*far,DECK+RISE,t)
print("FIT OK" if not bad else "FIT: %d clips"%bad)

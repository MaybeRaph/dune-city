"""People and palms. Run: Blender -b -P art/people.py   Writes game/assets/people.glb (robe, cloak, worker; lod0-2) and palm.glb (lod0-1).
Vertex color: r = how much the part swings when walking (0.5 = none, above = left leg/right arm, below = the other side), g = shade, b = cloth zone (0 robe, .33 wrap, .66 skin/leather, 1 load), a unused."""
import bpy, math, random, os, numpy as np
from mathutils import Vector
OUT=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"game","assets")
class M:
    def __init__(s): s.v=[];s.f=[];s.c=[]
    def ring(s,P,c): i=len(s.v); s.v+=P; s.c+=c; return list(range(i,i+len(P)))
    def loft(s,rings,cap0=False,cap1=True):
        for a,b in zip(rings,rings[1:]):
            n=len(a)
            for i in range(n): j=(i+1)%n; s.f.append((a[i],a[j],b[j],b[i]))
        if cap0: s.f.append(tuple(reversed(rings[0])))
        if cap1: s.f.append(tuple(rings[-1]))
def tube(m,secs,n,fold=0.,seed=0,cap0=True,cap1=True):
    """secs: (x,y,z,rx,ry,swing,shade,zone). Forward is -y (becomes +z in Godot)."""
    r=random.Random(seed); ph=[r.uniform(-1,1) for _ in range(n)]; R=[]
    for x,y,z,rx,ry,sw,sh,zo in secs:
        P=[];C=[]
        for i in range(n):
            a=(i+.5)/n*math.tau; k=1+fold*ph[i]*min(1,max(0,(1.35-z)/1.2)); P.append((x+math.cos(a)*rx*k,y+math.sin(a)*ry*k,z)); C.append((sw,min(1,max(0,sh*(1+.35*fold*4*ph[i]))),zo,1))
        R.append(m.ring(P,C))
    m.loft(R,cap0,cap1)
def leg(m,s,n,zone=.66,top=.8,w=.075):
    sw=.5+.5*s; x=.095*s
    tube(m,[(x,-.05,0,.05,.13,sw,.45,zone),(x,-.03,.07,.05,.09,sw,.5,zone),(x,0,.12,w*.7,w*.75,sw,.5,zone),(x,.0,.46,w*.95,w,.5+.32*s,.6,.0),(x,0,top,w*1.25,w*1.3,.5,.55,.0)],n,0,0,True,False)
def arm(m,s,n,zone=0.,long=True):
    sw=.5-.38*s; x=.225*s
    tube(m,[(x*1.08,-.10,.80,.04,.045,sw,.75,.66),(x*1.1,-.07,.88,.075 if long else .05,.085 if long else .055,sw,.45,zone),(x*1.06,.0,1.12,.062,.072,.5-.18*s,.7,zone),(x*.94,.01,1.34,.068,.082,.5,.85,zone),(x*.74,.01,1.45,.05,.06,.5,.9,zone)],n,0,0)
def head(m,n,style,tilt=-.02):
    if style=="hood":
        tube(m,[(0,.02,1.30,.265,.18,.5,.45,.33),(0,.015,1.43,.205,.155,.5,.75,.33),(0,.02,1.51,.10,.115,.5,.55,.33),(0,.025,1.61,.112,.138,.5,.9,.33),(0,.05,1.72,.098,.128,.5,1.,.33),(0,.085,1.79,.038,.066,.5,1.,.33)],n,.05,9)
        if n>5: tube(m,[(0,-.105,1.54,.06,.035,.5,.35,.66),(0,-.115,1.62,.075,.03,.5,.30,.66),(0,-.10,1.70,.05,.03,.5,.2,.66)],5)
    else:
        tube(m,[(0,.0,1.42,.075,.075,.5,.6,.33),(0,-.01,1.52,.085,.095,.5,.7,.66),(0,-.005,1.63,.09,.105,.5,.9,.66),(0,.0,1.66,.118,.128,.5,.7,.33),(0,.012,1.73,.124,.136,.5,1.,.33),(0,.02,1.795,.07,.08,.5,1.,.33)],n)
        if n>5: tube(m,[(.02,.115,1.22,.05,.018,.5,.5,.33),(.015,.13,1.45,.06,.022,.5,.7,.33),(0,.11,1.68,.05,.03,.5,.8,.33)],4) # the loose end of the wrap hangs down the back
def person(kind,lod):
    m=M(); n=(9,6,4)[lod]
    if lod==2:   # far away: body, head, two legs
        tube(m,[(0,0,.05,.20,.18,.5,.4,0),(0,0,.8,.20,.16,.5,.7,0),(0,.0,1.4,.21,.13,.5,.9,0),(0,0,1.52,.09,.09,.5,.8,.33),(0,0,1.8,.10,.11,.5,1,.33)],4); return m
    if kind=="robe":     # long robe with a hem that swings, feet showing under it
        for s in(1,-1): leg(m,s,5 if lod else 6,top=.5)
        tube(m,[(0,.0,.13,.27,.25,.5,.35,0),(0,.0,.45,.225,.21,.5,.55,0),(0,.0,.95,.17,.15,.5,.65,0),(0,-.005,1.05,.175,.15,.5,.45,.33),(0,.0,1.12,.18,.15,.5,.7,0),(0,.01,1.38,.225,.135,.5,.9,0),(0,.01,1.46,.12,.10,.5,.8,0)],n,.10,3)
        for s in(1,-1): arm(m,s,6 if not lod else 4)
        head(m,n if lod==0 else 6,"hood")
    elif kind=="cloak":  # cloak open at the front over trousers, water pack on the back
        for s in(1,-1): leg(m,s,6 if not lod else 4)
        tube(m,[(0,-.02,.72,.18,.15,.5,.45,.0),(0,0,1.0,.165,.14,.5,.6,.0),(0,0,1.40,.21,.13,.5,.8,.0)],n)
        k=n+3; R=[]
        for z,rr,y,sh in((.30,.33,.06,.4),(.8,.27,.04,.6),(1.2,.25,.02,.8),(1.46,.14,.01,.95)):
            P=[];C=[]
            for i in range(k): a=math.radians(-55+290*i/(k-1)); P.append((math.cos(a)*rr,y+math.sin(a)*rr*.72*(1+.10*math.sin(i*2.4)),z)); C.append((.5,sh*(1+.18*math.sin(i*2.4)),.33,1))
            R.append(m.ring(P,C))
        for a,b in zip(R,R[1:]):
            for i in range(k-1): m.f.append((a[i],a[i+1],b[i+1],b[i])); m.f.append((a[i+1],a[i],b[i],b[i+1]))
        tube(m,[(0,.27,.95,.13,.08,.5,.6,1),(0,.28,1.32,.14,.09,.5,.8,1),(0,.27,1.38,.10,.06,.5,1,1)],5 if lod else 7); head(m,n if lod==0 else 6,"hood")
        for s in(1,-1): arm(m,s,6 if not lod else 4)
    else:                # worker: short tunic, sash, head wrap, a jar or bundle on the shoulder
        for s in(1,-1): leg(m,s,6 if not lod else 4,w=.085)
        tube(m,[(0,0,.62,.215,.18,.5,.45,0),(0,0,.92,.175,.145,.5,.65,0),(0,0,1.0,.18,.15,.5,.5,.33),(0,0,1.08,.175,.145,.5,.7,0),(0,.01,1.38,.225,.13,.5,.9,0),(0,.01,1.45,.11,.09,.5,.8,0)],n,.07,5)
        arm(m,1,6 if not lod else 4,0,False); tube(m,[(-.20,.0,1.40,.07,.08,.5,.8,0),(-.30,-.05,1.42,.055,.06,.5,.7,0),(-.27,-.06,1.62,.04,.045,.5,.75,.66)],5); head(m,n if lod==0 else 6,"wrap")
        tube(m,[(-.215,.05,1.44,.075,.27,.5,.40,1),(-.225,.05,1.50,.125,.36,.5,.65,1),(-.225,.05,1.585,.125,.36,.5,.9,1),(-.215,.05,1.645,.07,.28,.5,1.,1)],8 if not lod else 6)
    return m
def palm(lod):
    m=M(); r=random.Random(4); H=17.; n=(9,5)[lod]; R=[]; lean=lambda t: Vector((.9*t*t,.4*t*t,H*t))
    steps=22 if not lod else 7   # shaggy trunk: overlapping collars of cut fronds
    for k in range(steps+1):
        t=k/steps; c=lean(t); base=.66-.20*t+.35*math.exp(-t*16)+.22*math.exp(-((t-.97)/.05)**2); P=[];C=[]
        up=k%2
        for i in range(n):
            a=i/n*math.tau+(.35*r.uniform(-1,1))*math.tau/n*(not lod); q=base*(((1.10 if not up else .95)+r.uniform(-.12,.12)) if not lod else 1.05); P.append(tuple(c+Vector((math.cos(a)*q,math.sin(a)*q,0)))); C.append((.5,min(1,max(.1,(.62 if not up else .28)+r.uniform(-.16,.16))) if not lod else .45,0,1))
        R.append(m.ring(P,C))
    m.loft(R)
    top=lean(1.); fr=34 if not lod else 15
    for f in range(fr):
        a=f*2.39996; ring=f/fr; pitch=1.15-2.0*ring+r.uniform(-.12,.12); L=r.uniform(5.2,6.6)*(1 if ring<.75 else .8); d=Vector((math.cos(a),math.sin(a),0)); side=Vector((-d.y,d.x,0)); p=top.copy(); segs=9 if not lod else 4; pts=[]; ang=pitch
        for s in range(segs+1): pts.append((p.copy(),ang)); p=p+(d*math.cos(ang)+Vector((0,0,math.sin(ang))))*(L/segs); ang-=(1.55+.5*r.random())/segs
        dead=ring>.82; g=.35 if dead else .8
        for s in range(segs):   # stem plus leaflets hanging to both sides
            (a0,_),(b0,ang1)=pts[s],pts[s+1]; t=s/segs
            if not lod:
                i=m.ring([tuple(a0+side*.05),tuple(a0-side*.05),tuple(b0-side*.04),tuple(b0+side*.04)],[(.5,.5,.5,1)]*4); m.f.append(tuple(i))
                for u in(.25,.75):
                    q=a0.lerp(b0,u); w=(1.55*math.sin(math.pi*min(1,.16+.8*(t+u/segs)))+.15)
                    for sd in(1,-1):
                        out=(side*sd*.80+d*.42+Vector((0,0,-.42-.3*r.random()))).normalized()*w; e=(b0-a0).normalized()*.17
                        i=m.ring([tuple(q-e),tuple(q+e),tuple(q+out)],[(.5,g*.7,1 if dead else .75,1),(.5,g*.7,1 if dead else .75,1),(.5,g*(1.1+.3*r.random()),1 if dead else .75,1)]); m.f.append(tuple(i))
            else:
                w0,w1=[1.05*math.sin(math.pi*min(1,.16+.8*x))+.05 for x in(t,t+1/segs)]; dr=Vector((0,0,-.45))
                for sd in(1,-1):
                    i=m.ring([tuple(a0),tuple(b0),tuple(b0+side*sd*w1+dr*w1),tuple(a0+side*sd*w0+dr*w0)],[(.5,g*.8,1 if dead else .75,1)]*4); m.f.append(tuple(i))
    return m
def export(items,file,smooth):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name,m in items:
        me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in m.v],[],m.f); me.update(); ca=me.color_attributes.new("Color","FLOAT_COLOR","POINT"); ca.data.foreach_set("color",np.array(m.c,np.float32).ravel()); me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0
        me.polygons.foreach_set("use_smooth",[smooth]*len(me.polygons)); me.materials.append(bpy.data.materials.get("m") or bpy.data.materials.new("m")); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); print("KIT",name,sum(len(f)-2 for f in m.f))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,file),export_yup=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_texcoords=False,export_materials="EXPORT")
export([("%s_lod%d"%(k,l),person(k,l)) for k in("robe","cloak","worker") for l in range(3)],"people.glb",True)
export([("palm_lod%d"%l,palm(l)) for l in range(2)],"palm.glb",True)

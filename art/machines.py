"""The desert's machines. Run: Blender -b -P art/machines.py   Writes game/assets/machines.glb (harvester, carrier; lod0-2) and worm.glb.
The harvester and its carrier use the building kit's tools and vertex data, so they share its shader (shaders/machine.gdshader). Forward is +x, metres.
Worm vertex color: r zone (0 hide, .5 throat, 1 teeth), g shade, b how far down the throat."""
import os, sys
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"kit.py")).read(); exec(src[:src.index("KIT=[]")])
def beam(m,a,b,wa,wb,ha=None,hb=None):
    """A tapering limb from a to b: wide wa and high ha at a, wb and hb at b."""
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); s=d.cross(Vector((1,0,0))) ; s=(s if s.length>.2 else d.cross(Vector((0,1,0)))).normalized(); t=Vector((1,0,0)); t=(t-d*t.dot(d)).normalized(); ha=ha or wa; hb=hb or wb
    P=[[p+t*(i*w/2)+s*(j*h/2) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))] for p,w,h in((a,wa,ha),(b,wb,hb))]
    if (P[0][1]-P[0][0]).cross(P[0][3]-P[0][0]).dot(d)<0: P=[q[::-1] for q in P]
    for i in range(4): j=(i+1)%4; m.quad(P[0][i],P[0][j],P[1][j],P[1][i])
    m.quad(*P[1]); m.quad(*P[0][::-1])
def harvester(m,r,w,d):
    """A tick the size of a building: a low, plated back over eight stout legs, a broad mouth that rakes the sand, and vents that throw it out behind."""
    m.mat=.75; S=.62
    m.tone=.09; hull(m,[(-15,6.4,3.2,8,.6),(-9,8.2,2.8,10,.6),(4,8.6,2.8,10.4,.6),(12,7.6,2.8,8.6,.6),(16,6.8,2.4,6.6,.6)]) # belly
    plates=[(-17.2,-11.2,7.0,9.4,8.8,11.9),(-12.4,-5.2,8.8,11.6,10.1,14.2),(-6.6,1.6,10.1,13.9,10.7,15.0),(.2,7.6,10.4,14.4,9.8,12.9),(6.2,12.6,9.4,12.3,8.2,9.9),(11.2,16.2,7.8,9.5,6.6,7.2)]
    for i,(x0,x1,w0,t0,w1,t1) in enumerate(plates): # overlapping back plates
        m.tone=.13+.035*(i%2)+.02*r.random(); xm=(x0+x1)/2; hull(m,[(x0,w0,5.0,t0,S),(xm,max(w0,w1)+.25,4.6,max(t0,t1)-.1,S),(x1,w1,5.0,t1-.5,S)])
    m.tone=.07; m.block(-13,7.5,-2.1,2.1,12.4,15.9,(.35,.9,.25,.25)) # spine
    if m.lod<2:
        m.tone=.16
        for x in(-10.5,-7.7,-4.9,-2.1,.7,3.5): m.block(x-.45,x+.45,-3.1,3.1,13.2,16.0,(.05,.05,.35,.35))
        for sg in(-1,1):
            for i,(x,y,z) in enumerate(((-9.4,9.75,7.4),(-2.6,10.75,7.8),(3.8,10.45,7.5))): # deep side vents
                p,q=(x-2.1,x+2.1) if sg<0 else (x+2.1,x-2.1); G=[Vector((X,sg*(y+.12-(Z-7)*.10),Z)) for Z in(z-1.15,z+1.35) for X in(p,q)]; m.panel(G,0,1,0,1,1.,.10,2.6); m.tone=.18
                for k in range(4): X=x-2.1+k*1.4; a,b=sorted((sg*(y-.6),sg*(y+.55))); m.block(X-.22,X+.22,a,b,z-1.5,z+1.7,(.0,.0,.06,.06))
    # vents at the back, leaning, open at the top
    for i,(y,h) in enumerate(((-4.6,15.9),(0,16.5),(4.6,15.9))):
        m.tone=.11; G=m.block(-16.4,-12.6,y-1.7,y+1.7,9.,h,(-.18,.26,.05,.05)); T=m.roof
        if m.lod<2: m.quad((T[0]+.35,T[2]+.35,h+.03),(T[1]-.35,T[2]+.35,h+.03),(T[1]-.35,T[3]-.35,h+.03),(T[0]+.35,T[3]-.35,h+.03),1.,3.)
    # the mouth: a broad blunt jaw with a raked drum under it
    m.tone=.12; m.block(14.2,20.2,-9.2,9.2,2.2,6.4,(.05,.75,.12,.12)); F=[Vector((19.9,-8.6,2.5)),Vector((19.9,8.6,2.5)),Vector((17.6,-8.0,5.6)),Vector((17.6,8.0,5.6))]
    if m.lod<2: m.tone=.17; m.slots(F,.03,.97,.06,.86,2.2,.7,.4)
    m.tone=.06; n=10 if m.lod<2 else 6
    P=[[Vector((18.4+math.cos(i/n*math.tau)*1.9,y,1.7+math.sin(i/n*math.tau)*1.9)) for i in range(n)] for y in(-8.8,8.8)]
    for i in range(n): j=(i+1)%n; m.quad(P[0][j],P[0][i],P[1][i],P[1][j],edge=False)
    if not m.lod:
        for k in range(9): y=-8.+k*2.; m.tone=.2; m.block(16.6,20.9,y-.22,y+.22,.2,3.4,(.3,.3,0,0))
    for sg in(-1,1): # arms that hold the jaw
        m.tone=.10; beam(m,(11,sg*8.4,6.6),(17.5,sg*9.4,3.6),1.6,1.8,2.4,2.0)
        for i,x in enumerate((-12.2,-4.8,2.6,9.8)): # legs: up and out to the knee, then down to a broad foot
            k=(x+(-1.2,-.5,.4,1.4)[i],sg*14.2,8.2); f=(x+(-2.4,-1.0,.9,2.6)[i],sg*16.6,.6); m.tone=.10+.02*(i%2); beam(m,(x,sg*8.0,6.2),k,2.6,2.0,3.0,2.2); m.tone=.13; beam(m,(k[0],k[1]-sg*.3,k[2]+.7),f,2.3,1.5,2.4,1.5); m.tone=.07
            m.block(f[0]-1.9,f[0]+1.9,f[1]-1.6,f[1]+1.6,-1.2,.9,(.35,)*4)
            if m.lod<2: m.tone=.16; m.block(k[0]-1.45,k[0]+1.45,k[1]-1.4,k[1]+1.4,7.5,9.6,(.15,)*4) # knee cap
    for x in(-8.5,6.):
        for sg in(-1,1): m.tone=.2; m.block(x-.8,x+.8,sg*5.2-.8,sg*5.2+.8,11.,15.6 if x<0 else 14.4,(.05,)*4) # lifting posts
    if m.lod<2: G=[Vector((16.32,y,z)) for z in(6.75,7.25) for y in(-3.2,3.2)]; m.panel(G,0,1,0,1,.96,.35,1.) # the crew's slit
    m.mat=1.
def carrier(m,r,w,d):
    """The lifter that carries it: a thick blunt spine between four great engine drums, with claws under it. Nothing thin, nothing pointed."""
    m.mat=.75; m.tone=.15; hull(m,[(-20,4.2,2.6,6.2,.55),(-17,6.0,1.6,8.4,.55),(-7,7.0,.8,10.2,.55),(6,7.0,.8,9.8,.55),(15,5.8,1.4,7.6,.55),(19.6,3.6,2.6,5.2,.55)])
    m.tone=.10; m.block(-15,4,-2.4,2.4,9.4,11.6,(.4,1.5,.5,.5)); m.tone=.12
    for x in(-11.,11.):
        m.tone=.11; m.block(x-3.2,x+3.2,-14,14,3.2,6.8,(.12,.12,.0,.0)) # cross beam
        for sg in(-1,1):
            y=sg*17.4; n=16 if m.lod<2 else 8; m.tone=.15; turned(m,x,y,[(5.2,1.0),(6.5,2.2),(6.6,6.6),(5.7,8.2),(5.0,8.2)],[(6.3,1.0),(5.4,8.2)],n)
            m.tone=.04; q=[Vector((x+math.cos(i/n*math.tau)*5.05,y+math.sin(i/n*math.tau)*5.05,8.0)) for i in range(n)]; [m.quad(q[0],q[i],q[i+1],q[i+2],.93,edge=False) for i in range(1,n-2,2)]
            q=[Vector((x+math.cos(-i/n*math.tau)*5.2,y+math.sin(-i/n*math.tau)*5.2,1.05)) for i in range(n)]; [m.quad(q[0],q[i],q[i+1],q[i+2],.95,edge=False) for i in range(1,n-2,2)]
            if m.lod<2:
                m.tone=.18; m.block(x-5.2,x+5.2,y-.5,y+.5,7.4,8.9,(.1,)*4); m.block(x-.5,x+.5,y-5.2,y+5.2,7.4,8.9,(.1,)*4); prism(m,x,y,7.4,9.6,1.7,1.2,8,0.)
                for i in range(8): t=(i+.5)/8*math.tau; X,Y=x+math.cos(t)*6.5,y+math.sin(t)*6.5; m.block(X-.4,X+.4,Y-.4,Y+.4,1.6,7.4,(.02,)*4)
    for x in(-8.5,6.):
        for sg in(-1,1): m.tone=.08; beam(m,(x,sg*6.2,3.),(x,sg*6.9,-1.),1.7,1.3); beam(m,(x,sg*7.1,-.6),(x,sg*5.0,-2.8),1.3,.9) # claws
    if m.lod<2:
        G=[Vector((19.75,y,z)) for z in(3.6,4.2) for y in(-2.4,2.4)]; m.panel(G,0,1,0,1,.96,.10,1.)
        for sg in(-1,1):
            for X in(-4.6,-.6,3.4): p,q=(X-1.5,X+1.5) if sg<0 else (X+1.5,X-1.5); G=[Vector((u,sg*7.02,z)) for z in(4.2,6.6) for u in(p,q)]; m.panel(G,0,1,0,1,1.,.12,2.2)
    m.mat=1.
def flyer(m,r,w,d):
    """The scout: a seed-shaped body, blunt in front, with a long tail. Its four wings are models of their own, so they can beat and fold."""
    m.mat=.75; m.tone=.13; hull(m,[(-8.6,.45,2.7,3.5,.5),(-5.2,.8,2.3,3.7,.5),(-2.4,1.5,1.5,4.1,.5),(1.2,1.95,.95,4.5,.5),(4.4,1.75,1.0,4.0,.5),(6.6,1.0,1.4,3.0,.5)])
    m.tone=.09; m.block(-2.6,2.6,-.75,.75,4.0,5.0,(.7,.9,.2,.2)) # the ridge that carries the wings
    m.tone=.08; m.block(-8.9,-7.3,-1.5,1.5,2.9,3.25,(.3,)*4); m.block(-8.9,-7.5,-.16,.16,3.0,4.7,(.0,.8,0,0)) # tail
    for x in(-1.7,1.7):
        for sg in(-1,1): m.tone=.17; m.block(x-.65,x+.65,*sorted((sg*.55,sg*1.75)),3.7,4.85,(.12,)*4) # wing roots
    for x,y in((3.6,0),(-2.2,-1.9),(-2.2,1.9)): m.tone=.08; beam(m,(x,y*.55,1.7),(x-.2,y,.25),.7,.45); m.block(x-.9,x+.5,y-.4,y+.4,0,.3,(.1,)*4) # feet
    if m.lod<2:
        G=[Vector((x,y,z)) for x,z in((6.35,2.35),(4.9,3.55)) for y in(-.95,.95)]; m.panel(G,0,1,0,1,.96,.12,1.) # the pilot's slit
        for sg in(-1,1): p,q=(-.6,2.2) if sg<0 else (2.2,-.6); m.panel([Vector((u,sg*(1.93-.05*(z-1.6)),z)) for z in(1.7,2.9) for u in(p,q)],0,1,0,1,1.,.10,2.2)
    m.mat=1.
def wing(m,r,w,d):
    """One wing: two long stiff blades from one root at 0,0,0, reaching out along +y."""
    m.mat=.75
    for sx,yw,L in((.32,.10,14.2),(-.34,-.09,12.6)):
        t=lambda s:Vector((sx+yw*s*L*.35,.4+s*L,.10+.16*math.sin(s*math.pi)))
        for k in range(4 if m.lod<2 else 2):
            n=4 if m.lod<2 else 2; a,b=t(k/n),t((k+1)/n); c0,c1=[.34+.42*math.sin(min(s*1.25+.12,1.)*math.pi*.78) for s in(k/n,(k+1)/n)]; m.tone=.20-.02*k; q=Vector((0,0,.055))
            P=[a+Vector((c0,0,0)),b+Vector((c1,0,0)),b-Vector((c1,0,0)),a-Vector((c0,0,0))]; m.quad(*[p+q for p in P]); m.quad(*[p-q for p in P[::-1]])
            for i,j in((0,1),(1,2),(2,3),(3,0)): m.quad(P[i]-q,P[j]-q,P[j]+q,P[i]+q)
        m.tone=.10; beam(m,(sx*.6,0,.05),t(.30),.42,.20)
    m.mat=1.
def thumper(m,r,w,d):
    """A stake as tall as a house: three broad blades driven into the sand hold a ribbed column. The weight that beats on it is a model of its own."""
    m.mat=.75
    for i in range(3):
        t=math.radians(120*i+30); e=Vector((math.cos(t),math.sin(t),0)); m.tone=.10+.02*i; beam(m,e*.7+Vector((0,0,3.4)),e*4.6+Vector((0,0,-1.6)),.9,1.7,1.5,.7)
    m.tone=.13; turned(m,0,0,[(2.3,-1.),(2.3,1.1),(1.7,1.7),(1.35,3.2),(1.35,3.9),(.62,4.1),(.62,11.2),(1.05,11.5),(1.05,12.5),(.7,12.9)],[(1.6,-1.),(.6,12.9)],10 if m.lod<2 else 6)
    if m.lod<2:
        for i in range(6): t=i/6*math.tau; m.tone=.18; X,Y=math.cos(t)*1.95,math.sin(t)*1.95; m.block(X-.22,X+.22,Y-.22,Y+.22,-.5,2.2,(.1,)*4)
    m.mat=1.
def hammer(m,r,w,d):
    m.mat=.75; m.tone=.08; turned(m,0,0,[(1.2,0.),(1.95,.5),(1.95,2.0),(1.45,2.5),(.75,2.6)],[(1.9,0.),(1.6,2.6)],10 if m.lod<2 else 6)
    if m.lod<2:
        for i in range(5): t=i/5*math.tau; m.tone=.17; X,Y=math.cos(t)*1.9,math.sin(t)*1.9; m.block(X-.25,X+.25,Y-.25,Y+.25,.55,1.95,(.08,)*4)
    m.mat=1.
def put(name,m):
    me=bpy.data.meshes.new(name); me.from_pydata(m.v,[],m.f); me.update(); ca=me.color_attributes.new("Color","FLOAT_COLOR","CORNER"); ca.data.foreach_set("color",np.repeat(np.array(m.c,np.float32),4,axis=0).ravel())
    for nm,s in(("UVMap",m.u),("UV2",m.z),("UV3",[(q.x,1-q.z) for q in m.o]),("UV4",[(-q.y,0) for q in m.o])): me.uv_layers.new(name=nm).data.foreach_set("uv",np.array(s,np.float32).ravel())
    me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0; me.materials.append(bpy.data.materials.get("stone") or bpy.data.materials.new("stone")); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return len(m.f)*2
def save(name): bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name),export_yup=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_texcoords=True,export_materials="EXPORT")
bpy.ops.wm.read_factory_settings(use_empty=True)
for name,fn in(("harvester",harvester),("carrier",carrier),("flyer",flyer),("wing",wing),("thumper",thumper),("hammer",hammer)):
    t=[]
    for i,lod in enumerate((0,1,3)): m=M(lod); m.next=9; fn(m,random.Random(5),40,30); t.append(put(f"{name}_lod{i}",m))
    print("KIT",name,t)
save("machines.glb")
# ---- the worm ----
bpy.ops.wm.read_factory_settings(use_empty=True); rng=np.random.default_rng(4); N=80; R0=21.; TOP=118.; v=[];f=[];c=[]
def noise(n,k): # smooth, closed round
    a=rng.uniform(-1,1,k); return np.interp(np.arange(n)/n*k,np.arange(k+1),np.append(a,a[0]))
def ring(rad,z,zone,shade,deep=0.,bump=None):
    i=len(v); a=np.arange(N)/N*math.tau; q=rad*(1+(bump if bump is not None else 0)); v.extend(np.stack([np.cos(a)*q,np.sin(a)*q,np.broadcast_to(z,N)],1).tolist()); s=np.clip(shade+(bump if bump is not None else 0)*4,0,1); c.extend([(zone,float(x),deep,1.) for x in np.broadcast_to(s,N)]); return i
def join(a,b):
    for i in range(N): j=(i+1)%N; f.append((a+i,a+j,b+j,b+i))
z=0.; last=None; long=noise(N,26)*.018 # furrows that run the whole length
while z<TOP-6: # hide: heavy overlapping rings, each a little different
    h=float(rng.uniform(4.2,6.4)); t=z/TOP; r=R0*(1.0-.05*t); w=noise(N,18)*.013; w2=noise(N,40)*.008
    for dz,k,sh in((0,.945,.10),(.10,.985,.35),(.28,1.022,.72),(.60,1.018,.80),(.88,.996,.62),(1.,.968,.30)):
        i=ring(r*k,z+dz*h+w*18,0.,sh,0.,long+w*(k>.98)+w2*(k>.98)); 
        if last is not None: join(last,i)
        last=i
    z+=h
lip=noise(N,16)*.03
for rad,dz,sh in((.975,1.5,.5),(1.0,4.2,.75),(.965,6.6,.70),(.89,8.0,.55)): i=ring(R0*.955*rad,z+dz+lip*22,0.,sh,0.,long*.6+lip*.4); join(last,i); last=i
edge=z+8.; rows=[]
for k in range(16): t=(k+1)/16; rad=R0*.955*(.89-.74*t**.75); i=ring(rad,edge-46*t**1.15,.5,.60*(1-t)**1.3+.04,t,noise(N,20)*.03); join(last,i); last=i; rows.append((rad,edge-46*t**1.15,t))
f.append(tuple(last+i for i in range(N)))
for k,(rad,zz,t) in enumerate(rows[:12]): # teeth: rows of long thin blades that point down the throat
    n=int(96-k*4)
    for i in range(n):
        a=(i+.5*(k%2)+float(rng.uniform(-.2,.2)))/n*math.tau; L=float(rng.uniform(5.,8.))*(1-.45*t)*(1 if k else .8); wd=rad*math.tau/n*.34; e=np.array((math.cos(a),math.sin(a),0)); s=np.array((-e[1],e[0],0)); base=e*(rad*1.01)+np.array((0,0,zz)); tip=e*(rad-L*.72)+np.array((0,0,zz-L*.62+2.2)); j=len(v)
        for p,sh in((base-s*wd+(0,0,.5),.55),(base+s*wd+(0,0,.5),.55),(base+(0,0,-1.1),.25),(tip,1.)): v.append(tuple(map(float,p))); c.append((1.,sh,t,1.))
        f.extend([(j,j+1,j+3),(j+1,j+2,j+3),(j+2,j,j+3)])
me=bpy.data.meshes.new("worm"); me.from_pydata(v,[],f); me.update(); me.shade_smooth(); ca=me.color_attributes.new("Color","FLOAT_COLOR","POINT"); ca.data.foreach_set("color",np.array(c,np.float32).ravel()); me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0
o=bpy.data.objects.new("worm",me); bpy.context.collection.objects.link(o); me.materials.append(bpy.data.materials.new("hide")); print("KIT worm",len(f)*2); save("worm.glb")

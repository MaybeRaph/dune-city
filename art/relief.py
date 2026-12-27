"""The interface's carvings, made from the game's own buildings pressed flat into a stone wall and lit from the side.
frieze.png: a camp growing into a capital, left to right, with the worm under it.  emblem.png: the worm's mouth as a sun.
Run: Blender -b -P art/relief.py [-- frieze|emblem] [quick]"""
import bpy, os, sys, math, random
from mathutils import Matrix, Vector
A=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"game","assets"); arg=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []; quick="quick" in arg; want=[a for a in arg if a!="quick"] or ["frieze","emblem"]
def scene():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine="CYCLES"; s.cycles.samples=24 if quick else 96; s.cycles.use_denoising=True; s.cycles.max_bounces=3
    try: p=bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type="METAL"; p.get_devices(); [setattr(d,"use",True) for d in p.devices]; s.cycles.device="GPU"
    except Exception as e: print("CPU",e)
    s.view_settings.view_transform="Standard"; s.render.image_settings.color_mode="RGBA"
    w=bpy.data.worlds.new("w"); s.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(1,.86,.7,1); w.node_tree.nodes["Background"].inputs[1].default_value=.10
    m=bpy.data.materials.new("rock"); m.use_nodes=True; N,L=m.node_tree.nodes,m.node_tree.links; b=N["Principled BSDF"]; b.inputs["Roughness"].default_value=.92
    g=N.new("ShaderNodeTexCoord"); mp=N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value=(.35,1,2.6); L.new(g.outputs["Object"],mp.inputs[0])
    n=N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value=.05; n.inputs["Detail"].default_value=9; n.inputs["Roughness"].default_value=.68; L.new(mp.outputs[0],n.inputs["Vector"])
    r=N.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position=.3; r.color_ramp.elements[0].color=(.30,.215,.15,1); r.color_ramp.elements[1].position=.7; r.color_ramp.elements[1].color=(.52,.40,.29,1); L.new(n.outputs[0],r.inputs[0]); L.new(r.outputs[0],b.inputs["Base Color"])
    f=N.new("ShaderNodeTexNoise"); f.inputs["Scale"].default_value=.55; f.inputs["Detail"].default_value=8; f.inputs["Roughness"].default_value=.7; L.new(g.outputs["Object"],f.inputs["Vector"]); q=N.new("ShaderNodeBump"); q.inputs["Strength"].default_value=.35; q.inputs["Distance"].default_value=1.2; L.new(f.outputs[0],q.inputs["Height"]); L.new(q.outputs[0],b.inputs["Normal"])
    return s,m
def sun(way,e,ang=1.5,col=(1,.80,.56)):
    l=bpy.data.lights.new("s","SUN"); l.energy=e; l.angle=math.radians(ang); l.color=col; o=bpy.data.objects.new("s",l); o.rotation_euler=Vector(way).to_track_quat("-Z","Y").to_euler(); bpy.context.collection.objects.link(o)
def mesh(name,v,f,m,smooth=False):
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f); me.update(); me.materials.append(m); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    if smooth: me.polygons.foreach_set("use_smooth",[True]*len(me.polygons))
    return o
def shoot(s,w,h,scale,at,name,clear=False):
    c=bpy.data.cameras.new("c"); c.type="ORTHO"; c.ortho_scale=scale; c.clip_end=5000; o=bpy.data.objects.new("c",c); o.location=(at[0],-900,at[1]); o.rotation_euler=(math.pi/2,0,0); bpy.context.collection.objects.link(o); s.camera=o
    s.render.film_transparent=clear; s.render.resolution_x=w; s.render.resolution_y=h; s.render.resolution_percentage=50 if quick else 100; s.render.filepath=os.path.join(A if not quick else os.environ.get("OUT","/tmp"),name+".png"); bpy.ops.render.render(write_still=True); print("RELIEF",name)
def tube(pts,rad,m,n=20,flat=.35,name="tube",ribs=0):
    """A ringed body along a line in the wall's plane, half sunk into it."""
    V,F=[],[]
    for i,(p,q) in enumerate(zip(pts,rad)):
        a=Vector(pts[max(i-1,0)]); b=Vector(pts[min(i+1,len(pts)-1)]); t=(b-a).normalized(); nn=Vector((-t.y,t.x)); q*=1-.10*(ribs and i%ribs==0)
        for j in range(n+1): c=math.pi*j/n; x=Vector(p)+nn*math.cos(c)*q; V.append((x.x,-math.sin(c)*q*flat*2,x.y))
    for i in range(len(pts)-1):
        for j in range(n): k=i*(n+1)+j; F.append((k,k+1,k+n+2,k+n+1))
    return mesh(name,V,F,m)
if "frieze" in want:
    s,m=scene(); bpy.ops.import_scene.gltf(filepath=os.path.join(A,"kit.glb")); K={o.name.split(".")[0]:o for o in bpy.data.objects if o.name.split(".")[0].endswith("_lod0")}
    src={}
    for n,o in K.items(): me=o.data.copy(); me.transform(o.matrix_world); src[n[:-5]]=me
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    W,H=1500.,270.; d=m.copy(); d.name="wall"; el=[n for n in d.node_tree.nodes if n.type=="VALTORGB"][0].color_ramp.elements; el[0].color=(.105,.072,.050,1); el[1].color=(.185,.130,.090,1) # the wall behind is older and darker
    mesh("wall",[(-60,0,-60),(W+60,0,-60),(W+60,0,H+60),(-60,0,H+60)],[(0,1,2,3)],d); G=74.; TALL=1.62
    def put(n,x,scale=1.,turn=0.,z=G,deep=.30,back=0.):
        scale*=.92
        me=src[n].copy()
        for v in me.vertices: v.co.z=max(v.co.z,-.4) # no foundations below the ledge
        me.transform(Matrix.Translation((x,-4+back,z))@Matrix.Diagonal((scale,deep*scale,scale*TALL,1))@Matrix.Rotation(turn,4,"Z")); me.materials.clear(); me.materials.append(m); o=bpy.data.objects.new(n,me); bpy.context.collection.objects.link(o)
    Q=math.pi/2; r=random.Random(5)
    # 1 camp
    for x,n,k in((38,"tent0",1.7),(66,"tent1",1.9),(100,"tent2",1.6),(214,"tent0",1.7),(238,"tent2",1.5)): put(n,x,k)
    put("pad",158,1.25); put("lander",158,1.5,z=G+7)
    # 2 outpost
    put("hut0",272,2.2); put("hut2",296,2.2); put("spiceworks",366,1.5); put("hut1",428,2.2); put("house0",458,2.); put("hut3",484,2.)
    # 3 settlement
    put("house1",520,2.1); put("cistern",574,1.55); put("house5",634,2.2); put("house3",668,2.3,back=2); put("airwell",706,1.7); put("house8",742,2.2)
    # 4 town
    put("compound1",788,1.9); put("greatwell",866,1.75); put("compound3",936,1.9); put("house6",975,2.4)
    # 5 city
    put("mid0",1020,1.7,back=1); put("watchtower",1082,1.6); put("mid2",1146,1.6); put("shiphall",1212,1.35,back=4)
    # 6 capital
    put("mid3",1292,1.8); put("citadel",1386,1.2,deep=.2); put("compound2",1474,2.)
    # sun: rings cut round a disc, far left, over the bare camp
    for q,(a,b,h) in enumerate(((0,20,7.),(25,28,4.),(34,36.4,3.2),(43,45,2.6))):
        n=96; V=[]; F=[]
        for i in range(n): t=i/n*math.tau; c,e=math.cos(t),math.sin(t); V+=[(232+c*a,-h,212+e*a),(232+c*b,-h,212+e*b),(232+c*b,0,212+e*b),(232+c*a,0,212+e*a)]
        for i in range(n): u,v=i*4,(i+1)%n*4; F+=[(u,v,v+1,u+1),(u+1,v+1,v+2,u+2),(u,u+3,v+3,v)]
        mesh("ring",V,F,m)
    # ground: one ledge the city stands on, then dunes as long flat waves
    mesh("ledge",[(-60,-34,G),(W+60,-34,G),(W+60,0,G),(-60,0,G),(-60,-34,G-4.5),(W+60,-34,G-4.5),(W+60,0,G-9),(-60,0,G-9)],[(0,1,2,3),(4,5,1,0),(7,6,5,4)],m)
    # the worm, swimming the whole length under the city
    P=[];R=[]; n=420
    for i in range(n): t=i/(n-1); x=70+t*1330; P.append((x,31+10*math.sin(t*15.5+.6)*(1-.25*t))); R.append(1.5+11.5*min(1,t*2.2)**.8)
    tube(P,R,m,ribs=5,flat=.30); hx,hz=P[-1]; 
    for i in range(3): tube([(hx-2+i*9,hz+i*1.5),(hx+7+i*9,hz+1+i*1.5)],[14+i*4.,17+i*4.],m,flat=.34) # the mouth opens
    for i in range(9): a=-1.1+i*.275; e=(hx+25,hz+4); b=(e[0]+math.cos(a)*3,e[1]+math.sin(a)*23); mesh("tooth",[(b[0]-6,-17,b[1]-2.6),(b[0]-6,-17,b[1]+2.6),(b[0]+24-9*abs(a),-13,b[1]*.7+e[1]*.3)],[(0,1,2)],m)
    for k in range(5): # wind-cut lines round it
        z=7+k*10.5; V=[]; F=[]; n=200
        for i in range(n): x=-60+i*(W+120)/(n-1); y=z+2.4*math.sin(x*.012+k*1.7)+1.2*math.sin(x*.031+k); V+=[(x,-2.0,y),(x,0,y-1.7),(x,0,y+.2)]
        for i in range(n-1): u=i*3; F+=[(u,u+1,u+4,u+3),(u,u+3,u+5,u+2)]
        mesh("wind",V,F,m)
    sun((.86,.50,-.60),6.2); sun((-.7,.8,-.2),.30,20,(1,.7,.45)); shoot(s,2400,432,W,(W/2,H/2),"frieze")
if "emblem" in want:
    s,m=scene(); n=160
    dk=m.copy(); el=[q for q in dk.node_tree.nodes if q.type=="VALTORGB"][0].color_ramp.elements; el[0].color=(.045,.030,.020,1); el[1].color=(.080,.055,.036,1) # the throat, so every tooth stands out
    def ring(prof,m=m): # (radius, height above the wall)
        V=[];F=[]
        for i in range(n): t=i/n*math.tau; V+=[(math.cos(t)*a,-h,math.sin(t)*a) for a,h in prof]
        c=len(prof)
        for i in range(n):
            for j in range(c-1): u,v=i*c+j,(i+1)%n*c+j; F.append((u,u+1,v+1,v))
        mesh("ring",V,F,m)
    ring([(150,0),(149,16),(143,19),(137,19),(135,12),(131,12),(129,17),(124,17),(121,6)]); ring([(121,6),(120,3),(64,-16),(60,-20)],dk); ring([(27,-20),(26,-4),(19,2),(0,4)])
    for cnt,r0,r1,h0,h1,wide in((24,120,84,8,-4,.66),(24,97,62,2,-10,.62),(12,76,44,-4,-13,.52)):
        for i in range(cnt):
            a=(i+.5*(r0==97))/cnt*math.tau; w=wide*math.pi/cnt; p=lambda q,b,h:(math.cos(b)*q,-h,math.sin(b)*q)
            mesh("tooth",[p(r0,a-w,h0),p(r0,a+w,h0),p(r1,a,h1+4),p(r0*.98,a,h0+9)],[(0,3,2),(3,1,2),(0,1,3)],m)
    sun((.70,.62,-.80),4.8); sun((-.7,.8,-.2),.4,20,(1,.7,.45)); shoot(s,768,768,306,(0,0),"emblem",True)

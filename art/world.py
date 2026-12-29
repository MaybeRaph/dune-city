"""Terrain heights, tiling textures and the test city layout.
Run through art/build.sh, which splits terrain into strips (near:0 .. near:3), then merges them."""
import numpy as np, os, json, random, bpy, sys, zlib
PART=sys.argv[sys.argv.index('--')+1:]
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT=os.path.join(R,"game","assets"); TMP=os.path.join(R,"art","tmp"); os.makedirs(TMP,exist_ok=True)
rng=np.random.default_rng(7)
def save_png(name,a):  # a: h,w,4 in 0..1, stored as raw values
    h,w,_=a.shape; im=bpy.data.images.new(name,w,h,alpha=True,float_buffer=False); im.colorspace_settings.name="Non-Color"; im.alpha_mode="CHANNEL_PACKED"
    im.pixels.foreach_set(np.clip(a[::-1],0,1).astype(np.float32).ravel()); im.filepath_raw=os.path.join(OUT,name+".png"); im.file_format="PNG"; im.save()
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def tile_noise(n,lo,hi,beta=1.,ax=1.,ay=1.,seed=0):
    g=np.random.default_rng(seed); f=np.fft.fftfreq(n)*n; X,Y=np.meshgrid(f*ax,f*ay); k=np.hypot(X,Y); k[0,0]=1
    A=np.where((k>=lo)&(k<=hi),k**-beta,0); a=np.fft.ifft2(A*np.exp(2j*np.pi*g.random((n,n)))).real; return a/(a.std()+1e-9)
# value-gradient noise at arbitrary coordinates
_P=rng.permutation(1024); _G=rng.normal(size=(1024,2)); _G/=np.linalg.norm(_G,axis=1,keepdims=True)
def perlin(x,y):
    i=np.floor(x).astype(int);j=np.floor(y).astype(int);fx=x-i;fy=y-j;u=fx**3*(fx*(fx*6-15)+10);v=fy**3*(fy*(fy*6-15)+10)
    def g(a,b): q=_G[(_P[(i+a)&1023]+j+b)&1023]; return q[...,0]*(fx-a)+q[...,1]*(fy-b)
    return ((g(0,0)*(1-u)+g(1,0)*u)*(1-v)+(g(0,1)*(1-u)+g(1,1)*u)*v)*1.5
def fbm(x,y,o=5,g=.5): return sum(g**k*perlin(x*2**k+k*17.3,y*2**k-k*9.1) for k in range(o))
def ridged(x,y,o=6,g=.5):
    a=0;w=1
    for k in range(o): n=(1-np.abs(perlin(x*2**k+k*31.7,y*2**k+k*11.9)))**2; a=a+n*w*g**k; w=np.clip(n*1.4,0,1)
    return a/1.6
def strata(h,x,y,period=16,amt=.8):
    w=h/period+1.6*perlin(x/420,y/420)+.5*perlin(x/90,y/90); f=w-np.floor(w); step=np.floor(w)+smooth(.5,1,f); return h+(step-w)*period*amt
def base(x,z):
    """Metres. +z is open desert, -z the mountains; the city shelf is the bowl round the origin."""
    wx=x+60*fbm(x/500,z/500,3); wz=z+60*fbm(x/500+40,z/500,3)
    e=np.sqrt((wx/900)**2+((wz+40)/700)**2)
    out=smooth(.92,2.6,e); south=smooth(200,620,wz); side=smooth(500,1100,np.abs(wx)-.25*wz)
    M=out*(1-south*(1-.75*side*(1-smooth(900,2000,wz))))
    far=smooth(3500,8000,np.hypot(x,z)); M=np.where(wz>900,M*(1-far*.75),M)
    mt=ridged(wx/900,wz/900,5)*400+ridged(wx/2600+5,wz/2600,4)*520*smooth(1200,4000,np.hypot(x,z))
    rock=M*mt+smooth(.8,1.5,e)*(1-south)*26
    # rock islands pushing up through the city
    isl=np.zeros_like(x)
    if x[0,1]-x[0,0]<4:
        for cx,cz,r,h in ISL:
            c=np.nonzero(np.abs(x[0]-cx)<r*1.9)[0]; q=np.nonzero(np.abs(z[:,0]-cz)<r*1.9)[0]
            if not len(c) or not len(q): continue
            w=np.s_[q[0]:q[-1]+1,c[0]:c[-1]+1]; X,Z=x[w],z[w]; d=np.hypot((X-cx)+r*.4*fbm(X/75,Z/75+cx,2),(Z-cz)+r*.4*fbm(X/75+9,Z/75+cz,2))/r
            isl[w]=np.maximum(isl[w],h*(.62*(1-smooth(.62,1.,d))+.38*(1-smooth(.1,.75,d)))*(.85+.25*perlin(X/45,Z/45)))
    rk=np.maximum(rock,isl)
    desert=smooth(500,640,z+40*perlin(x/300,z/300))
    dx=x+90*perlin(x/700,z/700); u=(z*.8+dx*.6)/210+1.3*perlin(x/620+3,z/620); f=u-np.floor(u); up=np.clip(f/.80,0,1); dn=np.where(f<.80,up**1.35*(1.08-.08*up),np.clip((1-f)/.20,0,1)**1.12) # long windward slope, sharp crest, steep slip face
    dunes=(dn*17*(.45+.9*np.clip(perlin(x/900+8,z/900)+.5,0,1))+4*fbm(x/260,z/260,3))*smooth(630,1080,z+70*perlin(x/240,z/240))*(1-smooth(5,60,rk))
    flat=1.2*fbm(x/90,z/90,4)
    return rk+flat-desert*13*(1-smooth(5,50,rk))+dunes, rk
ISL=[(-300,60,75,34),(250,-150,95,48),(430,170,60,26),(-120,-330,80,42),(-520,-120,90,55),(80,330,45,20),(560,-60,80,50),(-430,330,70,38)]
def gully(h,cell,rock,z0,waves=((420,.13),(210,.115),(105,.085),(52,.05),(26,.03))):
    """Erosion filter: ridges and channels that run down the slope, finer at each pass."""
    X=(np.arange(h.shape[1])*cell)[None,:]; Z=((np.arange(h.shape[0])+z0)*cell)[:,None]; h=h.copy(); g0=np.gradient(h,cell); s0=np.clip(np.hypot(*g0)*1.3-.1,0,1)*rock
    for wl,amt in waves:
        if wl<cell*4: continue
        gz,gx=np.gradient(h,cell); sl=np.hypot(gx,gz)+1e-5; px,pz=(-gz/sl),(gx/sl)
        cs=wl*1.1; cx,cz=X/cs,Z/cs; ix,iz=np.floor(cx).astype(int),np.floor(cz).astype(int); num=0; den=1e-6
        for dz in (-1,0,1):
            for dx in (-1,0,1):
                q=_P[(_P[(ix+dx)&1023]+iz+dz)&1023]; jx=ix+dx+(q%32)/32; jz=iz+dz+(q//32)/32; ex=(cx-jx)*cs; ez=(cz-jz)*cs
                w=np.exp(-(ex*ex+ez*ez)/(cs*cs)*2.2); num=num+w*np.cos((ex*px+ez*pz)*2*np.pi/wl); den=den+w
        r=np.minimum(np.abs(num/den)*1.5,1)**.7
        h+=(r-.75)*wl*amt*s0
    return h
STRIPS=4; PAD=72
# Other places a city can stand (files start with this name). Same plan everywhere, so the rules work: a level shelf, mountains to the north, sand to the south.
ISL2=[(-640,-190,85,60),(330,-210,105,70),(-160,-300,70,44),(610,120,75,52),(-40,-190,42,24),(-700,150,60,30),(720,-90,70,66)]
ISL3=[(-420,-230,80,52),(120,-260,110,66),(520,-60,70,44),(-620,60,70,38),(-130,-150,50,28),(660,200,60,40),(380,-310,80,60)]
ISL4=[(-260,-260,120,80),(80,-340,80,48),(470,-180,90,58),(-560,-60,80,46),(640,90,70,36),(240,-130,44,22),(-700,220,64,44)]
# The deep desert (files d1 to d4): a sea of high dunes, and in it one broken mass of dark rock with sand floors hidden inside, where a refuge can stand.
# courts: x, z, radius. ways: canyons between them, as points and half their width. size: how far the rock reaches east and north. teeth: loose towers instead of one mass.
DEEP=dict(d1=dict(size=(760,640),courts=[(10,60,205),(-455,-30,92),(395,-205,108)],ways=[([(-120,20),(-300,-60),(-440,-30)],30),([(130,-30),(260,-150),(390,-200)],34),([(40,200),(90,420),(60,760)],44)]),
 d2=dict(size=(880,520),courts=[(0,55,118),(-420,70,84),(430,-30,96)],ways=[([(-900,150),(-640,110),(-420,70),(-200,20),(0,55),(210,70),(430,-30),(660,10),(950,-60)],56),([(20,0),(-20,-190),(60,-370)],34),([(430,-60),(400,-250)],38),([(-400,60),(-450,-180)],32)]),
 d3=dict(size=(720,700),courts=[(0,50,142),(-370,190,128),(350,-90,136),(-60,-350,104)],ways=[([(-90,80),(-230,110),(-360,190)],27),([(100,20),(220,-60),(340,-90)],27),([(0,-60),(40,-200),(-50,-340)],25),([(-400,260),(-430,480),(-380,820)],36)]),
 d4=dict(size=(800,620),courts=[(0,50,135)],ways=[],teeth=[(-190,-90,105),(60,-190,120),(270,-70,95),(250,150,70),(-230,130,80),(-60,240,55),(-430,-20,100),(-400,-260,110),(480,-240,105),(520,60,85),(-600,190,70),(120,-430,90),(-140,-430,75),(700,-60,60),(420,300,46),(-420,330,52)]))
LAND=None
def deep_base(x,z):
    q=DEEP[LAND]; wx=x+58*fbm(x/150,z/150,4); wz=z+58*fbm(x/150+40,z/150,4); f=np.full(x.shape,1e5) # f: metres outside the nearest sand floor, below 0 on it
    for a,b,r in q["courts"]: f=np.minimum(f,np.hypot(wx-a,(wz-b)*1.06)-r)
    for P,w in q["ways"]:
        for (a,b),(c,d) in zip(P,P[1:]): t=np.clip(((wx-a)*(c-a)+(wz-b)*(d-b))/((c-a)**2+(d-b)**2),0,1); f=np.minimum(f,np.hypot(wx-a-t*(c-a),wz-b-t*(d-b))-w*(1+.25*perlin(x/140,z/140)))
    ex=x+260*fbm(x/620+7,z/620,5); ez=z+260*fbm(x/620+70,z/620,5); e=np.hypot(ex/q["size"][0],(ez+40)/q["size"][1]); inside=(1-e)*min(q["size"]) # metres in from the rim of the rock, which is torn into capes and bays
    if "teeth" in q:
        g=np.full(x.shape,-1e5)
        for a,b,r in q["teeth"]: g=np.maximum(g,r-np.hypot(wx-a,wz-b))
        inside=np.minimum(g,f)
    up=smooth(430,-420,z); peaks=ridged(ex/420+3,ez/420,5); tall=(20+70*up)*(.35+1.15*peaks)+34*smooth(.55,1.,peaks)*up+9*fbm(x/60,z/60,3) # low toward the south, so the light and the eye get in
    if "teeth" in q: tall=(34+50*up)*(.8+.5*perlin(x/170,z/170))+10*fbm(x/60,z/60,3)
    rk=np.maximum(tall,8)*smooth(0,20,np.minimum(f,inside*1.0))*(.42+.58*smooth(8,210,np.minimum(f*1.7,inside)))
    out=np.zeros_like(x); R=np.random.default_rng(int(LAND[1])*31) # lone rocks far out, never two places alike
    for i in range(9): t=(i+R.random()*.8)/9*2*np.pi; far=R.uniform(2300,7600); a,b=far*np.cos(t),far*np.sin(t); r=R.uniform(130,430); h=r*.36; d=np.hypot((ex-a)*R.uniform(.7,1.4),ez-b)/r; out=np.maximum(out,h*(.6*(1-smooth(.55,1.,d))+.4*(1-smooth(.1,.8,d)))*(.85+.3*perlin(x/90,z/90)))
    rk=np.maximum(rk,out)
    # the sand sea: long waves as high as a house block is long, with smaller ones riding on them, scoured low round the rock
    dx=x+190*perlin(x/1500,z/1500); u=(z*.86+dx*.52)/560+1.05*perlin(x/1500+3,z/1500)+.30*perlin(x/480,z/480); fr=u-np.floor(u); w1=np.where(fr<.76,np.clip(fr/.76,0,1)**1.35*(1.08-.08*fr/.76),np.clip((1-fr)/.24,0,1)**1.1)
    v=(z*.80-dx*.60)/150+2.1*perlin(x/430+30,z/430)+.5*perlin(x/140,z/140+50); fv=v-np.floor(v); w2=np.where(fv<.80,(fv/.80)**1.3,np.clip((1-fv)/.20,0,1)); w2=w2*smooth(-.18,.38,perlin(x/390+60,z/390)); # the small ones come in patches
    e2=np.hypot((x+260*fbm(x/620+7,z/620,2))/q["size"][0],(z+260*fbm(x/620+70,z/620,2)+40)/q["size"][1]); open_=np.clip((e2-1.02)*min(q["size"]),0,None)
    sea=w1*62*(.55+.75*np.clip(perlin(x/2300+8,z/2300)+.5,0,1))+w2*8*(.4+.6*w1)+4*fbm(x/300,z/300,3)-4; sea=sea*smooth(10,330,open_)*(1-.8*smooth(4,60,rk))
    foot=2.2*smooth(-20,0,np.minimum(f,60))*(rk<40); flat=.9*fbm(x/95,z/95,3)+.5*np.sin((x*.5+z*.86)/23+2*perlin(x/120,z/120))
    return rk+flat+foot+sea, rk
def site(pre):
    global _P,_G,ISL,LAND
    LAND=pre if pre in DEEP else None
    if LAND: r=np.random.default_rng(int(pre[1])*97+5); _P=r.permutation(1024); _G=r.normal(size=(1024,2)); _G/=np.linalg.norm(_G,axis=1,keepdims=True); return
    if pre: r=np.random.default_rng(sum(map(ord,pre))*31); _P=r.permutation(1024); _G=r.normal(size=(1024,2)); _G/=np.linalg.norm(_G,axis=1,keepdims=True); ISL=dict(s2=ISL2,s3=ISL3,s4=ISL4)[pre]
def level(name,N,size,k):
    """One horizontal strip of the terrain, with padding so strips meet exactly."""
    site(name[:-4] if name.endswith("near") else name[:-3])
    c=(np.arange(N)+.5)/N*size-size/2; r0,r1=N*k//STRIPS,N*(k+1)//STRIPS; a,b=max(0,r0-PAD),min(N,r1+PAD)
    X,Z=np.meshgrid(c,c[a:b]); h,rk=(deep_base if LAND else base)(X,Z); cell=size/N
    w=smooth(4,34,rk); h=gully(h,cell,w*(1-.62*smooth(700,520,np.hypot(X,Z*1.25))),a)
    band=smooth(-.25,.5,fbm(X/260+3,Z/260,3))
    if cell<4:
        town=smooth(760,560,np.hypot(X,Z*1.25)); tk=w*(.35+.65*band)*.9
        # town outcrops: blocks split by joints, each block bedded at its own level, stepping up in benches
        bx=X/19+.5*perlin(X/60,Z/60); bz=Z/15+.5*perlin(X/55+9,Z/55); ox=(np.floor(bz)%2)*.5; q=_P[(_P[np.floor(bx+ox).astype(int)&1023]+np.floor(bz).astype(int))&1023]/1023.; fx=np.abs((bx+ox)%1-.5)*2; fz=np.abs(bz%1-.5)*2; gap=smooth(.80,1.,np.maximum(fx,fz))
        hb=h+w*town*((q-.5)*6-gap*2.6); h1=strata(h,X,Z,7,.9); h2=strata(hb+q*3,X,Z,5.5,.95)-q*3; h=h+(h1-h)*tk*(1-town)+(h2-h)*town*w
    hs=strata(h,X+900,Z,24,.8); h=h+(hs-h)*w*(1-band*.6)*.6
    gz,gx=np.gradient(h,cell); n=np.stack([-gx,np.ones_like(h),-gz],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); blur=h.copy()
    for r in (2,4,8,16):
        q=np.pad(blur,r,mode="edge"); blur=(q[:-2*r,r:-r]+q[2*r:,r:-r]+q[r:-r,:-2*r]+q[r:-r,2*r:]+blur*2)/6
    cav=np.clip(.5+(h-blur)/(cell*9),0,1); rock=smooth(3,16,rk); s0=slice(r0-a,r1-a)
    np.savez(os.path.join(TMP,f"{name}_{k}.npz"),h=h[s0].astype(np.float32),n=np.stack([n[...,0]*.5+.5,n[...,2]*.5+.5,cav,rock],-1)[s0].astype(np.float32))
def merge(name):
    P=[np.load(os.path.join(TMP,f"{name}_{k}.npz")) for k in range(STRIPS)]
    h=np.concatenate([p["h"] for p in P])
    if name in ("near","far"): h.tofile(os.path.join(OUT,name+"_h.bin"))
    else: open(os.path.join(OUT,name+"_h.z"),"wb").write(zlib.compress((np.round(h*32)/32).astype(np.float32).tobytes(),9)) # to 3 cm, packed
    save_png(name+"_n",np.concatenate([p["n"] for p in P]))
def nrm(h,s): gy,gx=np.gradient(h); gx=np.where(abs(gx)>4*gx.std(),0,gx); n=np.stack([-gx*s,-gy*s,np.ones_like(h)],-1); return n/np.linalg.norm(n,axis=-1,keepdims=True)
def pack(name,alb,h,s,a): n=nrm(h,s); save_png(name,np.stack([alb,n[...,0]*.5+.5,n[...,1]*.5+.5,a],-1))
def textures(n=1024):
    y,x=np.mgrid[0:n,0:n]/n
    big=tile_noise(n,1,9,1.2,seed=1); med=tile_noise(n,8,60,1.,seed=2); fine=tile_noise(n,60,420,.5,seed=3); streak=tile_noise(n,2,200,.9,1.,9.,seed=4); board=tile_noise(n,3,500,.7,14,.6,seed=5)
    # stone: 12 m tile, 4 courses of slabs with offset joints
    rows=4; r=np.floor(y*rows).astype(int); fy=y*rows-r; off=np.array([0,.37,.12,.61])[r]; cols=np.array([3,2,3,4])[r]; u=(x+off)%1*cols; fx=u-np.floor(u); cid=(r*7+np.floor(u).astype(int)*3)%16; slab=np.random.default_rng(3).random(16)[cid]
    ed=np.minimum(np.minimum(fy,1-fy)/rows,np.minimum(fx,1-fx)/cols)*n; seam=1-smooth(1.,3.5,ed)
    alb=.62+.05*big+.035*med+.03*fine+.06*streak+.03*board+.10*(slab-.5)-.20*seam
    pits=np.clip(tile_noise(n,40,160,.6,seed=6)-2.1,0,1)
    # cast wall: smooth lifts 3 m high, upright board marks, tie holes, long soft water stains
    ly=y*4; lf=ly-np.floor(ly); lift=1-smooth(0,.012,np.minimum(lf,1-lf)); bx=x*40+.02*fine; bid=np.floor(bx).astype(int)%40; bf=bx-np.floor(bx); bl=1-smooth(0,.10,np.minimum(bf,1-bf)); bt=np.random.default_rng(12).random((4,40))[np.floor(ly).astype(int)%4,bid]
    hx=(x*8)%1-.5; hy=lf-.5; hole=1-smooth(.018,.030,np.hypot(hx*1.5/3,hy*1.)); ston=tile_noise(n,1,60,1.1,1.,7.,seed=14)
    pack("cast",.62+.055*big+.03*med+.018*fine+.055*ston+.045*(bt-.5)-.14*lift-.035*bl-.22*hole,big*.7+med*.45+fine*.12+(bt-.5)*.8-lift*3-bl*.6-hole*4,.5,np.clip(1-lift*.6-hole,0,1))
    pack("stone",alb-pits*.25,big*.6+med*.5+fine*.25+board*.35-seam*4-pits*3+slab*1.5,.55,np.clip(1-seam*.6-pits*.6,0,1))
    # rock: hard and soft beds stepping out of the face, broken by upright joints
    wy=(y*11+.55*tile_noise(n,1,6,1.3,seed=21)*.5+.10*tile_noise(n,6,40,1.,seed=22)); bi=np.floor(wy).astype(int)%11; bq=wy-np.floor(wy); hard=np.random.default_rng(23).random(11)[bi]; sub=np.sin(2*np.pi*(wy*3+.2*med))*.5
    jx=np.abs(tile_noise(n,3,26,1.15,1.,.35,seed=24)); joint=1-smooth(0,.10,jx); ledge=hard*(1-bq)**.6*2.6+sub*.35; lip=smooth(.82,.98,bq)
    pack("rock",.57+.13*(hard-.5)+.045*big+.04*med+.012*fine+.05*sub-.20*lip-.17*joint,ledge*1.7+big*.5+med*.7+fine*.12-joint*2.6,.55,np.clip(1-.55*lip-.5*joint,0,1))
    beds=tile_noise(n,2,260,.85,7.,.55,seed=8); crack=np.abs(tile_noise(n,3,40,1.1,seed=9)); cr=1-smooth(0,.09,crack)
    if 0: pack("rock",.56+.09*beds+.05*big+.05*med+.035*fine-.16*cr,beds*2.2+med*1.2+fine*.45-cr*2.2,.6,np.clip(.8+.12*beds-.4*cr,0,1))
    rip=np.sin(2*np.pi*(y*26+x*3+.16*tile_noise(n,1,7,1.1,seed=10))); amp=np.clip(.5+.4*tile_noise(n,1,5,1.,seed=11),0,1)
    pack("sand",.62+.025*big+.022*med+.014*fine+.02*rip*amp,rip*amp*2.2+fine*.16+med*.5,.30,np.clip(.5+.5*rip*amp,0,1))
    g=np.stack([np.clip(.5+.16*tile_noise(256,30,128,.2,seed=20+i),0,1) for i in range(3)]+[np.ones((256,256))],-1); save_png("grain",g)
    save_png("noise",np.stack([np.clip(.5+.17*tile_noise(256,1,60,1.2,seed=30+i),0,1) for i in range(4)],-1))
if "textures" in PART: textures()
for q in PART:
    if ":" in q: nm,k=q.split(":"); level(nm,2048,3072. if nm.endswith("near") else 24576.,int(k))
    elif q.endswith(("near","far")): merge(q)
if "layout" not in PART: sys.exit()
near=np.fromfile(os.path.join(OUT,"near_h.bin"),np.float32).reshape(2048,2048)

# ---- test city layout: pack rectangles with kit pieces
kit=json.load(open(os.path.join(OUT,"kit.json"))); K=kit["kit"]; ix={k["name"]:i for i,k in enumerate(K)}
rnd=random.Random(11); items=[]; N=2048; CS=1.5
def H(x,z): return float(near[min(N-1,max(0,int((z+1536)/CS))),min(N-1,max(0,int((x+1536)/CS)))])
def span(x0,x1,z0,z1):
    a=near[int((z0+1536)/CS):int((z1+1536)/CS)+1,int((x0+1536)/CS):int((x1+1536)/CS)+1]; return float(a.min()),float(a.max())
taken=[]
def sit(x0,x1,z0,z1): return float(np.percentile(near[int((z0+1536)/CS):int((z1+1536)/CS)+1,int((x0+1536)/CS):int((x1+1536)/CS)+1],40))+.2   # big sites: stand on the sand, not on an outcrop
def put(name,x,z,q=0,sx=1,sy=1,sz=1,y=None):
    k=K[ix[name]]; w,d=(k["w"]*sx,k["d"]*sz) if q%2==0 else (k["d"]*sz,k["w"]*sx); lo,hi=span(x-w/2,x+w/2,z-d/2,z+d/2)
    items.append([ix[name],round(x,2),round(lo*.6+hi*.4 if y is None else y,2),round(z,2),q,round(sx,3),round(sy,3),round(sz,3),round(rnd.random(),3)])
def reserve(x,z,w,d): taken.append((x-w/2,x+w/2,z-d/2,z+d/2))
for n,x,z,q in (("residence",20,-420,0),("spine",-60,60,0),("keep",330,20,0),("keep",-330,-210,1)):
    k=K[ix[n]]; w,d=(k["w"],k["d"]) if q%2==0 else (k["d"],k["w"]); put(n,x,z,q,y=sit(x-w/2,x+w/2,z-d/2,z+d/2)); reserve(x,z,w+10,d+10)
reserve(20,-268,230,110)    # plaza in front of the residence
reserve(-60,300,16,260)     # processional avenue
for i in range(40):         # desert wall
    x=-820+i*42; put("wall",x,500+10*np.sin(x/260),0,1,1,1.1); reserve(x,500+10*np.sin(x/260),44,26)
for i in range(16): put("channel",130,-190+i*42,1); 
reserve(130,125,15,680)
for i in range(13): put("channel",-560+i*42,-60,0)
reserve(-300,-60,560,15)
def free(x0,x1,z0,z1): return all(x1<=a or x0>=b or z1<=c or z0>=d for a,b,c,d in taken)
small=[k for k in K if k["name"].startswith(("house","compound","mid","slab"))]
def lot(x0,x1,z0,z1,depth=0):
    w,d=x1-x0,z1-z0
    if w<6 or d<6: return
    if not free(x0,x1,z0,z1):
        if max(w,d)<12: return
        if w>d: m=(x0+x1)/2; lot(x0,m,z0,z1,depth+1); lot(m,x1,z0,z1,depth+1)
        else: m=(z0+z1)/2; lot(x0,x1,z0,m,depth+1); lot(x0,x1,m,z1,depth+1)
        return
    if max(w,d)>76 or (max(w,d)>46 and rnd.random()<.8) or (max(w,d)>28 and rnd.random()<.62) or (max(w,d)>18 and rnd.random()<.42):
        gap=6.5 if min(w,d)>110 else 3.6 if min(w,d)>50 else rnd.choice((-.6,-.4,0.,1.2,2.)); t=rnd.uniform(.3,.7)
        if w>d: m=x0+w*t; lot(x0,m-gap/2,z0,z1,depth+1); lot(m+gap/2,x1,z0,z1,depth+1)
        else: m=z0+d*t; lot(x0,x1,z0,m-gap/2,depth+1); lot(x0,x1,m+gap/2,z1,depth+1)
        return
    cx,cz=(x0+x1)/2,(z0+z1)/2; lo,hi=span(x0,x1,z0,z1); e=np.hypot(cx/900,(cz+40)/730)
    if hi-lo>5.5 or lo>34 or rnd.random()<smooth(.9,1.15,e) or cz>484: return
    best=[]
    for k in small:
        for q in (0,1):
            a,b=(k["w"],k["d"]) if q==0 else (k["d"],k["w"]); fx,fz=w/a,d/b
            if .72<fx<1.4 and .72<fz<1.4: best.append((abs(np.log(fx))+abs(np.log(fz))+rnd.random()*.35,k["name"],q,fx,fz))
    if not best:
        if w>d and w>14: m=(x0+x1)/2; lot(x0,m,z0,z1); lot(m,x1,z0,z1)
        elif d>14: m=(z0+z1)/2; lot(x0,x1,z0,m); lot(x0,x1,m,z1)
        return
    _,n,q,fx,fz=min(best); q+=rnd.choice((0,2)); sx,sz=(fx,fz) if q%2==0 else (fz,fx); dn=.85+.55*float(perlin(np.array(cx/170.),np.array(cz/170.+4))); put(n,cx,cz,q,sx,rnd.uniform(.7,1.25)*np.clip(dn,.55,1.6),sz)
lot(-880,880,-800,486)
for i in range(46):         # market along the avenue and at the edges of the plaza
    if i<30: x=-60+(-1 if i%2 else 1)*rnd.uniform(4.6,5.4); z=182+(i//2)*15.5+rnd.uniform(-3,3); q=1
    else: x=-72+(i-30)*12.2; z=-219+rnd.uniform(-2,1); q=0
    if H(x,z)<9: put(rnd.choice(("stall0","stall1","stall2","crates")),x,z,q,y=H(x,z)-.05)
json.dump(items,open(os.path.join(OUT,"city.json"),"w")); print("CITY",len(items),"height range",near.min(),near.max())

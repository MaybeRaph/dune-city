"""The whole planet, 100 km in radius: six square maps on a cube, and two tiles of fine land (dunes, rock) that repeat over it.
Run: Blender -b -P art/planet.py -- face:0 ... face:5 tiles, then: merge.   Same seed, same planet, for every player.
Each face is (a, b) in metres along the ground from its middle: direction = N + tan(a/R) U + tan(b/R) V. The same table is in planet.gd and planet.gdshader."""
import numpy as np, os, sys, bpy, zlib
A=sys.argv[sys.argv.index('--')+1:]; RT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT=os.path.join(RT,"game","assets"); TMP=os.path.join(RT,"art","tmp"); os.makedirs(TMP,exist_ok=True)
M=2048; R=100000.; HALF=R*np.pi/4; N=int(os.environ.get('SMALL','2048')); EDGE=N//128; F=np.float32 # EDGE: pixels each map reaches past its own face, so neighbours blend without a line
FACES=[((1,0,0),(0,0,-1),(0,1,0)),((-1,0,0),(0,0,1),(0,1,0)),((0,1,0),(1,0,0),(0,0,-1)),((0,-1,0),(1,0,0),(0,0,1)),((0,0,1),(1,0,0),(0,1,0)),((0,0,-1),(-1,0,0),(0,1,0))]
SITES=[("",38.,0.),("s2",6.,34.),("s3",8.,-30.),("s4",66.,50.),("d1",-7.,9.),("d2",-22.,39.),("d3",-28.,-30.),("d4",2.,63.)]      # file prefix, latitude, longitude. North is +y; at each site x is east and z is south
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def frame(lat,lon):
    a,o=np.radians(lat),np.radians(lon); up=np.array([np.cos(a)*np.sin(o),np.sin(a),np.cos(a)*np.cos(o)]); e=np.array([np.cos(o),0,-np.sin(o)]); return e,up,np.cross(e,up)
_r=np.random.default_rng(77); _P=_r.permutation(1024).astype(np.int32); _G=_r.normal(size=(1024,3)); _G=(_G/np.linalg.norm(_G,axis=1,keepdims=True)).astype(F)
def noise(p):
    """Smooth noise in space, about -1 to 1. p: ...,3"""
    i=np.floor(p).astype(np.int32); f=(p-i).astype(F); w=f*f*f*(f*(f*6-15)+10); out=0
    for c in range(8):
        a,b,d=c&1,(c>>1)&1,c>>2; g=_G[(_P[(_P[(i[...,0]+a)&1023]+i[...,1]+b)&1023]+i[...,2]+d)&1023]
        dot=g[...,0]*(f[...,0]-a)+g[...,1]*(f[...,1]-b)+g[...,2]*(f[...,2]-d); out=out+dot*(w[...,0] if a else 1-w[...,0])*(w[...,1] if b else 1-w[...,1])*(w[...,2] if d else 1-w[...,2])
    return out*1.6
def fbm(p,o,g=.5): return sum(g**k*noise(p*2**k+k*17.3) for k in range(o))
def ridged(p,o,g=.5):
    a=0;w=1
    for k in range(o): n=(1-np.abs(noise(p*2**k+k*31.7)))**2; a=a+n*w*g**k; w=np.clip(n*1.4,0,1)
    return a/1.6
def far_map(pre):
    if pre: return np.frombuffer(zlib.decompress(open(os.path.join(OUT,pre+"far_h.z"),"rb").read()),F).reshape(M,M)
    return np.fromfile(os.path.join(OUT,"far_h.bin"),F).reshape(M,M)
def bil(m,x,y):
    x=np.clip(x-.5,0,m.shape[1]-1.001); y=np.clip(y-.5,0,m.shape[0]-1.001); i=x.astype(int); j=y.astype(int); u=(x-i).astype(F); v=(y-j).astype(F)
    return (m[j,i]*(1-u)+m[j,i+1]*u)*(1-v)+(m[j+1,i]*(1-u)+m[j+1,i+1]*u)*v
def land(d):
    """Height in metres, share of rock, how high the dunes stand (0 to 1), and ice, for directions d."""
    lat=np.degrees(np.arcsin(np.clip(d[...,1],-1,1))); w=d*1.0+.17*np.stack([noise(d*2.3+7),noise(d*2.3+19),noise(d*2.3+43)],-1)
    big=fbm(w*1.9+3,5)+.34*smooth(28,70,np.abs(lat))-.10; isl=ridged(w*6.5+11,5,.55); rock=smooth(.16,.42,big+.38*(isl-.55)) # sand is the sea, rock the islands; more rock toward the poles
    specks=smooth(.80,.96,ridged(w*17+5,3))*smooth(-.35,.05,big)*.8; rock=np.maximum(rock,specks)
    mount=ridged(w*9+2,7,.56); fine=ridged(d*31+5+.5*w,5,.55); high=rock*(120+smooth(.2,.75,big+.35)*(820*mount**1.6+430*fine*(.4+mount)))+rock*80*fbm(w*30,4)
    basin=smooth(.18,.5,fbm(w*3.1+61,4))*(1-rock); swell=170*fbm(w*4.2+29,4)*(1-rock); streak=np.abs(noise(np.stack([w[...,0]*24,w[...,1]*150,w[...,2]*24],-1)+3*noise(d*9)[...,None])) # long ridges of sand that run with the wind, seen from space
    dune=(1-smooth(.02,.35,rock))*(1-.93*basin)*(.35+.75*np.clip(.5+fbm(w*7+81,3),0,1)); h=high+swell*(1-basin)+dune*120*(1-streak)**3-25*basin
    ice=smooth(74,82,np.abs(lat)+7*fbm(w*8,4)); h=h+ice*130; dune=dune*(1-ice)
    for pre,la,lo in SITES: # the land round each city is its own detailed map; the planet rises to meet it
        e,up,s=frame(la,lo); y=d@up; near=y>np.cos(26000/R)
        if not near.any(): continue
        q=d[near]; x,z=q@e,q@s; l=np.hypot(x,z)+1e-9; r=R*np.arcsin(np.clip(l,0,1)); x,z=x/l*r,z/l*r; m=far_map(pre); hs=bil(m,(x/24576+.5)*M,(z/24576+.5)*M); k=1-smooth(8800,11800,r)
        if pre[:1]=="d": h[near]=h[near]*(1-k)+hs*k; rock[near]=rock[near]*(1-k)+k*smooth(22,70,hs); dune[near]=dune[near]*(1-k)+.9*k*(1-smooth(22,70,hs)); ice[near]*=1-k; basin[near]*=1-k; continue # the deep desert: no mountains round it, just more of the same sand
        n0=h[near]; rk=rock[near]; du=dune[near]; belt=(1-smooth(11000,24000,r+3500*noise(q*60))); north=smooth(2500,-3500,z+2600*noise(q*45+9)); rr=np.maximum(rk*(1-belt*(1-north)),belt*north); mt=rr*(230+900*ridged(q*26+4,6))
        n1=n0*(1-belt)+belt*(mt*north+(1-north)*20*noise(q*90)); h[near]=n1*(1-k)+hs*k; rock[near]=rr*(1-k)+k*smooth(40,150,hs); dune[near]=np.maximum(du*(1-belt),belt*(1-north)*.75)*(1-rr); ice[near]*=1-belt
    return h.astype(F),rock.astype(F),dune.astype(F),ice.astype(F),basin.astype(F)
def face(f):
    n,u,v=[np.array(q,F) for q in FACES[f]]; c=((np.arange(N)+.5)/N*2-1)*N/(N-2*EDGE)*np.pi/4; t=np.tan(c).astype(F); parts=[]
    for j in range(0,N,256):
        d=n+t[None,:,None]*u+t[j:j+256][:,None,None]*v; d=d/np.linalg.norm(d,axis=-1,keepdims=True); parts.append(land(d.astype(F)))
    h,rock,dune,ice,basin=[np.concatenate([p[k] for p in parts]) for k in range(5)]
    d=(n+t[None,:,None]*u+t[:,None,None]*v).astype(np.float64); d/=np.linalg.norm(d,axis=-1,keepdims=True); P=d*(R+h[...,None]*1.); gu=np.gradient(P,axis=1); gv=np.gradient(P,axis=0); m=np.cross(gu,gv); m/=np.linalg.norm(m,axis=-1,keepdims=True); del P,gu,gv
    T=np.array(u,float)-d*(d@np.array(u,float))[...,None]; T/=np.linalg.norm(T,axis=-1,keepdims=True); B=np.cross(d,T); nx=(m*T).sum(-1); ny=(m*B).sum(-1); b=h.copy()
    for r in (1,2,4,8): q=np.pad(b,r,mode="edge"); b=(q[:-2*r,r:-r]+q[2*r:,r:-r]+q[r:-r,:-2*r]+q[r:-r,2*r:]+b*2)/6
    cav=np.clip(.5+(h-b)/330,0,1); hh=h.reshape(N//2,2,N//2,2).mean((1,3)).astype(F)
    np.savez(os.path.join(TMP,f"face_{f}.npz"),h=hh,a=np.stack([nx*.5+.5,ny*.5+.5,cav,rock],-1).astype(F),b=np.stack([dune,ice,basin,np.zeros_like(ice)],-1).reshape(N//4,4,N//4,4,4).mean((1,3)).astype(F)); print("FACE",f,"height",h.min(),h.max(),"rock %.2f"%rock.mean())
def png(name,a):
    h,w,_=a.shape; im=bpy.data.images.new(name,w,h,alpha=True); im.colorspace_settings.name="Non-Color"; im.alpha_mode="CHANNEL_PACKED"; im.pixels.foreach_set(np.clip(a[::-1],0,1).astype(F).ravel()); im.filepath_raw=os.path.join(TMP,name+".png"); im.file_format="PNG"; im.save(); bpy.data.images.remove(im)
# ---- the two tiles: 4096 m across, 2 m a pixel, meeting themselves at every edge ----
S=4096.
def per(x,y,n,seed):
    """Noise that repeats: n cells across the tile."""
    q=np.random.default_rng(seed); g=q.normal(size=(n,n,2)).astype(F); g/=np.linalg.norm(g,axis=-1,keepdims=True); X,Y=x*n,y*n; i=np.floor(X).astype(int); j=np.floor(Y).astype(int); fx,fy=X-i,Y-j; u=fx**3*(fx*(fx*6-15)+10); v=fy**3*(fy*(fy*6-15)+10)
    def c(a,b): k=g[(j+b)%n,(i+a)%n]; return k[...,0]*(fx-a)+k[...,1]*(fy-b)
    return ((c(0,0)*(1-u)+c(1,0)*u)*(1-v)+(c(0,1)*(1-u)+c(1,1)*u)*v)*1.5
def pf(x,y,n,o,s,g=.5): return sum(g**k*per(x,y,n*2**k,s+k) for k in range(o))
def grad(h,c): return (np.roll(h,-1,1)-np.roll(h,1,1))/(2*c),(np.roll(h,-1,0)-np.roll(h,1,0))/(2*c)
def tiles():
    y,x=np.mgrid[0:N,0:N]/N; c=S/N
    # dunes: long windward slope, sharp crest, steep slip face, the crests wandering and forking
    u=x*3*1.+y*13+1.15*pf(x,y,5,2,100)+.45*per(x,y,11,130); f=u-np.floor(u); up=np.clip(f/.8,0,1); dn=np.where(f<.8,up**1.35*(1.08-.08*up),np.clip((1-f)/.2,0,1)**1.12); amp=.35+.95*np.clip(pf(x,y,6,2,140)+.5,0,1); dune=dn*21*amp+3.5*pf(x,y,16,3,150)
    # rock: worn ridges with gullies that run downhill, and hard beds that step
    X,Y=x+.035*per(x,y,6,200),y+.035*per(x,y,6,201); a=0;w=1
    for k in range(6): q=(1-np.abs(per(X,Y,5*2**k,210+k)))**2; a=a+q*w*.5**k; w=np.clip(q*1.4,0,1)
    h=a/1.6*150
    for wl,am in ((300,.15),(150,.12),(76,.09),(38,.06),(19,.035)):
        gx,gy=grad(h,c); sl=np.hypot(gx,gy)+1e-5; px,py=-gy/sl,gx/sl; m=max(4,int(round(S/(wl*1.1)))); cs=S/m; q=np.random.default_rng(int(wl)); jx,jy=q.random((m,m)),q.random((m,m)); ix=np.floor(x*m).astype(int); iy=np.floor(y*m).astype(int); num=0;den=1e-6
        for dy in(-1,0,1):
            for dx in(-1,0,1):
                kx,ky=(ix+dx)%m,(iy+dy)%m; ex=(x*m-ix-dx-jx[ky,kx])*cs; ey=(y*m-iy-dy-jy[ky,kx])*cs; w=np.exp(-(ex*ex+ey*ey)/(cs*cs)*2.2); num=num+w*np.cos((ex*px+ey*py)*2*np.pi/wl); den=den+w
        h=h+(np.minimum(np.abs(num/den)*1.5,1)**.7-.75)*wl*am*np.clip(sl*1.3-.1,0,1)
    b=h/22+1.4*per(x,y,9,260); f=b-np.floor(b); h=h+(np.floor(b)+smooth(.5,1,f)-b)*22*.55*np.clip(pf(x,y,7,2,270)+.6,0,1); h-=h.mean()
    for nm,g in(("dunes",dune),("crags",h)):
        gx,gy=grad(g,c); l=np.sqrt(gx*gx+gy*gy+1); b=g.copy()
        for r in(2,4,8,16): b=(np.roll(b,r,0)+np.roll(b,-r,0)+np.roll(b,r,1)+np.roll(b,-r,1)+b*2)/6
        np.savez(os.path.join(TMP,nm+".npz"),h=g.reshape(N//2,2,N//2,2).mean((1,3)).astype(F)); png("tile_"+nm,np.stack([-gx/l*.5+.5,-gy/l*.5+.5,np.clip(.5+(g-b)/(18 if nm=="dunes" else 60),0,1),np.clip(g/40 if nm=="dunes" else g/300+.5,0,1)],-1)); print("TILE",nm,g.min(),g.max(),"steepest",np.degrees(np.arctan(np.hypot(gx,gy).max())))
def merge():
    P=[np.load(os.path.join(TMP,f"face_{f}.npz")) for f in range(6)]
    np.concatenate([p["h"] for p in P]+[np.load(os.path.join(TMP,n+".npz"))["h"] for n in("dunes","crags")]).astype(np.float16).tofile(os.path.join(TMP,"planet_h.bin"))
    np.concatenate([np.stack([p["a"][...,3].reshape(N//4,4,N//4,4).mean((1,3)),p["b"][...,0]],-1) for p in P]).__mul__(255).round().clip(0,255).astype(np.uint8).tofile(os.path.join(TMP,"planet_m.bin")) # rock and dunes, for the camera and the ships
    for f,p in enumerate(P): png(f"planet_a{f}",p["a"]); png(f"planet_b{f}",p["b"])
for q in A:
    if q.startswith("face:"): face(int(q[5:]))
    elif q=="tiles": tiles()
    elif q=="merge": merge()

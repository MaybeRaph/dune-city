"""Building kit. Run: Blender -b -P art/kit.py
Writes game/assets/kit.glb (name_lod0 full, lod1 without parts under a pixel at 300 m, lod2 volumes and openings, lod3 far, lod4 shadows only) and game/assets/kit.json + kit_stamps.bin (roof heights).
Every face carries its own size in metres (UV = place on the face, UV2 = face size, 0 = no worn edges), so the shader can wear the edges and
cut real depth into openings.
UV4 also carries what each edge of the face does (see tidy). Before a version is swapped for a simpler one, the parts the simpler one lacks fold away (UV3, UV4 = how far each corner moves), so nothing pops.
 Vertex color: r darkness, g tone, b opening depth / 4 m, a 1 = stone, 0.5 = cloth, 0.75 = metal or clay."""
import bpy, math, random, json, os, numpy as np
from contextlib import contextmanager
from mathutils import Vector
from mathutils.bvhtree import BVHTree
OUT=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"game","assets")
CELL=0.75

class M:
    def __init__(s,lod): s.v=[];s.f=[];s.c=[];s.u=[];s.z=[];s.o=[];s.folds=[];s.next=2 if lod==4 else lod+1;s.lod=(0,0,1,2,0)[lod];s.thin=lod==4;s.plain=lod==1;s.mute=0;s.tone=.5;s.mat=1.;s.soft=0;s.g=[]
    @contextmanager
    def fold(s,level,f):
        """Parts drawn inside vanish in version `level`; f says where each corner goes just before that."""
        s.folds.append((level,f)); yield; s.folds.pop()
    def sink(s,level,z): return s.fold(level,lambda p,Q: Vector((p.x,p.y,z-.06)))
    def shut(s,level): return s.fold(level,lambda p,Q: sum(Q,Vector())/4)
    def flat(s,level,F,o=-.06): return s.fold(level,s.flat_f(F,o))
    def flat_f(s,F,o):
        n=Vector(((F[1]-F[0]).y,-(F[1]-F[0]).x,0)).normalized(); N=(F[1]-F[0]).cross(F[2]-F[0]); return (lambda p,Q: p+n*(o-(p-F[0]).dot(N)/n.dot(N)))
    def quad(s,a,b,c,d,dark=0.,hole=0.,edge=True):
        if s.mute or (s.thin and (dark>.95 or not edge and s.mat>.9)): return
        a,b,c,d=map(Vector,(a,b,c,d)); W=((b-a).length+(c-d).length)/2; H=((d-a).length+(c-b).length)/2
        for p in(a,b,c,d):
            q=p
            for lv,f in reversed(s.folds):
                if lv==s.next: q=f(q,(a,b,c,d))
            s.o.append(q-p)
        s.u+=[(0,0),(W,0),(W,H),(0,H)]; s.z+=[(W,H) if edge else (0,0)]*4; i=len(s.v); s.v+=[tuple(a),tuple(b),tuple(c),tuple(d)]; s.f.append((i,i+1,i+2,i+3)); s.c.append((dark,s.tone,min(1,hole/4),s.mat)); s.g.append(s.soft)
    def block(s,x0,x1,y0,y1,z0,z1,sl=(.15,.15,.15,.15),par=0.,drop=.9,base=0.,tone=None):
        """Sloped block. sl = inset per metre for -x,+x,-y,+y. par = parapet width. Returns its four faces."""
        if tone is not None: s.tone=tone
        h=z1-z0; X0,X1,Y0,Y1=x0+sl[0]*h,x1-sl[1]*h,y0+sl[2]*h,y1-sl[3]*h
        if X1-X0<min(.4,x1-x0)-1e-6: X0=X1=(X0+X1)/2; X0-=min(.2,(x1-x0)/2); X1+=min(.2,(x1-x0)/2)
        if Y1-Y0<min(.4,y1-y0)-1e-6: Y0=Y1=(Y0+Y1)/2; Y0-=min(.2,(y1-y0)/2); Y1+=min(.2,(y1-y0)/2)
        b=[Vector(p) for p in((x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0))]
        t=[Vector(p) for p in((X0,Y0,z1),(X1,Y0,z1),(X1,Y1,z1),(X0,Y1,z1))]
        if base:
            g=[Vector((p.x,p.y,z0-base)) for p in b]
            for i in range(4): j=(i+1)%4; s.quad(g[i],g[j],b[j],b[i],edge=False)
        F=[]
        for i in range(4):
            j=(i+1)%4; s.quad(b[i],b[j],t[j],t[i]); F.append((b[i],b[j],t[i],t[j]))
        if par and s.lod<2 and X1-X0>par*3 and Y1-Y0>par*3:
            n=[Vector(p) for p in((X0+par,Y0+par,z1),(X1-par,Y0+par,z1),(X1-par,Y1-par,z1),(X0+par,Y1-par,z1))]
            d=[p-Vector((0,0,drop)) for p in n]
            if s.plain or s.thin or s.lod:   # the rim is under a pixel wide from here: drop its top face
                d=[p-Vector((0,0,drop)) for p in t]
                with s.fold(3,lambda p,Q: Vector((p.x,p.y,z1))):
                    for i in range(4): j=(i+1)%4; s.quad(t[i],t[j],d[j],d[i])
                    s.quad(*d)
                s.roof=(X0+par,X1-par,Y0+par,Y1-par,z1-drop); return F
            def rim(p,Q):
                i=min(range(4),key=lambda i:(n[i].x-p.x)**2+(n[i].y-p.y)**2)
                return Vector((t[i].x,t[i].y,p.z)) if (n[i].x-p.x)**2+(n[i].y-p.y)**2<1e-6 else p
            with s.fold(1,rim):
                for i in range(4):
                    j=(i+1)%4; s.quad(t[i],t[j],n[j],n[i]); s.quad(n[i],n[j],d[j],d[i])
                s.quad(*d)
        else: s.quad(*t)
        s.roof=(X0+par,X1-par,Y0+par,Y1-par,z1-(drop if par else 0)); return F   # faces: -y,+x,+y,-x
    def on(s,F,u,v,o=0.):
        bl,br,tl,tr=F; p=bl.lerp(br,u).lerp(tl.lerp(tr,u),v)
        e=br-bl; n=Vector((e.y,-e.x,0)).normalized(); return p+n*o
    def panel(s,F,u0,u1,v0,v1,dark=.9,o=.05,hole=.55):
        s.quad(s.on(F,u0,v0,o),s.on(F,u1,v0,o),s.on(F,u1,v1,o),s.on(F,u0,v1,o),dark,hole if dark>.95 else 0.,dark>.95)
    def slots(s,F,u0,u1,v0,v1,pitch=2.2,depth=1.3,duty=.55):
        """A framed row of deep parallel slots, the signature detail."""
        w=(F[1]-F[0]).length*(u1-u0); n=max(3,int(w/pitch)); du=(u1-u0)/n
        if s.lod==2: s.panel(F,u0,u1,v0,v1,.42); return
        s.panel(F,u0,u1,v0,v1,1.,.05,2.)
        s.folds.append((3,s.flat_f(F,.12)))
        for i in range(n+1):
            a=u0+(i-duty/2)*du; b=u0+(i+duty/2)*du
            A,B,C,D=[s.on(F,u,v,depth) for u,v in((a,v0),(b,v0),(b,v1),(a,v1))]
            a0,b0,c0,d0=[s.on(F,u,v,0) for u,v in((a,v0),(b,v0),(b,v1),(a,v1))]
            s.quad(A,B,C,D); s.quad(a0,A,D,d0); s.quad(B,b0,c0,C)
        for lo,hi in((v0-.05,v0),(v1,v1+.06)):
            a,b=u0-du*.5,u1+du*.5
            P=[s.on(F,u,v,depth) for u,v in((a,lo),(b,lo),(b,hi),(a,hi))]; Q=[s.on(F,u,v,0) for u,v in((a,lo),(b,lo),(b,hi),(a,hi))]
            s.quad(*P); s.quad(P[3],P[2],Q[2],Q[3])
            if s.plain: continue
            s.quad(Q[0],Q[1],P[1],P[0]); s.quad(Q[0],P[0],P[3],Q[3]); s.quad(P[1],Q[1],Q[2],P[2])
        s.folds.pop()

    def band(s,F,v,h=.5,o=.35,u0=0.,u1=1.):
        """A projecting ledge along a face."""
        if (s.plain or s.thin) and h*(F[2]-F[0]).length<.6: return
        A,B,C,D=[s.on(F,u,q,o) for u,q in((u0,v),(u1,v),(u1,v+h),(u0,v+h))]; a,b,c,d=[s.on(F,u,q,0) for u,q in((u0,v),(u1,v),(u1,v+h),(u0,v+h))]
        with s.flat(1 if h*(F[2]-F[0]).length<.6 else 3,F): s.quad(A,B,C,D); s.quad(D,C,c,d); s.quad(a,b,B,A); s.quad(a,A,D,d); s.quad(B,b,c,C)
    def ribs(s,F,u0,u1,v0,v1,n,o=1.,duty=.3):
        """Upright buttresses that lean into the wall."""
        for i in range(n):
            m=u0+(u1-u0)*(i+.5)/n; w=(u1-u0)/n*duty/2; A,B=s.on(F,m-w,v0,o),s.on(F,m+w,v0,o); C,D=s.on(F,m+w,v1,o*.25),s.on(F,m-w,v1,o*.25); a,b,c,d=[s.on(F,u,q,0) for u,q in((m-w,v0),(m+w,v0),(m+w,v1),(m-w,v1))]
            with s.flat(3,F): s.quad(A,B,C,D); s.quad(D,C,c,d); s.quad(a,A,D,d); s.quad(B,b,c,C)
    def window(s,F,u,v,w,h,hood=True):
        """Opening w x h metres at u,v (fractions) with a sill and, sometimes, a hood."""
        L=(F[1]-F[0]).length; H=(F[2]-F[0]).length; a,b=u-w/2/L,u+w/2/L; c,d=v,v+h/H
        if a<.02 or b>.98 or d>.95: return
        with s.shut(3): s.panel(F,a,b,c,d,1.)
        if s.lod or s.plain: return
        if hood: s.band(F,d,.22/H,.42,a-.22/L,b+.22/L)
        s.band(F,c-.16/H,.16/H,.16,a-.12/L,b+.12/L)
    def drum(s,x,y,z,rad,h,n=8,top=.86,cap=True):
        """Tank or jar."""
        import math
        P=[[Vector((x+math.cos(i/n*math.tau)*q,y+math.sin(i/n*math.tau)*q,k)) for i in range(n)] for q,k in((rad,z),(rad,z+h*.8),(rad*top,z+h))]
        for A,B in zip(P,P[1:]):
            for i in range(n): j=(i+1)%n; s.quad(A[i],A[j],B[j],B[i],edge=False)
        t=P[2]
        for i in range(1,n-2,2): s.quad(t[0],t[i],t[i+1],t[i+2],0 if cap else 1.,edge=False)
    def steps(s,x,y,z,w,h,run=.42,ax=0,sg=1):
        """Flight of stairs rising along x (ax 0) or y (ax 1)."""
        n=max(2,int(h/.34)); R=s.roof
        if s.plain or s.thin: L=n*run; s.block(x,x+L,y,y+w,z,z+h,(L/h*.98,0,0,0)); s.roof=R; return
        def ramp(p,Q): return Vector((p.x,p.y,z+h*(p.x-x)/(n*run))) if p.z>z+1e-4 else p
        s.folds.append((1,ramp))
        for i in range(n):
            a,b=sorted((i*run*sg,(i+1)*run*sg))
            if ax==0: s.block(x+a,x+b,y,y+w,z,z+h*(i+1)/n,(0,)*4)
            else: s.block(x,x+w,y+a,y+b,z,z+h*(i+1)/n,(0,)*4)
        s.folds.pop(); s.roof=R
    def cloth(s,x0,x1,y0,y1,z,r):
        """Shade cloth on poles, sagging in the middle."""
        R=s.roof; t=s.tone
        for x in(x0,x1-.12)*(not s.plain and not s.lod):
            for y in(y0,y1-.12):
                with s.sink(1,z): s.block(x,x+.12,y,y+.12,z,z+2.5,(0,)*4)
        s.mat=.5; s.tone=r.random(); n=1 if s.plain or s.lod else 3; P=[[Vector((x0+(x1-x0)*i/n,y0+(y1-y0)*j/n,z+2.5-.5*(1-abs(2*i/n-1)**2)*(1-.5*abs(2*j/n-1))-(.12 if (i+j)%2 else 0))) for i in range(n+1)] for j in range(n+1)]
        C=[Vector((x0,y0,z+2.5)),Vector((x1,y0,z+2.38)),Vector((x0,y1,z+2.38)),Vector((x1,y1,z+2.5))]
        def taut(p,Q): f,g=(p.x-x0)/(x1-x0),(p.y-y0)/(y1-y0); q=C[0].lerp(C[1],f).lerp(C[2].lerp(C[3],f),g); return Vector((p.x,p.y,q.z-(.03 if Q[0].z<Q[2].z-9 else 0)))
        s.folds.append((1,taut))
        s.soft=1
        for j in range(n):
            for i in range(n): a,b,c,d=P[j][i],P[j][i+1],P[j+1][i+1],P[j+1][i]; s.quad(a,b,c,d,edge=False); q=Vector((0,0,.03)); s.quad(d-q,c-q,b-q,a-q,.35,edge=False)
        s.soft=0; s.folds.pop(); s.mat=1.; s.tone=t; s.roof=R

def extras(m,r,n):
    with m.sink(2,m.roof[4]): return _extras(m,r,n)
def _extras(m,r,n):
    """Things people put on roofs: tanks, stair huts, shade cloths, masts, jars."""
    r=random.Random(r.random())
    if m.lod: return
    x0,x1,y0,y1,z=m.roof
    for _ in range(n):
        if x1-x0<4.5 or y1-y0<4.5: break
        k=r.random(); x,y=r.uniform(x0+.3,x1-4),r.uniform(y0+.3,y1-4)
        if k<.28:
            m.mat=.75; q=r.uniform(.5,.95); h=r.uniform(1.1,2.2)
            for i in range(r.randint(1,3)):
                if x+q+i*q*2.2+q<x1: m.drum(x+q+i*q*2.2,y+q,z,q,h)
            m.mat=1.
        elif k<.52: # stair up to a small roof room
            h=r.uniform(1.8,2.8); m.steps(x,y,z,.9,h-.3); L=max(2,int((h-.3)/.34))*.42
            if x+L+2.4<x1: F=m.block(x+L,x+L+2.4,y-.2,y+2.6,z,z+h+.6,(.03,)*4,.25,.35); m.panel(F[0],.3,.72,.0,.62,1.)
        elif k<.70: m.cloth(x,min(x1-.2,x+r.uniform(3,5)),y,min(y1-.2,y+r.uniform(2.6,4)),z,r)
        elif k<.80: # mast with a crossbar
            h=r.uniform(4,8)
            if m.plain: continue
            m.mat=.75
            with m.sink(1,z): m.block(x,x+.14,y,y+.14,z,z+h,(0,)*4); m.block(x-.12,x+.26,y-.12,y+.26,z+h*.86,z+h*.93,(0,)*4)
            m.mat=1.
        else:
            m.mat=.75
            for i in range(r.randint(2,5)):
                q=(x+r.uniform(0,3),y+r.uniform(0,2.5),z,r.uniform(.22,.38),r.uniform(.6,1.),6,.55,False)
                if not m.plain:
                    with m.sink(1,z): m.drum(*q)
            m.mat=1.
    m.roof=(x0,x1,y0,y1,z)
def clutter(m,r,n):
    with m.sink(2,m.roof[4]): return _clutter(m,r,n)
def _clutter(m,r,n):
    r=random.Random(r.random())   # own stream, so every distance version keeps the same shape
    if m.lod: return
    x0,x1,y0,y1,z=m.roof
    for _ in range(n):
        if x1-x0<3 or y1-y0<3: return
        w,d,h=r.uniform(.8,2.6),r.uniform(.8,2.6),r.uniform(.5,2.2); x,y=r.uniform(x0,x1-w),r.uniform(y0,y1-d)
        k=r.random()
        if (m.plain or m.thin) and k>=.4 and h<1.: continue   # low lumps vanish at this distance
        if k<.25: # light well: raised rim round a dark shaft
            R=m.roof; F=m.block(x,x+w+1,y,y+d+1,z,z+.7,(0,)*4,.35,.6); X=m.roof; m.quad((X[0],X[2],X[4]+.02),(X[1],X[2],X[4]+.02),(X[1],X[3],X[4]+.02),(X[0],X[3],X[4]+.02),1.,3.); m.roof=R
        elif k<.4: # wind scoop
            R=m.roof; F=m.block(x,x+w*.8,y,y+d*.8,z,z+h+1.6,(.35,0,.05,.05)); m.panel(F[1],.2,.8,.62,.92,1.); m.roof=R
        else:
            R=m.roof
            with (m.sink(1,z) if h<1. else m.sink(9,z)): m.block(x,x+w,y,y+d,z,z+h,(.08,)*4)
            m.roof=R
def slits(m,r,F,n,v=(.35,.6)):
    r=random.Random(r.random())
    if m.lod>1: return
    L=(F[1]-F[0]).length; H=(F[2]-F[0]).length
    if n and H>7 and L>8 and r.random()<.55: # a row of windows on each floor
        c=int(L/r.uniform(2.6,4.2)); w,h=r.uniform(.5,1.),r.uniform(1.2,2.)
        for f in range(1,int(H/3.6)):
            for i in range(c):
                if r.random()<.78: m.window(F,(i+.5)/c,(f*3.4+.9)/H,w,h,w>.7)
    elif n:
        for _ in range(n+1): m.window(F,r.uniform(.08,.92),v[0]+r.uniform(-.1,.2),r.uniform(.45,1.1),r.uniform(1.,2.4),r.random()<.6)
    if n and H>5 and not m.lod and r.random()<.35:
        with m.flat(2,F): m.band(F,r.uniform(.55,.8),.35/H,.28)
def door(m,r,F):
    r=random.Random(r.random())
    if m.lod: return
    L=(F[1]-F[0]).length; H=(F[2]-F[0]).length; u=r.uniform(.2,.7)
    with m.shut(2): m.panel(F,u,u+min(.3,2./L),0,min(.8,2.9/H),1.,.05,1.1)
    with m.flat(2,F): m.band(F,min(.8,2.9/H),.35/H,.6,u-.4/L,u+min(.3,2./L)+.4/L)

def relief(m,r,n):
    with m.sink(2,m.roof[4]): return _relief(m,r,n)
def _relief(m,r,n):
    """Low walls, steps, trays and rows of roof lights: what a flat roof shows from above."""
    r=random.Random(r.random())
    if m.lod: return
    x0,x1,y0,y1,z=m.roof; W,D=x1-x0,y1-y0
    if W<6 or D<6: return
    for _ in range(n):
        k=r.random()
        if k<.4:
            L=r.uniform(.4,.95)
            if r.random()<.5: x=x0+r.uniform(0,W*(1-L)); y=r.uniform(y0,y1-1); m.block(x,x+W*L,y,y+r.uniform(.5,.9),z,z+r.uniform(.6,1.7),(0,)*4)
            else: y=y0+r.uniform(0,D*(1-L)); x=r.uniform(x0,x1-1); m.block(x,x+r.uniform(.5,.9),y,y+D*L,z,z+r.uniform(.6,1.7),(0,)*4)
        elif k<.7:
            w,d=W*r.uniform(.2,.5),D*r.uniform(.2,.5); x,y=r.uniform(x0,x1-w),r.uniform(y0,y1-d); m.block(x,x+w,y,y+d,z,z+r.uniform(.5,1.6),(.1,)*4,.4 if r.random()<.5 else 0,.4,0,r.uniform(.25,.8))
        else:
            c=r.randint(4,9); w=min(W*.6,c*1.7); d=min(D*.4,r.uniform(2.5,6)); x,y=r.uniform(x0,x1-w),r.uniform(y0,y1-d)
            for i in range(c): X=x+w*i/c; m.block(X,X+w/c*.5,y,y+d,z,z+.7,(0,0,.3,.3)); m.quad((X+w/c*.5,y,z+.04),(X+w/c,y,z+.04),(X+w/c,y+d,z+.04),(X+w/c*.5,y+d,z+.04),1.,1.)
    m.roof=(x0,x1,y0,y1,z)
def house(m,r,w,d):
    """Two to five interlocking volumes filling the footprint."""
    cells=[(-w/2,w/2,-d/2,d/2)]
    for _ in range(r.randint(1,2) if w*d<170 else r.randint(2,4)):
        cells.sort(key=lambda c:-(c[1]-c[0])*(c[3]-c[2])); a,b,c,e=cells.pop(0); t=r.uniform(.3,.7)
        cells+=[(a,a+(b-a)*t,c,e),(a+(b-a)*t,b,c,e)] if (b-a)>(e-c) else [(a,b,c,c+(e-c)*t),(a,b,c+(e-c)*t,e)]
    H=r.uniform(4,7.5)
    for a,b,c,e in cells:
        sl=[r.choice((.03,.06,.12)) if abs(v)>1e-6+min(w,d)*.49 or abs(abs(v)-w/2)<.01 or abs(abs(v)-d/2)<.01 else .02 for v in(a,b,c,e)]
        h=H*r.uniform(.5,1.45); F=m.block(a-.15,b+.15,c-.15,e+.15,0,h,sl,r.choice((0,.35,.45)),r.uniform(.4,1.),8,r.uniform(.15,.85))
        for f in F: slits(m,r,f,r.randint(0,2))
        door(m,r,F[r.randint(0,3)])
        if r.random()<.3: m.slots(F[r.choice((0,2))],.12,.88,.35,.85,1.3,.5)
        clutter(m,r,r.randint(1,3)); relief(m,r,r.randint(1,2)); extras(m,r,r.randint(0,2))
def hut(m,r,w,d):
    """What fills the gaps in a quarter: one thick-walled room with a slot or two, sometimes a step up at the back."""
    x,y=w/2,d/2; h=r.uniform(3.2,4.6); sl=[r.choice((.10,.18,.28)) for _ in range(4)]; F=m.block(-x,x,-y,y,0,h,sl,.4,.5,8,r.uniform(.25,.75)); R=m.roof; door(m,r,F[0]); [slits(m,r,f,1,(.45,.6)) for f in F[1:]]
    if w>9: G=m.block(x*.1,x*.92,-y*.8,y*.9,h-.5,h+r.uniform(1.4,2.6),(.12,.2,.2,.12),.3,.4,0,r.uniform(.3,.7)); slits(m,r,G[3],1); m.roof=(R[0],x*.05,R[2],R[3],R[4])
    if d>5: extras(m,r,2); clutter(m,r,2); relief(m,r,1)
def slab(m,r,w,d):
    """Long low mass with trays, terraces and a slotted side."""
    x,y=w/2,d/2; h=r.uniform(5,11); F=m.block(-x,x,-y,y,0,h,[r.choice((.05,.12,.3)) for _ in range(4)],r.uniform(.5,1.),r.uniform(.6,1.4),8,r.uniform(.3,.7)); R=m.roof
    for i,f in enumerate(F):
        if r.random()<.45: m.slots(f,.06,.94,.3,.86,2.,1.)
        else: slits(m,r,f,4)
        door(m,r,f)
    relief(m,r,6); m.roof=R; clutter(m,r,8); m.roof=R; extras(m,r,4)
    for _ in range(r.randint(1,3)):
        W,D=R[1]-R[0],R[3]-R[2]; a,b=W*r.uniform(.2,.5),D*r.uniform(.3,.75); px=r.uniform(R[0],R[1]-a); py=r.uniform(R[2],R[3]-b)
        G=m.block(px,px+a,py,py+b,R[4],R[4]+r.uniform(2.5,8),[r.choice((.05,.15,.45)) for _ in range(4)],.5,.8,0,r.uniform(.2,.8))
        if r.random()<.5: m.slots(G[r.choice((0,2))],.1,.9,.25,.85,1.7,.8)
        clutter(m,r,3); relief(m,r,2); extras(m,r,2)
def compound(m,r,w,d):
    x,y=w/2,d/2; t=min(w,d)*r.uniform(.26,.34)
    m.block(-x,x,-y,y,0,.5,(0,)*4,0,0,8,.6)
    for i,(a,b,c,e) in enumerate(((-x,x,-y,-y+t),(-x,x,y-t,y),(-x,-x+t,-y+t,y-t),(x-t,x,-y+t,y-t))):
        if i==3 and r.random()<.5: m.block(a+t*.7,b,c,e,0,3.2,(.05,)*4,0,0,8); continue
        F=m.block(a,b,c,e,0,r.uniform(4,9.5),(.12,.12,.12,.12) if i<2 else (.12,.12,0,0),.6,.9,8,r.uniform(.2,.8)); [slits(m,r,f,2) for f in F]
        if r.random()<.5 and i<2: m.slots(F[0 if i==0 else 2],.1,.9,.35,.82,1.8,.8)
        clutter(m,r,4); extras(m,r,3)
def mid(m,r,w,d):
    x,y=w/2,d/2; z=0; tone=r.uniform(.3,.7); n=r.randint(2,4)
    X=[-x,x,-y,y]
    for i in range(n):
        h=r.uniform(7,13)*(1-.12*i); sl=[r.choice((.1,.2,.55)) for _ in range(4)]
        F=m.block(*X,z,z+h,sl,1.,1.1,8 if i==0 else 0,tone+r.uniform(-.12,.12)); R=m.roof
        for f in F:
            if (f[1]-f[0]).length>14 and r.random()<.6: m.slots(f,.1,.9,.22,.82,2.3,1.2)
            else: slits(m,r,f,3)
        clutter(m,r,5); m.roof=R; relief(m,r,3); m.roof=R; extras(m,r,3); m.roof=R
        own=random.Random(r.random())
        if m.lod<2:
            for f in F:
                if i==0: m.band(f,.9,.05,.5)
                elif own.random()<.4: m.ribs(f,.04,.96,0,.7,max(3,int((f[1]-f[0]).length/6)),.9)
        X=[R[0]+r.uniform(1,(R[1]-R[0])*.22),R[1]-r.uniform(1,(R[1]-R[0])*.22),R[2]+r.uniform(1,(R[3]-R[2])*.22),R[3]-r.uniform(1,(R[3]-R[2])*.22)]; z=R[4]
        if X[1]-X[0]<9 or X[3]-X[2]<9: break
def wall(m,r,w,d):
    x,y=w/2,d/2; F=m.block(-x,x,-y,y,0,15,(0,0,.22,.22),1.2,1.4,12,.45)
    if m.lod<2: m.band(F[0],.80,.05,.6); m.band(F[0],.12,.04,.45); m.ribs(F[2],.02,.98,0,.75,6,1.2)
    if not m.lod:
        for i in range(9):
            with m.shut(2): m.window(F[0],(i+.5)/9,.60,.7,1.5,False)
    for i in range(3):
        a=-x+w*(i+.5)/3; m.block(a-2.2,a+2.2,-y-1.6,-y+4,0,13,(.05,.05,.3,0),0,0,12,.55)
def channel(m,r,w,d):
    x,y=w/2,d/2; m.block(-x,x,-y,-y+2.2,0,9,(0,0,.1,.0),0,0,8,.5); m.block(-x,x,y-2.2,y,0,9,(0,0,0,.1),0,0,8,.5); m.block(-x,x,-y+2.2,y-2.2,0,6.4,(0,)*4,0,0,8,.35)
def residence(m,r,w,d):
    X=[-w/2,w/2,-d/2,d/2]; z=0
    for i,(h,a,b,c,e) in enumerate(((20,.75,.75,.9,.5),(17,.5,.5,.8,.4),(15,.45,.45,.75,.35),(12,.35,.35,.6,.3))):
        F=m.block(*X,z,z+h,(a,b,c,e),1.8,1.6,14 if i==0 else 0,.5+.06*(i%2)); R=m.roof
        for k,f in enumerate(F):
            L=(f[1]-f[0]).length; n=max(1,int(L/44))
            for q in range(n):
                u0=(q+.12)/n; u1=(q+.88)/n
                if (q+k+i)%4!=3: m.slots(f,u0,u1,.16,.8,4.2,3.4,.5)
            if m.lod<2:
                m.band(f,.90,.035,.9); m.band(f,.06,.03,.7)
                if not m.lod:
                    for q in range(int(L/5.5)):
                        u=(q+.5)/int(L/5.5)
                        if q%4!=1:
                            with m.shut(2): m.window(f,u,.835,1.1,1.3,False)
        # buttress wings break up each tier
        for q in range(5):
            bw=r.uniform(12,26); bx=r.uniform(X[0]+8,X[1]-bw-8); m.block(bx,bx+bw,X[2]-r.uniform(4,12),X[2]+h*c+5,z,z+h*r.uniform(.5,.92),(.18,.18,.8,0),1.2,1.,14 if i==0 else 0,.55)
        m.roof=R; clutter(m,r,14); m.roof=R; relief(m,r,8); m.roof=R; extras(m,r,16); m.roof=R
        W,D=R[1]-R[0],R[3]-R[2]; X=[R[0]+W*.07,R[1]-W*.09,R[2]+D*.08,R[3]-D*.05]; z=R[4]
    F=m.block(X[0]+8,X[1]-8,X[2]+6,X[3]-6,z,z+9,(.3,.3,.5,.2),1.5,1.2,0,.6); m.slots(F[0],.1,.9,.2,.8,3.6,2.6,.5)
    # the great portal: a pillared porch in deep shade on the plaza side, with a wide flight of steps
    y=-d/2; F=m.block(-34,34,y-15,y+10,0,3.2,(0,)*4,0,0,14,.6); n=11
    if m.lod<2:
        for i in range(8):
            with m.sink(3,-1): m.block(-30-i*.5,30+i*.5,y-15-(i+1)*.75,y-15-i*.75,-1,3.0-i*.4,(0,)*4,0,0,8,.6)
    for i in range(n+1):
        X0=-31+62*i/n-1.15; m.block(X0,X0+2.3,y-13.5,y-10.2,3.2,20,(.0,.0,.03,.0),0,0,0,.6)
    F=m.block(-35,35,y-15,y+12,20,27,(.25,.25,.45,0),1.2,1.,0,.62)
    if m.lod<2: m.band(F[0],.12,.16,.7); m.ribs(F[0],.03,.97,.3,.95,22,.7,.4)
    G=(Vector((-33,y-.6,3.2)),Vector((33,y-.6,3.2)),Vector((-33,y-.6,20)),Vector((33,y-.6,20))); m.panel(G,0,1,0,1,1.,.05,4.)
def spine(m,r,w,d):
    """Tall split blades, long and narrow."""
    x,y=w/2,d/2
    m.block(-x,x,-y,y,0,9,(.3,)*4,1.5,1.2,12,.45)
    for a,b,h,s in((-x*.72,-x*.12,58,.12),(x*.05,x*.6,66,.1)):
        m.block(a,b,-y*.92,y*.86,7,7+h,(s,s*.6,.55,.95),1.,1.2,0,.62)
        m.block(a+1,b-1,-y*.96,y*.3,7,7+h*.55,(.02,.02,.45,1.4),1.,1.,0,.5)
    for k in range(4): m.block(-x*.1+k*2.4-4,-x*.1+k*2.4-2.8,-y*.98,y*.9,7,24+k*3,(0,0,.4,.5),0,0,0,.4)
    if m.lod<2:   # low halls at the foot, and fins of shadow up the long sides
        for sg in(-1,1):
            for k in range(6):
                a=-y+12+k*(2*y-24)/6; m.folds.append((3,lambda p,Q: Vector((p.x,p.y,min(p.z,0))))); F=m.block(min(sg*x*.80,sg*(x+7)),max(sg*x*.80,sg*(x+7)),a,a+17,0,r.uniform(9,14),(.12,)*4,.8,1.,12,r.uniform(.4,.65)); R=m.roof
                m.slots(F[1 if sg>0 else 3],.1,.9,.3,.8,2.4,1.); clutter(m,r,3); m.roof=R; extras(m,r,2); m.folds.pop()
def keep(m,r,w,d):
    x,y=w/2,d/2; F=m.block(-x,x,-y,y,0,22,(.4,)*4,2,1.8,12,.5)
    for f in F: m.slots(f,.12,.88,.2,.78,3.8,2.8,.5); m.lod<2 and (m.band(f,.88,.05,.8),m.band(f,.06,.05,.7))
    x0,x1,y0,y1,z=m.roof; R=m.roof; clutter(m,r,16); m.roof=R; relief(m,r,8); m.roof=R; extras(m,r,10); a=(x1-x0)*.24;b=(y1-y0)*.24
    F=m.block(x0+a,x1-a,y0+b,y1-b,z,z+38,(.16,.16,.16,.16),1.6,1.5,0,.6); [m.slots(f,.2,.8,.45,.93,2.2,1.5) for f in F]
    for sx in(0,1):
        for sy in(0,1): m.block(x0+sx*(x1-x0-a*.8),x0+a*.8+sx*(x1-x0-a*.8),y0+sy*(y1-y0-b*.8),y0+b*.8+sy*(y1-y0-b*.8),z,z+14,(.12,)*4,1,1,0,.45)

def stall(m,r,w,d):
    """Market pitch: shade cloth, counter, sacks and jars."""
    x,y=w/2,d/2
    if m.lod==2: m.mat=.5; m.tone=r.random(); m.block(-x,x,-y,y,2.,2.4,(0,)*4); m.mat=1.; return
    m.roof=(-x,x,-y,y,0); m.cloth(-x+.3,x-.3,-y+.3,y-.3,0,r); m.block(-x+.6,x-.6,-y+.5,-y+1.2,0,.95,(0,)*4,0,0,1,.4)
    for _ in range(3): q=r.uniform(-x+.8,x-1.4); h=r.uniform(.5,.9); m.block(q,q+.8,y-1.5,y-.8,0,h,(.05,)*4,0,0,1,r.uniform(.1,.5))
    m.mat=.75
    for _ in range(5): m.drum(r.uniform(-x+.7,x-.7),r.uniform(-y+1.6,y-.8),0,r.uniform(.2,.34),r.uniform(.5,.95),6,.55,False)
    m.mat=1.
def crates(m,r,w,d):
    if m.lod==2: m.block(-w/3,w/3,-d/3,d/3,0,1.2,(0,)*4); return
    for _ in range(9):
        a=r.uniform(.6,1.3); x,y=r.uniform(-w/2,w/2-a),r.uniform(-d/2,d/2-a); m.block(x,x+a,y,y+a*.8,0,a*r.uniform(.6,.9),(.02,)*4,0,0,1,r.uniform(.1,.6))
def prism(m,x,y,z0,z1,r0,r1,n=8,cap=0.,turn=.5,base=0.):
    """Upright round thing (silo, stack, slab). Kept in every version, so it always throws its shadow."""
    import math
    P=[[Vector((x+math.cos((i+turn)/n*math.tau)*q,y+math.sin((i+turn)/n*math.tau)*q,k)) for i in range(n)] for q,k in((r0,z0-base),(r0,z0),(r1,z1))]
    for A,B in zip(P if base else P[1:],P[1:] if base else P[2:]):
        for i in range(n): j=(i+1)%n; m.quad(A[i],A[j],B[j],B[i])
    t=P[2]
    for i in range(1,n-2,2): m.quad(t[0],t[i],t[i+1],t[i+2],cap)
def key(p): return (round(p.x,3),round(p.y,3),round(p.z,3))
def turned(m,x,y,prof,far,n=16,cap=0.,edge=False,mat=None):
    """Round thing turned from a profile [(radius,height)...]. From the second version on it is an eight-sided one with the simple
    profile `far`; the fine one settles onto that shape first."""
    import math
    def radius(z):
        for (a,za),(b,zb) in zip(far,far[1:]):
            if z<=zb+1e-6: return a+(b-a)*max(0,z-za)/max(1e-6,zb-za)
        return far[-1][0]
    fine=not(m.plain or m.thin or m.lod); k=n if fine else 8; P=prof if fine else far; T={}
    def at(i,q,z):
        a=(i+.5*n/8)/n*math.tau; v=Vector((x+math.cos(a)*q,y+math.sin(a)*q,z))
        if fine:
            o=math.tau/8; w=(a-o/2)%o; R=radius(z)*math.cos(o/2)/math.cos(w-o/2); T[key(v)]=Vector((x+math.cos(a)*R,y+math.sin(a)*R,min(z,far[-1][1])))
        return v
    G=[[at(i*n//k,q,z) for i in range(k)] for q,z in P]
    with m.fold(1,lambda p,Q: T.get(key(p),p)):
        m.soft=m.mat==.5
        for A,B in zip(G,G[1:]):
            for i in range(k): j=(i+1)%k; m.quad(A[i],A[j],B[j],B[i],edge=edge)
        m.soft=0; t=G[-1]
        for i in range(1,k-2,2): m.quad(t[0],t[i],t[i+1],t[i+2],cap,edge=False)
def silo(m,x,y,z,q,h,ladder=True):
    """Spice store: a blunt cone of cast stone with a sunken cap, cut by tall slots."""
    import math
    t=m.mat; m.mat=1.; a=q*.70; prof=[(q,z),(q*.93,z+h*.18),(q*.85,z+h*.45),(q*.77,z+h*.75),(a,z+h),(a*.99,z+h+.12),(a*.80,z+h+.12),(a*.78,z+h-.5)]
    turned(m,x,y,prof,[(q,z),(a,z+h)],16,.25)
    if m.lod<2 and not m.thin:
        n=4
        for i in range(n):
            c=(i+.25)/n*math.tau; d=Vector((math.cos(c),math.sin(c),0)); e=Vector((-d.y,d.x,0)); w=q*.13; at=lambda u,k:Vector((x,y,z+h*k))+d*(q+(a-q)*k-q*.045)+e*u
            F=(at(-w,.30),at(w,.30),at(-w*.8,.88),at(w*.8,.88)); m.panel(F,0,1,0,1,1.,.10,1.4)
    m.mat=t
def pipe(m,a,b,q=.16):
    """Straight pipe along x, y or z, with a collar at each end."""
    if m.lod or m.thin: return
    R=m.roof if hasattr(m,"roof") else None; t=m.mat; m.mat=.75
    lo=[min(u,v) for u,v in zip(a,b)]; hi=[max(u,v) for u,v in zip(a,b)]
    with m.sink(2,-9): m.block(lo[0]-q,hi[0]+q,lo[1]-q,hi[1]+q,lo[2]-q,hi[2]+q,(0,)*4)
    if not m.plain:
        with m.sink(1,-9):
            for c in(a,b): m.block(c[0]-q*1.6,c[0]+q*1.6,c[1]-q*1.6,c[1]+q*1.6,c[2]-q*1.6,c[2]+q*1.6,(0,)*4)
    m.mat=t; m.roof=R
def kitbags(m,r,x0,x1,y0,y1,n,z=0):
    """What stands around a camp: jars, crates, rolled cloth."""
    r=random.Random(r.random())
    if m.lod or m.plain or m.thin: return
    t,k=m.mat,m.tone
    with m.sink(1,z):
        for _ in range(n):
            x,y=r.uniform(x0,x1),r.uniform(y0,y1); c=r.random()
            if c<.5: m.mat=.75; m.drum(x,y,z,r.uniform(.2,.34),r.uniform(.6,1.),8,.55,False)
            elif c<.8: m.mat=1.; a=r.uniform(.5,1.); m.block(x-a/2,x+a/2,y-a*.4,y+a*.4,z,z+a*.7,(.02,)*4,0,0,.5,r.uniform(.05,.4))
            else: m.mat=.5; m.tone=r.random(); a=r.uniform(.9,1.6); m.block(x-a/2,x+a/2,y-.2,y+.2,z,z+.36,(.1,.1,.35,.35))
    m.mat,m.tone=t,k
def tunnel(m,x0,x1,y,h,hoops,z=0):
    """Cloth drawn over hoops: it sags between them and gathers at the foot."""
    import math
    fine=not(m.lod or m.thin); N,K=(10,hoops*4) if fine else (4,1); T={}; C=[(math.cos(math.pi*i/4),math.sin(math.pi*i/4)) for i in range(5)]
    def at(i,k):
        f=i/N; u=k/K; a=math.pi*f; hang=math.sin(math.pi*((u*hoops)%1)) if fine else 0; g=1-.085*hang*(.35+.65*math.sin(a)); flare=1+.06*(1-math.sin(a))**3*(1+.6*hang)
        v=Vector((x0+(x1-x0)*u,-y*math.copysign(abs(math.cos(a))**.8,math.cos(a))*(1-.03*hang)*flare,z+h*math.sin(a)**.85*g))
        if fine:
            q=f*4; c=min(3,int(q)); A=lambda i:Vector((v.x,-y*math.copysign(abs(C[i][0])**.8,C[i][0]) if abs(C[i][0])>1e-6 else 0,z+h*max(0,C[i][1])**.85)); T[key(v)]=A(c).lerp(A(c+1),q-c)
        return v
    G=[[at(i,k) for i in range(N+1)] for k in range(K+1)]; m.soft=1
    with m.fold(2,lambda p,Q: T.get(key(p),p)):
        for A,B in zip(G,G[1:]):
            for i in range(N): m.quad(A[i],B[i],B[i+1],A[i+1],edge=False)
        m.soft=0
        for g,sg in((G[0],-1),(G[-1],1)):
            for i in range(N//2):
                a,b,c,d=g[i],g[N-i],g[N-i-1],g[i+1]
                if (c-d).length<1e-4: c=d+Vector((0,1e-3,0))
                m.quad(*((a,b,c,d) if sg>0 else (b,a,d,c)),edge=False)
def flap(m,x,w,h,sg=1,z=0):
    """Tent door: dark way in, a rolled flap beside it and an awning on two poles."""
    if m.lod: return
    F=(Vector((x,-w/2*sg,z)),Vector((x,w/2*sg,z)),Vector((x,-w/2*sg,z+h)),Vector((x,w/2*sg,z+h)))
    with m.shut(2): m.panel(F,0,1,0,1,1.,.06,1.8)
    if m.plain or m.thin: return
    t,k=m.mat,m.tone; m.mat=.5
    a,b=x+.02*sg,x+2.3*sg; Q=[Vector((a,-w*.75*sg,z+h+.25)),Vector((b,-w*.8*sg,z+h-.12)),Vector((b,w*.8*sg,z+h-.12)),Vector((a,w*.75*sg,z+h+.25))]; M1,M2=(Q[0]+Q[3])/2-Vector((0,0,.12)),(Q[1]+Q[2])/2-Vector((0,0,.2)); dn=Vector((0,0,.03))
    with m.fold(1,lambda p,q: Vector((x,p.y,p.z))):
        for q in((Q[0],Q[1],M2,M1),(M1,M2,Q[2],Q[3])): m.quad(*q,edge=False); m.quad(*[v-dn for v in q[::-1]],.35,edge=False)
        m.mat=.75
        for v in(Q[1],Q[2]): m.block(v.x-.05,v.x+.05,v.y-.05,v.y+.05,z,v.z,(0,)*4)
    m.mat,m.tone=t,k
def tent(m,r,w,d):
    """Survey shelters: a cloth tunnel over hoops, a longer one with a porch, and a low round shell with a vent."""
    m.mat=.5; m.tone=r.random(); m.roof=(-w/2,w/2,-d/2,d/2,0)
    if w>10: tunnel(m,-w/2+.3,w/2-2.6,2.9,2.35,5); flap(m,w/2-2.6,1.7,1.6); tunnel(m,-w/2+1.4,-w/2+4.4,3.65,1.7,1); kitbags(m,r,w/2-2.2,w/2-.5,-3,-1.4,5); kitbags(m,r,-.5,2,2.9,3.4,4)
    elif w>7.6: tunnel(m,-w/2+.3,w/2-2.2,2.8,2.25,3); flap(m,w/2-2.2,1.6,1.55); kitbags(m,r,w/2-2,w/2-.4,1.2,3,5); kitbags(m,r,-3,0,-3.2,-2.8,3)
    else:
        q=3.25; turned(m,-.2,0,[(q*1.04,0),(q*.985,.35),(q*.93,.85),(q*.80,1.35),(q*.62,1.8),(q*.40,2.12),(q*.20,2.28),(q*.17,2.5),(q*.10,2.5)],[(q,0),(q*.90,.95),(q*.55,1.9),(q*.15,2.35)],16,.8)
        flap(m,-.2+q*.93,1.5,1.35)
        kitbags(m,r,1.4,3.2,1.5,3.,6)
    m.mat=1.
def pad(m,r,w,d):
    """Landing pad: a stepped stone octagon with inlaid rings, beacons, fuel posts and a ramp."""
    import math
    R=w/2-1; m.tone=.42; prism(m,0,0,0,.7,R,R-.25,8,0.,.5,8); m.tone=.62; prism(m,0,0,.7,1.25,R-1.6,R-1.8,8,0.)
    def ring(a,b,z,n,dark,tone,skip=0):
        m.tone=tone
        for i in range(n):
            if skip and i%skip==0: continue
            c,e=[(i+k)/n*math.tau for k in(.03,.97)] if skip else (i/n*math.tau,(i+1)/n*math.tau); m.quad(*[(math.cos(t)*q,math.sin(t)*q,z) for q,t in((a,c),(b,c),(b,e),(a,e))],dark,edge=False)
    ring(R*.60,R*.66,1.29,32,.30,.3); ring(R*.26,R*.29,1.29,32,.30,.3); ring(R*.34,R*.55,1.28,24,.12,.35,3)
    m.tone=.5; m.block(-4,4,-R-2.,-R*.86,0,1.2,(0,0,2.6,0),0,0,6)
    for i in range(8):
        a=(i+.5)/8*math.tau; X,Y=math.cos(a)*(R-1.1),math.sin(a)*(R-1.1); m.mat=1.; m.tone=.45; k=5.6 if i%2 else 2.6; m.block(X-1.,X+1.,Y-1.,Y+1.,.7,k,(.13,)*4)
    m.mat=1.; kitbags(m,r,R*.45,R*.6,-R*.72,-R*.62,6,1.25); kitbags(m,r,-R*.72,-R*.66,-3,2,6,1.25)
def hull(m,sec,edge=True,cap=0.):
    """Skin through cross-sections [(x, half width, bottom, top, squareness)], twelve panels round."""
    import math
    n=12; G=[]
    for x,hw,b,t,sq in sec:
        g=[]
        for i in range(n):
            a=(i+.5)/n*math.tau; c,z=math.cos(a),math.sin(a); g.append(Vector((x,math.copysign(abs(c)**sq,c)*hw,(b+t)/2+math.copysign(abs(z)**sq,z)*(t-b)/2)))
        G.append(g)
    for A,B in zip(G,G[1:]):
        for i in range(n): j=(i+1)%n; m.quad(A[i],A[j],B[j],B[i],edge=edge)
    for g,sg in((G[0],-1),(G[-1],1)):
        q=g if sg>0 else g[::-1]
        for i in range(1,n-2,2): m.quad(q[0],q[i],q[i+1],q[i+2],cap,edge=False)
def beam(m,a,b,wa,wb,ha=None,hb=None):
    """A tapering limb from a to b: wide wa and high ha at a, wb and hb at b."""
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); s=d.cross(Vector((1,0,0))) ; s=(s if s.length>.2 else d.cross(Vector((0,1,0)))).normalized(); t=Vector((1,0,0)); t=(t-d*t.dot(d)).normalized(); ha=ha or wa; hb=hb or wb
    P=[[p+t*(i*w/2)+s*(j*h/2) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))] for p,w,h in((a,wa,ha),(b,wb,hb))]
    if (P[0][1]-P[0][0]).cross(P[0][3]-P[0][0]).dot(d)<0: P=[q[::-1] for q in P]
    for i in range(4): j=(i+1)%4; m.quad(P[0][i],P[0][j],P[1][j],P[1][i])
    m.quad(*P[1]); m.quad(*P[0][::-1])
def wheel(m,x,y,z,q,w,n=8):
    """A round joint lying along x."""
    P=[[Vector((X,y+math.cos((i+.5)/n*math.tau)*q,z+math.sin((i+.5)/n*math.tau)*q)) for i in range(n)] for X in(x-w,x+w)]
    m.soft=1; [m.quad(P[0][i],P[0][(i+1)%n],P[1][(i+1)%n],P[1][i],edge=False) for i in range(n)]; m.soft=0
    for g in(P[0][::-1],P[1]):
        for i in range(1,n-2,2): m.quad(g[0],g[i],g[i+1],g[i+2],edge=False)
def wrap(m,uv):
    """Give the last face its place on the whole surface, so plates run on round a curve instead of starting anew on every facet."""
    m.u[-4:]=uv; m.z[-4:]=[(0,0)]*4
def lathe(m,x,y,prof,n,dark=()):
    """Round thing turned from a profile, shaded smooth where it bends gently. dark: bands that lie in shade."""
    G=[[Vector((x+math.cos((i+.5)/n*math.tau)*q,y+math.sin((i+.5)/n*math.tau)*q,z)) for i in range(n)] for q,z in prof]; m.soft=1
    c=max(q for q,_ in prof)*math.tau/n; h=0.
    for k,(A,B) in enumerate(zip(G,G[1:])):
        e=h+math.dist(prof[k],prof[k+1])
        for i in range(n): j=(i+1)%n; m.quad(A[i],A[j],B[j],B[i],.62 if k in dark else 0.); wrap(m,[(i*c,h),(i*c+c,h),(i*c+c,e),(i*c,e)])
        h=e
    m.soft=0; return G
def disc(m,x,y,z,q,n,dark,up=True):
    P=[Vector((x+math.cos((i+.5)/n*math.tau)*q,y+math.sin((i+.5)/n*math.tau)*q,z)) for i in range(n)]; P=P if up else P[::-1]
    for i in range(1,n-2,2): m.quad(P[0],P[i],P[i+1],P[i+2],dark,edge=False)
def skin(m,sec,cap=0.):
    k=len(m.f); m.soft=1; hull(m,sec,cap=cap); m.soft=0; ring=sum((Vector(m.v[m.f[k+i][1]])-Vector(m.v[m.f[k+i][0]])).length for i in range(12))/12
    for q in range(12*(len(sec)-1)):
        f=k+q; i=q%12; x0,x1=m.v[4*f][0],m.v[4*f+3][0]; m.u[4*f:4*f+4]=[(x0+40,i*ring),(x0+40,(i+1)*ring),(x1+40,(i+1)*ring),(x1+40,i*ring)]; m.z[4*f:4*f+4]=[(0,0)]*4
def lander(m,r,w,d):
    """A parked lander: one blunt, heavy mass, wide and low, its flanks cut by deep intakes. No wings, no glass, nothing pointed."""
    m.mat=.75; L=w/2; S=.50; m.tone=.14
    P=[(-L*.98,4.4,3.2,5.2),(-L*.90,5.6,2.6,6.4),(-L*.55,6.6,2.3,7.5),(-L*.10,7.0,2.2,7.7),(L*.35,6.7,2.25,7.0),(L*.68,5.7,2.45,5.9),(L*.88,4.4,2.8,4.9),(L*.95,3.3,3.1,4.4)]
    skin(m,[(x,a,b,t,S) for x,a,b,t in P])
    def wid(x):
        for (a,p,_,_),(b,q,_,_) in zip(P,P[1:]):
            if x<=b: return p+(q-p)*(x-a)/(b-a)
    if not m.lod: # frames that stand proud of the hull
        m.tone=.13
        with m.fold(2,lambda p,Q: Vector((p.x,p.y*.95,4.9+(p.z-4.9)*.95))):
            for x,hw,b0,t0 in((-L*.80,5.95,2.5,6.72),(L*.12,6.88,2.22,7.4),(L*.70,5.55,2.5,5.8)): hull(m,[(x-.3,hw+.2,b0-.1,t0+.2,S),(x+.3,hw+.2,b0-.1,t0+.2,S)])
            if not m.plain and not m.thin:
                m.tone=.06; [m.block(x-.2,x+.2,-2.8,2.8,7.0,8.7,(.05,.05,.52,.52)) for x in(-6.2,-4.4,-2.6)]; m.tone=.14; m.block(L*.30,L*.52,-1.6,1.6,6.2,7.35,(.3,.9,.4,.4))
    m.tone=.05; m.block(-L*.72,L*.10,-2.3,2.3,6.9,8.6,(.25,1.7,.55,.55)) # low back
    m.tone=.10; m.block(-L*.60,L*.40,-3.2,3.2,1.35,2.6,(-.4,-.7,-.3,-.3)) # keel
    for sg in(-1,1):
        m.tone=.18
        for i in range(5): # thick ribs between the intakes
            x=-L*.62+i*2.35; y=wid(x)*sg; a,b=sorted((y*.80,y*1.045)); m.block(x-.32,x+.32,a,b,3.1,6.35,(.02,.02,.10 if sg<0 else 0,.10 if sg>0 else 0))
        if m.lod<2:
            for i in range(4):
                x0,x1=-L*.62+i*2.35+.34,-L*.62+(i+1)*2.35-.34; a,b=(x0,x1) if sg<0 else (x1,x0); G=[Vector((x,sg*(wid(x)*.985),z)) for z in(3.7,5.7) for x in(a,b)]; m.panel(G,0,1,0,1,1.,.10,2.6)
            a,b=(L*.42,L*.64) if sg<0 else (L*.64,L*.42); G=[Vector((x,sg*wid(x)*.99,z)) for z in(4.25,4.65) for x in(a,b)]; m.panel(G,0,1,0,1,.94,.08)
        for X in(-L*.52,L*.42): # squat braced legs
            y=sg*4.3; m.tone=.08; m.block(X-.75,X+.75,y-.6,y+.6,0,2.9,(-.06,)*4); m.block(X-1.25,X+1.25,y-1.05,y+1.05,-.25,.22,(.8,)*4)
    if m.lod<2:
        G=[Vector((-L*.985,y,z)) for z in(3.45,4.95) for y in(2.0,-2.0)]; m.panel(G,0,1,0,1,1.,.06,3.4)
        m.tone=.3; t=Vector((0,0,.16)); a,b,c,e=[Vector(v) for v in((-L*.98,1.8,3.45),(-L*.98,-1.8,3.45),(-L*1.36,-1.8,.12),(-L*1.36,1.8,.12))]; m.quad(a,b,c,e); m.quad(e-t,c-t,b-t,a-t); m.quad(a,e,e-t,a-t); m.quad(b,b-t,c-t,c)
        G=[Vector((L*.955,y,z)) for z in(3.5,3.95) for y in(-2.4,2.4)]; m.panel(G,0,1,0,1,.94,.05)
    m.mat=1.
def hall(m,r,w,d):
    """Camp hall: the first solid building, with stores, tanks and a radio mast."""
    x,y=w/2,d/2; F=m.block(-x,x*.55,-y,y*.6,0,6.6,(.30,.12,.42,.25),.8,.9,8,.5); R=m.roof; m.slots(F[0],.08,.72,.3,.82,2.,.9); [slits(m,r,f,3) for f in F[1:]]; door(m,r,F[1]); clutter(m,r,4); m.roof=R; extras(m,r,4)
    G=m.block(-x*.7,-x*.05,-y*.5,y*.25,5.6,11.5,(.38,.10,.30,.10),.6,.7,0,.6); m.slots(G[0],.15,.85,.35,.85,1.6,.7)
    G=m.block(x*.45,x,-y*.75,y*.3,0,4.,(.05,.2,.1,.1),.35,.5,8,.35); door(m,r,G[0]); extras(m,r,2)
    m.mat=.75
    for i in range(3): silo(m,-x*.6+i*4.3,y*.80,0,1.65,4.4,i==1)
    m.mat=1.; m.block(x*.62,x*.62+1.5,y*.45,y*.45+2.6,0,15,(.03,.06,.05,.09),0,0,3,.45)
def shed(m,r,w,d):
    """First workshop: thick walls under a beamed lean-to roof, a cloth awning, a water tank and work lying about."""
    x,y=w/2,d/2; m.tone=r.uniform(.25,.6); c=x*.30; h=r.uniform(3.6,4.3); F=m.block(-x+.3,c,-y+1.8,y,0,h,(.22,.12,.06,.25),.45,.5,5); R=m.roof; door(m,r,F[0]); [slits(m,r,f,1,(.45,.6)) for f in F[1:]]
    if m.lod<2: m.panel(F[0],.55,.9,0,.62,1.,.05,1.8)
    if not m.lod and not m.plain:
        with m.flat(1,F[0]):
            for i in range(8): X=-x+.8+(c+x-1.3)*i/7; m.block(X-.09,X+.09,-y+1.45,-y+1.95,h-.95,h-.75,(0,)*4)   # beam ends
    m.roof=R; relief(m,r,1); m.roof=R; extras(m,r,1); m.roof=R; m.tone=.5; G=m.block(-x+.3,-x+.3+(c+x)*.45,y*.1,y-.15,h-.6,h+1.7,(.30,.08,.10,.25),.3,.4,0,r.uniform(.3,.7)); slits(m,r,G[0],1)
    m.roof=(-x,x,-y,y,0); m.cloth(-x+.6,c-.3,-y,-y+1.9,0,r); q=min(1.7,(x-c)*.42); silo(m,c+q+.7,y-q-.5,0,q,h*.95); pipe(m,(c-.2,y-q-.5,h*.7),(c+.9,y-q-.5,h*.7),.09)
    m.cloth(c+.5,x-.1,-y+.5,y-2*q-1.,0,r); m.roof=(c+.6,x-.6,-y+.6,y-2*q-1.4,0); clutter(m,r,1); kitbags(m,r,c+.8,x-.5,-y+.7,0,8); kitbags(m,r,-x+.8,c-.4,-y+.4,-y+1.2,5)
def works(m,r,w,d):
    """Workshops: a battered hall, blunt spice stores, and leaning blades that show from far away."""
    x,y=w/2,d/2; big=w*d>900; m.block(-x,x,-y,y,0,.45,(0,)*4,0,0,8,.35)
    h=r.uniform(6,8)*(1.3 if big else 1); cut=x*r.uniform(.15,.35); F=m.block(-x,cut,-y,y*.55,0,h,(.28,.12,.45,.2),.9,1.,0,.4); R=m.roof; m.slots(F[0],.05,.95,.3,.84,2.2,1.1); [slits(m,r,f,3) for f in F[1:]]; door(m,r,F[1]); relief(m,r,3); m.roof=R; clutter(m,r,5); m.roof=R
    n=2 if big else 1; W=(R[1]-R[0])
    for i in range(n): # great blades that lean back from the desert, split by a slot
        X=R[0]+W*(i+.5)/n+r.uniform(-.06,.06)*W; q=W*(.17 if big else .24); H=h+r.uniform(8,11)*(1.35 if big else 1); Y0,Y1=R[2]+(R[3]-R[2])*.18,R[3]-.3
        G=m.block(X-q,X+q,Y0,Y1,R[4]-.2,H,(.07,.07,.42,.03),.5,.7,0,.5+.12*i); T=m.roof; m.slots(G[1],.12,.62,.12,.62,2.,1.2); m.slots(G[3],.38,.88,.12,.62,2.,1.2)
        with m.shut(3) if m.lod<2 else m.shut(9):
            if m.lod<2: m.panel(G[0],.36,.64,.18,.90,1.,.06,2.4)
        m.roof=T; clutter(m,r,1)
    q=min(3.3,(x-cut)*.42); k=max(2,int((2*y-1.5)/(q*2.3))); H=r.uniform(6,8.5)*(1.25 if big else 1)
    for i in range(k): X,Y=(cut+x)/2+(.3 if i%2 else -.3),-y+q+.7+i*q*2.3; silo(m,X,Y,.45,q,H*(1 if i%2 else .86),i==0); pipe(m,(cut-.9,Y,H*.55),(X-q,Y,H*.55),.2)
    kitbags(m,r,cut*.2,cut+q*.5,-y+.3,-y+1.,6,.45)
    m.mat=1.; m.tone=.25; m.block(-x*.9,cut*.9,y*.66,y*.92,.45,r.uniform(2.6,4.2),(.15,.9,.05,.05)); m.roof=(-x*.9,cut,y*.62,y,.45); clutter(m,r,3)
def souk(m,r,w,d):
    """Market: a thick sloped roof slab on deep piers, cut by long slots of light, over a sunken court with some shade cloth."""
    x,y=w/2,d/2; h=r.uniform(5.2,6.4); c=.60; Y=y-2*y*c; n=max(4,round(w/3.6))
    m.block(-x,x,-y,y,0,.4,(0,)*4,0,0,8,.6); F=m.block(-x,x,Y,y,.4,h*.62,(.10,.10,.04,.30),0,0,0,.45); m.slots(F[0],.03,.97,.0,.86,3.4,2.6,.42); [slits(m,r,f,2) for f in F[1:]]
    G=m.block(-x+.2,x-.2,Y-1.6,y-.7,h*.62,h+.9,(.35,.35,-.10,.75),.9,.55,0,.6); R=m.roof
    a,b=R[2]+1.2,R[3]-1.2; k=max(2,int((R[1]-R[0]-2)/3.4)); s=(R[1]-R[0]-2)/k
    if m.lod<2: # rows of slots that let light down
        with m.fold(3,lambda p,Q: Vector((sum(q.x for q in Q)/4,p.y,p.z))):
            for i in range(k): X=R[0]+1+s*(i+.5); m.quad((X-s*.20,a,R[4]+.03),(X+s*.20,a,R[4]+.03),(X+s*.20,b,R[4]+.03),(X-s*.20,b,R[4]+.03),1.,2.4)
    if not m.lod:
        with m.sink(2,R[4]):
            for i in range(k): X=R[0]+1+s*(i+.5); m.block(X+s*.20,X+s*.20+.45,a-.3,b+.3,R[4],R[4]+.75,(0,.8,.2,.2))
    for A,B,t in((-x,-x+w*.24,.5),(x-w*.16,x,.42)): G=m.block(A,B,-y,Y,.4,h*(.95 if t>.45 else .7),(.18,.18,.34,.05),.55,.7,0,t); m.slots(G[0],.12,.88,.06,.62,2.4,1.6); Q=m.roof; clutter(m,r,2); m.roof=Q; relief(m,r,1)
    X0,X1,Y0,Y1=-x+w*.24+.6,x-w*.16-.6,-y+.3,Y-1.9
    if m.lod==2 or Y1-Y0<1.5: return
    k=max(1,int((X1-X0)/4.6)); j=max(1,int((Y1-Y0)/4.2))
    with m.fold(3,lambda p,Q: Vector((p.x,p.y,.3))):
        for a in range(k):
            for b in range(j):
                if r.random()<.62: m.roof=(X0,X1,Y0,Y1,.4); m.cloth(X0+(X1-X0)*a/k+.2,X0+(X1-X0)*(a+1)/k-.2,Y0+(Y1-Y0)*b/j+.2,Y0+(Y1-Y0)*(b+1)/j-.2,.4,random.Random(a*7+b*31+int(w)))
                kitbags(m,r,X0+(X1-X0)*a/k+.5,X0+(X1-X0)*(a+1)/k-.5,Y0+.4,Y1-.4,3,.4)
def scoop(m,r,x0,x1,y0,y1,z,h,n,tone=.5,lean=.30,mouth=(.40,.90)):
    """One wind catcher: a heavy slab that leans back, its whole upper face opened by a deep mouth between thick upright fins, under a blunt brow."""
    s=h-z; F=m.block(x0,x1,y0,y1,z,h,(.09,.09,lean,.03),.7,.8,0,tone); R=m.roof; W=x1-x0
    m.slots(F[0],.09,.91,mouth[0],mouth[1],W/n,1.9,.40)
    m.tone=tone+.08; m.band(F[0],mouth[1]+.01,.09,1.5,.03,.97); m.tone=tone
    m.slots(F[2],.30,.70,.55,.86,2.4,.9); m.roof=R; return F
def airwell(m,r,w,d):
    """Air well: one tall scoop turned to the wind, standing in a low walled yard, with the covered basin its water runs down to."""
    x,y=w/2,d/2; m.tone=.38; m.block(-x,x,-y,y,0,1.1,(.5,)*4,0,0,8,.38); h=19.5
    F=m.block(-x*.80,x*.80,-y*.38,y*.90,1.,7.4,(.22,.22,.24,.10),.8,.9,0,.44); R=m.roof; slits(m,r,F[1],2,(.4,.5)); slits(m,r,F[3],2,(.4,.5)); door(m,r,F[1]); clutter(m,r,2)
    scoop(m,r,-x*.56,x*.56,-y*.26,y*.72,6.6,h,5,.52,.26); clutter(m,r,1)
    for sg in(-1,1): a,b=sorted((sg*x*.50,sg*x*.74)); m.block(a,b,-y*.10,y*.80,7.,13.5,(.30 if sg<0 else .04,.04 if sg<0 else .30,.55,.08),0,0,0,.46) # shoulders that brace it
    G=m.block(-x*.52,x*.52,-y*.92,-y*.44,1.,3.1,(.35,.35,.45,.1),.45,.5,0,.56); T=m.roof # the basin
    if m.lod<2: m.panel(G[0],.38,.62,.12,.72,1.,.05,1.5)
    m.roof=T; relief(m,r,1); q=1.5
    for sg in(-1,1): silo(m,sg*x*.76,-y*.66,1.,q*1.15,4.6,False); pipe(m,(sg*x*.52,-y*.66,2.4),(sg*x*.70,-y*.66,2.4),.14)
    kitbags(m,r,x*.60,x*.9,-y*.3,y*.1,5,1.1)
def greatwell(m,r,w,d):
    """Great well: three giant scoops shoulder to shoulder on a stepped base, with a long slotted basin in front. One of the few big things in a district."""
    x,y=w/2,d/2; m.block(-x,x,-y,y,0,2.2,(.9,.9,.9,.9),0,0,10,.36)
    F=m.block(-x*.93,x*.93,-y*.36,y*.93,2.1,14,(.34,.34,.40,.16),1.2,1.2,0,.46); R=m.roof; m.slots(F[0],.03,.13,.25,.78,2.3,1.2); m.slots(F[0],.87,.97,.25,.78,2.3,1.2); [slits(m,r,f,4) for f in F[1:]]; door(m,r,F[1]); door(m,r,F[3]); m.roof=R; clutter(m,r,4); m.roof=R; relief(m,r,2)
    for i,(c,q,h) in enumerate(((-.50,.23,33),(0,.265,41),(.50,.23,33))): # the middle one stands a little back and higher
        o=0 if i!=1 else .05; scoop(m,r,x*(c-q),x*(c+q),-y*(.27-o),y*(.74+o),12.6,h,5 if i!=1 else 6,.50+.05*(i==1),.24,(.30,.90)); T=m.roof; clutter(m,r,2); m.roof=T; relief(m,r,1)
    for c in(-.745,-.255,.255,.745): m.block(x*c-2.4,x*c+2.4,-y*.31,y*.80,12.6,24,(.12,.12,.62,.10),0,0,0,.42) # piers between them
    G=m.block(-x*.80,x*.80,-y*.94,-y*.44,2.1,6.2,(.4,.4,.55,.1),.8,.7,0,.56); T=m.roof; m.slots(G[0],.04,.96,.18,.80,3.,1.4,.45)
    if m.lod<2: # long lids of light over the water
        a,b=T[2]+1.,T[3]-1.; n=9; s=(T[1]-T[0]-2)/n
        with m.fold(3,lambda p,Q: Vector((sum(q.x for q in Q)/4,p.y,p.z))):
            for i in range(n): X=T[0]+1+s*(i+.5); m.quad((X-s*.18,a,T[4]+.03),(X+s*.18,a,T[4]+.03),(X+s*.18,b,T[4]+.03),(X-s*.18,b,T[4]+.03),1.,2.2)
    for sg in(-1,1): silo(m,sg*x*.89,-y*.72,2.1,2.5,8.5,sg>0); pipe(m,(sg*x*.78,-y*.72,4.),(sg*x*.85,-y*.72,4.),.22)
    kitbags(m,r,-x*.95,-x*.84,-y*.4,0,7,2.2)
def cistern(m,r,w,d):
    """Cistern: a sunk reservoir under a heavy lid. Two blunt drums in a battered wall, ribbed, with only a slit for air: water is never left open to the sky."""
    import math
    x,y=w/2,d/2; F=m.block(-x,x,-y,y,0,4.4,(.55,.55,.55,.55),.9,1.,8,.42); R=m.roof; z=R[4]; q=min(y*.66,x*.42)
    m.slots(F[0],.08,.40,.30,.80,2.4,1.1); m.slots(F[0],.60,.92,.30,.80,2.4,1.1); door(m,r,F[1]); slits(m,r,F[2],2)
    for sg in(-1,1):
        X=sg*x*.44; m.tone=.55; prism(m,X,0,z-.1,z+2.6,q,q*.86,12,.05); m.tone=.60; prism(m,X,0,z+2.6,z+3.5,q*.46,q*.38,12,.0)
        if m.lod<2:
            with m.sink(3,z+1.):
                for i in range(12): # ribs that hold the lid down
                    if i%2: continue
                    a=(i+.0)/12*math.tau; c,e=math.cos(a),math.sin(a); L=[Vector((X+c*u-e*v,e*u+c*v,k)) for u,v,k in((q*.40,-.45,z+3.2),(q*.95,-.6,z+1.9),(q*.95,.6,z+1.9),(q*.40,.45,z+3.2))]; dn=[Vector((X+c*u-e*v,e*u+c*v,z)) for u,v in((q*.46,-.45),(q*1.0,-.6),(q*1.0,.6),(q*.46,.45))]
                    m.quad(*L); m.quad(L[0],dn[0],dn[1],L[1]); m.quad(L[2],dn[2],dn[3],L[3]); m.quad(L[1],dn[1],dn[2],L[2])
            G=[Vector((X+u,-q*.90,k)) for k in(z+.7,z+1.7) for u in(-q*.22,q*.22)]
            with m.shut(3): m.panel(G,0,1,0,1,1.,.25,1.6)
    m.tone=.5; m.block(-x*.09,x*.09,-y*.55,y*.55,z-.1,z+4.4,(.05,.05,.35,.35),.4,.4,0,.5); m.mat=1.
    for sg in(-1,1): pipe(m,(0,sg*y*.30,z+.5),(x*.12,sg*y*.30,z+.5),.2)
    m.roof=R; kitbags(m,r,-x*.75,-x*.6,-y*.78,-y*.68,4,z)
def spiceworks(m,r,w,d):
    """Spice works: a fortress round a deep pit. A harvester is lowered into the pit and stands on its floor, while its carrier rests on the two long walls
    like a lid. Everything tall stands at the two ends, clear of the carrier: machines.py gives the sizes it has to clear (harvester x -17.2..20.9,
    y +-18.2; carrier x +-20, y +-24, underside at 18.8 when docked). Spice goes up the leaning flues at one end; the other end is the low gate."""
    x,y=w/2,d/2; a,b=21.6,19.0; TOP=17.4; m.block(-x,x,-y,y,0,1.2,(.7,)*4,0,0,10,.34)
    m.quad((-a,-b,1.26),(a,-b,1.26),(a,b,1.26),(-a,b,1.26),.72,edge=False) # the floor of the pit, in shade
    for sg in(-1,1): # the long walls that carry the ship
        p,q=sorted((sg*b,sg*(y-.4))); sl=(.03,.03,.13,0.) if sg<0 else (.03,.03,0.,.13); F=m.block(-x+1.4,x-1.4,p,q,1.1,TOP,sl,.5,.5,0,.46 if sg<0 else .44); f=F[0] if sg<0 else F[2]; T=m.roof
        for u0,u1 in((.05,.30),(.70,.95)): m.slots(f,u0,u1,.44,.86,2.5,1.5)
        m.ribs(f,.34,.66,0,.95,5,1.7,.5); m.ribs(f,.04,.31,0,.34,4,1.1,.4); m.ribs(f,.69,.96,0,.34,4,1.1,.4); m.roof=T; m.tone=.36
        for X in(-11.,0.,11.): m.block(X-2.6,X+2.6,*sorted((sg*(b+.15),sg*(b+2.1))),TOP-.3,18.7,(.1,)*4) # pads under the ship's drums and beam
    # the end with the flues: three broad blades, leaning away from the pit
    B=m.block(-x+.8,-a,-b-.2,b+.2,1.1,TOP+1.,(.05,0.,.02,.02),.5,.6,0,.45); m.slots(B[3],.06,.94,.12,.42,2.6,1.4); m.ribs(B[3],.02,.98,.46,.96,9,.9,.4)
    for i,(c,h,q) in enumerate(((-12.6,27.,4.6),(0,32.5,5.4),(12.6,27.,4.6))):
        G=m.block(-x+1.3,-a-.35,c-q,c+q,TOP+.6,h,(.02,.16,.05,.05),.5,1.2,0,.50+.05*(i==1)); T=m.roof; m.slots(G[3],.14,.86,.20,.90,1.9,1.1,.42)
        if m.lod<2: m.quad((T[0]+.3,T[2]+.5,T[4]+.04),(T[1]-.3,T[2]+.5,T[4]+.04),(T[1]-.3,T[3]-.5,T[4]+.04),(T[0]+.3,T[3]-.5,T[4]+.04),1.,3.)
    # the end with the gate: lower, so the pit can be seen into, between two blunt towers that hold the spice
    B=m.block(a,x-.8,-b-.2,b+.2,1.1,11.6,(0.,.14,.02,.02),.5,.6,0,.46); R=m.roof; m.ribs(B[1],.27,.73,0,.92,4,1.3,.5)
    if m.lod<2: m.panel(B[1],.44,.56,0,.62,1.,.10,3.2)
    m.tone=.40; m.block(a+.5,x-1.5,-9.2,9.2,11.5,11.9,(.1,)*4) # the scout flyer's perch: machines.py's flyer stands here, along y
    for Y in(-8.6,-4.3,4.3,8.6): m.tone=.54; m.block(a+.9,x-1.9,Y-.18,Y+.18,11.85,11.97,(0,)*4)
    m.roof=R
    for sg in(-1,1):
        X,Y=24.7,sg*13.4; m.tone=.56; prism(m,X,Y,1.,20.5,3.0,2.8,14,0.); m.tone=.48; prism(m,X,Y,20.5,22.2,2.4,1.5,14,0.)
        if m.lod<2:
            with m.sink(3,1.):
                for i in range(12): t=math.radians(30*i+15); c,e=math.cos(t),math.sin(t); m.tone=.50; m.block(X+c*2.9-.3,X+c*2.9+.3,Y+e*2.9-.3,Y+e*2.9+.3,1.,19.4,(.01,)*4) # upright bands
        G=[f for f in m.block(x-5.6,x-.6,*sorted((sg*17.4,sg*(b+3.4))),1.1,14.6,(0.,.10,.03,.03),.5,.5,0,.44)]; m.slots(G[1],.12,.88,.40,.84,2.,1.2)
    m.tone=.36
    if m.lod<2:
        with m.sink(3,1.3):
            for i in range(7): X=-a+3.2+i*(2*a-6.4)/6; [m.block(X-.6,X+.6,*sorted((sg*(b-.35),sg*(b+.1))),1.2,TOP-1.4,(0,)*4,0,0,0,.30) for sg in(-1,1)] # shallow ribs down the pit
    m.mat=1.; kitbags(m,r,-x+3,-x+9,-y+.2,-y+.9,6,1.2)
def watchtower(m,r,w,d):
    """Watch tower: two leaning blades of stone with a deep cleft between them, tied by a blunt head with one long eye that looks over the desert."""
    x,y=w/2,d/2; F=m.block(-x,x,-y,y,0,7.5,(.34,.34,.34,.34),.9,1.1,8,.42); R=m.roof; m.slots(F[2],.12,.88,.30,.78,2.3,1.2); door(m,r,F[0]); slits(m,r,F[1],2); slits(m,r,F[3],2); m.roof=R; clutter(m,r,3); m.roof=R; relief(m,r,1)
    for sg in(-1,1): # the blades: broad side to the desert, upright inside, leaning in from the ends
        p,q=sorted((sg*1.05,sg*7.6)); G=m.block(p,q,-5.6,5.6,7.2,58,(.075,0,.045,.045) if sg<0 else (0,.075,.045,.045),.3,1.,0,.52); T=m.roof
        for f in(G[0],G[2]): m.slots(f,.30,.70,.16,.70,2.6,1.2,.5)
        f=G[3 if sg<0 else 1]; m.slots(f,.22,.78,.10,.40,2.4,1.1); m.ribs(f,.10,.90,.46,.86,5,.6,.4); m.roof=T
        m.tone=.44; m.block(*sorted((sg*4.4,sg*9.8)),-7.4,7.4,7.2,20,(.40,0,.22,.22) if sg<0 else (0,.40,.22,.22),.4,.7,0,.46) # feet
    m.tone=.30; m.block(-1.2,1.2,-4.6,4.6,7.2,46,(0,)*4,0,0,0,.30)                        # the stair in the cleft, in shade
    for z in(20,33): m.block(-1.4,1.4,-5.0,5.0,z,z+1.6,(0,)*4,0,0,0,.50)                  # ties
    H=m.block(-6.6,6.6,-7.0,7.0,55.5,65,(.16,.16,.20,.20),.5,1.,0,.56); T=m.roof
    for f in(H[0],H[2]): m.panel(f,.08,.92,.36,.62,1.,.12,2.6)                            # the eye
    for f in(H[1],H[3]): m.slots(f,.16,.84,.30,.68,2.2,1.2)
    m.block(-3.2,3.2,-3.8,3.8,64.6,67.4,(.25,)*4,.3,.4,0,.48); m.tone=.62; prism(m,1.6,0,67.2,79,.34,.12,6)
    m.roof=R; m.mat=1.; kitbags(m,r,-x+1.5,-x+5.5,-y-.9,-y-.1,4)
def shiphall(m,r,w,d):
    """Ship hall: the home of a second carrier. The same pit and walls as the spice works, so the ship sits down in the same way, but shut at one end by a
    single great leaning wall and open at the other, where a ramp runs in between two blunt gate towers."""
    x,y=w/2,d/2; a,b=21.6,19.0; TOP=17.4; m.block(-x,x,-y,y,0,1.2,(.7,)*4,0,0,10,.34)
    m.quad((-a,-b,1.26),(a,-b,1.26),(a,b,1.26),(-a,b,1.26),.72,edge=False)
    for sg in(-1,1):
        p,q=sorted((sg*b,sg*(y-.4))); sl=(.03,.03,.13,0.) if sg<0 else (.03,.03,0.,.13); F=m.block(-x+1.4,x-1.4,p,q,1.1,TOP,sl,.5,.5,0,.50); f=F[0] if sg<0 else F[2]; T=m.roof
        m.slots(f,.06,.94,.52,.84,3.4,1.6,.5); m.ribs(f,.04,.96,0,.44,9,1.9,.42); m.roof=T; m.tone=.36
        for X in(-11.,0.,11.): m.block(X-2.6,X+2.6,*sorted((sg*(b+.15),sg*(b+2.1))),TOP-.3,18.7,(.1,)*4)
    W=m.block(-x+.6,-a-.3,-y+1.2,y-1.2,1.1,34,(.06,.02,.13,.13),.6,1.4,0,.54); T=m.roof # the great wall
    m.slots(W[3],.10,.44,.12,.80,2.8,1.5); m.slots(W[3],.56,.90,.12,.80,2.8,1.5); m.slots(W[1],.16,.84,.62,.88,2.6,1.2); m.roof=T
    for c in(-12.5,12.5): m.block(-x+.2,-x+2.6,c-3.0,c+3.0,1.1,26,(.05,0,.10,.10),.2,.6,0,.46)
    m.tone=.30; m.block(-x+.4,-x+2.2,-3.6,3.6,1.1,9.5,(0,)*4,0,0,0,.34); m.roof=T
    for sg in(-1,1): # gate towers
        G=m.block(a+.2,x-.6,*sorted((sg*9.6,sg*(b+4.0))),1.1,22.5,(.02,.14,.08,.08),.5,.9,0,.52); T=m.roof; m.slots(G[1],.16,.84,.44,.86,2.2,1.3); m.panel(G[1],.40,.60,.02,.20,1.,.10,2.2); m.roof=T; clutter(m,r,1)
    m.tone=.44; m.block(a,x-.6,-9.6,9.6,1.1,3.2,(0,.55,0,0),0,0,0,.44)                    # the sill of the ramp
    for Y in(-6.4,-2.1,2.1,6.4): m.tone=.60; m.block(a+.4,x-2.6,Y-.25,Y+.25,3.1,3.5,(0,)*4)
    if m.lod<2:
        m.tone=.34
        with m.sink(3,1.3):
            for i in range(9): X=-a+2.6+i*(2*a-5.2)/8; [m.block(X-.5,X+.5,*sorted((sg*(b-.35),sg*(b+.1))),1.2,TOP-1.4,(0,)*4,0,0,0,.30) for sg in(-1,1)]
    m.mat=1.; kitbags(m,r,x-6.5,x-.8,-y-.1,-y+.7,5,1.2)
def citadel(m,r,w,d):
    """The Citadel: a mountain of cut stone. Four battered tiers, wedge buttresses the height of houses, and one tower split by a slot of shade from foot to crown."""
    x,y=w/2,d/2; X=[-x,x,-y,y]; z=0
    for i,(h,a,b,c,e) in enumerate(((21,.34,.34,.46,.30),(17,.28,.28,.40,.24),(14,.22,.22,.34,.20))):
        F=m.block(*X,z,z+h,(a,b,c,e),1.5,1.5,14 if i==0 else 0,.46+.05*(i%2)); R=m.roof; W=X[1]-X[0]
        for k,f in enumerate(F):
            for u0,u1 in(((.05,.36),(.64,.95)) if k%2==0 else ((.10,.90),)): m.slots(f,u0,u1,.20,.80,3.6,2.6,.5)
            if m.lod<2: m.band(f,.91,.04,.8); m.band(f,.05,.04,.6)
        for sg in(-1,1): # wedges that carry the tier, two on the front and two behind
            c0=sg*W*(.26-.02*i); q=W*.055; m.block(c0-q,c0+q,X[2]-1.5,X[2]+h*c+4,z,z+h*.93,(.10,.10,.62 if i else .50,0),.9,.9,0,.55); m.block(c0-q,c0+q,X[3]-h*e-4,X[3]+1.0,z,z+h*.86,(.10,.10,0,.42),.9,.9,0,.50)
        m.roof=R; clutter(m,r,9-2*i); m.roof=R; relief(m,r,5); m.roof=R; extras(m,r,8-2*i); m.roof=R
        W,D=R[1]-R[0],R[3]-R[2]; X=[R[0]+W*.075,R[1]-W*.075,R[2]+D*.10,R[3]-D*.05]; z=R[4]
    cx,cy=(X[0]+X[1])/2,(X[2]+X[3])/2; p,q=(X[1]-X[0])/2,(X[3]-X[2])/2
    for sg in(-1,1): # the split tower
        a,b=sorted((cx+sg*1.7,cx+sg*p*.80)); G=m.block(a,b,cy-q*.80,cy+q*.80,z-.2,z+49,(.13,0,.12,.10) if sg<0 else (0,.13,.12,.10),1.0,1.6,0,.60); T=m.roof
        for f in(G[0],G[2]): m.slots(f,.26,.74,.10,.82,2.4,1.5,.5)
        m.slots(G[3 if sg<0 else 1],.14,.86,.44,.90,2.6,1.5); m.ribs(G[3 if sg<0 else 1],.10,.90,.04,.38,6,1.0,.4); m.roof=T; clutter(m,r,2)
        S=m.block(*sorted((cx+sg*p*.62,cx+sg*p*1.02)),cy-q*.62,cy+q*.62,z-.2,z+22,(.20,0,.2,.2) if sg<0 else (0,.20,.2,.2),.8,1.,0,.52); T=m.roof; m.slots(S[3 if sg<0 else 1],.16,.84,.34,.84,2.6,1.4); m.roof=T; clutter(m,r,1)
    m.block(cx-1.9,cx+1.9,cy-q*.60,cy+q*.60,z-.2,z+41,(0,)*4,0,0,0,.26)                     # the slot of shade
    m.block(cx-3.6,cx+3.6,cy-q*.72,cy+q*.72,z+43.5,z+46.5,(0,)*4,0,0,0,.66)                 # its one bridge
    for i in range(3): m.tone=.42+.06*i; m.block(-17+3.2*i,17-3.2*i,-y-4.0+1.6*i,-y+13,0,11.5-1.2*i if i else 3.0,(.12,.12,.22,0),.6,.8,8 if i==0 else 0,.44+.06*i) # the gate: a porch, and behind it a dark door
    P=m.block(-9.5,9.5,-y-1.6,-y+12,2.9,14.5,(.10,.10,.10,0),.6,.9,0,.60); m.panel(P[0],.30,.70,0,.78,1.,.16,3.4)
    if m.lod<2:
        for i in range(6):
            with m.sink(3,-1): m.block(-15-i*.5,15+i*.5,-y-4.0-(i+1)*.75,-y-4.0-i*.75,-1,2.7-i*.45,(0,)*4,0,0,8,.6)
    m.mat=1.; kitbags(m,r,-34,-20,-y-1.0,-y-.1,8)
DIRS=[]
for i in range(150):
    z=1-2*(i+.5)/150; a=i*2.399963; DIRS.append(Vector((math.cos(a)*math.sqrt(1-z*z),math.sin(a)*math.sqrt(1-z*z),z)))
random.Random(2).shuffle(DIRS)
NINE=[(.5,.5),(.05,.95),(.95,.95),(.5,.95),(.05,.5),(.95,.5),(.05,.05),(.95,.05),(.5,.05)]; MANY=[((i*.618034+.13)%1*.98+.01,(i*.7548777+.31)%1*.98+.01) for i in range(40)]
# ---- the refuge: what hidden people build in the deep desert. Low, banked with sand, cut into rock, and cloth to break up its outline ----
def sheet(m,P,fine=5,coarse=1,tone=None,level=1,two=True):
    """Stretched cloth: P(u,v) gives its shape, 0 to 1 both ways. From version `level` on it is the coarser one, and the fine one settles onto that first."""
    t,k=m.mat,m.tone; m.mat=.5; m.tone=k if tone is None else tone; near=not(m.lod or m.plain or m.thin) if level==1 else not(m.lod or m.thin); n=fine if near else coarse; T={}
    C=[[P(i/coarse,j/coarse) for i in range(coarse+1)] for j in range(coarse+1)]
    def at(i,j):
        u,v=i/n,j/n; p=P(u,v)
        if near: a,b=min(coarse-1,int(u*coarse)),min(coarse-1,int(v*coarse)); f,g=u*coarse-a,v*coarse-b; T[key(p)]=C[b][a].lerp(C[b][a+1],f).lerp(C[b+1][a].lerp(C[b+1][a+1],f),g)
        return p
    G=[[at(i,j) for i in range(n+1)] for j in range(n+1)]; dn=Vector((0,0,.05)); m.soft=1
    if (C[0][coarse]-C[0][0]).cross(C[coarse][0]-C[0][0]).z<0: G=[g[::-1] for g in G]   # the right way up
    with m.fold(level,lambda p,Q: T.get(key(p),T.get(key(p+dn),p+dn)-dn) if key(p) in T or key(p+dn) in T else p):
        for j in range(n):
            for i in range(n):
                a,b,c,d=G[j][i],G[j][i+1],G[j+1][i+1],G[j+1][i]
                if min((a-b).length+(c-d).length,(a-d).length+(b-c).length)<.02: continue
                m.quad(a,b,c,d,edge=False)
                if two: m.quad(d-dn,c-dn,b-dn,a-dn,.35,edge=False)
    m.soft=0; m.mat,m.tone=t,k
def pole(m,a,b,q=.07):
    if m.lod or m.plain or m.thin: return
    t=m.mat; m.mat=.75; a,b=Vector(a),Vector(b); d=(b-a).normalized(); e=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized()*q; f=d.cross(e).normalized()*q; A=[a+e,a+f,a-e,a-f]; B=[b+e*.7,b+f*.7,b-e*.7,b-f*.7]
    with m.fold(1,lambda p,Q: a.lerp(b,.5)):
        for i in range(4): j=(i+1)%4; m.quad(A[i],A[j],B[j],B[i],edge=False)
    m.mat=t
def bank(m,x0,x1,y0,y1,h,run=1.25,tone=.62,front=True):
    """Sand heaped against a wall and trodden hard: a long, low slope on every side but the front."""
    s=run*h/max(h,.1); return m.block(x0,x1,y0,y1,0,h,(run,run,.10 if front else run,run),0,0,5,tone)
def hearth(m,r,w,d):
    """The hearth: a round sunk court inside a broken ring wall, the fire house in its middle and sails stretched over the seats."""
    import math
    R=w/2-.6; m.tone=.60; prism(m,0,0,0,.55,R,R-.7,16,0.,.5,6); m.tone=.44; prism(m,0,0,.55,.8,R*.50,R*.48,16,0.)
    for i in range(12): # the ring wall, open to the front and at two other places
        if i in(8,9,1,5): continue
        a,b=(i+.03)/12*math.tau,(i+.97)/12*math.tau; h=2.5+.5*r.random(); m.tone=.46+.12*r.random(); q0,q1=R*.98,R*.80
        A,B=[Vector((math.cos(t),math.sin(t),0)) for t in(a,b)]; o=[A*q0,B*q0,B*q1,A*q1]; up=[A*(q0-.95),B*(q0-.95),B*(q1+.12),A*(q1+.12)]; o=[p+Vector((0,0,.2)) for p in o]; up=[p+Vector((0,0,h)) for p in up]
        for k in range(4): j=(k+1)%4; m.quad(o[k],o[j],up[j],up[k])
        m.quad(*up)
        if m.lod<2: F=(o[2],o[3],up[2],up[3]); m.slots(F,.12,.88,.30,.74,1.5,.8,.45)
    q=R*.27; m.tone=.52; prism(m,0,0,.7,3.9,q,q*.72,12,0.); m.tone=.46; prism(m,0,0,3.9,5.3,q*.44,q*.30,12,.9) # the fire house: light falls out of its slots
    if m.lod<3: e=q*.20; m.quad((-e,-e,5.34),(e,-e,5.34),(e,e,5.34),(-e,e,5.34),1.,.5,edge=False) # the fire itself, seen from above
    if m.lod<2:
        for i in range(6):
            t=(i*2+1)/12*math.tau+math.tau/24; c=Vector((math.cos(t),math.sin(t),0)); e=Vector((-c.y,c.x,0)); f=math.cos(math.pi/12); F=[c*(q*(1-.28*k)*f+.02)+e*s*q*.15+Vector((0,0,.7+3.2*k)) for k in(.16,.80) for s in(-1,1)]
            with m.shut(3): m.panel(F,0,1,0,1,1.,.05,1.4)
    for i in range(12): # sails from the fire house to poles on the wall, every other one, no two alike
        if i%2 or i in(8,): continue
        a,b=(i+.08)/12*math.tau,(i+1.30)/12*math.tau; z=3.1+.5*r.random(); top=4.6; to=r.random()
        def P(u,v,a=a,b=b,z=z): t=a+(b-a)*u; q2=q*.40+(R*.86-q*.40)*v; return Vector((math.cos(t)*q2,math.sin(t)*q2,top+(z-top)*v-.42*math.sin(math.pi*v)*(1-.35*abs(2*u-1))+.35*abs(2*u-1)**2*v))
        sheet(m,P,6,2,to)
        for u in(0,1): p=P(u,1); pole(m,(p.x,p.y,.4),p)
    m.tone=.5; n=10
    for i in range(n): # stone seats round the fire
        t=(i+.5)/n*math.tau
        if m.lod or m.plain: break
        X,Y=math.cos(t)*R*.43,math.sin(t)*R*.43
        with m.sink(1,.8): m.block(X-.55,X+.55,Y-.55,Y+.55,.75,1.25,(.1,)*4,0,0,0,.4+.3*r.random())
    m.mat=1.; kitbags(m,r,-R*.72,-R*.5,-3,3,9,.6); kitbags(m,r,R*.5,R*.72,-4,2,9,.6); kitbags(m,r,-3,3,R*.55,R*.72,7,.6)
def veil(m,r,w,d):
    """Veil tent: one wide dark cloth over a low ridge, its corners pulled down to the sand. From above it is a dune's shadow."""
    import math
    x,y=w/2-.3,d/2-.4; z=2.5; to=r.choice((.12,.30,.55)); g=[r.uniform(-.25,.25) for _ in range(4)]
    def P(u,v):
        s=2*u-1; t=2*v-1; a=abs(t); wide=.70+.30*a**1.5; h=z*(1-a**1.25)*(1-.20*s*s)+.10; h-=.30*math.sin(math.pi*min(1,a*1.15))*(1-.6*abs(s)); h+=.12*math.cos(s*math.pi*2.5)*(1-a)
        return Vector((s*x*wide+g[0]*t,t*y*(1-.16*(1-s*s))+g[1]*s,max(h,.06)))
    sheet(m,P,8,2,to)
    for u in(.12,.5,.88): p=P(u,.5); pole(m,(p.x,p.y,0),(p.x,p.y,p.z+.35))
    if m.lod<2: # what shows under its open ends
        for u,sg in((.05,-1),(.95,1)):
            p=P(u,.5); F=[Vector((p.x-sg*.35,sg*k*y*.42,0 if j==0 else p.z*.62)) for j in(0,1) for k in(-1,1)]
            with m.shut(3): m.panel(F,0,1,0,1,1.,.02,1.)
    kitbags(m,r,-x*.9,-x*.6,-y*.9,-y*.6,5); kitbags(m,r,x*.55,x*.9,-y*.95,-y*.6,6)
def burrow(m,r,w,d):
    """Burrow: rooms under heaped sand. Only a thick stone front shows, with a deep way in, and a row of light shafts in the flat roof."""
    x,y=w/2,d/2; h=2.7; bank(m,-x,x,-y*.42,y,h,1.15,.66); R=m.roof
    F=m.block(-x*.74,x*.74,-y*.74,-y*.30,0,3.5,(.34,.34,.12,.0),.35,.35,4,.46); T=m.roof
    if m.lod<2: m.panel(F[0],.41,.59,0,.70,1.,.05,2.2); m.slots(F[0],.10,.32,.34,.72,1.2,.9); m.slots(F[0],.68,.90,.34,.72,1.2,.9)
    m.band(F[0],.80,.10,.5,.36,.64)
    for sg in(-1,1): a,b=sorted((sg*x*.20,sg*x*.33)); m.block(a,b,-y*1.0,-y*.66,0,2.3,(.05,.05,.95,0.),0,0,4,.5) # low walls that keep the sand out of the way in
    m.tone=.5; G=m.block(-x*.34,x*.34,y*.02,y*.56,h-.1,h+.75,(.25,)*4,.25,.25,0,.52); Q=m.roof
    if m.lod<2:
        with m.fold(3,lambda p,q: sum(q,Vector())/4):
            for i in range(4): X=-x*.24+i*x*.16; m.quad((X-.28,y*.10,h+.79),(X+.28,y*.10,h+.79),(X+.28,y*.48,h+.79),(X-.28,y*.48,h+.79),1.,1.4)
    def P(u,v): return Vector(((2*u-1)*x*.42,-y*.70-y*.42*v,3.0-.75*v-.28*(1-(2*u-1)**2)*(.4+.6*v)))
    if r.random()<.9: sheet(m,P,4,1,r.random()); [pole(m,(P(u,1).x,P(u,1).y,0),P(u,1)) for u in(0,1)]
    m.mat=.75; m.drum(x*.48,y*.42,h-.1,.42,1.7,8,.8); m.mat=1.; kitbags(m,r,-x*.7,-x*.4,-y*.95,-y*.8,6); kitbags(m,r,x*.42,x*.7,-y*.95,-y*.8,5)
def rockhall(m,r,w,d):
    """Rock hall: a whole cliff made into a house. Three tall mouths under one heavy brow, a terrace before them, and nothing else to see."""
    x,y=w/2,d/2; H=15.5; f=-y+7.2; m.tone=.50; m.block(-x,x,-y+1.2,f+2,0,1.5,(.25,.25,.9,0),0,0,8,.52)
    F=m.block(-x*.96,x*.96,f,y,1.4,H,(.10,.10,.13,.0),1.0,.8,8,.40); R=m.roof
    if m.lod<2:
        for c,q,v in((-.30,.075,.70),(0,.095,.82),(.30,.075,.70)): m.panel(F[0],.5+c-q,.5+c+q,0,v,1.,.10,4.)
        for u in(.055,.945): m.slots(F[0],u-.035,u+.035,.20,.66,1.,1.2)
    for c in(-.40,-.165,.165,.40): U=.5+c; m.ribs(F[0],U-.045,U+.045,0,.90,1,2.2,.95) # piers
    m.band(F[0],.88,.12,1.7,.02,.98); m.tone=.45
    G=m.block(-x*.62,x*.62,f+2.6,y,H-.6,H+4.6,(.35,.35,.30,0.),.8,.6,0,.38); m.slots(G[0],.10,.90,.32,.78,2.2,1.4,.42)
    for sg in(-1,1): # guard rooms at both ends of the terrace
        a,b=sorted((sg*x*.80,sg*x)); K=m.block(a,b,-y+2.2,f+1,1.3,6.4,(.10,.10,.30,.0),.4,.5,0,.48)
        if m.lod<2: m.panel(K[0],.36,.64,.12,.74,1.,.05,1.6)
    for i,(a,b) in enumerate(((-.70,-.36),(.38,.74))):
        def P(u,v,a=a,b=b): return Vector((x*(a+(b-a)*u),f+.6-6.3*v,6.4-2.2*v-.55*(1-(2*u-1)**2)*(.3+.7*v)))
        sheet(m,P,5,1,r.random()); [pole(m,(P(u,1).x,P(u,1).y,1.),P(u,1),.09) for u in(0,1)]
    m.tone=.5; m.steps(-2.4,-y+1.9,0,4.8,1.45,.5,1,1); m.roof=(-x*.6,x*.6,-y+2.4,f-.4,1.5); kitbags(m,r,-x*.7,-x*.4,-y+2.4,f-.6,10,1.5); kitbags(m,r,x*.42,x*.72,-y+2.4,f-.6,10,1.5)
def dewsnare(m,r,w,d):
    """Dew snare: thin cold leaves that open at night round a stone cup. The dew runs down them into a jar under the sand."""
    import math
    q=w/2-.5; m.tone=.56; prism(m,0,0,0,.9,q*.92,q*.62,10,0.,.5,4); m.tone=.40; prism(m,0,0,.9,1.5,q*.36,q*.30,10,1.); t=m.mat; m.mat=.75; n=9; m.tone=.25+.3*r.random()
    for i in range(n):
        a=(i+.5*r.random())/n*math.tau; c=Vector((math.cos(a),math.sin(a),0)); e=Vector((-c.y,c.x,0)); L=1.+.22*r.random(); up=Vector((0,0,1)); A=c*q*.34+up*1.05; B=c*q*.72*L+up*2.5*L; C=c*q*.98*L+up*(3.4+.5*r.random()); w0,w1,w2=.16,.62,.10
        if m.lod==2 and i%2: continue
        o=(c*.05-up*.03)
        for (p,s),(p2,s2) in(((A,w0),(B,w1)),((B,w1),(C,w2))): m.quad(p-e*s,p+e*s,p2+e*s2,p2-e*s2,edge=False); m.quad(p2-e*s2+o,p2+e*s2+o,p+e*s+o,p-e*s+o,.30,edge=False)
    m.mat=.75; m.tone=.5; m.drum(q*.78,-q*.70,0,.34,1.,8,.6); m.mat=t
def stillhouse(m,r,w,d):
    """Still house: every breath and every drop from the refuge is led here and made clean. Two buried drums, ribbed, joined by thick pipes."""
    import math
    x,y=w/2,d/2; bank(m,-x,x,-y*.55,y,2.0,1.3,.64); R=m.roof; F=m.block(-x*.80,x*.80,-y*.80,-y*.44,0,3.4,(.20,.20,.14,0),.4,.4,4,.45); door(m,r,F[0])
    if m.lod<2: m.slots(F[0],.62,.94,.34,.76,1.2,.9)
    for sg,q,h in((-1,3.35,5.4),(1,2.7,4.5)):
        X,Y=sg*x*.42,y*.24; m.tone=.54; prism(m,X,Y,1.6,h,q,q*.84,12,0.); m.tone=.46; prism(m,X,Y,h,h+.9,q*.52,q*.34,12,.5)
        if m.lod<2:
            with m.sink(3,1.8):
                for i in range(6): a=(i+.5)/6*math.tau+math.tau/24; c,e=math.cos(a),math.sin(a); L=[Vector((X+c*u-e*v,Y+e*u+c*v,k)) for u,v,k in((q*.80,-.24,h+.10),(q*1.06,-.30,1.8),(q*1.06,.30,1.8),(q*.80,.24,h+.10))]; D=[p-Vector((c,e,0))*.45 for p in L]; m.quad(*L[::-1]); m.quad(L[0],L[1],D[1],D[0]); m.quad(L[2],L[3],D[3],D[2])
    m.tone=.35; pipe(m,(-x*.42,y*.24,6.1),(x*.42,y*.24,6.1),.24); pipe(m,(x*.42,y*.24,4.9),(x*.42,y*.24,6.1),.2); pipe(m,(-x*.75,-y*.36,2.7),(-x*.75,y*.24,2.7),.2); m.mat=1.; kitbags(m,r,-x*.7,-x*.2,-y*.98,-y*.86,9); m.roof=R
def deepcistern(m,r,w,d):
    """Deep cistern: the water lies far below. Above ground there is only a heavy round lid, cut like a wheel, and steps that go down."""
    import math
    q=w/2-.4; m.tone=.62; prism(m,0,0,0,1.0,q,q-1.7,16,0.,.5,5); m.tone=.46; prism(m,0,0,.95,1.9,q*.66,q*.60,16,0.); m.tone=.42; prism(m,0,0,1.9,2.6,q*.24,q*.17,12,0.)
    if m.lod<2:
        with m.fold(3,lambda p,Q: sum(Q,Vector())/4):
            for i in range(12):
                a=(i+.5)/12*math.tau; c=Vector((math.cos(a),math.sin(a),0)); e=Vector((-c.y,c.x,0)); m.quad(*[c*u+e*v+Vector((0,0,1.94)) for u,v in((q*.29,-.12),(q*.54,-.30),(q*.54,.30),(q*.29,.12))],1.,1.6)
    m.tone=.5; F=m.block(-1.7,1.7,-q*1.0,-q*.55,0,2.3,(.05,.05,.16,0),.3,.3,3,.48)
    if m.lod<2: m.panel(F[0],.24,.76,0,.74,1.,.05,2.)
    m.mat=1.; kitbags(m,r,2.2,4.2,-q*.9,-q*.72,5)
def crafthall(m,r,w,d):
    """Craft hall: one long low room, open to the front under a sail, where everything a refuge needs is made. Its vents hum day and night."""
    x,y=w/2,d/2; bank(m,-x,x,-y*.25,y,3.2,1.1,.63); R=m.roof; H=5.6; F=m.block(-x*.78,x*.78,-y*.46,y*.50,0,H,(.20,.20,.10,.30),.6,.6,4,.44); T=m.roof
    if m.lod<2:
        m.panel(F[0],.10,.46,0,.66,1.,.08,3.4); m.panel(F[0],.54,.90,0,.66,1.,.08,3.4)
    m.band(F[0],.72,.12,.8,.06,.94); m.ribs(F[0],.0,.09,0,.96,1,1.2,.8); m.ribs(F[0],.455,.545,0,.96,1,1.2,.8); m.ribs(F[0],.91,1.,0,.96,1,1.2,.8)
    for i,X in enumerate((-x*.44,0,x*.44)): # vents that lean away from the wind
        G=m.block(X-1.5,X+1.5,-y*.12,y*.36,H-.5,H+2.5+.7*(i==1),(.06,.06,.50,.05),.3,.4,0,.50); m.slots(G[0],.14,.86,.30,.84,.9,.8,.45)
    m.roof=(T[0],T[1],T[2],-y*.14,T[4]); clutter(m,r,2)
    for a,b in((-.74,-.06),(.08,.72)):
        def P(u,v,a=a,b=b): return Vector((x*(a+(b-a)*u),-y*.40-y*.52*v,4.6-1.7*v-.5*(1-(2*u-1)**2)*(.35+.65*v)))
        sheet(m,P,5,1,r.random()); [pole(m,(P(u,1).x,P(u,1).y,0),P(u,1),.08) for u in(0,1)]
    m.mat=1.; kitbags(m,r,-x*.7,-x*.1,-y*.94,-y*.6,12); kitbags(m,r,x*.1,x*.8,-y*.94,-y*.6,12); m.mat=.75; m.drum(x*.86,-y*.5,0,.8,2.2,10,.8); m.drum(x*.86,-y*.26,0,.65,1.8,10,.8); m.mat=1.
def shadenet(m,r,w,d):
    """Shade net: a wide ragged cloth on poles. It breaks up every outline under it and swallows sound."""
    import math
    x,y=w/2-.2,d/2-.2; K=[(r.uniform(.22,.40),r.uniform(.24,.42),3.9),(r.uniform(.62,.80),r.uniform(.20,.38),3.3),(r.uniform(.24,.42),r.uniform(.62,.78),3.4),(r.uniform(.60,.78),r.uniform(.60,.78),4.3)]; ph=[r.random()*6 for _ in range(4)]
    def P(u,v):
        s,t=2*u-1,2*v-1; e=max(abs(s),abs(t)); h=.9*(1-e**3)
        for a,b,k in K: h=max(h,k-9.5*math.hypot(u-a,v-b)**.85) if False else h+(k-1.2)*math.exp(-((u-a)**2+(v-b)**2)/.022)
        rag=.05*math.sin(9*u+ph[0])+.05*math.sin(11*v+ph[1]); return Vector((s*x*(1-.13*(1-t*t)*abs(s)+rag*abs(s)*.8),t*y*(1-.13*(1-s*s)*abs(t)+rag*abs(t)*.8),.12+h*(1-.86*e**4)+.55*(1-e)))
    sheet(m,P,12,6,r.choice((.30,.55,.72)))
    for a,b,k in K: p=P(a,b); pole(m,(p.x,p.y,0),(p.x,p.y,p.z+.30),.09)
    for u,v in((0,0),(1,0),(1,1),(0,1),(.5,0),(.5,1)): p=P(u,v); q=Vector((p.x*1.02,p.y*1.02,0)); pole(m,q,p+Vector((0,0,.1)),.05)
def cellar(m,r,w,d):
    """Cellar: jars as tall as a man stand in the cold sand. Above ground there is a long low back, three heavy round lids in it, and a deep way down."""
    import math
    x,y=w/2,d/2; bank(m,-x,x,-y*.50,y,2.5,1.2,.66); R=m.roof; F=m.block(-x*.46,x*.46,-y*.86,-y*.36,0,3.3,(.30,.30,.12,0),.35,.35,4,.45)
    if m.lod<2: m.panel(F[0],.30,.70,0,.72,1.,.06,2.6); m.slots(F[0],.06,.24,.34,.72,1.2,.9); m.slots(F[0],.76,.94,.34,.72,1.2,.9)
    m.band(F[0],.82,.10,.5,.30,.70)
    for sg in(-1,1): a,b=sorted((sg*x*.24,sg*x*.36)); m.block(a,b,-y*1.0,-y*.78,0,2.0,(.05,.05,.95,0.),0,0,4,.5) # low walls that keep the sand off the steps
    for i,q in((-1,2.25),(0,2.6),(1,2.25)): # the lids: a thick ring, a dished stone, and a grip to roll it aside
        X,Y=i*x*.54,y*.26; m.tone=.60; prism(m,X,Y,2.2,3.1,q,q*.90,14,0.,.3,4); m.tone=.44; prism(m,X,Y,3.05,3.55,q*.74,q*.66,14,0.); m.tone=.36; prism(m,X,Y,3.5,4.0,q*.24,q*.18,10,0.)
        if m.lod<2:
            with m.fold(3,lambda p,Q: sum(Q,Vector())/4):
                for k in range(6): a=(k+.5)/6*math.tau; c=Vector((math.cos(a),math.sin(a),0)); e=Vector((-c.y,c.x,0)); m.quad(*[Vector((X,Y,0))+c*u+e*v+Vector((0,0,3.58)) for u,v in((q*.32,-.10),(q*.58,-.20),(q*.58,.20),(q*.32,.10))],1.,1.2)
    m.mat=.75; m.tone=.5
    for X,Y,q,h in((-x*.78,-y*.72,.62,1.7),(-x*.62,-y*.86,.48,1.3),(x*.70,-y*.78,.66,1.8)): m.drum(X,Y,0,q,h,10,.72) # jars waiting to go down
    m.mat=1.; kitbags(m,r,x*.46,x*.62,-y*.98,-y*.82,3); kitbags(m,r,-x*.5,-x*.38,-y*.98,-y*.86,3); m.roof=R
# ---- the desert people: older than any refuge, and harder to find ----
def weavehall(m,r,w,d):
    """Weaving hall: a long low vault, blunt at both ends like a shuttle, with a row of tall slots cut into its shoulder for the light. Suits that catch the water of a
    breath are woven here: warps drawn tight from its foot to a beam in the sand, and finished lengths hung to dry under one heavy cloth."""
    x,y=w/2,d/2; bank(m,-x,x,y*.02,y,2.0,1.1,.63); q=random.Random(r.random()); cy=2.0; near=not(m.lod or m.plain or m.thin)
    T=[-1.,-.64,-.22,.22,.64,1.]; prof=[(-1.10,0.),(-1.,.44),(-.70,.83),(-.24,1.),(.24,1.),(.70,.83),(1.,.44),(1.10,0.)]
    def arch(t): X=t*(x-.7); hw=4.3*(1-.40*abs(t)**2.6); H=6.0*(1-.27*t*t); return [Vector((X-(.24*H*b*t if abs(t)==1 else 0),cy+hw*a,H*b)) for a,b in prof]
    P=[arch(t) for t in T]; dn=Vector((0,0,-4))
    for i in range(5):
        for k in range(7): m.tone=(.42,.50,.54,.40,.54,.50,.42)[k]; m.quad(P[i][k],P[i+1][k],P[i+1][k+1],P[i][k+1])
        m.quad(P[i][0]+dn,P[i+1][0]+dn,P[i+1][0],P[i][0],edge=False)
    m.tone=.47
    for A,sg in((P[0],1),(P[5],-1)):
        for k in range(3): c4=(A[7-k],A[k],A[k+1],A[6-k]); m.quad(*(c4 if sg>0 else (c4[1],c4[0],c4[3],c4[2])))
        c4=(A[7]+dn,A[0]+dn,A[0],A[7]); m.quad(*(c4 if sg>0 else (c4[1],c4[0],c4[3],c4[2])),edge=False)
    if m.lod<2: # the slots
        with m.shut(3):
            for i in range(5):
                F=(P[i][1],P[i+1][1],P[i][2],P[i+1][2]); n=2 if i in(0,4) else 3
                for j in range(n): u=(j+.5)/n; m.panel(F,u-.27/(F[1]-F[0]).length,u+.27/(F[1]-F[0]).length,.10,.90,1.,.05,2.4)
    if near:
        for i in range(5): # and the long sill under them
            F=(P[i][0],P[i+1][0],P[i][1],P[i+1][1]); m.tone=.58; m.band(F,.90,.15,.28)
    m.tone=.5; F=m.block(-8.8,-5.4,-6.6,-1.0,0,3.3,(.12,.12,.16,0),.35,.35,4,.46); R=m.roof # the way in
    if m.lod<2: m.panel(F[0],.32,.68,0,.74,1.,.06,2.4)
    m.band(F[0],.80,.11,.45,.24,.76); m.roof=R
    top=2.75; n=6; to=q.random(); y0=cy-4.42
    for i in range(n): # the warps
        X=-4.3+i*1.02; s=q.uniform(-.12,.12); sag=q.uniform(.08,.22)
        def P2(u,v,X=X,s=s,sag=sag): return Vector((X+(2*u-1)*.36+s*v,y0+(-y*.90-y0)*v,top+(.66-top)*v-sag*math.sin(math.pi*v)))
        sheet(m,P2,3,1,to+(.098 if i%2 else 0.)+.02*(i%3))
    t=m.mat; m.mat=.75; m.tone=.35; m.block(-4.85,1.3,-y*.90-.20,-y*.90+.16,-.3,.74,(0,)*4); m.mat=t
    c0,c1=2.4,x-.5
    def P3(u,v): return Vector((c0+(c1-c0)*u+.35*(2*u-1)*v,y0+.05-5.0*v,3.0-.55*v-.55*math.sin(math.pi*u)*(.15+.85*v)*(1-.45*v)-.12*math.sin(math.pi*v)))
    sheet(m,P3,6,2,q.random())
    for u,v in((0,1),(1,1),(.5,1),(0,.05),(1,.05)): p=P3(u,v); pole(m,(p.x,p.y,0),p+Vector((0,0,.12)),.10)
    if not m.lod: # lengths of finished cloth, hung up to dry
        m.mat=.5
        with m.fold(2,lambda p,Q: Vector((p.x,p.y,max(p.z,2.2)))):
            for i in range(9):
                if i<6: u=.07+.86*i/5; p=P3(u,.97); e=Vector((.27,.0,0))
                else: p=P3(.02,.25+.25*(i-6)); e=Vector((0,-.27,0))
                L=q.uniform(1.3,1.9); m.tone=q.random(); a,b=p-e,p+e; k=Vector((q.uniform(-.06,.06),q.uniform(-.10,.10),-min(L,p.z-.25))); a.z=b.z=p.z-.02; m.quad(a+k,b+k,b,a,edge=False); m.quad(b+k,a+k,a,b,.25,edge=False)
        m.mat=1.
    m.tone=.5; m.mat=1.; kitbags(m,r,c0+.6,c1-.6,-5.6,-3.4,9); kitbags(m,r,-5.0,-3.2,-7.8,-7.5,3); m.mat=.75; m.drum(-9.3,-4.4,0,.42,1.5,9,.7); m.drum(-9.35,-3.3,0,.34,1.2,9,.7); m.mat=1.; m.roof=R
def tenthall(m,r,w,d):
    """Tent hall: a thick wall that leans back, with a deep bay cut into it where the cloth is sewn. In front one tent stands stretched out as it would lie under the
    sand, a long low keel with its air tube, and a row of finished tubes leans against the wall."""
    x,y=w/2,d/2; bank(m,-x,x,y*.15,y,1.8,1.1,.64); R=m.roof
    m.tone=.5; F=m.block(-x*.94,x*.62,-y*.12,y*.86,0,6.4,(.10,.16,.34,.06),.4,.4,4,.46)
    if m.lod<2: m.panel(F[0],.16,.74,0,.60,1.6,.05,2.6); m.slots(F[0],.18,.72,.74,.86,.7,.5)
    m.band(F[0],.67,.16,.45,.06,.94)
    m.tone=.54; G=m.block(x*.50,x*.96,-y*.02,y*.70,0,4.2,(.14,.14,.30,.10),.35,.35,4,.46)
    if m.lod<2: m.panel(G[0],.34,.66,0,.62,1.,.06,2.4)
    m.roof=R; X0,X1,Y=-x*.80,x*.34,-y*.60; hw=1.75; H=1.9; n=8 if not m.lod else 4 # the tent on show
    def P(u,v):
        s=2*v-1; k=(1-abs(2*u-1)**2.4)**.6; return Vector((X0+(X1-X0)*u,Y+hw*s*(.25+.75*k),.10+H*k*(1-abs(s)**1.7)*(.86+.14*math.cos(u*n*math.pi*2))))
    sheet(m,P,n*2,4,.52)
    m.mat=.75; m.tone=.24; T=P(.70,.5); m.drum(T.x,T.y,T.z-.3,.17,1.7,8,.86); m.drum(T.x,T.y,T.z+1.35,.27,.28,8,.8)
    for u in(0.,1.): p=P(u,.5); pole(m,(p.x+(u-.5)*.6,p.y,0),(p.x+(u-.5)*1.3,p.y,.85),.09)
    if not m.lod:
        for i in range(5): X=x*.52+i*.56; pole(m,(X,-y*.22-.1*(i%2),0),(X+.10,-y*.04,2.5+.25*(i%3)),.085)
    m.mat=1.; m.tone=.5; kitbags(m,r,x*.50,x*.90,-y*.80,-y*.46,7); kitbags(m,r,-x*.92,-x*.70,-y*.30,-y*.16,3); m.roof=R
def hold(m,r,w,d):
    """Hold: where the desert people have lived since before anybody counted. It is cliff, not building: broken beds of rock with one tall cleft in them, and sand on top. Only
    from close by does the cleft turn out to be a door, a few cracks to be windows, and the smooth face beside it to be carved with long waves."""
    q=random.Random(r.random()); near=not(m.lod or m.plain or m.thin); far=m.lod==2 or m.thin
    beds=((.50,.5,.80,.1),(.38,.9,.70,.2),(.28,.2,.60,.8),(.36,.6,.80,.2),(.56,1.,.86,.1),(.50,.3,.80,.1)) # six blocks that have slipped against each other: where each has its two ledges, and how deep they are
    C=[(-17.,1.,.3,0),(-16.4,-3.4,4.6,0),(-14.2,-6.2,5.6,0),(-11.7,-5.,5.2,0),(-11.2,-5.6,8.8,1),(-8.4,-8.,9.7,1),(-5.8,-7.4,9.2,1),(-5.1,-3.8,8.7,1),(-4.5,-7.2,10.8,2),(-3.,-8.2,12.6,2),(-2.4,-3.6,11.8,-1),(-.8,-3.6,11.8,-1), # x, foot, height, which block (-1: inside the cleft)
       (-.2,-8.7,12.9,3),(3.2,-8.3,11.7,3),(6.6,-7.8,12.1,3),(7.4,-3.6,8.,4),(8.3,-6.,8.5,4),(11.7,-5.6,7.7,4),(12.2,-7.,4.5,5),(15.4,-5.4,3.9,5),(16.6,-1.5,3.4,5),(17.1,1.2,.3,5)]
    n=len(C); G=[]; top=((-17.,.3),(-14.5,4.9),(-10.,7.4),(-6.5,10.6),(-3.5,10.2),(2.,13.4),(6.,11.6),(9.5,8.4),(13.,6.2),(16.,3.2),(17.1,.3)) # the height behind the blocks, where they are one rock again
    def crest(X): (a,b),(c,d)=next(e for e in zip(top,top[1:]) if X<=e[1][0]); return b+(d-b)*(X-a)/(c-a)
    for i,(X,f,H,c) in enumerate(C): # each upright line of the rock: two beds with a ledge over each, the brow, and a sanded top that runs away into the cliff
        k=c>=0; b=beds[c]; z2=H*b[0]+.07*X*k; z4=H*b[2]+.07*X*k; y2=f+.12*z2*k; y3=y2+b[1]*q.uniform(.6,1.3)*k; y4=y3+.10*(z4-z2)*k; y5=y4+b[3]*q.uniform(.6,1.3)*k; y6=y5+.35*(H-z4)*k; t=crest(X); o=lambda e,s:H+(t-H)*e+q.uniform(-s,s)*min(1,H/5)
        G.append([Vector(p) for p in((X,f-1.4*k,-7),(X,f,0),(X,y2,z2),(X,y3,z2+min(.45,H*.05)),(X,y4,z4),(X,y5,z4+min(.5,H*.05)),(X,y6,H),(X*.98+.3,max(y6+2.4,.4+q.uniform(-1.4,1.)),o(.45,.5)),(X*.95+1.,5.6+q.uniform(-1.4,1.4),o(.9,.7)),(X*.94+.4,9.6+q.uniform(-1.,1.),o(1.,.8)),(X*.96-.5,13.,t*.9),(X*.96-.5,13.4,-5))])
    gully={3,7,9,10,11,14,17}; calm={(5,1),(5,3),(12,1),(12,3),(13,1),(13,3),(16,1)}|{(i,j) for i in gully for j in range(1,6)}; J={(a,b):Vector((q.uniform(-.25,.25),q.uniform(-.55,.40),q.uniform(-.30,.30))) for a in range(2*n-1) for b in range(13)}; TT={}
    def mid(a,b): i,j=a//2,b//2; u,v=a%2,b%2; return (G[i][j]+G[i+u][j]+G[i][j+v]+G[i+u][j+v])/4 # half steps between the lines and beds
    def at(a,b):
        p=mid(a,b); o=p if a%2==0 and b%2==0 or b<=2 or b>=12 or a in(0,19,21,23,2*n-2) or any((i,j) in calm for i in((a-1)//2,a//2) for j in((b-1)//2,b//2)) else p+J[(a,b)]
        if near: TT[key(o)]=p
        return o
    def rock(a,b,c,e): # raw rock: the plainest surface there is. It is told to be narrow, so that the shader draws no plates on it. What lies flat takes sand, like a roof, but not at the two ends, which would melt into the dunes
        lies=(c-a).cross(e-b).normalized().z>.8 and abs(a.x+c.x)<22; m.mat,m.tone=(1.,.55) if lies else (.75,.5); m.quad(a,b,c,e,edge=not lies or m.thin); m.mat=1.; W,H=m.z[-1] if m.z else (0,0)
        if W>1.7 and not lies: m.u[-4:]=[(u*1.7/W,v) for u,v in m.u[-4:]]; m.z[-4:]=[(1.7,H)]*4
    low={}; [low.update({key(g[3]):g[2],key(g[5]):g[4]}) for g in G] # from afar the ledges are gone
    with m.fold(3,lambda p,Q: low.get(key(p),p)):
        for j in range(11):
            if far and j in(2,4): continue
            with m.fold(1,lambda p,Q: TT.get(key(p),p)):
                for i in range(n-1):
                    fine=near and 1<=j<=5; k,l=1 if fine and i not in gully else 2,1 if fine else 2; A,B=2*i,2*j
                    if near and j==6 and i not in gully: rock(at(A,12),at(A+1,12),at(A+2,14),at(A,14)); rock(at(A+1,12),at(A+2,12),at(A+2,14),at(A+2,14)); continue # joins the fine rows to the coarse ones without a crack
                    for a,b in((a,b) for a in range(A,A+2,k) for b in range(B,B+2,l)): t=b-2 if far and j in(3,5) else b; rock(at(a,t),at(a+k,t),at(a+k,b+l),at(a,b+l))
    def stone(X,Y,a,b,z,h): # a fallen piece, no two alike
        K=[Vector((X+sx*a*q.uniform(.38,.55)*c,Y+sy*b*q.uniform(.38,.55)*c,z if c==1 else h*q.uniform(.7,1.15))) for c in(1,q.uniform(.5,.8)) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))]
        for i in range(4): j=(i+1)%4; rock(K[i],K[j],K[4+j],K[4+i])
        rock(*K[4:])
    stone(-1.6,-5.6,3.6,3.4,7.6,10.4) # one that stuck in the cleft: the lintel
    for X,Y,a,b,h in((-5.6,-8.9,2.4,1.7,1.4),(8.2,-7.6,3.,2.3,2.2),(9.9,-8.6,1.5,1.2,.8),(-10.9,-7.6,2.8,1.9,1.5),(-7.,-9.4,1.2,1.,.6)):
        if m.lod<2 and not m.thin:
            with m.sink(3,-.8): stone(X,Y,a,b,-.8,h)
    cell=lambda i,j:(G[i][j],G[i+1][j],G[i][j+1],G[i+1][j+1])
    if m.lod<2:
        m.tone=.45; a,b,_,_=cell(10,1); m.panel((a.lerp(b,.03),a.lerp(b,.97),Vector((a.x+.40,a.y,7.8)),Vector((b.x-.45,b.y,7.8))),0,1,0,1,1.,.10,4.) # the door
        for (i,j),u,v,wd,hg,le in(((5,3),.42,.08,.46,2.4,.16),((5,1),.70,.36,.40,1.4,-.08),((12,3),.66,.12,.50,2.7,-.14),((12,3),.36,.42,.34,1.3,.10),((13,3),.40,.06,.42,2.2,.12),((16,1),.42,.30,.42,1.6,-.12)): # cracks that let light in
            F=cell(i,j); W=(F[1]-F[0]).length; H=(F[2]-F[0]).length; o=lambda x,t: m.on(F,u+x/W,v+t/H,.07)
            with m.shut(3): m.quad(o(-wd/2,0),o(wd/2,.12),o(le+wd*.30,hg),o(le-wd*.12,hg*.93),1.,2.6,False)
    # the carved face: dressed smooth, leaning on the rock beside the door
    S=[Vector(p) for p in((.3,-9.45,-3.),(7.3,-8.85,-3.),(.3,-8.70,4.4),(7.3,-8.10,4.4))]; on=lambda u,v:m.on(S,u,v); E=[(0.,.82),(.28,.85),(.55,.93),(.84,.98),(1.,.87)]; back=Vector((0,2.6,0))
    for (u0,v0),(u1,v1) in zip(E,E[1:]): rock(on(u0,0),on(u1,0),on(u1,v1),on(u0,v0)); rock(on(u0,v0),on(u1,v1),on(u1,v1)+back,on(u0,v0)+back)
    rock(on(1,0),on(1,0)+back,on(1,.87)+back,on(1,.87)); rock(on(0,0)+back,on(0,0),on(0,.82),on(0,.82)+back)
    if near:
        m.mat=.75; m.tone=.5
        with m.flat(1,S):
            for i in range(6): # long dunes, one behind the other
                A=[]; end=.04+.02*(i%3)
                for l in range(11): u=end+(.95-end-.03*(i%2))*l/10; k=.545+.055*i+(.026-.003*i)*(math.sin(6.283*(1.25*u+.16*i))+.4*math.sin(6.283*(2.9*u+.23*i))); A.append((m.on(S,u,k-.017,0),m.on(S,u,k,.12),m.on(S,u,k+.012,0)))
                for a,b in zip(A,A[1:]): m.quad(a[0],b[0],b[1],a[1]); m.quad(a[1],b[1],b[2],a[2])
    m.mat=1.; m.tone=.5; m.roof=(-1,1,-1,1,10); kitbags(m,r,-3.6,-2.6,-9.8,-8.9,3); kitbags(m,r,-1.2,0.,-9.8,-9.3,2)
    into=lambda p: Vector((p[0],p[1]+2.6*min(1,max(0,(13.4-p[1])/10.4)),p[2])) # set back into the cliff: what stands in front of it is as little as the door allows
    m.o=[into(Vector(v)+o)-into(v) for v,o in zip(m.v,m.o)]; m.v=[tuple(into(v)) for v in m.v]
def tidy(m,rims=True,below=False):
    """Two passes over a finished model. 1: throw away every face nobody can ever see, because it is buried in its neighbours (tested by looking out from nine
    points on it, or 40 scattered ones if it is large, also as it stands once folded). 2: note for each edge whether the stone ends there, runs on, or meets another face in an inner corner, so
    the shader can chip the first and darken the last. Code in m.w: digits base 3 for the edges low, right, high, left; 0 ends, 1 runs on, 2 inner corner."""
    V=[Vector(v) for v in m.v]; W=[v+o for v,o in zip(V,m.o)]; sets=[(V,BVHTree.FromPolygons(V,m.f))]; moved=[any(m.o[k].length>1e-5 for k in f) for f in m.f]
    if any(moved): sets.append((W,BVHTree.FromPolygons(W,m.f)))
    keep=[]; m.w=[]
    def normal(P): return (P[2]-P[0]).cross(P[3]-P[1])
    def seen(P,bvh):
        n=normal(P)
        if n.length<1e-4: return False
        n.normalize()
        for u,v in NINE+(MANY if max((P[1]-P[0]).length,(P[2]-P[3]).length,(P[3]-P[0]).length)>2.5 else []):
            p=P[0].lerp(P[1],u).lerp(P[3].lerp(P[2],u),v); q=p+n*.012; low=-1. if below else -.14 if p.z>8 else .02
            for d in DIRS:
                if d.z>=low and d.dot(n)>.04 and bvh.ray_cast(q,d)[0] is None: return True
        return False
    for i,f in enumerate(m.f):
        if any(seen([X[k] for k in f],b) for X,b in sets): keep.append(i)
    bvh=sets[0][1]
    for i in keep:
        P=[V[k] for k in m.f[i]]; code=0
        if rims and m.z[i*4][0]>0:
            n=normal(P).normalized(); mid=sum(P,Vector())/4
            for e in range(4):
                a,b=P[e],P[(e+1)%4]; t=(b-a)
                if t.length<1e-4: code+=3**e; continue
                out=t.normalized().cross(n); out=out if out.dot(a-mid)>0 else -out; vote=[0,0,0]; r=min(.25,abs((a-mid).dot(out)))
                for u in(.15,.5,.85):
                    q=a.lerp(b,u)
                    if q.z<.15 and abs(n.z)<.8 and e==0: vote[1]+=1; continue
                    if bvh.ray_cast(q-out*r+n*.10,out,r+.22)[0]: vote[2]+=1
                    elif bvh.ray_cast(q+out*.10+n*.10,-n,.17)[0]: vote[1]+=1
                    else: vote[0]+=1
                code+=vote.index(max(vote))*3**e
        m.w.append(code)
    k4=[j for i in keep for j in range(i*4,i*4+4)]; m.gone=len(m.f)-len(keep)
    m.v=[m.v[j] for j in k4]; m.o=[m.o[j] for j in k4]; m.u=[m.u[j] for j in k4]; m.z=[m.z[j] for j in k4]; m.c=[m.c[i] for i in keep]; m.g=[m.g[i] for i in keep]; m.f=[tuple(range(4*i,4*i+4)) for i in range(len(keep))]
    return m
def smooth(me,m):
    """Cloth and turned metal are shaded round; everything else keeps hard faces."""
    if not any(m.g): return
    near={}; fn_=[p.normal.copy() for p in me.polygons]; N=[]
    for f,g in enumerate(m.g):
        if g:
            for v in m.f[f]: near.setdefault(key(Vector(m.v[v])),[]).append(fn_[f])
    for f,g in enumerate(m.g):
        for v in m.f[f]: N.append(sum((q for q in near[key(Vector(m.v[v]))] if q.dot(fn_[f])>.5),Vector()).normalized() if g else fn_[f])
    me.normals_split_custom_set(N)
def quiet(f):   # details too small or too flat to throw a shadow worth drawing
    def g(s,*a,**k):
        s.mute+=s.thin; o=f(s,*a,**k); s.mute-=s.thin; return o
    return g
for nm in("panel","slots","window","drum"): setattr(M,nm,quiet(getattr(M,nm)))
KIT=[]
for i,(w,d) in enumerate(((11,9),(13,11),(15,12),(17,13),(18,16),(21,14),(24,17),(16,9),(12,12),(20,20))): KIT.append(("house%d"%i,house,w,d,100+i))
for i,(w,d) in enumerate(((46,20),(58,30),(40,34),(66,24),(34,16))): KIT.append(("slab%d"%i,slab,w,d,600+i))
for i,(w,d) in enumerate(((26,24),(32,25),(36,30),(28,20))): KIT.append(("compound%d"%i,compound,w,d,200+i))
for i,(w,d) in enumerate(((34,28),(44,32),(52,40),(38,38))): KIT.append(("mid%d"%i,mid,w,d,300+i))
KIT+=[("wall",wall,42,14,400),("channel",channel,42,11,401),("residence",residence,250,170,500),("spine",spine,62,190,501),("keep",keep,96,88,502)]+[("stall%d"%i,stall,w,d,700+i) for i,(w,d) in enumerate(((5,4),(7,4),(4.5,4.5)))]+[("crates",crates,5,4,710)]
# Added for the playable game. Always add new pieces at the end: saved cities refer to pieces by name, the showcase city by number.
KIT+=[("tent%d"%i,tent,w,d,720+i) for i,(w,d) in enumerate(((8,7),(11.5,7.5),(7.5,7.5)))]+[("pad",pad,40,40,730),("lander",lander,22,15,731),("hall",hall,24,16,732)]
KIT+=[("shed%d"%i,shed,w,d,740+i) for i,(w,d) in enumerate(((12,8),(11,11)))]+[("works%d"%i,works,w,d,750+i) for i,(w,d) in enumerate(((22,16),(28,20),(40,28),(24,22)))]+[("souk%d"%i,souk,w,d,760+i) for i,(w,d) in enumerate(((18,14),(23,20),(30,22),(40,27)))]
KIT+=[("hut%d"%i,hut,w,d,770+i) for i,(w,d) in enumerate(((7,7),(7.2,6.8),(11,7),(11.2,6.8),(6.8,3.2)))]
KIT+=[("airwell",airwell,24,24,780),("greatwell",greatwell,56,44,781),("cistern",cistern,36,28,782),("spiceworks",spiceworks,56,48,783)]
KIT+=[("watchtower",watchtower,24,24,784),("shiphall",shiphall,56,48,785),("citadel",citadel,96,80,786)]
KIT+=[("hearth",hearth,28,28,800),("veil",veil,12,12,801),("burrow",burrow,16,16,802),("rockhall",rockhall,32,20,803),("dewsnare",dewsnare,8,8,804),("stillhouse",stillhouse,16,16,805),("deepcistern",deepcistern,16,16,806),("crafthall",crafthall,24,20,807),("shadenet",shadenet,16,16,808)]

KIT+=[("cellar",cellar,20,16,809)]
KIT+=[("weavehall",weavehall,20,16,810),("hold",hold,32,20,811),("tenthall",tenthall,16,16,812)]
bpy.ops.wm.read_factory_settings(use_empty=True)
info=[];stamps=[];off=0;tot=0;gone=0
for name,fn,w,d,seed in KIT:
    tris=[]
    for lod in range(5):
        m=M(lod); fn(m,random.Random(seed),w,d)
        if 800<=seed<900: m.c=[(.965,)+tuple(q[1:]) if q[0]>.95 else q for q in m.c]   # a refuge: most openings are lit at night (surface.gdshaderinc)
        if lod==1: bvh=BVHTree.FromPolygons(m.v,m.f)
        tidy(m,lod<2); gone+=m.gone; me=bpy.data.meshes.new(f"{name}_lod{lod}"); me.from_pydata(m.v,[],m.f); me.update()
        smooth(me,m)
        ca=me.color_attributes.new("Color","FLOAT_COLOR","CORNER")
        ca.data.foreach_set("color",np.repeat(np.array(m.c,np.float32),4,axis=0).ravel())
        for nm,src in(("UVMap",m.u),("UV2",m.z),("UV3",[(q.x,1-q.z) for q in m.o]),("UV4",[(-q.y,1-m.w[i//4]) for i,q in enumerate(m.o)])): me.uv_layers.new(name=nm).data.foreach_set("uv",np.array(src,np.float32).ravel())
        me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0
        mat=bpy.data.materials.get("stone") or bpy.data.materials.new("stone"); me.materials.append(mat)
        o=bpy.data.objects.new(me.name,me); bpy.context.collection.objects.link(o); tris.append(len(m.f)*2)
    nx,nz=int(np.ceil((w+6)/CELL)),int(np.ceil((d+6)/CELL)); H=np.zeros((nz,nx),np.float32)
    for j in range(nz):
        for i in range(nx):
            h=bvh.ray_cast(Vector(((i+.5-nx/2)*CELL,-(j+.5-nz/2)*CELL,400)),Vector((0,0,-1)))[0]
            if h: H[j,i]=max(0,h.z)
    e=dict(name=name,w=w,d=d,h=round(float(H.max()),2),tris=tris,stamps=[])
    for q in range(4):  # quarter turns about +Y in Godot
        S=np.ascontiguousarray(np.rot90(H,q)); e["stamps"].append([off,S.shape[1],S.shape[0]]); stamps.append(S.tobytes()); off+=S.nbytes
    info.append(e); print("KIT",name,tris)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"kit.glb"),export_yup=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_texcoords=True,export_materials="EXPORT")
json.dump(dict(cell=CELL,kit=info),open(os.path.join(OUT,"kit.json"),"w")); open(os.path.join(OUT,"kit_stamps.bin"),"wb").write(b"".join(stamps))
print("KIT faces nobody can see, left out:",gone,"of",gone+sum(sum(e["tris"]) for e in info)//2)

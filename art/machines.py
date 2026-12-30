"""The desert's machines. Run: Blender -b -P art/machines.py   Writes game/assets/machines.glb (harvester, carrier; lod0-2), sledge.glb, teeth.glb and worm.glb. With "-- sledge" or "-- teeth" only that one.
The harvester and its carrier use the building kit's tools and vertex data, so they share its shader (shaders/machine.gdshader). Forward is +x, metres.
Worm vertex color: r zone (0 hide, .5 throat, 1 teeth), g shade, b how far down the throat."""
import os, sys
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"kit.py")).read(); exec(src[:src.index("KIT=[]")])
def harvester(m,r,w,d):
    """A tick the size of a building: a low back of overlapping plates over eight jointed legs, a broad mouth that rakes the sand, a small cab above it, and vents that throw the sand out behind."""
    m.mat=.75; S=.62; full=m.lod<2; fine=full and not m.plain
    m.tone=.09; skin(m,[(-15,6.4,3.2,8,.6),(-9,8.2,2.8,10,.6),(4,8.6,2.8,10.4,.6),(12,7.6,2.8,8.6,.6),(16,6.8,2.4,6.6,.6)]) # belly
    plates=[(-17.2,-11.2,7.0,9.4,8.8,11.9),(-12.4,-5.2,8.8,11.6,10.1,14.2),(-6.6,1.6,10.1,13.9,10.7,15.0),(.2,7.6,10.4,14.4,9.8,12.9),(6.2,12.6,9.4,12.3,8.2,9.9),(11.2,16.2,7.8,9.5,6.6,7.2)]
    for i,(x0,x1,w0,t0,w1,t1) in enumerate(plates): # overlapping back plates, each with a raised rim where it slides over the next
        m.tone=.13+.035*(i%2)+.02*r.random(); xm=(x0+x1)/2; W,T=max(w0,w1)+.25,max(t0,t1)-.1; skin(m,[(x0,w0,5.0,t0,S),(xm,W,4.6,T,S),(x1,w1,5.0,t1-.5,S)])
        if full and 0<i<5: m.tone=.10; hull(m,[(x1-.95,w1+.42,4.7,t1-.10,S),(x1-.25,w1+.34,4.7,t1-.18,S)])
    m.tone=.07; m.block(-13,7.5,-2.1,2.1,12.4,15.9,(.35,.9,.25,.25)) # spine
    if full:
        m.tone=.16
        for x in(-10.5,-7.7,-4.9,-2.1,.7,3.5): m.block(x-.32,x+.32,-3.1,3.1,13.2,16.05,(.05,.05,.35,.35))
        for sg in(-1,1):
            m.tone=.12; m.block(-10.8,4.2,*sorted((sg*3.4,sg*4.0)),13.0,14.9 if fine else 14.6,(.5,1.6,.0,.0)) # pipes along the spine
            for i,(x,y,z) in enumerate(((-9.4,9.75,7.4),(-2.6,10.75,7.8),(3.8,10.45,7.5))): # deep side vents
                p,q=(x-2.1,x+2.1) if sg<0 else (x+2.1,x-2.1); G=[Vector((X,sg*(y+.12-(Z-7)*.10),Z)) for Z in(z-1.15,z+1.35) for X in(p,q)]; m.panel(G,0,1,0,1,1.,.10,2.6); m.tone=.18
                for k in range(6 if fine else 4): n=5 if fine else 3; X=x-2.1+k*4.2/n; a,b=sorted((sg*(y-.6),sg*(y+.5))); m.block(X-.14,X+.14,a,b,z-1.4,z+1.6,(.0,.0,.06,.06))
                m.tone=.13; a,b=sorted((sg*(y-.9),sg*(y+.75))); m.block(x-2.5,x+2.5,a,b,z+1.45,z+2.0,(.1,.1,.0 if sg>0 else .6,.6 if sg>0 else .0)) # brow over them
    for i,(y,h) in enumerate(((-4.6,15.9),(0,16.5),(4.6,15.9))): # vents at the back, leaning, open at the top, with a heavy lip
        m.tone=.11; m.block(-16.4,-12.6,y-1.7,y+1.7,9.,h-.9,(-.18,.26,.05,.05)); T=m.roof
        if full:
            m.tone=.17; m.block(T[0]-.3,T[1]+.3,T[2]-.3,T[3]+.3,h-1.,h,(-.12,.12,0,0)); T=m.roof; m.quad((T[0]+.45,T[2]+.45,h+.03),(T[1]-.45,T[2]+.45,h+.03),(T[1]-.45,T[3]-.45,h+.03),(T[0]+.45,T[3]-.45,h+.03),1.,3.)
            m.tone=.14; m.block(-16.0,-13.0,y-1.95,y+1.95,11.6,12.1,(-.18,.26,0,0))
    # the mouth: a broad blunt jaw with a raked drum under it, held between two cheeks
    m.tone=.12; m.block(14.2,20.2,-9.2,9.2,2.2,6.4,(.05,.75,.12,.12)); F=[Vector((19.9,-8.6,2.5)),Vector((19.9,8.6,2.5)),Vector((17.6,-8.0,5.6)),Vector((17.6,8.0,5.6))]
    if full: m.tone=.17; m.slots(F,.03,.97,.06,.86,1.55 if fine else 2.2,.6,.35)
    m.tone=.06; n=10 if full else 6; P=[[Vector((18.4+math.cos(i/n*math.tau)*1.9,y,1.7+math.sin(i/n*math.tau)*1.9)) for i in range(n)] for y in(-8.8,8.8)]; m.soft=1
    for i in range(n): j=(i+1)%n; m.quad(P[0][j],P[0][i],P[1][i],P[1][j],edge=False)
    m.soft=0
    if full:
        for k in range(12 if fine else 7): N=12 if fine else 7; y=-8.1+k*16.2/(N-1); m.tone=.2; m.block(16.9,20.9,y-.17,y+.17,.0,3.3,(.55,.42,0,0)) # rakes
    for sg in(-1,1):
        m.tone=.15; m.block(15.4,20.6,*sorted((sg*8.9,sg*9.9)),.5,5.4,(.12,.5,.0 if sg>0 else .08,.08 if sg>0 else .0)) # cheeks
        m.tone=.10; beam(m,(10.4,sg*8.4,7.0),(17.2,sg*9.6,4.4),1.3,1.4,1.9,1.6) # arms that hold the jaw, and the ram that lifts it
        if full: m.tone=.24; beam(m,(9.2,sg*9.5,5.4),(16.2,sg*10.2,3.0),.55,.55)
        for i,x in enumerate((-12.2,-4.8,2.6,9.8)): # legs: up and out to a round knee, then down through a braced shin to a broad foot
            k=(x+(-1.2,-.5,.4,1.4)[i],sg*14.2,8.2); f=(x+(-2.4,-1.0,.9,2.6)[i],sg*16.6,.6); m.tone=.10+.02*(i%2); beam(m,(x,sg*8.0,6.2),k,2.3,1.5,2.9,1.9); m.tone=.13; beam(m,(k[0],k[1]-sg*.2,k[2]+.3),f,2.0,1.1,2.3,1.2)
            if full:
                m.tone=.16; wheel(m,k[0],k[1],k[2]+.25,1.45,1.55,8 if fine else 6); m.tone=.24; beam(m,(x+(k[0]-x)*.45,sg*11.2,5.2),(f[0],f[1]-sg*1.35,2.6),.5,.5) # knee, and the ram behind the shin
                m.tone=.12; m.block(f[0]-1.0,f[0]+1.0,f[1]-.9,f[1]+.9,.5,2.0,(.12,)*4)
            m.tone=.07; m.block(f[0]-2.0,f[0]+2.0,f[1]-1.7,f[1]+1.7,-1.2,.75,(.42,)*4)
    for x in(-8.5,6.):
        for sg in(-1,1):
            h=15.6 if x<0 else 14.4; m.tone=.2; m.block(x-.6,x+.6,sg*5.2-.6,sg*5.2+.6,11.,h,(.03,)*4) # lifting posts
            if full: m.tone=.14; m.block(x-1.05,x+1.05,sg*5.2-1.05,sg*5.2+1.05,11.,h-1.5,(.12,)*4)
    if full: # the cab, set back above the jaw, with one long slit
        m.tone=.15; C=m.block(10.6,16.4,-3.0,3.0,7.0,10.3,(.0,.42,.22,.22)); T=m.roof; m.panel(C[1],.08,.92,.46,.74,1.,.06,1.4); m.tone=.11; m.block(T[0],T[1]+.35,T[2]-.2,T[3]+.2,10.2,10.6,(.0,.1,.2,.2))
        if fine: m.tone=.2; m.block(11.2,11.4,1.4,1.6,10.5,13.4,(0,)*4); m.block(11.6,12.8,-1.4,-.4,10.5,11.1,(.1,)*4)
    m.mat=1.
def carrier(m,r,w,d):
    """The lifter that carries it: a thick blunt spine between four great ducted engines, with claws under it. Nothing thin, nothing pointed."""
    m.mat=.75; full=m.lod<2; fine=full and not m.plain; m.tone=.15; P=[(-20,4.2,2.6,6.2,.55),(-17,6.0,1.6,8.4,.55),(-7,7.0,.8,10.2,.55),(6,7.0,.8,9.8,.55),(15,5.8,1.4,7.6,.55),(19.6,3.6,2.6,5.2,.55)]; skin(m,P)
    if full:
        for x,hw,b,t in((-15.6,6.35,1.4,9.0),(-7.0,7.0,.8,10.2),(6.6,6.98,.85,9.75),(14.6,5.95,1.35,7.8)): m.tone=.11; hull(m,[(x-.45,hw+.28,b-.1,t+.24,.55),(x+.45,hw+.28,b-.1,t+.24,.55)]) # frames that stand proud of the hull
    m.tone=.10; m.block(-15,4,-2.4,2.4,9.4,11.6,(.4,1.5,.5,.5))
    if fine:
        for x in(-12.6,-10.0,-7.4,-4.8,-2.2): m.tone=.17; m.block(x-.28,x+.28,-3.0,3.0,9.6,11.75,(.05,.05,.42,.42))
        m.tone=.13; m.block(7.6,12.0,-2.2,2.2,8.0,10.0,(.2,.9,.4,.4))
    n=16 if full else 8
    for x in(-11.,11.):
        m.tone=.11; m.block(x-2.6,x+2.6,-14,14,3.2,6.6,(.16,.16,.0,.0)) # cross beam
        for sg in(-1,1):
            y=sg*17.4; m.tone=.15
            if full:
                lathe(m,x,y,[(4.7,2.6),(5.3,1.0),(6.6,2.3),(6.6,6.5),(5.8,8.2),(5.2,8.2),(4.8,6.3)],n,(0,5)); m.tone=.04; disc(m,x,y,6.3,4.8,n,.86); disc(m,x,y,2.6,4.7,n,.90,False)
                m.tone=.18; lathe(m,x,y,[(1.5,6.2),(1.35,8.3),(.7,8.9)],8); disc(m,x,y,8.9,.7,8,0.)
                for i in range(6 if fine else 4): t=(i+.25)/(6 if fine else 4)*math.tau; c,e=math.cos(t),math.sin(t); beam(m,(x+c*1.2,y+e*1.2,7.4),(x+c*5.0,y+e*5.0,7.4),.35,.35,1.2,1.2) # vanes in the duct
                for i in range(8): t=(i+.5)/8*math.tau; X,Y=x+math.cos(t)*6.55,y+math.sin(t)*6.55; m.tone=.12; m.block(X-.32,X+.32,Y-.32,Y+.32,2.2,6.9,(.04,)*4)
            else: lathe(m,x,y,[(5.2,1.0),(6.6,2.2),(6.6,6.6),(5.0,8.2)],n); disc(m,x,y,8.2,5.0,n,.7); disc(m,x,y,1.0,5.2,n,.9,False)
            if full: m.tone=.22; beam(m,(x-3.4,sg*6.6,7.4),(x-2.0,sg*11.6,5.8),.6,.6); beam(m,(x+3.4,sg*6.6,7.4),(x+2.0,sg*11.6,5.8),.6,.6) # braces
    for x in(-8.5,6.):
        for sg in(-1,1):
            m.tone=.08; beam(m,(x,sg*6.2,3.),(x,sg*6.9,-1.),1.6,1.1); beam(m,(x,sg*7.1,-.6),(x,sg*5.0,-2.8),1.2,.7) # claws
            if fine: m.tone=.16; wheel(m,x,sg*6.9,-.8,.85,.95,6)
    if full:
        G=[Vector((19.75,y,z)) for z in(3.6,4.2) for y in(-2.4,2.4)]; m.panel(G,0,1,0,1,.96,.10,1.)
        for sg in(-1,1):
            for X in(-4.0,-1.2,1.6,4.4): p,q=(X-1.0,X+1.0) if sg<0 else (X+1.0,X-1.0); G=[Vector((u,sg*7.02,z)) for z in(4.2,6.6) for u in(p,q)]; m.panel(G,0,1,0,1,1.,.12,2.2)
    m.mat=1.
def flyer(m,r,w,d):
    """The scout: a seed-shaped body with a heavy brow, and a long jointed tail. Its four wings are models of their own, so they can beat and fold."""
    m.mat=.75; full=m.lod<2; fine=full and not m.plain; m.tone=.13; skin(m,[(-3.2,1.05,1.75,3.95,.6),(-1.6,1.65,1.3,4.25,.6),(1.4,1.95,.95,4.5,.6),(4.2,1.75,1.0,4.05,.6),(5.9,1.25,1.25,3.35,.6),(6.7,.70,1.6,2.75,.6)] if full else [(-3.2,1.05,1.75,3.95,.6),(1.4,1.95,.95,4.5,.6),(6.7,.8,1.5,2.9,.6)])
    x,q=-3.0,.98
    for i in range(5 if fine else 2): # tail: a row of joints, each a little smaller
        n=5 if fine else 2; L=5.9/n; q1=q*(.80 if fine else .5); m.tone=.10+.05*(i%2); skin(m,[(x-L,q1*.86,2.95-q1*.8,2.95+q1*.8,.7),(x+.12,q,2.92-q,2.92+q,.7)]); x-=L; q=q1
    m.tone=.09; m.block(-2.6,2.6,-.75,.75,4.0,5.0,(.7,.9,.2,.2)) # the ridge that carries the wings
    m.tone=.08; m.block(-9.3,-7.7,-1.5,1.5,2.95,3.2,(.5,.3,.3,.3)); m.block(-9.3,-7.9,-.12,.12,3.0,4.7,(.0,.8,0,0)) # tail fins
    if full: m.tone=.17; m.block(3.4,6.1,-1.35,1.35,3.0,4.15,(0,.55,.25,.25)); G=[Vector((x,y,z)) for x,z in((6.12,2.9),(5.52,3.98)) for y in(-1.0,1.0)]; m.panel(G,0,1,0,1,.97,.05,.8) # brow and the pilot's slit
    for x in(-1.7,1.7):
        for sg in(-1,1):
            m.tone=.17; m.block(x-.62,x+.62,*sorted((sg*.55,sg*1.75)),3.7,4.85,(.12,)*4) # wing roots
            if fine: lathe(m,x,sg*1.2,[(.55,4.7),(.5,5.1),(.2,5.2)],6)
    for x,y in((3.6,0),(-2.2,-1.9),(-2.2,1.9)): # legs with a knee
        m.tone=.08; beam(m,(x,y*.45,1.7),(x-.7,y*.95 if y else 0,.95),.6,.4); beam(m,(x-.7,y*.95 if y else 0,1.05),(x-.2,y,.2),.4,.3); m.block(x-.95,x+.55,y-.38,y+.38,0,.26,(.3,)*4)
    if full:
        for sg in(-1,1):
            p,q=(-.6,2.2) if sg<0 else (2.2,-.6); m.panel([Vector((u,sg*(1.95-.05*(z-1.6)),z)) for z in(1.8,2.9) for u in(p,q)],0,1,0,1,1.,.10,2.2)
            if fine: m.tone=.15; [m.block(X-.08,X+.08,*sorted((sg*1.7,sg*2.12)),1.7,3.0,(0,)*4) for X in(-.6,.1,.8,1.5,2.2)]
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
    """A stake as tall as a house: three braced blades driven into the sand hold a ribbed column inside a cage of rails. The weight that beats on it is a model of its own and slides between the rails."""
    m.mat=.75; full=m.lod<2; fine=full and not m.plain; n=12 if fine else 8 if full else 6; m.tone=.12; lathe(m,0,0,[(2.7,-1.),(2.7,.5),(1.9,1.3),(1.5,3.0),(1.5,3.9),(.55,4.1)],n)
    m.tone=.16; lathe(m,0,0,[(.55,4.0),(.55,12.2)],n if full else 5); m.tone=.10; lathe(m,0,0,[(2.0,12.0),(2.7,12.3),(2.7,12.9),(1.6,13.5),(.7,13.9)],n); disc(m,0,0,13.9,.7,n,0.); disc(m,0,0,12.0,2.0,n,.5,False)
    for i in range(3):
        t=math.radians(120*i+30); e=Vector((math.cos(t),math.sin(t),0)); Z=lambda q,z: e*q+Vector((0,0,z)); m.tone=.10+.02*i; beam(m,Z(1.2,3.2),Z(5.4,-1.6),.7,1.3,1.1,.6); m.tone=.17; beam(m,Z(2.45,.3),Z(2.35,12.5),.42,.42)
        if full: m.tone=.22; beam(m,Z(2.4,6.2),Z(4.1,.2),.26,.26)
        if fine:
            for z in(4.6,10.6): m.tone=.14; q=Z(2.4,z); m.block(q.x-.38,q.x+.38,q.y-.38,q.y+.38,z-.3,z+.3,(0,)*4)
    m.mat=1.
def hammer(m,r,w,d):
    m.mat=.75; full=m.lod<2; fine=full and not m.plain; m.tone=.08; lathe(m,0,0,[(1.2,0.),(1.85,.5),(1.85,2.0),(1.45,2.5),(.6,2.6)],12 if fine else 8 if full else 6)
    if full:
        for i in range(9 if fine else 5): t=i/(9 if fine else 5)*math.tau; m.tone=.17; X,Y=math.cos(t)*1.82,math.sin(t)*1.82; m.block(X-.17,X+.17,Y-.17,Y+.17,.55,1.95,(.08,)*4)
    m.mat=1.
def sledge(m,r,w,d):
    """What a convoy hauls its load on: two long runners that curl up in front, a flat bed, jars and wrapped bales lashed down on it, and two poles for whoever pulls."""
    m.mat=.75; full=m.lod<2; fine=full and not m.plain
    for sg in(-1,1):
        m.tone=.13; P=[(-1.75,.02),(1.05,.0),(1.62,.16),(1.95,.52)] if full else [(-1.75,.02),(1.2,.0),(1.95,.52)]
        for (x0,z0),(x1,z1) in zip(P,P[1:]): beam(m,(x0,sg*.52,z0+.05),(x1,sg*.52,z1+.05),.15,.15,.10,.10)
        if full:
            for x in(-1.35,-.3,.8): m.tone=.10; m.block(x-.06,x+.06,*sorted((sg*.45,sg*.59)),.08,.30,(0,)*4)
        m.tone=.18; beam(m,(1.72,sg*.40,.36),(3.5,sg*.24,.98),.07,.06)
    m.tone=.16; m.block(-1.62,1.25,-.62,.62,.28,.37,(0,)*4)
    if full: m.tone=.12; beam(m,(3.42,-.42,.96),(3.42,.42,.96),.06,.06)
    m.mat=1.
    for x0,x1,h,t in((-1.55,-.62,.62,.52),(-.55,.28,.80,.44)): m.tone=t; m.block(x0,x1,-.54,.54,.37,.37+h,(.22,.22,.30,.30))
    if fine:
        m.mat=.75; m.tone=.08
        for x,h in((-1.09,.62),(-.14,.80)): m.block(x-.035,x+.035,-.56,.56,.36,.385+h,(0,0,.29,.29)) # straps
        m.mat=1.
    for y in(-.29,.29): m.tone=.36 if y<0 else .30; lathe(m,.80,y,[(.20,.37),(.27,.52),(.27,.78),(.15,.95),(.17,1.02)],9 if fine else 7 if full else 5)
def teeth(m,r,w,d):
    """Where a worm died, longer ago than anybody remembers: a few of its teeth, still standing in the sand. Long thin blades, as pale as anything out here. One has fallen, one has lost its point."""
    full=m.lod<2; fine=full and not m.plain; S=9 if fine else 5 if full else 3
    ring=((-1.,.0),(-.36,-.42),(.36,-.46),(1.,.0),(.30,.50),(-.42,.40)) if full else ((-1.,0.),(.1,-.48),(1.,0.),(.1,.48)); n=len(ring) # a blade: sharp in front and behind, full in the middle
    def tooth(X,Y,z,to,rise,L,W,bend,turn,cut=1.):
        """to: the way it leans, rise: how steeply it stands, bend: how far the point curls over, turn: which way its flat side looks, cut: how much of it is left."""
        out=Vector((math.cos(to),math.sin(to),0)); up=Vector((0,0,1)); a=out*math.cos(rise)+up*math.sin(rise); b=(out*math.sin(rise)-up*math.cos(rise)); flat=a.cross(b)*math.cos(turn)+b*math.sin(turn); R=[]
        for k in range(S+1):
            t=k/S; t=t**.9*cut; p=Vector((X,Y,z))+a*(L*t)+b*(bend*t*t); e=(a*L+b*(2*bend*t)).normalized(); s=(flat-e*flat.dot(e)).normalized(); h=e.cross(s); half=W/2*max(.02,(1-t**1.7)**.8)*(1+.05*math.sin(k*2.3+X)*(0<k<S)); half=half if t<1 else .012
            R.append([p+s*(u*half)+h*(v*half*.62) for u,v in ring])
        m.mat=1.; m.soft=1
        for k in range(S):
            m.tone=.78+.22*min(1,(k+1)/S*1.3)
            for i in range(n): j=(i+1)%n; m.quad(R[k][i],R[k][j],R[k+1][j],R[k+1][i],edge=False)
        m.soft=0
        if cut<1: # broken straight across, darker inside
            m.tone=.55; c=sum(R[-1],Vector())/n
            for i in range(0,n,2): m.quad(c,R[-1][i],R[-1][(i+1)%n],R[-1][(i+2)%n],edge=False)
    tooth(-.45,.75,-1.3,.25,1.32,6.1,1.25,1.5,.5)             # the tall one
    tooth(-1.4,-.2,-1.2,2.75,1.16,5.2,1.05,1.0,-.4)          # leaning away to the left
    tooth(1.45,.05,-1.1,-.55,1.10,4.2,.92,1.0,.9)             # and to the right
    tooth(1.05,2.25,-1.,1.75,.98,4.3,.98,.6,.2,.62)           # the broken one
    tooth(-2.3,-2.5,-.08,.13,.045,4.4,.98,-.75,1.35)           # the fallen one
    if fine:
        for x,y,t,l in((2.1,2.75,-.5,.8),(-1.75,1.5,2.2,.5)): tooth(x,y,-.05,t,.10,l,.30,.05,1.3) # splinters
def tent(m,r,w,d):
    """What still shows of a sand tent while a storm goes over: the ridge of its cloth over three hoops, slack between them and running out flat into the sand, and the tube that lets those inside breathe."""
    full=m.lod<2; fine=full and not m.plain; N=18 if fine else 10 if full else 4; K=8 if fine else 4 if full else 2; m.mat=.5; m.soft=1
    def P(i,j):
        u=2*i/N-1; s=2*j/K-1; k=max(0,1-abs(u)**2.4)**.8; hoop=.80+.20*abs(math.cos(math.pi*1.5*u))**1.5; edge=1+.10*math.sin(5*u+3*s)+.06*math.sin(11*s)
        return Vector((2.35*u*edge+.12*s,(.45+.95*k)*s*(1+.08*math.sin(6*u)),-.16+.60*k*hoop*max(0,1-abs(s)**1.35)+.03*math.sin(4*u+5*s)*(1-abs(s))))
    for i in range(N):
        for j in range(K): m.tone=.55; m.quad(P(i,j),P(i+1,j),P(i+1,j+1),P(i,j+1),edge=False)
    m.soft=0; m.mat=.75; m.tone=.16; q=9 if fine else 7 if full else 4
    lathe(m,.80,.05,[(.075,.10),(.065,1.22),(.12,1.27),(.12,1.40),(.05,1.46)] if full else [(.08,.10),(.09,1.44)],q)
    if fine: m.tone=.12; lathe(m,.80,.05,[(.17,.18),(.16,.40),(.08,.50)],q) # the collar where it leaves the cloth
def put(name,m):
    me=bpy.data.meshes.new(name); me.from_pydata(m.v,[],m.f); me.update(); smooth(me,m); ca=me.color_attributes.new("Color","FLOAT_COLOR","CORNER"); ca.data.foreach_set("color",np.repeat(np.array(m.c,np.float32),4,axis=0).ravel())
    for nm,s in(("UVMap",m.u),("UV2",m.z),("UV3",[(q.x,1-q.z) for q in m.o]),("UV4",[(-q.y,1-m.w[i//4]) for i,q in enumerate(m.o)])): me.uv_layers.new(name=nm).data.foreach_set("uv",np.array(s,np.float32).ravel())
    me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0; me.materials.append(bpy.data.materials.get("stone") or bpy.data.materials.new("stone")); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return len(m.f)*2
def save(name): bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,name),export_yup=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_texcoords=True,export_materials="EXPORT")
def models(file,all_):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name,fn in all_:
        t=[]
        for i,lod in enumerate((0,1,3)): m=M(lod); m.next=9; fn(m,random.Random(5),40,30); tidy(m,below=True); t.append(put(f"{name}_lod{i}",m))
        print("KIT",name,t)
    save(file)
only={"sledge","teeth","tent"}&set(sys.argv)
for name,fn in(("sledge",sledge),("teeth",teeth),("tent",tent)):
    if not only or name in only: models(name+".glb",((name,fn),))
if only: sys.exit()
models("machines.glb",(("harvester",harvester),("carrier",carrier),("flyer",flyer),("wing",wing),("thumper",thumper),("hammer",hammer)))
# ---- the worm ----
bpy.ops.wm.read_factory_settings(use_empty=True); rng=np.random.default_rng(4); N=60; R0=21.; TOP=118.; v=[];f=[];c=[]
def noise(n,k): # smooth, closed round
    a=rng.uniform(-1,1,k); return np.interp(np.arange(n)/n*k,np.arange(k+1),np.append(a,a[0]))
def ring(rad,z,zone,shade,deep=0.,bump=None):
    i=len(v); a=np.arange(N)/N*math.tau; q=rad*(1+(bump if bump is not None else 0)); v.extend(np.stack([np.cos(a)*q,np.sin(a)*q,np.broadcast_to(z,N)],1).tolist()); s=np.clip(shade+(bump if bump is not None else 0)*4,0,1); c.extend([(zone,float(x),deep,1.) for x in np.broadcast_to(s,N)]); return i
def join(a,b):
    for i in range(N): j=(i+1)%N; f.append((a+i,a+j,b+j,b+i))
z=0.; last=None; long=noise(N,26)*.018 # furrows that run the whole length
while z<TOP-6: # hide: heavy overlapping rings, each a little different
    h=float(rng.uniform(3.4,6.6)); t=z/TOP; r=R0*(1.0-.05*t); w=noise(N,14)*.016; w2=np.round(noise(N,30)*1.6)*.010
    for dz,k,sh in((0,.950,.05),(.07,1.012,.50),(.20,1.024,.85),(1.,.968,.45)): # each ring overlaps the one above like a roof tile: a sharp lip, then a long slope. The finer relief is in the shader
        i=ring(r*k,z+dz*h+w*9,0.,sh,0.,long+w*(k>.98)+w2*(k>.98)); 
        if last is not None: join(last,i)
        last=i
    z+=h
lip=noise(N,16)*.03
for rad,dz,sh in((.975,1.5,.5),(1.0,4.2,.75),(.965,6.6,.70),(.89,8.0,.55)): i=ring(R0*.955*rad,z+dz+lip*22,0.,sh,0.,long*.6+lip*.4); join(last,i); last=i
edge=z+8.; rows=[]
for k in range(16): t=(k+1)/16; rad=R0*.955*(.89-.74*t**.75); i=ring(rad,edge-46*t**1.15,.5,.60*(1-t)**1.3+.04,t,noise(N,20)*.03); join(last,i); last=i; rows.append((rad,edge-46*t**1.15,t))
f.append(tuple(last+i for i in range(N)))
for k,(rad,zz,t) in enumerate(rows[:9]): # teeth: rows of long thin blades that point down the throat
    n=int(96-k*4)
    for i in range(n):
        a=(i+.5*(k%2)+float(rng.uniform(-.2,.2)))/n*math.tau; L=float(rng.uniform(5.,8.))*(1-.45*t)*(1 if k else .8); wd=rad*math.tau/n*.34; e=np.array((math.cos(a),math.sin(a),0)); s=np.array((-e[1],e[0],0)); base=e*(rad*1.01)+np.array((0,0,zz)); tip=e*(rad-L*.72)+np.array((0,0,zz-L*.62+2.2)); j=len(v)
        for p,sh in((base-s*wd+(0,0,.5),.55),(base+s*wd+(0,0,.5),.55),(base+(0,0,-1.1),.25),(tip,1.)): v.append(tuple(map(float,p))); c.append((1.,sh,t,1.))
        f.extend([(j,j+1,j+3),(j+1,j+2,j+3),(j+2,j,j+3)])
me=bpy.data.meshes.new("worm"); me.from_pydata(v,[],f); me.update(); me.shade_smooth(); ca=me.color_attributes.new("Color","FLOAT_COLOR","POINT"); ca.data.foreach_set("color",np.array(c,np.float32).ravel()); me.color_attributes.active_color=ca; me.color_attributes.render_color_index=0
o=bpy.data.objects.new("worm",me); bpy.context.collection.objects.link(o); me.materials.append(bpy.data.materials.new("hide")); print("KIT worm",len(f)*2); save("worm.glb")

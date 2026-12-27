"""Color grades as 33-point lookup tables. Run: python3 art/grade.py   Writes game/assets/lut_<preset>.png (33 slices side by side).
The day grade maps our measured tones and colors onto those measured from Dune's Arrakeen frames (numbers only, no film images here)."""
import os
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"game","assets"); N=33
def curve(P):
    """Smooth monotone curve through points."""
    n=len(P); d=[(P[i+1][1]-P[i][1])/(P[i+1][0]-P[i][0]) for i in range(n-1)]; m=[d[0]]+[0 if d[i-1]*d[i]<=0 else 2/(1/d[i-1]+1/d[i]) for i in range(1,n-1)]+[d[-1]]
    def f(x):
        x=min(max(x,P[0][0]),P[-1][0]); i=0
        while i<n-2 and x>P[i+1][0]: i+=1
        h=P[i+1][0]-P[i][0]; t=(x-P[i][0])/h
        return (1+2*t)*(1-t)**2*P[i][1]+t*(1-t)**2*h*m[i]+t*t*(3-2*t)*P[i+1][1]+t*t*(t-1)*h*m[i+1]
    return f
def table(name,tone,have,want,keep=1.1,mix=1.0,tint=0.,shift=False):
    """tone: brightness in -> out. have/want: (brightness, red-minus-luma, blue-minus-luma) in our picture and in the target."""
    T=curve(tone); hr,hb=curve([(a,b) for a,b,c in have]),curve([(a,c) for a,b,c in have]); wr,wb=curve([(a,b) for a,b,c in want]),curve([(a,c) for a,b,c in want])
    im=Image.new("RGB",(N*N,N)); px=im.load()
    for b in range(N):
        for g in range(N):
            for r in range(N):
                R,G,B=r/(N-1),g/(N-1),b/(N-1); y=.2126*R+.7152*G+.0722*B; o=T(y); cr,cb=R-y,B-y
                kr,kb=wr(o)/max(hr(y),.004),wb(o)/min(hb(y),-.004); warm=min(1,max(0,-cb/max(-hb(y),.004)))   # scale color, so pale sky and haze stay pale
                near=1/(1+(max(0,(cr*cr+cb*cb)**.5-.16)/.12)**2)                                                # leave lamps and strong accents alone
                kr,kb=1+(min(kr,1.8)-1)*mix*near,1+(min(kb,1.8)-1)*mix*near
                dev=cr-hr(y)*warm; nr=cr*kr+dev*(keep-1); nb=cb*kb; cream=max(0,1-warm)*o*tint; nr+=cream*.35; nb-=cream
                if shift: n2=1/(1+(((cr-hr(y))**2+(cb-hb(y))**2)**.5/.10)**2); nr=cr+mix*n2*(wr(o)-hr(y)); nb=cb+mix*n2*(wb(o)-hb(y))   # cold palettes: move the color instead
                R2,B2=o+nr,o+nb; G2=(o-.2126*R2-.0722*B2)/.7152
                px[b*N+r,g]=tuple(int(min(1,max(0,c))*255+.5) for c in (R2,G2,B2))
    im.save(os.path.join(OUT,"lut_%s.png"%name))
def pal(*hexes):
    o=[]
    for h in hexes:
        r,g,b=[int(h[i:i+2],16)/255 for i in(0,2,4)]; y=.2126*r+.7152*g+.0722*b; o.append((y,r-y,b-y))
    o.sort(); return [(0,0,0)]+o+[(1,o[-1][1]*.35,o[-1][2]*.35)]
OURS=[(0,0,0),(.12,.013,-.020),(.25,.030,-.040),(.37,.038,-.055),(.50,.052,-.079),(.62,.063,-.095),(.75,.080,-.121),(.82,.088,-.132),(1,.09,-.14)]
# Both films together, from 29 frames (26 December): Part Two sets the contrast and the rich mid tones, Part One the pale stone.
FILM=[(0,0,0),(.06,.006,-.006),(.10,.014,-.014),(.15,.024,-.024),(.20,.034,-.036),(.25,.045,-.049),(.35,.064,-.078),(.45,.074,-.100),(.55,.072,-.103),(.63,.062,-.096),(.72,.047,-.078),(.80,.033,-.054),(.86,.020,-.038),(.93,.006,-.024),(1,0,-.012)]
def then(tone,punch):
    """The first curve lines our render up with the films' middle tones; the second adds their contrast."""
    A,B=curve(tone),curve(punch); xs=[0,.03,.06,.09,.12,.16,.20,.25,.32,.38,.45,.51,.57,.63,.70,.77,.84,.90,.95,1]; return [(x,B(A(x))) for x in xs]
if __name__=="__main__":
    table("day",then([(0,.004),(.12,.052),(.25,.178),(.32,.262),(.45,.432),(.57,.556),(.70,.706),(.77,.800),(.90,.935),(1,.985)],[(0,.018),(.08,.050),(.165,.100),(.23,.155),(.34,.290),(.44,.420),(.59,.625),(.70,.755),(.77,.830),(.83,.888),(.92,.952),(1,.985)]),OURS,FILM,1.25,1.0,.022)
    table("low",then([(0,.004),(.10,.045),(.25,.180),(.45,.430),(.65,.675),(.82,.865),(1,.985)],[(0,.014),(.06,.040),(.11,.072),(.18,.140),(.26,.240),(.37,.395),(.55,.640),(.70,.800),(.85,.920),(1,.985)]),pal("3c291f","543929","7e634a","b98a62"),pal("120c0a","251a16","523a2e","8a5f42","c0946a","dcb690","f0dcc2"),1.1,.8)
    table("dust",then([(0,.006),(.10,.060),(.25,.225),(.45,.450),(.70,.715),(1,.97)],[(0,.016),(.13,.095),(.25,.225),(.36,.375),(.45,.500),(.60,.665),(1,.97)]),pal("3d2b20","593d28","674930","8a6340"),pal("261815","31211b","473024","573c2b","7e6348","9d8367","c5ab92"),1.1,.8)
    table("night",then([(0,.004),(.06,.040),(.15,.125),(.25,.250),(.45,.475),(.75,.78),(1,.98)],[(0,.010),(.03,.026),(.10,.092),(.18,.190),(.24,.262),(.45,.500),(.75,.80),(1,.98)]),pal("0b1011","232826","3a433f"),pal("060a0b","16191a","1f2323","293231","2f3a39","6c7776"),1.1,.8,0.,True)

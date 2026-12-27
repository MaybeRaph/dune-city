"""Compare our pictures with numbers measured from the films (numbers only, no film images). Run: python3 art/filmcheck.py picture.png [...]
Prints the colors at 1, 5, 10, 25, 50, 75, 90, 95 and 99% of brightness, and grain per brightness band (strength out of 255 / smoothness),
after shrinking to 1920 wide and saving as JPEG, the same way the film frames reached us."""
import io,sys
from PIL import Image
def measure(path):
    im=Image.open(path).convert("RGB"); im=im.resize((1920,round(1920*im.height/im.width)),Image.LANCZOS); f=io.BytesIO(); im.save(f,"JPEG",quality=90); im=Image.open(f).convert("RGB"); W,H=im.size; d=list(im.getdata())
    Y=[.2126*r+.7152*g+.0722*b for r,g,b in d]; s=sorted(range(0,W*H,37),key=Y.__getitem__); P=[]
    for q in(.01,.05,.1,.25,.5,.75,.9,.95,.99):
        k=int(q*len(s)); w=s[max(0,k-150):k+150]; P.append("".join("%02x"%round(sum(d[i][j] for i in w)/len(w)) for j in range(3)))
    B={}
    for by in range(24,H-40,16):
        for bx in range(24,W-40,16):
            R=[Y[(by+y)*W+bx:(by+y)*W+bx+16] for y in range(16)]; m=sum(map(sum,R))/256; sy=sum((y-7.5)*sum(r) for y,r in enumerate(R))/5440; sx=sum((x-7.5)*v for r in R for x,v in enumerate(r))/5440; e=l=0
            for y,r in enumerate(R):
                p=None
                for x,v in enumerate(r):
                    v-=m+sx*(x-7.5)+sy*(y-7.5); e+=v*v
                    if p is not None: l+=v*p
                    p=v
            B.setdefault(min(7,int(m/32)),[]).append(((e/256)**.5,(l/240)/(e/256+1e-9)))
    g=[]
    for b,v in sorted(B.items()):
        if len(v)>60: v.sort(); q=v[int(len(v)*.05):int(len(v)*.2)+1]; g.append("%d:%.2f/%.2f"%(b,sum(a for a,_ in q)/len(q),sum(a for _,a in q)/len(q)))
    return " ".join(P)+" | grain "+" ".join(g)
if __name__=="__main__":
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as x:
        for p,r in zip(sys.argv[1:],x.map(measure,sys.argv[1:])): print("%-16s"%p.split("/")[-1][:-4],r)

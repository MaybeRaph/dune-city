# Numbers for a round of pictures made with bench=ultra.   python art/ultra_score.py ROUND [ROUND BEFORE]
# lamps: how much of the city's windows can be seen at night, as warm bright pixels for each thousand of the picture, and how that holds up from near (B) to far (D)
# pool: how much lamplight lies on the ground round them. beams: how much the light in the air varies over tens of metres. clip/crush: blown out and pitch black.
# spread: contrast. flicker: mean change between two frames of a still view, in steps of 255. ms: a frame, still and turning.
import sys, os, numpy as np
from PIL import Image, ImageFilter
def pic(p): return np.asarray(Image.open(p).convert("RGB")).astype(np.float32)
def lum(a): return a @ np.array([.2126,.7152,.0722], np.float32)
def score(d):
    out={}
    ms={l.split()[1]:l.split()[2:4] for l in open(os.path.join(d,"log")) if l.startswith("TRIAL ") and "_" in l.split()[1]}
    for f in sorted(os.listdir(d)):
        if not f.endswith(".png") or f.endswith("_again.png") or f.endswith("_turned.png"): continue
        n=f[:-4]; a=pic(os.path.join(d,f)); L=lum(a); r={}; warm=(a[...,0]>1.6*a[...,2]+18)
        if n.endswith("night") or n.endswith("dusk"):
            r["lamps"]=1000*float((warm&(a[...,0]>105)).mean()); r["pool"]=1000*float((warm&(a[...,0]<=105)).mean())
        im=Image.fromarray(L.clip(0,255).astype(np.uint8)).resize((480,270)); wide=np.asarray(im.filter(ImageFilter.GaussianBlur(5))).astype(np.float32); wider=np.asarray(im.filter(ImageFilter.GaussianBlur(28))).astype(np.float32)
        r["beams"]=float(np.abs(wide-wider).mean()); r["clip"]=100*float((a.min(-1)>=250).mean()); r["crush"]=100*float((a.max(-1)<=4).mean()); r["spread"]=float(L.std()); r["mean"]=float(L.mean())
        g=os.path.join(d,n+"_again.png")
        if os.path.exists(g): r["flicker"]=float(np.abs(pic(g)-a).mean())
        if n in ms: r["ms"]=float(ms[n][0]); r["turning"]=float(ms[n][1])
        out[n]=r
    return out
new=score(sys.argv[1]); old=score(sys.argv[2]) if len(sys.argv)>2 else {}
for n,r in new.items(): print("%-9s"%n+"  ".join("%s %.2f%s"%(k,v,"" if k not in old.get(n,{}) else " (%+.2f)"%(v-old[n][k])) for k,v in r.items()))
for l in open(os.path.join(sys.argv[1],"log")):
    if "memory" in l: print(l.strip())
if "B_night" in new and "D_night" in new: print("lamps kept from B to D: %.0f%%"%(100*new["D_night"]["lamps"]/max(new["B_night"]["lamps"],1e-6)))

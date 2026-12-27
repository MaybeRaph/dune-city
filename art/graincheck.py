"""Grain alone, per brightness band: the same view with and without grain. python3 art/graincheck.py with.png without.png
Films, same measure (standard deviation out of 255 at 1920 wide): Part One 1.9 in shadows and mid tones, 1.4 at band 5, 0.7 in the brightest; Part Two about half."""
import io,sys
from PIL import Image
def g(p): im=Image.open(p).convert("RGB").convert("L"); im=im.resize((1920,1080),Image.LANCZOS); f=io.BytesIO(); im.save(f,"JPEG",quality=90); return list(Image.open(f).getdata())
a,b=g(sys.argv[1]),g(sys.argv[2]); B={}
for by in range(0,1072,16):
    for bx in range(0,1904,16):
        d=[];m=0
        for y in range(by,by+16): o=y*1920+bx; d.append([a[o+i]-b[o+i] for i in range(16)]); m+=sum(b[o:o+16])
        k=sum(map(sum,d))/256; e=sum((v-k)**2 for r in d for v in r)/256; l=sum((r[i]-k)*(r[i+1]-k) for r in d for i in range(15))/240; B.setdefault(int(m/256/32),[]).append((e**.5,l/(e+1e-9)))
print(sys.argv[1].split("/")[-1]," ".join("%d:%.2f/%.2f"%(k,sorted(x[0] for x in v)[len(v)//3],sorted(x[1] for x in v)[len(v)//2]) for k,v in sorted(B.items()) if len(v)>30))

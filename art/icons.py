"""The interface's glyphs, cut like stencils from one stone shape each: sloped sides, flat tops, deep slots. White on nothing; the game colors them.
Run: python3 art/icons.py   Order must match ICONS in game/scripts/ui.gd."""
from PIL import Image, ImageDraw
import math, os
C,SS,COLS=160,4,8; Z=C*SS/64
NAMES="street avenue homes industry trade airwell greatwell cistern spiceworks scout harvest thumper watchtower shiphall citadel clear money people house work water store worm pause play fast fastest day look back still ship hearth veil burrow rockhall dewsnare stillhouse deepcistern crafthall shadenet noise shelter storm walk cellar gather spice wreck hollow convoy tooth suit folk weavehall ride tenthall".split()
class G:
    def __init__(s): s.im=Image.new("L",(C*SS,C*SS),0); s.d=ImageDraw.Draw(s.im)
    def poly(s,pts,on=1): s.d.polygon([(x*Z,y*Z) for x,y in pts],fill=255*on)
    def trap(s,cx,y0,y1,top,bot,on=1): s.poly([(cx-top,y0),(cx+top,y0),(cx+bot,y1),(cx-bot,y1)],on)
    def box(s,x0,y0,x1,y1,on=1): s.poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],on)
    def disc(s,x,y,r,on=1): s.d.ellipse([(x-r)*Z,(y-r)*Z,(x+r)*Z,(y+r)*Z],fill=255*on)
    def ring(s,x,y,r,w): s.disc(x,y,r); s.disc(x,y,r-w,0)
    def line(s,pts,w,on=1):
        for (a,b),(c,d) in zip(pts,pts[1:]):
            L=math.hypot(c-a,d-b); nx,ny=-(d-b)/L*w/2,(c-a)/L*w/2; s.poly([(a+nx,b+ny),(c+nx,d+ny),(c-nx,d-ny),(a-nx,b-ny)],on)
        for a,b in pts[1:-1]: s.disc(a,b,w/2,on)
def slots(g,cx,y0,y1,n,gap,w,lean=0.):
    for i in range(n): x=cx+(i-(n-1)/2)*gap; q=(x-cx)*lean; g.poly([(x-w/2-q,y0),(x+w/2-q,y0),(x+w/2+q,y1),(x-w/2+q,y1)],0)
def street(g): g.poly([(27,8),(37,8),(46,56),(18,56)]); [g.box(30.8,a,33.2,b,0) for a,b in((12,19),(25,33),(40,50))]
def avenue(g): g.poly([(22,8),(42,8),(58,56),(6,56)]); g.poly([(30.6,8),(33.4,8),(35.4,56),(28.6,56)],0); [g.poly([(32+s*5.6-.9,a),(32+s*5.6+.9,a),(32+s*(5.6+(b-a)*.09)+1.2,b),(32+s*(5.6+(b-a)*.09)-1.2,b)],0) for s in(-1,1) for a,b in((12,19),)]; [g.poly([(32+s*x0-1,a),(32+s*x0+1,a),(32+s*x1+1.4,b),(32+s*x1-1.4,b)],0) for s in(-1,1) for x0,x1,a,b in((8.5,10.2,26,34),(12,14.4,42,51))]
def homes(g): g.trap(20,30,56,10,14); g.trap(43,16,56,9,14); g.box(17.5,46,22.5,56,0); slots(g,43,24,34,3,5,2.2); g.box(40.5,45,45.5,56,0); g.box(29.6,14,31.2,56,0)
def industry(g): g.trap(32,38,56,24,27); g.trap(18,12,40,3.6,6.4); g.trap(33,20,40,3.6,6.4); slots(g,32,44,51,6,7.4,3.)
def trade(g): g.poly([(8,22),(56,22),(50,34),(14,34)]); [g.box(x,34,x+3,56) for x in(14,47)]; g.box(20,44,44,56); [g.poly([(8+i*9.6+4.2,22),(8+i*9.6+5.8,22),(14+i*7.2+4.4,34),(14+i*7.2+3,34)],0) for i in range(5)]
def airwell(g): g.poly([(20,12),(44,8),(47,56),(17,56)]); g.poly([(24,17),(40,14.4),(41,33),(23,33)],0); [g.box(x,12,x+1.9,34) for x in(28,33,38)]; g.box(12,52,52,56)
def greatwell(g):
    for c,t in((14,22),(50,22),(32,10)): g.poly([(c-8,t+3),(c+8,t),(c+9.5,50),(c-9.5,50)]); g.poly([(c-5,t+8),(c+5,t+6.2),(c+5.6,t+22),(c-5.6,t+22)],0); g.box(c-1,t+5,c+1,t+23)
    g.box(3,52,61,57); g.box(22.6,24,24,50,0); g.box(40,24,41.4,50,0)
def cistern(g): g.trap(32,26,54,22,27); [g.poly([(c-9,26),(c-6,17),(c+6,17),(c+9,26)]) for c in(21,43)]; g.box(8,31,56,33,0); g.poly([(32,37),(37,45),(32,50.5),(27,45)],0)
def spiceworks(g): g.trap(32,26,56,25,28); g.poly([(17,26),(47,26),(43,38),(21,38)],0); [g.poly([(x,h),(x+5,h),(x+7,28),(x-1,28)]) for x,h in((8,12),(15.5,8))]; slots(g,32,44,52,6,7.,2.8)
def scout(g): g.poly([(32,6),(37,18),(36,34),(33.4,58),(30.6,58),(28,34),(27,18)]); [g.poly([(32+s*5,20),(32+s*29,13),(32+s*29,16),(32+s*5,25)]) for s in(-1,1)]; [g.poly([(32+s*5,28),(32+s*25,34),(32+s*25,37),(32+s*5,33)]) for s in(-1,1)]
def harvest(g): g.poly([(8,40),(12,24),(42,18),(54,28),(58,40)]); [g.box(x,41.5,x+6,50) for x in(12,23,34,45)]; g.box(6,52,58,54.4); slots(g,28,28,35,4,6.4,2.6)
def thumper(g): g.poly([(29,8),(35,8),(34,48),(32,56),(30,48)]); g.box(24,8,40,13); g.poly([(26,18),(38,18),(36.5,28),(27.5,28)]); [g.d.arc([(32-r)*Z,(52-r*.42)*Z,(32+r)*Z,(52+r*.42)*Z],200 if r>20 else 190,-20,fill=255,width=int(2.3*Z)) or g.d.arc([(32-r)*Z,(52-r*.42)*Z,(32+r)*Z,(52+r*.42)*Z],20,160,fill=255,width=int(2.3*Z)) for r in(14,25)]
def watchtower(g): g.trap(32,24,56,6,9.5); g.poly([(20,8),(44,8),(41,24),(23,24)]); g.box(24.5,13,39.5,17,0); g.poly([(31,26),(33,26),(33.4,56),(30.6,56)],0); g.box(16,53,48,57); g.box(31.3,2,32.7,9)
def shiphall(g): g.poly([(6,56),(10,16),(20,16),(20,40),(44,40),(44,28),(54,28),(58,56)]); slots(g,32,45,52,7,6.6,2.6); g.poly([(24,30),(29,22),(45,20),(50,24),(47,30)]); g.box(13,22,16.6,38,0)
def citadel(g): g.trap(32,46,57,22,28); g.trap(32,34,44.6,15,19.5); g.trap(32,6,32.6,5.5,11.5); g.box(31,6,33,33,0); slots(g,32,49,54,7,6.8,2.6); slots(g,32,37,42,5,6,2.4)
def clear(g): g.trap(32,34,54,18,24); g.poly([(14,34),(26,34),(21,41),(27,46),(19,54),(8,54)],0); g.line([(18,10),(46,30)],4.4); g.line([(46,10),(18,30)],4.4)
def money(g): g.poly([(32,6),(54,32),(32,58),(10,32)]); g.poly([(32,15),(46.5,32),(32,49),(17.5,32)],0); g.poly([(32,22),(40.5,32),(32,42),(23.5,32)])
def people(g): g.disc(32,17,7.2); g.poly([(24,27),(40,27),(46,57),(18,57)]); g.poly([(31,34),(33,34),(34,57),(30,57)],0)
def house(g): g.trap(32,18,56,16,22); g.box(27,38,37,56,0); slots(g,32,25,31,3,8,3.)
def work(g): g.line([(20,56),(38,20)],5.4); g.poly([(24,12),(50,18),(54,28),(44,28),(22,20)]); g.box(10,54,54,57.5)
def water(g): g.poly([(32,4),(46.4,31),(17.6,31)]); g.disc(32,40,16.8); g.d.pieslice([(32-10)*Z,(39-10)*Z,(32+10)*Z,(39+10)*Z],10,170,fill=0)
def store(g): g.trap(32,12,56,14,20); g.poly([(22,20),(42,20),(43.6,32),(20.4,32)],0); g.box(12,54,52,58)
def worm(g):
    g.ring(32,32,27,4.2)
    for n,r,L in((14,21.5,8.5),(9,11.5,7.)):
        for i in range(n): a=i/n*math.tau; w=.62*math.pi/n; g.poly([(32+math.cos(a-w)*r,32+math.sin(a-w)*r),(32+math.cos(a+w)*r,32+math.sin(a+w)*r),(32+math.cos(a)*(r-L),32+math.sin(a)*(r-L))])
def pause(g): g.poly([(17,12),(28,12),(28,52),(17,52)]); g.box(36,12,47,52)
def tri(g,x,w,h=20): g.poly([(x,32-h),(x+w,32),(x,32+h)])
def play(g): tri(g,19,31)
def fast(g): tri(g,9,23); tri(g,33,23)
def fastest(g): tri(g,4,18,17); tri(g,23,18,17); tri(g,42,18,17)
def day(g): g.disc(32,28,13); g.poly([(4,48),(20,41),(36,47),(50,41),(60,45),(60,50),(50,46),(36,52),(20,46),(4,53)])
def look(g): g.poly([(4,32),(18,18),(32,14),(46,18),(60,32),(46,46),(32,50),(18,46)]); g.disc(32,32,12,0); g.disc(32,32,6)
def back(g): g.poly([(6,30),(26,10),(26,22),(56,22),(56,38),(26,38),(26,50)]); 
def still(g): g.poly([(8,46),(12,32),(42,27),(54,35),(57,46)]); g.box(4,49,60,52.4); [g.box(x,14,x+9,17) for x in(14,27.5,41)]
def ship(g): g.poly([(8,30),(14,22),(50,22),(56,30),(50,38),(14,38)]); [g.ring(x,30,8,3.2) for x in(11,53)]; g.box(22,40,24.6,52); g.box(39.4,40,42,52); g.box(18,51,46,54)
# the refuge
def hearth(g): g.d.arc([5*Z,14*Z,59*Z,60*Z],150,390,fill=255,width=int(5*Z)); g.poly([(24,50),(29,26),(35,26),(40,50)]); g.poly([(32,4),(39,16),(35,23),(29,23),(26,15)]); g.box(30.6,33,33.4,50,0)
def veil(g): g.poly([(4,52),(20,22),(32,14),(44,22),(60,52),(48,47),(32,50),(16,47)]); g.line([(32,8),(32,16)],2.4); g.poly([(32,24),(33.6,50),(30.4,50)],0); g.line([(4,52),(4,57)],2.2); g.line([(60,52),(60,57)],2.2)
def burrow(g): g.poly([(3,54),(16,26),(48,26),(61,54)]); g.trap(32,34,54,13,16,0); g.trap(32,37,54,10.4,12.8); g.box(27.6,43,36.4,54,0); [g.box(x,18,x+6,23) for x in(20,29,38)]
def rockhall(g): g.poly([(4,57),(8,18),(20,8),(38,5),(52,14),(60,57)]); [g.poly([(x-w*.8,t),(x+w*.8,t),(x+w,57),(x-w,57)],0) for x,w,t in((18,4,30),(32,5.4,24),(46,4,30))]
def dewsnare(g): g.trap(32,44,57,9,15); [g.poly([(32+math.sin(a)*8-1.6*math.cos(a),45-math.cos(a)*8),(32+math.sin(a)*22-3.6*math.cos(a),45-math.cos(a)*24-3*math.sin(a)),(32+math.sin(a)*38,45-math.cos(a)*38),(32+math.sin(a)*22+3.6*math.cos(a),45-math.cos(a)*24+3*math.sin(a)),(32+math.sin(a)*8+1.6*math.cos(a),45-math.cos(a)*8)]) for a in(-.95,-.48,0,.48,.95)]
def stillhouse(g): [g.trap(x,24,55,q*.8,q) for x,q in((19,13),(47,9.5))]; [g.trap(x,17,23,q*.4,q*.55) for x,q in((19,13),(47,9.5))]; g.box(18,11,48,14.4); g.box(17.4,11,20.6,19); g.box(45.4,11,48.6,19); slots(g,19,30,48,3,6.6,2.4,.12); slots(g,47,30,48,2,6.6,2.4,.12)
def deepcistern(g): g.trap(32,18,26,18,24); g.trap(32,11,17,6,8); g.poly([(8,29),(56,29),(46,58),(18,58)]); g.poly([(32,33),(39.4,45),(32,53),(24.6,45)],0)
def crafthall(g): g.poly([(5,55),(11,32),(53,32),(59,55)]); [g.poly([(x-3.4,14),(x+3.4,14),(x+5,30),(x-5,30)]) for x in(18,32,46)]; [g.box(x-1,18,x+1,28,0) for x in(18,32,46)]; g.trap(32,40,55,18,19.4,0); g.line([(26,55),(38,44)],3.6); g.line([(33,42),(42,47)],5)
def shadenet(g):
    g.poly([(3,40),(16,18),(24,27),(38,12),(48,25),(61,38),(50,37),(42,42),(32,37),(20,43)]); [g.line([(a,b),(a,57)],2.4) for a,b in((16,18),(38,12))]
    for x,y in((18,31),(28,30),(38,24),(46,31),(35,32)): g.disc(x,y,2.1,0)
def noise(g): g.poly([(6,25),(15,25),(27,13),(27,51),(15,39),(6,39)]); [g.d.arc([(26-r)*Z,(32-r)*Z,(26+r)*Z,(32+r)*Z],-46,46,fill=255,width=int(4.2*Z)) for r in(14,23,32)]
def shelter(g): g.poly([(3,40),(18,14),(46,14),(61,40)]); g.poly([(14,40),(23,23),(41,23),(50,40)],0); g.disc(32,34,5.6); g.poly([(26,42),(38,42),(42,58),(22,58)])
def storm(g):
    for y,a,b in((14,20,60),(24,8,50),(34,16,56),(44,6,42),(54,22,48)): g.poly([(a,y-1),(a+10,y-3.4),(b-6,y-3.4),(b,y),(b-6,y+3.4),(a+10,y+3.4),(a,y+1)])
def walk(g): g.poly([(3,54),(20,38),(38,46),(61,34),(61,54)]); [(g.disc(x,y,3.4),g.poly([(x-3.6,y+5),(x+3.6,y+5),(x+5,y+20),(x-5,y+20)])) for x,y in((18,18),(32,24),(46,14))]
def cellar(g): g.box(4,24,60,28.4); g.trap(32,13,22,9,12); g.poly([(9,31),(55,31),(50,57),(14,57)]); [g.poly([(x-5,37),(x+5,37),(x+4.2,53),(x-4.2,53)],0) for x in(21,32,43)]
def gather(g): g.disc(36,12,6.6); g.poly([(28,21),(43,21),(48,40),(50,57),(42,57),(37,43),(31,57),(22,57),(28,40)]); g.poly([(11,20),(25,17),(25,42),(13,40)]); g.line([(50,24),(53,57)],2.6)
def convoy(g): g.poly([(4,49),(9,40),(47,40),(60,33),(61,37),(50,49)]); g.trap(19,20,37,7,10); g.trap(38,25,37,5,7); g.box(6,53,58,56.6)
def spice(g): g.poly([(4,54),(18,38),(32,32),(47,39),(60,54)]); [g.poly([(x,y-q),(x+q*.8,y),(x,y+q),(x-q*.8,y)]) for x,y,q in((32,17,9),(16,25,5.4),(48,26,5.4))]; [g.poly([(x,y-3),(x+2.4,y),(x,y+3),(x-2.4,y)],0) for x,y in((24,46),(33,41),(43,47))]
def wreck(g): g.poly([(4,55),(12,33),(28,20),(34,26),(24,55)]); [g.d.arc([(x-14)*Z,(y)*Z,(x+14)*Z,(y+60)*Z],182,300,fill=255,width=int(4*Z)) for x,y in((44,17),(55,27))]; g.poly([(13,40),(23,32),(22,38),(14,46)],0); g.box(3,55,61,58.4)
def hollow(g): g.poly([(3,34),(17,34),(26,50),(38,50),(47,34),(61,34),(61,58),(3,58)]); g.poly([(32,8),(39.4,23),(24.6,23)]); g.disc(32,27.6,8.6)
def tooth(g): g.poly([(11,58),(12,45),(17,32),(26,20),(39,10),(55,4),(47,15),(41,28),(38,42),(38,58)]); g.poly([(22.4,52),(24.4,41),(30,29),(39,18.5),(32.6,31),(28,42),(26,52)],0)
def suit(g):
    g.poly([(32,2),(38.6,5.4),(42.6,13),(44,22),(51,29),(55.6,50),(49.4,52),(45.4,38),(45,59),(19,59),(18.6,38),(14.6,52),(8.4,50),(13,29),(20,22),(21.4,13),(25.4,5.4)]) # one piece, from the hood to the hem
    g.poly([(27,11.4),(37,11.4),(39,17),(37.6,24),(32,28),(26.4,24),(25,17)],0); g.poly([(27,17.6),(37,17.6),(36,22.6),(32,25.4),(28,22.6)]) # the face in it, covered to the eyes
    g.line([(33.4,24),(38,31),(36.6,39)],2.2,0); g.box(22,41,42,43.4,0); g.poly([(31,48),(33,48),(34,59),(30,59)],0) # the tube the breath goes down, the belt
def folk(g):
    for cx,y,o in((22,9,0),(42.5,5,2.6),(42.5,5,0)): # the nearer one stands a little in front
        g.poly([(cx-1-o*.3,y-o),(cx+5+o,y+3-o*.4),(cx+7.6+o,y+12),(cx+12+o,y+22),(cx+15+o,58),(cx-15-o,58),(cx-12-o,y+22),(cx-7.6-o,y+12),(cx-5.6-o,y+4-o*.4)],0 if o else 1)
    for cx,y in((22,9),(42.5,5)): g.poly([(cx-3.6,y+8),(cx+3.6,y+8),(cx+3.2,y+15),(cx,y+17.4),(cx-3.2,y+15)],0)
    g.poly([(41.6,30),(43.4,30),(44.5,58),(40.5,58)],0); g.poly([(18.6,34),(20.2,34),(20.4,58),(17,58)],0)
def weavehall(g): g.poly([(2,35),(5,25),(17,16.5),(32,13.4),(47,16.5),(59,25),(62,35)]); slots(g,32,21.4,31,7,6.8,2.6); g.box(5,39,59,42); [g.box(x,39,x+2.4,59) for x in(5,56.6)]; [g.box(x,42,x+7,b) for x,b in((10.4,55),(20.6,50),(30.8,57),(41,52))]; g.box(51,42,54,49)
def ride(g):
    P=lambda r,a: (32+math.sin(a)*r*.96,62-math.cos(a)*r)
    for i in range(7): a,b=-1.5+i*.43,-1.5+(i+1)*.43; g.poly([P(28.6,a),P(30.2,(a+b)/2),P(31,b-.07),P(13,b-.13),P(13,(a+b)/2),P(13,a)]) # its back: rings that lie over each other like tiles
    for x,y in((25.6,11.4),(38,11.4)): g.disc(x,y-3.8,3.5); g.poly([(x-3.2,y+.8),(x+3.2,y+.8),(x+4.6,y+19),(x-4.6,y+19)])
    g.line([(41,16),(51.4,39.4)],2.); g.box(1,59.4,63,63) # a line to hold on by, and the sand
def tenthall(g): # a buried tent: the sand, the ridge of the cloth, and the tube up to the air
    g.poly([(5,50),(12,40),(23,33.6),(34,31.6),(45,35),(54,42),(60,50)]); [g.poly([(x,h),(x+2,h),(x+3.4,50),(x-1.4,50)],0) for x,h in((15,35),(25,29),(45,32))]
    g.box(35,8,39.4,33); g.box(32.4,5,42,10.4); g.box(1,53,63,57); g.box(9,60,55,63)
if __name__=="__main__":
    rows=(len(NAMES)+COLS-1)//COLS; A=Image.new("L",(COLS*C,rows*C),0)
    for i,n in enumerate(NAMES): g=G(); globals()[n](g); A.paste(g.im.resize((C,C),Image.LANCZOS),(i%COLS*C,i//COLS*C))
    W=Image.new("RGBA",A.size,(255,255,255,0)); W.putalpha(A); P=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"game","assets","icons.png"); W.save(P); print("ICONS",len(NAMES),A.size)

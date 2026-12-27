"""What each part of the picture costs in watts at a steady 60 fps. python3 art/power.py "case,case,..." [seconds] [extra game args]
Whole-Mac power, processor power and graphics power, each case compared with the full scene just before and after it. Run it cool, or the clock cut spoils it."""
import os,re,subprocess,sys,threading,time
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R+"/art"); argv=sys.argv; import smc
sys.argv=["x","0","0"]; exec(open(R+"/art/gpu_clock.py").read().split("sec=float")[0]); hold=argv[2] if len(argv)>2 else "5"
g=subprocess.Popen([os.path.expanduser("~/Downloads/Godot.app/Contents/MacOS/Godot"),"--path",R+"/game","--rendering-method","mobile","--","bench=ablate","views=play","hold="+hold,"only=all on,"+argv[1]]+argv[3:],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
marks=[]; log=[]
def rd():
    for l in g.stdout:
        if l.startswith("HOLD"): n,t=l[5:].strip().split("|"); marks.append((n,float(t)))
        elif "rror" in l:
            print(l.strip(),flush=True)
            if "arse" in l or "ailed to load" in l: g.kill()
def cpu():
    r=subprocess.run(["ps","-o","time=","-p",str(g.pid)],capture_output=True,text=True).stdout.strip()
    try: m,x=r.rsplit(":",1); return 60*float(m.split(":")[-1])+float(x)
    except ValueError: return 0
cp=[0]; threading.Thread(target=rd,daemon=True).start(); a=smp(h,out,None); ta=time.time()
while g.poll() is None:
    time.sleep(.5); b=smp(h,out,None); tb=time.time(); D=dlt(a,b,None); A=val(D,S("IOReportChannels")); e=0; ck=0
    for i in range(cnt(A)):
        c=at(A,i); n=T(nm(c))
        if n=="GPU Energy": e=si(c,None)*1e-9/(tb-ta)
        elif n=="GPUPH": q=[sr(c,k) for k in range(sc(c))]; ck=1-q[0]/(sum(q) or 1); hi=sum(q[-2:])/(sum(q[1:]) or 1)
    log.append((tb,smc.read("PSTR"),smc.read("PHPC"),e,100*ck,max(smc.read(k) or 0 for k in("Tp02","Tp0A","Tg0f","Tg0n")),hi,100*(cpu()-cp[0])/(tb-ta))); cp[0]=cpu(); a=b; ta=tb
rows=[]
for (n,t),(_,u) in zip(marks,marks[1:]):
    q=[x[1:] for x in log if t+1.6<x[0]<=u]; rows.append((n,[sum(v)/len(v) for v in zip(*q)] if q else None))
print("%-18s %8s %8s %8s %6s %6s   change: Mac, processor, graphics"%("","Mac W","CPU W","GPU W","busy%","temp")+"   game cpu%")
for i,(n,v) in enumerate(rows):
    if not v: continue
    w="%-18s %8.1f %8.2f %8.2f %6.0f %6.0f"%(n,*v[:5])+"   %5.0f"%v[6]
    if n!="all on": p=rows[i-1][1]; q=rows[i+1][1]; w+="   %+.2f  %+.2f  %+.2f"%tuple(v[k]-(p[k]+q[k])/2 for k in range(3))
    elif 0<i<len(rows)-1 and v[5]>.9: continue
    print(w+("" if v[5]>.9 or "fps=30" in argv else "   CLOCK CUT"))

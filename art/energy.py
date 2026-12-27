"""Processor watts per program, from macOS's own per-process energy count (your programs only; system ones such as WindowServer are not readable without admin rights). python3 art/energy.py [seconds] [samples]"""
import ctypes as C,os,subprocess,sys,time
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import smc
lib=C.CDLL("/usr/lib/libproc.dylib"); sec=float(sys.argv[1]) if sys.argv[1:] else 10; N=int(sys.argv[2]) if sys.argv[2:] else 3
def snap():
    out={}
    for l in subprocess.run(["ps","-Axco","pid=,comm="],capture_output=True,text=True).stdout.splitlines():
        p,n=l.split(None,1); b=(C.c_uint64*80)()
        if lib.proc_pid_rusage(int(p),6,C.byref(b))==0: out[int(p)]=(n.strip(),b[2+40]*1e-9,(b[2+0]+b[2+1])) # after the 16-byte id: 40 = energy in nJ
    return out
a=snap(); t=time.time()
for _ in range(N):
    w=[]; e=t+sec
    while time.time()<e: w.append((smc.read("PHPC") or 0,smc.read("PSTR") or 0)); time.sleep(.5)
    b=snap(); u=time.time(); g={}
    for p,(n,j,_c) in b.items():
        if p in a: k=n.split(" (")[0].replace(" Helper",""); g[k]=g.get(k,0)+(j-a[p][1])/(u-t)
    top=sorted(g.items(),key=lambda x:-x[1])[:6]; print(time.strftime("%H:%M:%S"),"Mac %.1f W  chip %.1f W | readable programs %.2f W:"%(sum(x[1] for x in w)/len(w),sum(x[0] for x in w)/len(w),sum(g.values())),"  ".join("%s %.2f"%x for x in top),flush=True); a=b; t=u

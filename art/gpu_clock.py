"""Graphics chip clock and power, no admin rights needed. python3 art/gpu_clock.py [seconds] [samples]
Reads macOS's own counters (libIOReport). A busy chip at a low clock means macOS is holding it back (heat or power), not a heavy scene."""
import ctypes as C,re,struct,subprocess,sys,time
cf=C.CDLL("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation"); io=C.CDLL("/usr/lib/libIOReport.dylib"); V=C.c_void_p; L=C.c_int64
def f(lib,n,r,*a): g=getattr(lib,n); g.restype=r; g.argtypes=a; return g
mk=f(cf,"CFStringCreateWithCString",V,V,C.c_char_p,C.c_uint32); get=f(cf,"CFStringGetCString",C.c_bool,V,C.c_char_p,L,C.c_uint32); val=f(cf,"CFDictionaryGetValue",V,V,V)
cnt=f(cf,"CFArrayGetCount",L,V); at=f(cf,"CFArrayGetValueAtIndex",V,V,L); cpy=f(cf,"CFDictionaryCreateMutableCopy",V,V,L,V); rel=f(cf,"CFRelease",None,V)
grp=f(io,"IOReportCopyChannelsInGroup",V,V,V,C.c_uint64,C.c_uint64,C.c_uint64); mer=f(io,"IOReportMergeChannels",None,V,V,V); sub=f(io,"IOReportCreateSubscription",V,V,V,C.POINTER(V),C.c_uint64,V)
smp=f(io,"IOReportCreateSamples",V,V,V,V); dlt=f(io,"IOReportCreateSamplesDelta",V,V,V,V); nm=f(io,"IOReportChannelGetChannelName",V,V); unit=f(io,"IOReportChannelGetUnitLabel",V,V)
sc=f(io,"IOReportStateGetCount",C.c_int32,V); sn=f(io,"IOReportStateGetNameForIndex",V,V,C.c_int32); sr=f(io,"IOReportStateGetResidency",L,V,C.c_int32); si=f(io,"IOReportSimpleGetIntegerValue",L,V,V)
S=lambda s: mk(None,s.encode(),0x08000100)
def T(p): b=C.create_string_buffer(128); return b.value.decode().strip() if p and get(p,b,128,0x08000100) else ""
o=subprocess.run(["ioreg","-r","-n","pmgr","-l","-w","0"],capture_output=True,text=True,errors="replace").stdout; h=re.search(r'"voltage-states9" = <([0-9a-f]+)>',o)
d=bytes.fromhex(h.group(1)) if h else b""; F=[q for q in (struct.unpack_from("<I",d,i)[0]/1e6 for i in range(0,len(d),8)) if q>0]
ch=grp(S("GPU Stats"),S("GPU Performance States"),0,0,0); mer(ch,grp(S("Energy Model"),None,0,0,0),None); ch=cpy(None,0,ch); out=V(); h=sub(None,ch,C.byref(out),0,None)
sec=float(sys.argv[1]) if len(sys.argv)>1 else 3; a=smp(h,out,None); ta=time.time(); print("clock steps MHz:"," ".join("%d"%x for x in F),flush=True)
for _ in range(int(sys.argv[2]) if len(sys.argv)>2 else 1):
    time.sleep(sec); b=smp(h,out,None); tb=time.time(); D=dlt(a,b,None); A=val(D,S("IOReportChannels")); W={}; r=""
    for i in range(cnt(A)):
        c=at(A,i); n=T(nm(c))
        if n=="GPUPH":
            q=[(T(sn(c,k)),sr(c,k)) for k in range(sc(c))]; on=[x for x in q if x[0] not in("OFF","IDLE","DOWN")]; t=sum(x[1] for x in on) or 1; al=sum(x[1] for x in q) or 1
            r="awake %3.0f%%  clock %4.0f MHz  top steps %s"%(100*t/al,sum(F[min(k,len(F)-1)]*x[1] for k,x in enumerate(on))/t if F else 0," ".join("%d:%.0f%%"%(F[min(k,len(F)-1)] if F else k,100*x[1]/t) for k,x in enumerate(on) if x[1]/t>.05))
        elif n=="GPU Energy": W[n[:3]]=si(c,None)*{"mJ":1e-3,"uJ":1e-6,"nJ":1e-9}.get(T(unit(c)),0)/(tb-ta)
    t=subprocess.run(["notifyutil","-g","com.apple.system.thermalpressurelevel"],capture_output=True,text=True).stdout.split(); r+="  heat level %s (0 = normal)"%(t[-1] if t else "?")
    print(time.strftime("%H:%M:%S"),r," ".join("%s %.1f W"%x for x in W.items()),flush=True); rel(D); rel(a); a=b; ta=tb

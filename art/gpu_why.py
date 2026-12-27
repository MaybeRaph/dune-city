"""Why is the graphics chip slow? Clock, busy time, power, temperature and every limit macOS reports, one line a sample. python3 art/gpu_why.py [seconds] [samples] [raw]"""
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
want=[("GPU Stats",x) for x in("GPU Performance States","CLTM-induced GPU Performance States","GPU Boost Controller Performance States","GPU Power Controller States","GPU Throttler Counters","PMU Loop Lost Performance Reason Code States","PPM Target as % of Max GPU Power","THM Counters","Temperature","UV Warn State","Fender State","GPU Discrete Power Zone Residency","AFR Performance States","AFR Power Controller States")]+[("CPU Stats","CPU Complex Performance States"),("Energy Model",None)]
ch=None
for g,u in want:
    q=grp(S(g),S(u) if u else None,0,0,0)
    if not q: continue
    if ch: mer(ch,q,None)
    else: ch=q
ch=cpy(None,0,ch); out=V(); h=sub(None,ch,C.byref(out),0,None); sg=f(io,"IOReportChannelGetSubGroup",V,V); fm=f(io,"IOReportChannelGetFormat",C.c_int32,V)
sec=float(sys.argv[1]) if len(sys.argv)>1 else 3; raw="raw" in sys.argv; a=smp(h,out,None); ta=time.time()
for _ in range(int(sys.argv[2]) if len(sys.argv)>2 else 1):
    time.sleep(sec); b=smp(h,out,None); tb=time.time(); D=dlt(a,b,None); A=val(D,S("IOReportChannels")); L=[]
    for i in range(cnt(A)):
        c=at(A,i); n=T(nm(c)); u=T(sg(c))
        if fm(c)==2:
            q=[(T(sn(c,k)),sr(c,k)) for k in range(sc(c))]; t=sum(x[1] for x in q) or 1; L.append(n+"["+" ".join("%s:%.0f"%(x,100*y/t) for x,y in q if y/t>.02)+"]")
        else:
            v=si(c,None)
            if u: 
                if v and (raw or n in("Tg11a Latest","Max","Min") or "Throttle" in n or "Count" in n and "Sum" not in n): L.append("%s=%d"%(n,v))
            else:
                w=v*{"mJ":1e-3,"uJ":1e-6,"nJ":1e-9}.get(T(unit(c)),0)/(tb-ta)
                if w>.15 or n in("GPU Energy","CPU Energy","DRAM"): L.append("%s %.1fW"%(n,w))
    print(time.strftime("%H:%M:%S")," ".join(L),flush=True); rel(D); rel(a); a=b; ta=tb

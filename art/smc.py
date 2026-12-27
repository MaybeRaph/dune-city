"""Whole-Mac power in watts and chip temperatures from the system sensors. python3 art/smc.py [KEY...]"""
import ctypes as C,struct,sys
k=C.CDLL("/System/Library/Frameworks/IOKit.framework/IOKit"); k.IOServiceMatching.restype=C.c_void_p; k.IOServiceGetMatchingService.argtypes=[C.c_uint32,C.c_void_p]; k.IOServiceGetMatchingService.restype=C.c_uint32
class D(C.Structure): _fields_=[("key",C.c_uint32),("vers",C.c_uint8*6),("p0",C.c_uint8*2),("lim",C.c_uint8*16),("size",C.c_uint32),("type",C.c_uint32),("attr",C.c_uint8),("p1",C.c_uint8*3),("result",C.c_uint8),("status",C.c_uint8),("data8",C.c_uint8),("p2",C.c_uint8),("data32",C.c_uint32),("bytes",C.c_uint8*32)]
me=C.c_uint32.in_dll(C.CDLL(None),"mach_task_self_").value; con=C.c_uint32(); k.IOServiceOpen(k.IOServiceGetMatchingService(0,k.IOServiceMatching(b"AppleSMC")),me,0,C.byref(con))
def call(**v):
    a=D(); b=D(); n=C.c_size_t(C.sizeof(D))
    for x,y in v.items(): setattr(a,x,y)
    k.IOConnectCallStructMethod(con,2,C.byref(a),C.c_size_t(C.sizeof(D)),C.byref(b),C.byref(n)); return b
code=lambda s: struct.unpack(">I",s.encode())[0]; info={}
def read(key):
    if key not in info: i=call(key=code(key),data8=9); info[key]=(i.size,struct.pack(">I",i.type))
    z,t=info[key]
    if t!=b"flt ": return None
    b=call(key=code(key),size=z,data8=5); return struct.unpack("<f",bytes(b.bytes[:4]))[0]
def keys(): n=struct.unpack(">I",bytes(call(key=code("#KEY"),size=4,data8=5).bytes[:4]))[0]; return [struct.pack(">I",call(data8=8,data32=i).key).decode("latin1") for i in range(n)]
if __name__=="__main__":
    if sys.argv[1:]: print({x:read(x) for x in sys.argv[1:]})
    else:
        for x in keys():
            if x[0] in "PT": 
                v=read(x)
                if v and (x[0]=="P" and v>.05 or x[0]=="T" and 20<v<120): print("%s %.1f"%(x,v),end="  ")

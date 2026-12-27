"""Which apps use the graphics chip. python3 art/gpu_users.py [seconds] [samples]"""
import subprocess,re,sys,time
def snap():
    o=subprocess.run(["ioreg","-r","-c","IOAccelerator","-l","-w","0"],capture_output=True,text=True,errors="replace").stdout; d={}
    for b in re.split(r"\+-o ",o):
        c=re.search(r'"IOUserClientCreator" = "([^"]+)"',b)
        if c: k=c.group(1).replace("pid ",""); d[k]=d.get(k,0)+sum(int(x) for x in re.findall(r'"accumulatedGPUTime"=(\d+)',b))
    return time.time(),d,(re.findall(r'"Device Utilization %"=(\d+)',o) or ["?"])[0]
sec=float(sys.argv[1]) if len(sys.argv)>1 else 3; a=snap()
for _ in range(int(sys.argv[2]) if len(sys.argv)>2 else 1):
    time.sleep(sec); b=snap(); dt=(b[0]-a[0])*1e9; r=sorted(((v-a[1].get(k,0))/dt*100,k) for k,v in b[1].items())[::-1]
    print(time.strftime("%H:%M:%S"),"busy",b[2]+"%","|",", ".join("%s %.0f%%"%(k,x) for x,k in r[:6] if x>=.5)); a=b

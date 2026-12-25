"""TxK in a window with its game thread held stop_us of every run_us + stop_us, to be as slow as the Steam Deck's.
   python -I tools/tempest/txk_slow.py <vsync|even> <run_us> <stop_us> <tag>     (vsync: as on a 90 Hz screen, --grid=90)
   Run the two modes at the same moment: docs/tempest/NOTES.md "TxK slow in busy levels". Logs: logs/txkperf/pp_<tag>_<mode>."""
import subprocess,sys,time,os,ctypes as C,ctypes.wintypes as W
k=C.WinDLL('kernel32')
for f in ('OpenThread','CreateToolhelp32Snapshot'): getattr(k,f).restype=W.HANDLE
class TE(C.Structure): _fields_=[('s',W.DWORD),('u',W.DWORD),('tid',W.DWORD),('pid',W.DWORD),('b',W.LONG),('d',W.LONG),('f',W.DWORD)]
mode,run,stop=sys.argv[1],int(sys.argv[2])/1e6,int(sys.argv[3])/1e6
tag=sys.argv[4]; ud=f'C:/therest/logs/txkperf/pp_{tag}_{mode}'; os.makedirs(ud,exist_ok=True)
open(ud+'/txk_settings.txt','w').write(f'fullscreen = 0\nvolume = 0\npace = {mode}\nauto_ok_dialog = Network features are disabled\ntxk_unlock_levels = 1\nplayer_name = Test\nmouse = 0\n')
p=subprocess.Popen(['C:/therest/build/tempest/txk.exe',*(['--from-launcher','--grid=90'] if mode=='vsync' else ['--from-launcher']),'--frames=2410',f'--userdata={ud}','--press=950:start','--press=1100:b'])
time.sleep(20.5)
h=k.CreateToolhelp32Snapshot(4,0); e=TE(); e.s=C.sizeof(e); T=None; ok=k.Thread32First(W.HANDLE(h),C.byref(e))
while ok:
    if e.pid==p.pid:
        t=k.OpenThread(0x1FFFFF,False,e.tid); d=C.c_wchar_p(); k.GetThreadDescription(W.HANDLE(t),C.byref(d))
        if d.value=='PCSB00494': T=t
    ok=k.Thread32Next(W.HANDLE(h),C.byref(e))
pc=time.perf_counter
def spin(s):
    e=pc()+s
    while pc()<e: pass
n=0; held=0.0; worst=0.0; t0=pc()
while T and pc()-t0<19.3:
    spin(run)
    a=pc()
    if k.SuspendThread(W.HANDLE(T))==0xffffffff: break
    spin(stop); k.ResumeThread(W.HANDLE(T)); d=pc()-a; held+=d; worst=max(worst,d); n+=1
print(mode,'thread found',bool(T),'held %.0f%%'%(100*held/(pc()-t0)),'cycles',n,'longest hold %.1f ms'%(worst*1e3))
p.wait(); print(mode,p.returncode)
os.system(f'grep -a -E "^pace|timing: (game|cpu)" {ud}/logs/txk.log | grep game | tail -2 | cut -c1-230')

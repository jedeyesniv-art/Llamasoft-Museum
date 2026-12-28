"""Every native 8-bit game filmed in scripted play (retro8 --picdump), each shape followed from picture to picture:
  jumps  = moved 4+ pixels at once after standing still, then stood again (a thing the smooth look doesn't follow)
  stalls = slid, stood two pictures or more, slid on the same way (a glide shorter than its step)
  back   = went back and forth in neighbouring pictures (jitter - or just the stick turning a ship)
and how far moving things reach ("active": against the zoom box). Leads to look at, not verdicts: text, flags and ships
in steps (ship_motion) show up too. About 45 s, 6 at a time. Needs numpy, scipy, Pillow.
Usage: python tools/motion_sweep.py [play|slow|ship|orig] [part of a game's id, ...]   -> logs/sweep/out_<mode>.txt
"""
import subprocess,sys,os,re,time,numpy as np
from collections import Counter,defaultdict
from concurrent.futures import ProcessPoolExecutor as P
from scipy import ndimage as nd
from PIL import Image
R='C:/therest/'; W=R+'logs/sweep/'
os.makedirs(W,exist_ok=True)
MODE=sys.argv[1] if len(sys.argv)>1 else 'play'
SETS={'play':[],'slow':['--set=game_speed_KEY=0.5','--set=ship_motion=smooth'],'ship':['--set=ship_motion=smooth'],'orig':['--set=look=original']}
def P_(b,*fs): return ['--padbtn=%d:%s:8'%(f,b) for f in fs]
R_=lambda *k: ['--stick=%d:%d,%d:%d'%(1500+i*70,*k[i%len(k)],50) for i in range(26)]+P_('a',*range(1510,3300,90))
REC={'3d_labyrinth_vic20':P_('a',*range(400,1500,150)),'blitzkrieg_vic20':P_('a',*range(400,1500,150))+P_('a',*range(1510,3300,110)),'deflex_v_vic20':P_('a',*range(400,1500,150)),
'hover_bovver_a8':P_('start',400,700,1000,1300)+P_('a',550,850,1150)+R_((1,0),(0,-1),(-1,0),(0,1)),'hover_bovver_c64':P_('a',500,900)+R_((1,0),(0,-1),(-1,0),(0,1)),'rox_64_c64':P_('a',*range(500,1450,130),2500,2650,2800)+P_('y',*range(1500,3300,60)),
'super_deflex_zx':P_('a',*range(400,1500,150)),'mama_llama_c64':P_('x',700,1000)+R_((1,0),(-1,0),(0,-1)),'batalyx_c64':P_('rb',700)+R_((1,0),(0,-1),(-1,0),(0,1)),'traxx_vic20':P_('a',500,800)+R_((1,0),(0,-1),(-1,0),(0,1))}
GS=lambda g:os.environ.get('GSKEY','game_speed')
def comps(q):
    bg=np.bincount(np.unique(q,return_inverse=True)[1].ravel()).argmax(); u=np.unique(q); out=[]
    for i,c in enumerate(u):
        if i==bg: continue
        m=q==c; lab,n=nd.label(m,np.ones((3,3)))
        if n>400: continue
        for k,s in enumerate(nd.find_objects(lab),1):
            h,w=s[0].stop-s[0].start,s[1].stop-s[1].start
            if h*w<9 or h>48 or w>64: continue
            b=lab[s]==k
            if b.sum()<6: continue
            out.append(((int(c),h,w,b.tobytes()),s[1].start,s[0].start))
    return out
def run(j):
    g,seed,f0=j; n=200; tag=f'{g}_{seed}_{MODE}'; raw=W+tag+'.raw'; shot=W+tag+'.png'
    a=[R+'build/retro8.exe','--game='+g,'--headless','--frames=%d'%(f0+n+3),'--userdata='+W+'ud_'+tag,*[x.replace('KEY',g) for x in SETS[MODE]],*REC.get(g.replace('_native',''),['--padbtn=400:a:10','--padbtn=700:a:10','--replay=%sb%d.csv'%(W,seed)]),'--picdump=%d:%d:1:%s'%(f0,f0+n-1,raw)]
    r=subprocess.run(a,capture_output=True,text=True,timeout=200)
    if r.returncode or not os.path.exists(raw): return g,seed,'EXIT %s %s'%(r.returncode,(r.stdout+r.stderr)[-200:])
    m=re.search(r'picture (\d+)x(\d+)',r.stdout+r.stderr); size=os.path.getsize(raw)//4//n
    w,h=int(m[1]),int(m[2]);
    k=max(1,int(round((size/(w*h))**.5)))
    if w*h*k*k!=size: return g,seed,'size %d vs %dx%d'%(size,w,h)
    base=next((s for s in(4,3,2,1) if (w*k)%s==0 and (w*k)//s in(320,336,352,384,416,448)),1)
    mm=np.memmap(raw,dtype=np.uint32,mode='r').reshape(n,h*k,w*k)[:,::base,::base]
    prev=None; tr={}; jump=Counter(); back=Counter(); stall=Counter(); ex={}; move=0; chg=np.zeros(mm.shape[1:],int); last=None
    for t in range(n):
        q=np.array(mm[t])&0xffffff
        if last is not None: chg+=q!=last
        last=q; d=defaultdict(list)
        for s,x,y in comps(q): d[s].append((x,y))
        new={}
        for s,ps in d.items():
            olds=[(p,v) for (z,p),v in tr.items() if z==s] if False else tr.get(s,[])
            used=set(); L=[]
            for x,y in sorted(ps):
                b=None
                for i,(ox,oy,hist) in enumerate(olds):
                    e=abs(x-ox)+abs(y-oy)
                    if i not in used and e<=17 and (b is None or e<b[0]): b=(e,i)
                if b: used.add(b[1]); ox,oy,hist=olds[b[1]]; hist=(hist+[(x-ox,y-oy)])[-9:]; move+=b[0]>0
                else: hist=[]
                L.append((x,y,hist))
                if len(hist)>=3:
                    A,B,C=hist[-3:]
                    if A==(0,0)==C and max(map(abs,B))>=4: jump[s]+=1; ex[('j',s)]=(f0+t-1,x,y,B)
                    if C!=(0,0) and B==(0,0) and A==(0,0) and max(map(abs,C))<8:
                        z=[v for v in hist[:-1] if v!=(0,0)]
                        if z and z[-1][0]*C[0]>=0 and z[-1][1]*C[1]>=0 and (z[-1][0]*C[0]+z[-1][1]*C[1])>0: stall[s]+=1; ex[('s',s)]=(f0+t,x,y,hist)
                    for i in(0,1):
                        if abs(B[i])>=2 and C[i]*B[i]<0 and abs(C[i])>=2 or (B[i]*A[i]<0 and B[i]*C[i]<0 and abs(B[i])>=1): back[s]+=1; ex[('b',s)]=(f0+t,x,y,(A,B,C)); break
            new[s]=L
        tr=new
    act=chg>0; ys=np.nonzero(act.sum(1)>2)[0]; xs=np.nonzero(act.sum(0)>2)[0]
    Image.fromarray(np.stack([(np.array(mm[150])>>s&255).astype(np.uint8) for s in(16,8,0)],-1)).save(shot)
    del mm; os.remove(raw)
    f=lambda c,K:'; '.join('%dx%d #%06x x%d f%d@%d,%d %s'%(s[2],s[1],s[0],n_,*ex[(K,s)][:3],ex[(K,s)][3]) for s,n_ in c.most_common(3))
    return g,seed,'pic %s active x %s y %s | moves %d jumps %d stalls %d back %d\n     J %s\n     S %s\n     B %s'%(chg.shape[::-1],(xs.min(),xs.max()) if len(xs) else '-',(ys.min(),ys.max()) if len(ys) else '-',move,sum(jump.values()),sum(stall.values()),sum(back.values()),f(jump,'j'),f(stall,'s'),f(back,'b'))
def safe(j):
    try: return run(j)
    except Exception as e: return j[0],j[1],'ERR %r'%e
if __name__=='__main__':
    for s in('11','12'): subprocess.run([sys.executable,R+'tools/busy_replay.py',W+'b%s.csv'%s,'420','4000',s,'0.8'])
    t=time.time(); L=[m[1] for m in re.finditer(r'^(\w+_native)\s',subprocess.run([R+'build/retro8.exe','--list'],capture_output=True,text=True).stdout,re.M)]
    if len(sys.argv)>2: L=[g for g in L if any(a in g for a in sys.argv[2].split(','))]
    with P(6) as p, open(W+'out_%s.txt'%MODE,'w') as o:
        for g,s,r in p.map(safe,[(g,s,f) for g in L for s,f in((11,1500),(12,2900))]): o.write('%s [%d] %s\n'%(g,s,r)); o.flush()
    print('%d games %.0f s'%(len(L),time.time()-t))

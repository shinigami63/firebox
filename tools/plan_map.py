import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, zoom
from skimage.graph import route_through_array
F=lambda n,s: ImageFont.truetype('/tmp/map/%s.ttf'%n,s)
W,H=1800,1950; PK=24.0  # px per km
yy,xx=np.mgrid[0:H,0:W].astype(float)
def noise(s,k): return (lambda a:a/a.std())(gaussian_filter(np.random.default_rng(k).normal(size=(H//2,W//2)),s/2))
up=lambda a: zoom(a,2,order=1)[:H,:W]
wx=xx+up(noise(120,1))*55+up(noise(40,2))*16; wy=yy+up(noise(120,3))*55+up(noise(40,4))*16
def ridged(k,base,oct=5):
    out=0;amp=1;w=1
    for o in range(oct):
        n=1-np.abs(up(noise(base/2**o,k+o)))*.9; n=np.clip(n,0,1)**2; out=out+n*amp*w; w=np.clip(n*1.4,0,1); amp*=.5
    return out/1.6
def fbm(k,base,oct=5): return sum(up(noise(base/2**o,k+o))*.5**o for o in range(oct))/1.6
def blob(cx,cy,rx,ry,p=2): return np.exp(-(((wx-cx)/rx)**2+((wy-cy)/ry)**2)**(p/2))
mt=np.clip(blob(1130,300,560,300,3)+.7*blob(850,440,170,130),0,1)             # high mountains, north
ds=np.clip(blob(1620,1230,330,560,4),0,1)                                      # desert, east
fr=np.clip(blob(430,560,330,420,4),0,1)*(1-mt*.8)                              # forest, north west
pl=np.clip(blob(1000,1500,520,480,4),0,1)*(1-ds)                               # plains, south
coast=250+.0*yy+60*np.sin(yy/260)+90*(yy>1200)*((yy-1200)/750)+ (wx-xx)*1.1; bay=170*np.exp(-((yy-1420)/150)**2)
sea=xx<coast+bay
dist=(xx-coast-bay)
f=fbm(70,70)
from numba import njit
G=3; sm=lambda A:A[::G,::G].copy(); gh,gw=sm(xx).shape
@njit
def evolve(z,U,Ks,sea,it,dt,dx,noise,cap):
    h,w=z.shape;N=h*w;z=z.ravel().copy();rec=np.zeros(N,np.int64);ds_=np.ones(N);A=np.ones(N)
    U=U.ravel();K=Ks.ravel();sea=sea.ravel();cap=cap.ravel()
    for t in range(it):
        # fill pits by priority flood (heap-free: repeated sweeps)
        W_=np.where(sea,z,1e9)
        for j in range(h):
            for i in range(w):
                if j==0 or i==w-1 or j==h-1 or i==0: W_[j*w+i]=z[j*w+i] if sea[j*w+i] else 1e9
        ch=True;c=0
        while ch and c<400:
            ch=False;c+=1
            for ps in range(4):
                for jj in range(h):
                    j=jj if ps<2 else h-1-jj
                    for ii in range(w):
                        i=ii if ps%2==0 else w-1-ii; k=j*w+i
                        if W_[k]<=z[k]: continue
                        m=1e9
                        for dj in(-1,0,1):
                            for di in(-1,0,1):
                                a=j+dj;b=i+di
                                if (dj or di) and 0<=a<h and 0<=b<w:
                                    q=W_[a*w+b]+1e-5*(1.4 if dj and di else 1.)
                                    if q<m:m=q
                        n=max(z[k],m)
                        if n<W_[k]-1e-12: W_[k]=n;ch=True
        z=W_.copy()
        for k in range(N):
            rec[k]=k;ds_[k]=1
            if sea[k]: continue
            j=k//w;i=k%w;best=0.
            for dj in(-1,0,1):
                for di in(-1,0,1):
                    a=j+dj;b=i+di
                    if (dj or di) and 0<=a<h and 0<=b<w:
                        l=1.4142 if dj and di else 1.; g=(z[k]-z[a*w+b])/l
                        if g>best: best=g;rec[k]=a*w+b;ds_[k]=l
        o=np.argsort(z); A[:]=1.
        for q in range(N-1,-1,-1):
            k=o[q]
            if rec[k]!=k: A[rec[k]]+=A[k]
        for q in range(N):
            k=o[q]
            if sea[k]: continue
            z[k]+=U[k]*dt
            r=rec[k]
            if r!=k:
                F_=K[k]*dt*A[k]**.5/ds_[k]; z[k]=(z[k]+F_*z[r])/(1+F_)
                m=z[r]+cap[k]*ds_[k]
                if z[k]>m: z[k]=m
    return z.reshape(h,w),A.reshape(h,w),rec
rn=np.random.default_rng(9); se=sm(sea); up_=.0012+.030*sm(mt)*(1+.35*sm(f))+.0045*sm(fr)+.007*sm(ds)*(1+.5*sm(f))+.0018*(1-sm(pl)); up_=np.clip(up_,.0006,None)
z0=gaussian_filter(rn.normal(size=(gh,gw)),2)*.25+np.clip(sm(dist),0,None)*.0007+.02; z0[se]=-.02
z0[sm(ds)>.5]+=.2; print('eroding')
Z,A,REC=evolve(z0,up_,np.full((gh,gw),.011),se,110,1.0,1.0,0,np.full((gh,gw),.085)+.0)
for _ in range(2): Z=np.where(se,Z,gaussian_filter(Z,.6))
Z=np.where(se,0,Z); print('max',Z.max(),'p90',np.percentile(Z[~se],90))
h=zoom(Z,G,order=3)[:H,:W]; h=h/np.percentile(Z[sm(mt)>.8],97)
# --- colour
def sh(a,k): gy,gx=np.gradient(a*k); n=1/np.sqrt(gx**2+gy**2+1); return np.clip((-gx*.55-gy*.62+.72)*n/.72,.25,1.45)
base=np.zeros((H,W,3))+np.array([150,172,104.]); mix=lambda c,m,col:c*(1-m[...,None])+np.array(col,float)*m[...,None]
c=mix(base,pl,(206,188,116)); c=mix(c,ds,(210,142,92)); c=mix(c,fr*.92,(78,112,68)); c=mix(c,np.clip(mt*1.3-.15,0,1),(150,142,130))
fo=np.clip((fbm(90,30)+.1)*1.2,0,1)*(1-ds)*(1-mt)*.35*(1-pl*.6); c=mix(c,fo,(86,118,70))
sn=np.clip((h-.70+.03*f)*7,0,1)*(mt>.3); c=mix(c,gaussian_filter(sn,1.5),(246,247,250))
c=c*(.28+.72*(.6*sh(h,40)+.4*sh(gaussian_filter(h,8),85)))[...,None]
d2=np.clip(-dist/160,0,1); sc=np.array([134,176,186.])*(1-d2[...,None])+np.array([74,116,138.])*d2[...,None]; a=np.clip(-dist/4+.5,0,1)[...,None]; c=c*(1-a)+sc*a
# --- places   (x,y, name, big)
V=dict(
 # home region
 ASH=(640,960,'Pinegate'),MILL=(560,1090,'Millbrook'),HOL=(735,1085,'Hollow Creek'),FERN=(520,890,'Fernley'),QUA=(800,900,'Highcrag'),BAR=(430,1010,'Barrow'),WEL=(790,1190,'Welling'),ORC=(660,1200,'Orchard End'),LAK=(880,1070,'Lakeside'),
 # coast
 PORT=(470,1400,'Port Merrow'),FISH=(400,1235,'Gull Cove'),SALT=(500,1590,'Saltmarsh'),LIGHT=(545,1760,'Cape Light'),SHIP=(610,1330,'Shipley'),
 # forest
 SAW=(480,700,'Sawyer’s Mill'),LOG=(400,540,'Deepwood'),HUN=(610,590,'Hunter’s Rest'),NOR=(470,360,'Northgate'),MOS=(345,800,'Mossford'),
 # mountains
 PASS=(850,700,'Grey Pass'),SIL=(980,560,'Silver Ridge'),TOP=(1130,420,'Cold Summit'),SPA=(1290,560,'Hot Springs'),COAL=(1080,740,'Black Seam'),MON=(860,390,'St. Oren'),IRON=(1440,430,'Iron Gate'),
 # plains
 CEN=(960,1290,'Crossfield'),WHE=(1150,1325,'Wheaton'),CAT=(1010,1600,'Longhorn'),WIND=(800,1500,'Windmill'),PRA=(1230,1620,'Prairie Bell'),FLA=(850,1740,'Flatrock'),RIV=(760,1310,'Ferry Point'),SOD=(1080,1790,'Sodville'),
 # desert
 GAT=(1310,1190,'Dry Gate'),RED=(1500,1080,'Red Canyon'),OIL=(1630,1270,'Tar Wells'),GHO=(1680,930,'Old Hope'),COP=(1450,1390,'Copperhead'),SAL=(1600,1560,'White Flats'),
 )
import json
st=[q['name'] for q in json.load(open('/root/firebox/world/world.json'))['stations']]
today=[(596,985),(640,960),(690,935)]
E1=[('PORT','SHIP'),('SHIP','ORC'),('ORC','MILL'),('MILL','ASH'),('ASH','QUA'),('QUA','PASS'),('PASS','SIL'),('SIL','TOP'),('SHIP','RIV'),('RIV','CEN'),('CEN','WHE'),('WHE','GAT'),('GAT','RED')]; E3=[('TOP','SPA'),('SPA','RED')]
E2=[('FERN','ASH'),('ASH','HOL'),('HOL','LAK'),('ORC','WEL'),('WEL','LAK'),('PORT','SALT'),('FERN','SAW'),('SAW','LOG'),('LOG','NOR'),('LAK','COAL'),('LAK','CEN'),
 ('RED','OIL'),('CEN','CAT'),('WHE','PRA'),('SAW','HUN'),('HUN','PASS'),('OIL','COP'),('COP','GAT')]
q=3; hs=gaussian_filter(h,3)[::q,::q]; gy,gx=np.gradient(hs*90/q); cost=1+np.hypot(gx,gy)**1.3*.55+ (f[::q,::q]*.25+.25); cost[sea[::q,::q]]=400; cost=np.clip(cost,.5,None)
def route(A,B):
    p,_=route_through_array(cost,(A[1]//q,A[0]//q),(B[1]//q,B[0]//q),fully_connected=True,geometric=True); p=np.array(p,float)[:,::-1]*q
    if len(p)>12:
        e=np.pad(p,((14,14),(0,0)),mode='edge'); s=np.stack([gaussian_filter(e[:,k],5) for k in(0,1)],1)[14:-14]; t=np.clip(np.minimum(np.arange(len(p)),np.arange(len(p))[::-1])/12,0,1)[:,None]; p=p*(1-t)+s*t
    return p
xy=lambda k:V[k][:2]; L1=[route(xy(a),xy(b)) for a,b in E1]; L2=[route(xy(a),xy(b)) for a,b in E2]; L3=[route(xy(a),xy(b)) for a,b in E3]
ln=lambda p:np.hypot(*np.diff(p,axis=0).T).sum()/PK
k1,k2,k3=[sum(map(ln,q_)) for q_ in(L1,L2,L3)]; print('main',k1,'branches',k2,'big',k3); print('home km',k1,'rest',k2,'total',k1+k2,'villages',len(V))
SS=2; im=Image.fromarray(np.clip(c,0,255).astype(np.uint8)).resize((W*SS,H*SS),Image.LANCZOS); d=ImageDraw.Draw(im); S=lambda p:[(a*SS,b*SS) for a,b in p]
WC=(98,146,168); used=np.zeros(A.size,bool); fl=A.ravel(); land=~se.ravel(); don=np.zeros(A.size,bool)
big=fl>2600
heads=[k for k in np.argsort(-fl) if big[k] and land[k]]; isrec=np.zeros(A.size,bool); isrec[REC[[k for k in heads]]]=True
starts=sorted([k for k in heads if not isrec[k]],key=lambda k:fl[k]); paths=[]
for k in starts:
    p=[k]
    while REC[p[-1]]!=p[-1] and len(p)<4000: p.append(REC[p[-1]])
    paths.append(p)
paths.sort(key=len,reverse=True); gwid=gw
for p in paths:
    cut=next((j for j,k in enumerate(p) if used[k]),len(p)-1); seg=p[:cut+1]
    if cut<22: continue
    used[seg]=True; o=np.array([(k%gwid*G+1,k//gwid*G+1) for k in seg],float); wd=np.sqrt(fl[seg]); wd[-1]=wd[-2]
    e=np.pad(o,((12,12),(0,0)),mode='edge'); z=np.stack([gaussian_filter(e[:,k],2.4) for k in(0,1)],1)[12:-12]; z[-1]=o[-1]; wd=gaussian_filter(wd,3)
    for j in range(len(z)-1):
        w_=np.clip(wd[j]*.05,3,11)*SS; d.line(S(z[j:j+2]),fill=WC,width=int(w_)); x,y=S(z[j+1:j+2])[0]; d.ellipse([x-w_/2,y-w_/2,x+w_/2,y+w_/2],fill=WC)
INK=(30,24,20); CR=(248,239,217); RD=(208,52,32); BR=(240,178,72)
def solid(p,w,col): 
    d.line(S(p),fill=col,width=w*SS,joint='curve')
def dash(p,w,col,on=17,off=11):
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; u=np.arange(0,s[-1],1.0); z=np.stack([np.interp(u,s,p[:,k]) for k in(0,1)],1); k=0
    while k<len(z)-4: solid(z[k:k+on],w,col); k+=on+off
for p in L2: dash(p,13,INK,19,9)
for p in L2: dash(p,7,CR,19,9)
for p in L3: dash(p,15,INK,21,11)
for p in L3: dash(p,9,(232,72,44),21,11)
for p in L1: solid(p,17,INK)
for p in L1: solid(p,10,BR)
tp=np.vstack([route(today[0],today[1]),route(today[1],today[2])])
onnet={k for e in E1+E2+E3 for k in e}; home={k for e in E1 for k in e}
# start region ring
hx,hy,hr=665,1045,310; ov=Image.new('L',im.size,0); od=ImageDraw.Draw(ov); 
for a in range(0,360,6): od.arc([(hx-hr)*SS,(hy-hr*.78)*SS,(hx+hr)*SS,(hy+hr*.78)*SS],a,a+3.6,fill=255,width=7*SS)
im.paste(Image.new('RGB',im.size,RD),(0,0),ov); d=ImageDraw.Draw(im)
for k,(x,y,n) in V.items():
    r=13 if k in('PORT','CEN','ASH','TOP','RED') else 10; on=k in onnet
    d.ellipse([(x-r-4)*SS,(y-r-4)*SS,(x+r+4)*SS,(y+r+4)*SS],fill=INK); d.ellipse([(x-r)*SS,(y-r)*SS,(x+r)*SS,(y+r)*SS],fill=(BR if k in home else CR) if on else (120,196,150))
im=im.resize((W,H),Image.LANCZOS); d=ImageDraw.Draw(im)
def lab(x,y,t,f,an='mm',fill=INK,st=CR,sw=6): d.text((x,y),t,font=f,fill=fill,anchor=an,stroke_width=sw,stroke_fill=st)
for t,x,y in(('High mountains',1130,235),('Forest',260+190,455-0),('Coast',330,1690),('Open plains',1010,1500),('Desert',1610,1160)): pass
B=F('slab',56)
for t,x,y in LABELS if 'LABELS' in globals() else [('High mountains',1240,300),('Forest',620,470),('Open plains',1000,1690),('Desert',1610,1440)]: lab(x,y,t,B,sw=8)
d.text((150,1500),'Sea',font=B,fill=(226,238,240),anchor='mm')
n=F('b7',42)
for k,an,dx,dy in (('PORT','rm',-24,0),('CEN','lm',26,-4),('TOP','lm',26,-6),('RED','mb',0,-22),('LAK','lm',24,4),('MILL','rm',-22,8),('ASH','mb',0,-24),('QUA','lm',24,4),('FERN','rm',-22,0),('NOR','lm',24,0),('SAL','mt',0,20),('GHO','mt',0,20),('COAL','lm',24,0),('LIGHT','lm',24,0),('PASS','rm',-24,0),('PRA','lm',24,0)): x,y,t=V[k]; lab(x+dx,y+dy,t,n,an,sw=5)
def pill(x,y,t,f,fill=RD): w=d.textlength(t,font=f); d.rounded_rectangle([x-w/2-20,y-32,x+w/2+20,y+32],14,fill=fill); d.text((x,y),t,font=f,fill=(255,246,230),anchor='mm')
pill(hx,hy-hr*.78,'You start here',F('b7',46)); lab(1385,800,'Your big line',F('b7',46),'lm',(190,44,26),sw=6)
top=150; foot=300; o=Image.new('RGB',(W,H+top+foot),(27,23,20)); o.paste(im,(0,top)); d=ImageDraw.Draw(o); C2=(243,233,210); DI=(178,166,148)
d.text((44,28),'The whole country',font=F('slab',70),fill=C2); d.text((W-44,50),'%d km of line, %d villages'%(round((k1+k2+k3)/10)*10,len(V)),font=F('b5',46),fill=DI,anchor='ra')
y=H+top+52; f=F('b5',42)
def leg(x,y,kind,t):
    if kind in('a','b'):
        d.line([(x,y+24),(x+84,y+24)],fill=INK if 0 else (70,60,52),width=17); (d.line([(x+4,y+24),(x+80,y+24)],fill=BR,width=9) if kind=='a' else [d.line([(x+4+j*28,y+24),(x+22+j*28,y+24)],fill=CR,width=9) for j in range(3)])
    elif kind=='e': d.line([(x,y+24),(x+84,y+24)],fill=(70,60,52),width=17); [d.line([(x+4+j*28,y+24),(x+22+j*28,y+24)],fill=(232,72,44),width=9) for j in range(3)]
    else: d.ellipse([x+30,y+12,x+54,y+36],fill=(120,196,150))
    d.text((x+104,y+24),t,font=f,fill=C2,anchor='lm')
leg(44,y,'a','Main lines, already there'); leg(740,y,'b','Small lines you could build'); leg(44,y+78,'e','A big one, for when you are rich'); leg(740,y+78,'c','Only by horse, for now')
bx=W-44-20*PK; d.line([(bx,y+164),(W-44,y+164)],fill=C2,width=6); [d.line([(bx+j,y+148),(bx+j,y+180)],fill=C2,width=6) for j in(0,10*PK,20*PK)]; d.text((bx+10*PK,y+186),'20 km',font=F('b5',40),fill=DI,anchor='ma')
d.text((44,y+164),'A sketch. Names, shapes and lines will change.',font=F('b5',40),fill=DI)
o.save('/tmp/firebox_map_country.jpg',quality=91); print(o.size)
import heapq
BIG=False
G_={}
for (a,b),p in zip(E1+E2+ (E3 if BIG else []),L1+L2+(L3 if BIG else [])): G_.setdefault(a,[]).append((b,ln(p))); G_.setdefault(b,[]).append((a,ln(p)))
def dj(s):
    D={s:0};Q=[(0,s)]
    while Q:
        x,u=heapq.heappop(Q)
        for v,w in G_[u]:
            if x+w<D.get(v,1e9): D[v]=x+w; heapq.heappush(Q,(x+w,v))
    return D
for a,b in (('ASH','TOP'),('ASH','PORT'),('ASH','RED'),('TOP','RED'),('TOP','PORT'),('PORT','RED')): print(a,b,round(dj(a)[b],1))
print('off',len(V)-len(onnet))

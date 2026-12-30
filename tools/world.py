import numpy as np, json
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,gaussian_filter1d,map_coordinates
from scipy.interpolate import CubicSpline
N=1025; CELL=4.0; H=2048.0; rng=np.random.default_rng(11)
P=np.array([(-1750,1500),(-1350,1490),(-900,1330),(-450,1370),(0,1500),(480,1420),(830,1080),(790,650),(420,390),(-50,340),(-500,430),(-900,480),(-1300,330),(-1480,-80),(-1180,-440),(-650,-420),(-150,-280),(400,-330),(900,-210),(1390,-330),(1610,-780),(1330,-1190),(800,-1330),(250,-1440),(-250,-1560)],float)
def spline(P,step):
    d=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T)**.5)]; cs=CubicSpline(d,P); t=np.linspace(0,d[-1],20000); q=cs(t)
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; S=np.arange(0,s[-1],step); return np.c_[np.interp(S,s,q[:,0]),np.interp(S,s,q[:,1])]
T=spline(P,1.0); 
for _ in range(3): 
    T2=np.c_[gaussian_filter1d(T[:,0],45,mode='nearest'),gaussian_filter1d(T[:,1],45,mode='nearest')]; T=T2
T=spline(T[::40],1.0) if False else T
s=np.r_[0,np.cumsum(np.hypot(*np.diff(T,axis=0).T))]; L=s[-1]; S=np.arange(0,L,2.0); X=np.interp(S,s,T[:,0]); Z=np.interp(S,s,T[:,1])
hd=np.unwrap(np.arctan2(np.gradient(Z),np.gradient(X))); k=gaussian_filter1d(np.gradient(hd,2.0),6); print('length',round(L),'min radius',round(1/np.abs(k).max()))
# stations and grade profile
near=lambda x,z:S[np.argmin((X-x)**2+(Z-z)**2)]
st=[dict(id='millbrook',name='Millbrook',s=300.0),dict(id='pinegate',name='Pinegate',s=float(near(120,350))),dict(id='highcrag',name='Highcrag',s=float(L-330))]
kp=[(0,60),(560,60),(1500,66),(2300,63),(3000,74),(st[1]['s']-300,92),(st[1]['s']+260,92),(st[1]['s']+900,104),(L-3900,140),(L-3300,148),(L-1700,186),(L-620,207),(L,207)]
kp=np.array(kp); Y=np.interp(S,kp[:,0],kp[:,1]); Y=gaussian_filter1d(Y,45,mode='nearest')
g=np.gradient(Y,2.0); print('grade max %.2f%% min %.2f%%'%(g.max()*100,g.min()*100)); print('stations',[(q['name'],round(q['s'])) for q in st])
ax=(np.arange(N)*CELL-H); gx,gz=np.meshgrid(ax,ax)          # rows=z cols=x
pts=np.c_[gx.ravel(),gz.ravel()]; tr=cKDTree(np.c_[X,Z]); d,i=tr.query(pts); D=d.reshape(N,N); I=i.reshape(N,N)
def noise(scale,oct=5,seed=0,ridged=False):
    r=np.random.default_rng(seed); out=np.zeros((N,N)); amp=1;tot=0; f=scale
    for o in range(oct):
        n=int(4096/f)+4; g0=r.normal(0,1,(n,n)); c=(np.arange(N)*CELL)/f+1
        v=map_coordinates(g0,np.meshgrid(c,c,indexing='ij'),order=3,mode='reflect')
        if ridged: v=1-np.abs(v)*1.3
        out+=v*amp; tot+=amp; amp*=.5; f/=2
    return out/tot
ty_pre=Y[I]
# broad base elevation follows the line
w=1/(tr.query(pts[::1],k=1)[0]+1)
dd,ii=tr.query(pts,k=60); 
sub=np.arange(0,len(S),25); tr2=cKDTree(np.c_[X,Z][sub]); dd,ii=tr2.query(pts,k=40); ww=1/(dd+60)**2.2; base=(Y[sub][ii]*ww).sum(1)/ww.sum(1); base=gaussian_filter(base.reshape(N,N),12)
# river
R=np.array([(2100,1250),(1700,1130),(1300,1010),(1000,930),(850,880),(560,850),(150,910),(-300,900),(-750,880),(-1200,850),(-1650,960),(-2100,900)],float); Rv=spline(R,4.0)
rt=cKDTree(Rv); rd,ri=rt.query(pts); RD=rd.reshape(N,N); RI=ri.reshape(N,N); rl=np.r_[0,np.cumsum(np.hypot(*np.diff(Rv,axis=0).T))]; Ry=np.interp(rl,[0,rl[-1]],[57,35])
fld=np.clip((D-25)/650,0,1)
mount=np.clip(noise(900,5,5,True),0,1.2)**1.6
north=np.clip((600-gz)/2200,0,1)          # taller towards the north
nat=base+noise(260,5,1)*(7+22*fld)+noise(900,3,2)*18*fld+mount*(50+620*north)*np.clip((D-90)/800,0,1)**1.2
edge=np.maximum(np.abs(gx),np.abs(gz)); nat+=np.clip((edge-1500)/550,0,1)**2*(60+170*north)*(0.6+mount)
# keep the outlying valley mouth open around river
val=np.exp(-(RD/170)**2); nat=nat*(1-val)+(Ry[RI]+3+np.minimum(RD,200)*.05)*val
# tunnel ridge
jt=int((L-2050)/2); tx_,tz_=X[jt+1]-X[jt-1],Z[jt+1]-Z[jt-1]; nl=np.hypot(tx_,tz_); tx_/=nl; tz_/=nl; cx,cz=X[jt],Z[jt]
al=(gx-cx)*tx_+(gz-cz)*tz_; pe=-(gx-cx)*tz_+(gz-cz)*tx_; ridge=np.exp(-(al/135)**2-(pe/330)**2); nat+=ridge*(95+30*noise(120,3,31))
nat-=np.exp(-((np.abs(al)-330)/150)**2-(pe/120)**2)*8
mk=np.clip((nat-ty_pre-55)/140,0,1); nat+=mk*((noise(230,6,41,True)-.35)*95+(noise(70,5,42,True)-.35)*26)
nat+=noise(48,3,9)*1.6*np.clip((D-15)/60,0,1)
# track bed
ty=Y[I]
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
over=np.interp(S,S,map_coordinates(nat,[(Z+H)/CELL,(X+H)/CELL],order=1))-Y
# tunnel extent: where ridge cover exceeds 13 m
c=(over>14)&(S>L-3200)&(S<L-1200); idx=np.where(c)[0]; tu=(float(S[idx[0]]),float(S[idx[-1]])); print('tunnel',tu,'len',tu[1]-tu[0],'cover max',over[idx].max())
rs=map_coordinates(RD,[(Z+H)/CELL,(X+H)/CELL],order=1); b=np.where((rs<78)&(S>1500)&(S<st[1]['s']))[0]; br=(float(S[b[0]]),float(S[b[-1]])); print('bridge',br,'len',br[1]-br[0],'deck above water',Y[b[len(b)//2]]-Ry[RI[int((Z[b[len(b)//2]]+H)/CELL),int((X[b[len(b)//2]]+H)/CELL)]])
sI=S[I]; intun=ss(tu[0]-2,tu[0]+6,sI)*(1-ss(tu[1]-6,tu[1]+2,sI)); inbr=ss(br[0]-3,br[0]+10,sI)*(1-ss(br[1]-10,br[1]+3,sI))
flat=np.zeros(len(S))
for q in st: flat=np.maximum(flat,np.exp(-((S-q['s'])/190.)**4))
fw=flat[I]; w0=7.5+fw*34; w1=w0+22+np.clip(np.abs(nat-ty)*1.7,0,70)
bed=ty-.75; k1=(1-ss(w0,w1,D))*(1-intun)*(1-inbr)
h=nat*(1-k1)+bed*k1
# river channel
bank=Ry[RI]-3.0+np.maximum(0,RD-11)*.42; m=ss(60,14,RD); h=np.where(RD<90,np.minimum(h,h*(1-m)+np.minimum(h,bank)*m),h)
# under bridge must stay below deck
h=np.where((inbr>.02)&(D<14),np.minimum(h,ty-2.0),h)
h=np.where((D<w0)&(intun<.01)&(inbr<.01),bed,h)
gzz,gxx=np.gradient(h,CELL); nrm=np.dstack([-gxx,np.ones_like(h),-gzz]); nrm/=np.linalg.norm(nrm,axis=2,keepdims=True); slope=1-nrm[...,1]
fn=noise(330,4,21)+noise(90,2,22)*.5
forest=ss(-.15,.35,fn+.55*np.clip((900-gz)/1600,-.3,1)); 
forest*=(1-ss(.22,.36,slope))*ss(11,24,D-fw*34)*ss(12,34,RD)*(1-ss(330,420,h)); 
town=np.zeros_like(h)
for q,rad in zip(st,(330,230,230)):
    j=int(q['s']/2); town=np.maximum(town,np.exp(-(((gx-X[j])**2+(gz-Z[j])**2)/rad**2)**1.5))
forest*=1-.93*np.clip(town*1.4,0,1)
yard=np.clip(fw*(1-ss(16,30,D))+(1-ss(3.5,8,D)),0,1); 
rock=np.clip(ss(.20,.34,slope)+ (D<w1)*ss(.12,.24,slope)*(k1>.05)*.8,0,1)
# ambient occlusion from height
ao=np.clip(1-(gaussian_filter(h,10)-h)/45,.45,1)
import os; o='/root/firebox/world'; os.makedirs(o,exist_ok=True)
h.astype('<f4').tofile(o+'/height.bin'); 
from PIL import Image
Image.fromarray(np.dstack([(nrm[...,0]*.5+.5)*255,(nrm[...,2]*.5+.5)*255,ao*255]).astype(np.uint8)).save(o+'/normal.png')
Image.fromarray(np.dstack([forest*255,yard*255,rock*255]).astype(np.uint8)).save(o+'/splat.png')
np.c_[X,Y,Z].astype('<f4').tofile(o+'/track.bin'); np.c_[Rv[:,0],Ry,Rv[:,1]].astype('<f4').tofile(o+'/river.bin')
json.dump(dict(step=2.0,n=len(S),length=float(S[-1]),stations=st,tunnel=tu,bridge=br,cell=CELL,size=N,river_n=len(Rv)),open(o+'/world.json','w'))
# preview
sh=np.clip(nrm@np.array([-.55,.65,-.5]),0,1)*.75+.25; col=np.array([.45,.52,.28])*np.ones((N,N,3)); f=forest[...,None]; col=col*(1-f)+np.array([.16,.27,.14])*f; r=rock[...,None]; col=col*(1-r)+np.array([.5,.47,.43])*r; y=yard[...,None]; col=col*(1-y)+np.array([.55,.45,.35])*y; col[RD<13]=(.2,.35,.5); im=(np.clip(col*sh[...,None]*1.25,0,1)*255).astype(np.uint8)
for a,b_,yy in zip(X,Z,Y): im[int((b_+H)/4),int((a+H)/4)]=(255,40,30)
for q in st: j=int(q['s']/2); r0,c0=int((Z[j]+H)/4),int((X[j]+H)/4); im[r0-5:r0+6,c0-5:c0+6]=(255,220,0)
Image.fromarray(im).save('/tmp/world.png'); print('height range',h.min(),h.max())

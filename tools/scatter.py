import numpy as np, json
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter1d
W='/root/firebox/world/'; J=json.load(open(W+'world.json')); N=1025; H=2048.; rng=np.random.default_rng(77)
h=np.fromfile(W+'height.bin','<f4').reshape(N,N); sp=np.asarray(Image.open(W+'splat.png')).astype(float)/255; T=np.fromfile(W+'track.bin','<f4').reshape(-1,3)
S=lambda a,x,z,o=1:map_coordinates(a,[(z+H)/4,(x+H)/4],order=o)
info=json.load(open(W+'trees.json'))
from scipy.spatial import cKDTree
kt=cKDTree(T[:,[0,2]]); D=lambda x,z:kt.query(np.c_[x,z])[0]
# candidate points: jittered grid
g=6.4; ax=np.arange(-H+4,H-4,g); X,Z=[a.ravel()+rng.uniform(-.48,.48,a.size)*g for a in np.meshgrid(ax,ax)]
f=S(sp[...,0],X,Z); k=rng.random(X.size)<f**1.3*.95; 
lone=(rng.random(X.size)<.010)&(f<.3)&(S(sp[...,1],X,Z)<.05)&(S(sp[...,2],X,Z)<.3)
d=D(X,Z); m=(k|lone)&(d>11.5); lone=lone[m]; X,Z,f,d=X[m],Z[m],f[m],d[m]
Y=S(h,X,Z); 
# water avoid
R=np.fromfile(W+'river.bin','<f4').reshape(-1,3); rd=cKDTree(R[:,[0,2]]).query(np.c_[X,Z])[0]; m=rd>17; X,Z,Y,f,d,lone=[a[m] for a in(X,Z,Y,f,d,lone)]
cold=np.clip((Y-70)/110,0,1)+np.clip((500-Z)/1800,-.3,.6); fir=(rng.random(X.size)<np.clip(.35+cold*.75,.12,.97))&~(lone&(Y<95))
A=rng.uniform(0,2*np.pi,X.size); V=rng.random(X.size)
def build(sel,fn,cs):
    i=np.where(sel)[0]; n=len(i); isf=fn=='firs'
    if isf: kind=rng.choice(3,n,p=[.5,.3,.2]); base=np.array([18.95,14.1,14.55])[kind]; sc=rng.uniform(.62,1.18,n)*np.where(d[i]<30,.8,1); w=np.array([18.95*.5*1.02,14.08*.5*1.02,14.55*.5*1.02])[kind]*sc; hh=base*1.02*sc; cells=[('firA0','firA1'),('firB0','firB1'),('firC0','firC1')]
    else: kind=rng.choice(2,n,p=[.8,.2]); sc=rng.uniform(.75,1.25,n); hh=np.where(kind==0,16.0,11.5)*sc; w=hh.copy(); cells=[('leafA0','leafA1'),('leafB0','leafB1')]
    c0=np.array([info[a][0] for a,b in cells])[kind]; c1=np.array([info[b][0] for a,b in cells])[kind]
    ca,sa=np.cos(A[i]),np.sin(A[i]); B=np.zeros((n,16),'<f4')
    B[:,0]=ca*w;B[:,2]=sa*w;B[:,5]=hh;B[:,8]=-sa*w;B[:,10]=ca*w; B[:,3]=X[i];B[:,7]=Y[i]-.25;B[:,11]=Z[i]; B[:,12]=c0;B[:,13]=c1;B[:,14]=V[i];B[:,15]=kind
    cx=((X[i]+H)//cs).astype(int); cz=((Z[i]+H)//cs).astype(int); key=cz*64+cx; o=np.lexsort((rng.random(n),key)); B=B[o]; key=key[o]; u,st,ct=np.unique(key,return_index=True,return_counts=True); B[:,15]=np.concatenate([(np.arange(c)+.5)/c for c in ct]); B.tofile(W+fn+'.bin')
    return [[int(a),int(b),int(c),float(B[b:b+c,7].min()),float((B[b:b+c,7]+B[b:b+c,5]).max())] for a,b,c in zip(u,st,ct)],n
idx={}; idx['firs'],a=build(fir,'firs',128); idx['leaf'],b=build(~fir,'leaf',128); print('firs',a,'leaf',b)
# rocks on steep ground
q=rng.uniform(-H+20,H-20,(60000,2)); r=S(sp[...,2],q[:,0],q[:,1]); dd=D(q[:,0],q[:,1]); m=(rng.random(len(q))<r*.16+.004)&(dd>9)&(dd<700); q=q[m]; n=len(q); s=rng.lognormal(-.1,.6,n).clip(.25,3.2); a=rng.uniform(0,6.28,n); s=np.where(dd[m]<13,np.minimum(s,.7),s); B=np.zeros((n,12),'<f4'); B[:,0]=np.cos(a)*s;B[:,2]=np.sin(a)*s;B[:,5]=s*rng.uniform(.7,1.2,n);B[:,8]=-np.sin(a)*s;B[:,10]=np.cos(a)*s;B[:,3]=q[:,0];B[:,7]=S(h,q[:,0],q[:,1])-.15*s;B[:,11]=q[:,1]; key=((q[:,1]+H)//256).astype(int)*16+((q[:,0]+H)//256).astype(int); o=np.argsort(key,kind='stable'); B[o].tofile(W+'rocks.bin'); u,st,ct=np.unique(key[o],return_index=True,return_counts=True); idx['rocks']=[[int(a),int(b),int(c)] for a,b,c in zip(u,st,ct)]; print('rocks',n)
# track panels (2.4 m) main + sidings
def path_xf(P,step=2.4):
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t=np.arange(step/2,s[-1]-step/2,step); f=lambda u:np.c_[[np.interp(u,s,P[:,k]) for k in range(3)]].T
    c=f(t); d=f(t+step/2)-f(t-step/2); d/=np.linalg.norm(d,axis=1,keepdims=True); up=np.array([0,1,0.]); side=np.cross(d,up); side/=np.linalg.norm(side,axis=1,keepdims=True); u=np.cross(side,d)
    B=np.zeros((len(t),12),'<f4'); 
    for r in range(3): B[:,r*4]=d[:,r]*1.0005; B[:,r*4+1]=u[:,r]; B[:,r*4+2]=side[:,r]; B[:,r*4+3]=c[:,r]
    return B
mb=path_xf(T.astype(float)); mb.tofile(W+'panels.bin'); idx['panels']=len(mb)
side=[]; J['sidings']=[]
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
for st in J['stations']:
    i=int(st['s']/2)
    for off,a0,a1 in((-4.6,-150,170),(-9.0,-95,150)):
        lo,hi=max(2,i+a0//2),min(len(T)-3,i+a1//2); P=T[lo:hi].astype(float); u=(np.arange(lo,hi)-i)*2.0; t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); r=np.cross(t,[0,1,0]); base=0 if off==-4.6 else -4.6
        o=base+(off-base)*ss(a0,a0+62,u)*(1-ss(a1-62,a1,u) if (st['id']!='millbrook' or True) else 1); P=P+r*o[:,None]; P[:,1]-=.02; side.append(path_xf(P)); J['sidings'].append(dict(st=st['id'],pts=[[round(float(v),2) for v in p] for p in P[::4]]))
sb=np.vstack(side); sb.tofile(W+'sidings.bin'); idx['sidings']=[len(a) for a in side]
json.dump(idx,open(W+'scatter.json','w')); json.dump(J,open(W+'world.json','w')); print('panels',len(mb),'siding panels',len(sb))

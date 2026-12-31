# The whole country as ground: heights, kinds of land, rivers and the main lines that already exist.
# Origin is the middle of the hand-made home valley (4 by 4 km); x east, z south, metres.
import re,json,numpy as np,time
t0=time.time()
src=open('/root/firebox/tools/plan_map.py').read(); src=src[:src.index('# --- colour')]; exec(src)
from scipy.ndimage import map_coordinates,gaussian_filter1d,distance_transform_edt
from scipy.spatial import cKDTree
CX,CY=680,1000; M=1000/PK; O='/root/firebox/world/'
def w2p(x,z): return x/M+CX,z/M+CY
def p2w(px,py): return (px-CX)*M,(py-CY)*M
# ---- heights in metres: low coast, gentle plains, a real wall of mountains in the north
hh=np.clip(h,0,None); el=np.where(sea,-6-np.clip(-dist,0,60)*.5,2.0+hh*1250*np.clip(.55+.6*mt,0,1.15)+np.clip(dist,0,400)*.10+18*np.clip(f,-1,2)*np.clip(dist/80,0,1)*(1-pl*.7)); el=np.where(sea,el,np.maximum(el,2.0)); el=gaussian_filter(el,.8)
mesa=np.clip(fbm(130,60)*2.2,0,1); mesa=mesa*mesa*(3-2*mesa); el=np.where(sea,el,el+ds*mesa*75)          # flat-topped desert hills
# home valley: the country bends to meet it
home=json.load(open(O+'world.json')); hv=np.fromfile(O+'height.bin','<f4').reshape(1025,1025); X_,Z_=p2w(xx,yy); cx_=np.clip(X_,-2048,2047.9); cz_=np.clip(Z_,-2048,2047.9); ed=map_coordinates(gaussian_filter(hv,6),[(cz_+2048)/4,(cx_+2048)/4],order=1); dd=np.hypot(X_-cx_,Z_-cz_); bl=ed.copy()
for sg,a_,b_ in((4,150,500),(10,500,1200),(24,1200,2600),(50,2600,4800)): t_=np.clip((dd-a_)/(b_-a_),0,1); bl=bl*(1-t_)+gaussian_filter(ed,sg)*t_
ed=bl; k=np.clip(dd/1700,0,1); k=k*k*(3-2*k); el=ed*(1-k)+el*k; el=np.where(sea&(dd>5200),el,el)
# ---- rivers from the erosion model
fl=A.ravel(); land=~se.ravel(); big=fl>1500; heads=[q for q in np.argsort(-fl) if big[q] and land[q]]; isrec=np.zeros(A.size,bool); isrec[REC[heads]]=True; paths=[]; used=np.zeros(A.size,bool)
for q in sorted([q for q in heads if not isrec[q]],key=lambda q:fl[q]):
    p=[q]
    while REC[p[-1]]!=p[-1] and len(p)<4000: p.append(REC[p[-1]])
    paths.append(p)
paths.sort(key=len,reverse=True); RV=[]
for p in paths:
    cut=next((j for j,q in enumerate(p) if used[q]),len(p)-1); seg=p[:cut+1]
    if cut<20: continue
    used[seg]=True; o=np.array([(q%gw*G+1,q//gw*G+1) for q in seg],float); e=np.pad(o,((12,12),(0,0)),mode='edge'); z=np.stack([gaussian_filter1d(e[:,j],2.2) for j in(0,1)],1)[12:-12]; z[-1]=o[-1]; wx_,wz_=p2w(z[:,0],z[:,1]); wd=np.clip(6+np.sqrt(fl[seg])*.30,8,48)
    s=np.r_[0,np.cumsum(np.hypot(np.diff(wx_),np.diff(wz_)))]; S=np.arange(0,s[-1],24.0); r=np.random.default_rng(len(RV)); mn=gaussian_filter1d(r.normal(size=len(S)),9)*3*np.interp(S,s,wd)*.9; X=np.interp(S,s,wx_); Z=np.interp(S,s,wz_); tx=np.gradient(X); tz=np.gradient(Z); n=np.hypot(tx,tz)+1e-6; fade=np.clip(np.minimum(S,S[-1]-S)/200,0,1); X=gaussian_filter1d(X-tz/n*mn*fade,2,mode='nearest'); Z=gaussian_filter1d(Z+tx/n*mn*fade,2,mode='nearest')
    inside=(np.abs(X)<2250)&(np.abs(Z)<2250)       # the home valley has its own river
    for a,b in [(q[0],q[-1]) for q in np.split(np.arange(len(X)),np.where(np.diff(inside.astype(int))!=0)[0]+1) if not inside[q[0]] and len(q)>8]:
        px,py=w2p(X[a:b+1],Z[a:b+1]); y=map_coordinates(el,[py,px],order=1,mode='nearest')-2.0; y=np.minimum.accumulate(y); y=np.maximum(y,0.0); y=np.minimum.accumulate(gaussian_filter1d(y,4,mode='nearest')); RV.append(np.c_[X[a:b+1],y,Z[a:b+1],np.interp(S[a:b+1],s,wd)])
print('rivers',len(RV),sum(len(r) for r in RV)*24/1000,'km',round(time.time()-t0))
# ---- places
V=dict(MILL=(0,0,'Millbrook'),ASH=(0,0,'Pinegate'),QUA=(0,0,'Highcrag'),HOL=(770,1085,'Hollow Creek'),FERN=(540,880,'Fernley'),BAR=(450,1000,'Barrow'),WEL=(810,1190,'Welling'),ORC=(610,1170,'Orchard End'),LAK=(890,1050,'Lakeside'),
 PORT=(470,1400,'Port Merrow'),FISH=(400,1235,'Gull Cove'),SALT=(500,1590,'Saltmarsh'),LIGHT=(545,1760,'Cape Light'),SHIP=(610,1330,'Shipley'),SAW=(480,700,"Sawyer's Mill"),LOG=(400,540,'Deepwood'),HUN=(610,590,"Hunter's Rest"),NOR=(470,360,'Northgate'),MOS=(345,800,'Mossford'),
 PASS=(800,760,'Grey Pass'),SIL=(1010,640,'Silver Ridge'),TOP=(1130,420,'Cold Summit'),SPA=(1290,560,'Hot Springs'),COAL=(1080,740,'Black Seam'),MON=(860,390,'St. Oren'),IRON=(1440,430,'Iron Gate'),
 CEN=(960,1290,'Crossfield'),WHE=(1150,1325,'Wheaton'),CAT=(1010,1600,'Longhorn'),WIND=(800,1500,'Windmill'),PRA=(1230,1620,'Prairie Bell'),FLA=(850,1740,'Flatrock'),RIV=(760,1310,'Ferry Point'),SOD=(1080,1790,'Sodville'),
 GAT=(1370,1240,'Dry Gate'),RED=(1500,1080,'Red Canyon'),OIL=(1630,1270,'Tar Wells'),GHO=(1680,930,'Old Hope'),COP=(1450,1390,'Copperhead'),SAL=(1600,1560,'White Flats'))
KIND={}
for ks,kd in (('MILL ORC BAR WEL FERN','farm'),('ASH SAW LOG HUN NOR MOS','wood'),('QUA COAL IRON','coal'),('PASS SIL TOP MON','ore'),('PORT','port'),('FISH SALT LIGHT','fish'),('SHIP CEN','market'),('RIV WHE WIND FLA','grain'),('CAT PRA SOD','cattle'),('HOL LAK SPA','rest'),('RED GAT COP','copper'),('OIL','oil'),('GHO SAL','salt')):
    for q in ks.split(): KIND[q]=kd
gy,gx=np.gradient(gaussian_filter(el,2)); sl=np.hypot(gx,gy)/M; rk=cKDTree(np.concatenate([r[:,[0,2]] for r in RV]))
def settle(px,py,R=22):      # nudge a village onto level, dry ground near its mark
    best=(9e9,px,py)
    for dy in range(-R,R+1,2):
        for dx in range(-R,R+1,2):
            a,b=int(px+dx),int(py+dy)
            if not(6<a<W-6 and 6<b<H-6) or sea[b-3:b+4,a-3:a+4].any(): continue
            rd=rk.query(p2w(a,b))[0]; c=sl[b-3:b+4,a-3:a+4].max()*900+np.hypot(dx,dy)*.6+max(0,170-rd)*.5+max(0,(rd-700))*.004
            if c<best[0]: best=(c,a,b)
    return best[1],best[2]
tk=np.fromfile(O+'track.bin','<f4').reshape(-1,3); hs=home['stations']
for q,s in zip(('MILL','ASH','QUA'),hs): i=int(s['s']/2); p=w2p(tk[i,0],tk[i,2]); V[q]=(p[0],p[1],V[q][2])
for q in V:
    if q not in('MILL','ASH','QUA'): a,b=settle(*V[q][:2]); V[q]=(a,b,V[q][2])
# ---- main lines: a route finder that hates slopes, water and sharp corners
CG=3; ez=gaussian_filter(el,2.2)[::CG,::CG]; wat=sea[::CG,::CG]; dg=CG*M; rm=np.zeros(ez.shape,bool)
for r in RV: px,py=w2p(r[:,0],r[:,2]); rm[np.clip(py/CG,0,ez.shape[0]-1).astype(int),np.clip(px/CG,0,ez.shape[1]-1).astype(int)]=True
hx,hy=[np.arange(n)*CG for n in ez.shape[::-1]]; HX,HY=np.meshgrid(hx,hy); a,b=p2w(HX,HY); block=(np.abs(a)<2150)&(np.abs(b)<2150)
NB=[(dx,dy) for dx in range(-3,4) for dy in range(-3,4) if math.gcd(abs(dx),abs(dy))==1] if 'math' in globals() else None
import math,heapq
NB=np.array([(dx,dy) for dx in range(-3,4) for dy in range(-3,4) if math.gcd(abs(dx),abs(dy))==1])
@njit
def grade_route(z,wat,rm,block,sx,sy,ex,ey,dg,NB,gmax,ix,iy):
    h,w=z.shape; D=np.full((h,w),1e18); P=np.full((h,w),-1); D[sy,sx]=0; Q=[(0.0,sy*w+sx)]
    while Q:
        d,k=heapq.heappop(Q); y,x=k//w,k%w
        if d>D[y,x]: continue
        if y==ey and x==ex: break
        for i in range(len(NB)):
            nx=x+NB[i,0]; ny=y+NB[i,1]
            if nx<1 or ny<1 or nx>=w-1 or ny>=h-1 or (block[ny,nx] and not (nx==ex and ny==ey)): continue
            l=math.sqrt(NB[i,0]**2+NB[i,1]**2)*dg; g=abs(z[ny,nx]-z[y,x])/l; c=l*(1+2.5*(g/gmax)**2+max(0.,g/gmax-1)**1.5*22)
            if wat[ny,nx]: c+=l*30
            if rm[ny,nx]: c+=250
            p=P[y,x]
            if p>=0 or ix!=0 or iy!=0:
                ax=ix; ay=iy
                if p>=0: ax=float(x-p%w); ay=float(y-p//w)
                n=math.sqrt(ax*ax+ay*ay)*math.sqrt(NB[i,0]**2+NB[i,1]**2); co=(ax*NB[i,0]+ay*NB[i,1])/n
                if co<.70: c+=9000
                else: c+=(1-co)*1500
            if d+c<D[ny,nx]: D[ny,nx]=d+c; P[ny,nx]=k; heapq.heappush(Q,(d+c,ny*w+nx))
    o=[]; k=ey*w+ex
    while k>=0 and len(o)<20000: o.append(k); k=P[k//w,k%w]
    return o[::-1]
def find(a,b,gmax=.016,hd=None): 
    c=lambda p:(int(round(p[0]/CG)),int(round(p[1]/CG))); s,e=c(a),c(b); o=grade_route(ez,wat,rm,block,s[0],s[1],e[0],e[1],dg,NB,gmax,0.0 if hd is None else hd[0],0.0 if hd is None else hd[1]); return np.array([((k%ez.shape[1])*CG,(k//ez.shape[1])*CG) for k in o],float)
def ground(X,Z): px,py=w2p(X,Z); return map_coordinates(el,[py,px],order=1,mode='nearest')
def line(stops,start=None,end=None,gmax=.022):      # start/end = (x,y,z, heading) of a rail end to join
    P=[]
    pts=[V[q][:2] for q in stops]
    if start: s0=w2p(start[0]+math.cos(start[3])*420,start[2]+math.sin(start[3])*420); pts=[s0]+pts
    if end: e0=w2p(end[0]-math.cos(end[3])*420,end[2]-math.sin(end[3])*420); pts=pts+[e0]
    hd=(math.cos(start[3]),math.sin(start[3])) if start else None
    for a,b in zip(pts[:-1],pts[1:]): r=find(a,b,hd=hd); P.append(r if not P else r[1:]); hd=tuple(r[-1]-r[-4]) if len(r)>4 else hd
    P=np.concatenate(P); X,Z=p2w(P[:,0],P[:,1])
    if start: X=np.r_[start[0],start[0]+math.cos(start[3])*np.array([80,200,320]),X]; Z=np.r_[start[2],start[2]+math.sin(start[3])*np.array([80,200,320]),Z]
    if end: X=np.r_[X,end[0]-math.cos(end[3])*np.array([320,200,80]),end[0]]; Z=np.r_[Z,end[2]-math.sin(end[3])*np.array([320,200,80]),end[2]]
    s=np.r_[0,np.cumsum(np.hypot(np.diff(X),np.diff(Z)))]; S=np.arange(0,s[-1],10.0); X=np.interp(S,s,X); Z=np.interp(S,s,Z)
    def sm(a,g):       # smooth but keep the ends exactly where they are
        n=len(a); e=np.r_[2*a[0]-a[g*4:0:-1],a,2*a[-1]-a[-2:-g*4-2:-1]]; return gaussian_filter1d(e,g)[g*4:g*4+n]
    for _ in range(3): X,Z=sm(X,18),sm(Z,18)
    s=np.r_[0,np.cumsum(np.hypot(np.diff(X),np.diff(Z)))]; S=np.arange(0,s[-1],2.0); X=np.interp(S,s,X); Z=np.interp(S,s,Z); g=ground(X,Z); Yt=gaussian_filter1d(g,60,mode='nearest')+.6
    fix=np.zeros(len(S),bool); val=np.zeros(len(S))
    if start: fix[:3]=True; val[:3]=start[1]
    if end: fix[-3:]=True; val[-3:]=end[1]
    fl_=[]        # level stretches at the stops
    for q in stops:
        x,z=p2w(*V[q][:2]); i=int(np.argmin((X-x)**2+(Z-z)**2)); i=min(max(i,170),len(S)-170); fl_.append((q,i))
    Y=Yt.copy(); st=gmax*2.0
    for it in range(260):
        Y=.5*Y+.25*np.r_[Y[0],Y[:-1]]+.25*np.r_[Y[1:],Y[-1]] if it%4==0 else Y
        Y=Y+.02*(Yt-Y)
        for q,i in fl_: m=Y[i-150:i+151].mean(); Y[i-150:i+151]=m
        Y[fix]=val[fix]
        for _ in range(1):     # never steeper than allowed, forwards and backwards
            lo=np.maximum.accumulate(Y-np.arange(len(Y))*-st)-np.arange(len(Y))*st if False else Y
        up=Y+np.arange(len(Y))*-st; dn=Y+np.arange(len(Y))*st; a_=np.minimum.accumulate(dn)[...]-np.arange(len(Y))*0; hi1=np.minimum.accumulate(Y-np.arange(len(Y))*st)+np.arange(len(Y))*st; hi2=(np.minimum.accumulate((Y+np.arange(len(Y))*st)[::-1])[::-1])-np.arange(len(Y))*st; lo1=np.maximum.accumulate(Y+np.arange(len(Y))*st)-np.arange(len(Y))*st; lo2=(np.maximum.accumulate((Y-np.arange(len(Y))*st)[::-1])[::-1])+np.arange(len(Y))*st; Y=.5*np.minimum(hi1,hi2)+.5*np.maximum(lo1,lo2); Y[fix]=val[fix]
    Y=gaussian_filter1d(Y,25,mode='nearest'); 
    if start: k=np.clip(1-S/160,0,1); Y=Y+(start[1]-Y[0])*k
    if end: k=np.clip(1-(S[-1]-S)/160,0,1); Y=Y+(end[1]-Y[-1])*k
    hd=np.unwrap(np.arctan2(np.gradient(Z),np.gradient(X))); cu=np.abs(gaussian_filter1d(np.gradient(hd,2.0),6)); gr=np.abs(np.gradient(Y,2.0)); off=Y-g
    print(stops,'km',round(S[-1]/1000,1),'max grade %.1f%%'%(gr.max()*100),'min radius',int(1/max(cu.max(),1e-6)),'fill',int(off.max()),'cut',int(-off.min()),round(time.time()-t0)); return np.c_[X,Y,Z],[(V[q][2],q,i*2.0) for q,i in fl_]
A0=tk[0]; A1=tk[-1]; h0=math.atan2(tk[0,2]-tk[20,2],tk[0,0]-tk[20,0]); h1=math.atan2(tk[-1,2]-tk[-21,2],tk[-1,0]-tk[-21,0])
L_S,s1=line(['ORC','SHIP','PORT'],start=(A0[0],A0[1],A0[2],h0)); L_S=L_S[::-1].copy(); s1=[(n,q,(len(L_S)-1)*2.0-s) for n,q,s in s1][::-1]; L_N,s2=line(['PASS','SIL','SPA'],start=(A1[0],A1[1],A1[2],h1))
i=int(s1[1][2]/2)+420; sh=L_S[i]; hsd=math.atan2(L_S[i-10,2]-L_S[i+10,2],L_S[i-10,0]-L_S[i+10,0]); L_E,s3=line(['RIV','CEN','WHE','GAT','RED'],start=(sh[0],sh[1],sh[2],hsd))
for n,L in (('south',L_S),('north',L_N),('east',L_E)): L.astype('<f4').tofile(O+'line_%s.bin'%n)
# the land leans towards the railway, as valleys do: no giant viaducts, no endless cuttings
allp=np.concatenate([L[::10] for L in (L_S,L_N,L_E)]); tr=cKDTree(allp[:,[0,2]]); dq,iq=tr.query(np.c_[X_.ravel(),Z_.ravel()],distance_upper_bound=2600); ok=np.isfinite(dq); dy=np.zeros(dq.size); dy[ok]=allp[iq[ok],1]-el.ravel()[ok]; wq=np.zeros(dq.size); wq[ok]=np.exp(-(dq[ok]/780)**2); up_=np.clip(dy-4,0,None); dn_=np.clip(dy+9,None,0)*np.clip(1-(np.abs(dy)-24)/22,0,1); inn=((np.abs(X_)<2050)&(np.abs(Z_)<2050)).ravel(); k2=np.clip((dd.ravel()-20)/500,0,1); el=(el.ravel()+np.where(inn|sea.ravel(),0,(up_+dn_)*wq*k2)).reshape(el.shape); el=np.where(sea,el,np.maximum(el,1.6)); el=np.where((np.abs(X_)<2300)&(np.abs(Z_)<2300),el,gaussian_filter(el,.7))
# ---- store
el.astype('<f4').tofile(O+'land_h.bin')
q=4; kinds=np.dstack([np.clip(fr*1.05+np.clip((fbm(90,30)+.1)*1.2,0,1)*(1-ds)*(1-mt*.6)*(1-pl*.75)*.8,0,1),ds,pl,mt])[::q,::q]; Image.fromarray((np.clip(gaussian_filter(kinds,(1,1,0)),0,1)*255).astype(np.uint8),'RGBA').save(O+'land_k.png')
off=0; meta=[]
with open(O+'land_r.bin','wb') as fo:
    for r in RV: r.astype('<f4').tofile(fo); meta.append([off,len(r)]); off+=len(r)
pl_=[]
for k_,(x,y,n) in V.items(): X,Z=p2w(x,y); pl_.append(dict(id=k_.lower() if k_ not in('MILL','ASH','QUA') else {'MILL':'millbrook','ASH':'pinegate','QUA':'highcrag'}[k_],name=n,x=round(X),z=round(Z),kind=KIND[k_]))
idn=lambda q:{'MILL':'millbrook','ASH':'pinegate','QUA':'highcrag'}.get(q,q.lower())
json.dump(dict(w=W,h=H,m=M,cx=CX,cy=CY,rivers=meta,places=pl_,lines=dict(south=[dict(id=idn(q),name=n,s=s) for n,q,s in s1],north=[dict(id=idn(q),name=n,s=s) for n,q,s in s2],east=[dict(id=idn(q),name=n,s=s) for n,q,s in s3]),east_from=float(i*2)),open(O+'land.json','w'))
# preview
c=np.zeros((H,W,3))+np.array([150,172,104.]); mix=lambda c,m,col:c*(1-m[...,None])+np.array(col,float)*m[...,None]; c=mix(c,pl,(206,188,116)); c=mix(c,ds,(210,142,92)); c=mix(c,np.clip(fr*.9,0,1),(78,112,68)); c=mix(c,np.clip(mt*1.3-.15,0,1),(150,142,130)); c=mix(c,np.clip((el-900)/300,0,1),(246,247,250)); gy,gx=np.gradient(el/M*3.0); n=1/np.sqrt(gx**2+gy**2+1); c=c*np.clip((-gx*.55-gy*.62+.72)*n/.72,.25,1.4)[...,None]; c[sea]=(98,150,170); im=Image.fromarray(np.clip(c,0,255).astype(np.uint8)); d=ImageDraw.Draw(im)
for r in RV: px,py=w2p(r[:,0],r[:,2]); d.line(list(zip(px,py)),fill=(98,146,168),width=3)
for L in (L_S,L_N,L_E,tk): px,py=w2p(L[::20,0],L[::20,2]); d.line(list(zip(px,py)),fill=(200,30,20),width=4)
for k_,(x,y,n) in V.items(): d.ellipse([x-6,y-6,x+6,y+6],fill=(20,20,20)); d.text((x+8,y-6),n,fill=(0,0,0))
im.resize((900,975),Image.LANCZOS).save('/tmp/country.png'); print('height max',el.max(),'done',round(time.time()-t0))

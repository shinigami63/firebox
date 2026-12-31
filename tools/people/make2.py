from p2 import *
import bpy, cv2
from mathutils import Vector
from mathutils.bvhtree import BVHTree
O=os.environ.get('OUT','/root/firebox/people/'); rng=np.random.default_rng(7)
def flat(c,w=64,h=64,noise=.05,al=1.0): a=np.ones((h,w,4),np.float32); n=1+rng.normal(0,noise,(h,w,1)); a[...,:3]=np.clip(hexc(c)*n,0,1); a[...,3]=al; return Image.fromarray((a*255).astype(np.uint8))
def cloth_tex(c,kind='wool',w=512,h=512):
    n=cv2.GaussianBlur(rng.normal(0,1,(h,w)).astype(np.float32),(0,0),1.0); n2=cv2.resize(rng.normal(0,1,(16,16)).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC); k=1+n*.22+n2*.05; 
    if kind=='straw': y,x=np.mgrid[0:h,0:w]; k=1+.22*np.sin(y*1.1)*np.sin(x*.5)+n*.2
    a=np.clip(lin(hexc(c))*k[...,None],0,1); return Image.fromarray((np.dstack([srgb(a),np.ones((h,w))])*255).astype(np.uint8))
def lathe(prof,n=40,sq=(1,1)):
    V=[];F=[];T=[];FT=[]; L=0; pl=None
    for j,(r,y) in enumerate(prof):
        if pl: L+=math.hypot(r-pl[0],y-pl[1])
        pl=(r,y)
        for i in range(n+1): a=2*math.pi*i/n; V.append((r*math.cos(a)*sq[0],y,r*math.sin(a)*sq[1])); T.append((i/n,L))
    T=np.array(T); T[:,1]=1-T[:,1]/max(L,1e-6)
    for j in range(len(prof)-1):
        for i in range(n): q=(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i); F.append(q)
    return np.array(V),T,F
class Q2(P2):
    def headring(s,up=.55):      # size of the head where a hat sits
        e=s.J['eye.L']; b=s.A[:13380]; m=b[(np.abs(b[:,1]-(e[1]+up))<.12)&(np.abs(b[:,0])<1.3)]; hx=np.abs(m[:,0]).max(); z0,z1=m[:,2].min(),m[:,2].max(); return hx,(z1-z0)/2,(z0+z1)/2,e[1]+up,b[:,1].max()
    def hat(s,kind,c='#1b1816',band='#0c0b0b',up=.62,grow=.07,tilt=0.0):
        hx,hz,cz,y,top=s.headring(up); hx+=grow; hz+=grow; H=top-y+.10; R=1.0
        if kind=='bowler': P=[(1.36,.08),(1.39,.13),(1.34,.11),(1.22,-.01),(1.10,-.05),(1.02,-.02),(1.0,.10),(1.0,.35),(.985,.60),(.93,.85),(.80,1.05),(.60,1.18),(.33,1.25),(0,1.27)]; h=H/1.12
        elif kind=='boater': P=[(1.62,.0),(1.62,.05),(1.0,.05),(1.0,.72),(.96,.76),(0,.77)]; h=max(H,.9)
        elif kind=='felt': P=[(1.78,.04),(1.80,.08),(1.70,.05),(1.40,-.03),(1.08,-.04),(1.01,.02),(1.0,.35),(.96,.75),(.90,1.0),(.78,1.10),(.45,1.04),(.2,.98),(0,.96)]; h=H/.98
        elif kind=='top': P=[(1.48,.06),(1.50,.12),(1.25,-.02),(1.03,-.03),(1.0,.05),(.95,.9),(.99,1.75),(.97,1.80),(0,1.81)]; h=max(H,1.0)
        elif kind=='kepi': P=[(1.02,-.05),(1.05,.0),(1.05,.45),(1.02,.55),(1.10,.80),(1.06,.92),(.85,.95),(0,.97)]; h=max(H,.95)
        elif kind=='lady': P=[(1.95,.10),(1.98,.14),(1.75,.02),(1.35,-.03),(1.05,.0),(1.0,.08),(1.0,.45),(.93,.68),(.72,.82),(0,.86)]; h=max(H,1.0)
        V,T,F=lathe(P); V[:,0]*=hx; V[:,2]*=hz; V[:,1]*=h
        if kind in('bowler','boater','felt','lady'): r=np.hypot(V[:,0]/hx,V[:,2]/hz); ed=np.clip((r-1.05)/.5,0,1); V[:,1]+=ed*(.13*(V[:,0]/hx/1.6)**2 if kind!='boater' else 0)*h
        if kind=='felt': V[:,1]-=np.exp(-(V[:,0]/(.18*hx))**2)*np.clip(V[:,1]/h-.6,0,1)*.45*h; k=np.clip(V[:,1]/h-.5,0,1); V[:,0]*=1-.28*k*np.clip(V[:,2]/hz,0,1)
        ct,st=math.cos(tilt),math.sin(tilt); V=np.stack([V[:,0],V[:,1]*ct-V[:,2]*st,V[:,2]*ct+V[:,1]*st],1); V+=np.array([0,y,cz]); im=cloth_tex(c,'straw' if kind=='boater' else 'wool',512,256); a=np.asarray(im).copy(); L=0; ys=[]; p0=None
        for r,yy in P: L+=0 if p0 is None else math.hypot(r-p0[0],yy-p0[1]); ys.append(L); p0=(r,yy)
        b0=next(i for i,q in enumerate(P) if q[0]<=1.02 and q[1]>-.02) if kind!='kepi' else 0; u0=ys[b0]/L; u1=u0+(.30 if kind!='kepi' else .25)/L; a[int(u0*256):int(u1*256),:,:3]=np.asarray(flat(band,512,int(u1*256)-int(u0*256)))[...,:3]
        W=np.zeros((len(V),len(BN))); W[:,BI['head']]=1; s.raw(V,F,F,T,W,None,Image.fromarray(a),.45,.80 if kind!='boater' else .7,'hat',None,.6)
        if kind=='kepi':     # leather peak and a badge
            n=16; Vp=[];Fp=[]
            for i in range(n+1): t=math.pi*(i/n); x=math.cos(t); z=math.sin(t); Vp+=[(x*1.0*hx,y+.02*h-.0,cz+z*1.0*hz),(x*1.08*hx,y-.20*h*z,cz+z*(1.0+.42*z)*hz)]
            for i in range(n): Fp.append((2*i,2*i+1,2*i+3,2*i+2))
            Vp=np.array(Vp); T2=np.stack([Vp[:,0]/hx*.4+.5,np.tile([0,1],n+1)],1); W=np.zeros((len(Vp),len(BN))); W[:,BI['head']]=1; s.raw(Vp,Fp,Fp,T2,W,None,flat('#120f0d',128,32,.03),.4,.32,'hat')
            Vb,Tb,Fb=lathe([(0.0,.02),(.09,.015),(.12,0)],14); Vb=np.stack([Vb[:,0],Vb[:,2]*.8,Vb[:,1]],1)+np.array([0,y+.38*h,cz+hz*1.055]); W=np.zeros((len(Vb),len(BN))); W[:,BI['head']]=1; s.raw(Vb,Fb,Fb,Tb,W,None,flat('#c79a3e',32,32),.4,.28,'hat')
        # hair must not poke through the crown
        for p in s.parts:
            if p['tag']=='hair':      # and no loose tufts between brim and brow
                m_=p['V'][p['T']].mean(1); ok=~((m_[:,1]>y+.12)|((m_[:,1]>y-.42)&(m_[:,2]>cz+.45*hz)&(np.abs(m_[:,0])<.80*hx))); p['T']=p['T'][ok]; p['TT']=p['TT'][ok]
                V=p['V']; q=(V[:,1]>y-.12); r=np.hypot(V[:,0]/hx,(V[:,2]-cz)/hz); lim=.88*np.sqrt(np.clip(1-np.clip((V[:,1]-y)/(h*1.05),0,1)**2.6,0,1)); k=np.where(q&(r>lim),lim/np.maximum(r,1e-6),1); V[:,0]*=k; V[:,2]=cz+(V[:,2]-cz)*k; V[:,1]=np.minimum(V[:,1],y+h*(.84 if kind!='felt' else .52))
    def fur(s,zone,c,length=.10,layers=6,drop=.5,dens=1.6,push=.0,fine=False):   # beard and moustache as thin layers of strands
        A=s.A; e=s.J['eye.L']; mth=A[mouth_ids()].mean(0); f=[i for i,g in enumerate(G0) if g=='body' and A[F0[i]].mean(0)[1]>s.J['neck'][1]-.2 and abs(A[F0[i]].mean(0)[0])<1.2]; F=[F0[i] for i in f]; ids=sorted({v for q in F for v in q}); T,_=tris(F,F); N=normals(A,T); x,y,z=(A-mth).T; ax=np.abs(x); w=zone(ax,y,z,mth,e)
        F=[q for q in F if max(w[v] for v in q)>.02 and N[q].mean(0)[2]>-.6]
        if not F: return
        F2,V2,W2,D2,w2,N2=(subdiv if fine else keepf)(F,[A,W0]+[SHD[k] for k in SHD]+[w[:,None],N]); 
        ang=np.arctan2(V2[:,0],V2[:,2]-e[2]+1.0); U=np.stack([(ang-ang.min())/(np.ptp(ang)+1e-6),(V2[:,1]-V2[:,1].min())/(np.ptp(V2[:,1])+1e-6)],1); wpx=int(np.ptp(ang)*420); hpx=int(np.ptp(V2[:,1])*380); wpx=max(64,min(wpx,820)); hpx=max(48,min(hpx,520))
        # how much hair grows at every point of the picture, so the edges thin out hair by hair instead of ending in corners
        from scipy.interpolate import griddata
        gy,gx=np.mgrid[0:hpx,0:wpx]; Q=np.stack([U[:,0]*(wpx-1),(1-U[:,1])*(hpx-1)],1); wm=griddata(Q,w2[:,0],(gx,gy),method='linear',fill_value=0.0).astype(np.float32); wm=cv2.morphologyEx(np.nan_to_num(wm),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(71,41))) if np.ptp(ang)>1.2 else np.nan_to_num(wm); wm=cv2.GaussianBlur(wm,(0,0),5.0)
        def strands(sx,sy,k): a=cv2.GaussianBlur(rng.random((hpx+8,wpx+8)).astype(np.float32),(0,0),sigmaX=sx,sigmaY=sy)[4:-4,4:-4]; return (a-a.mean())/a.std()*k
        bend_=cv2.GaussianBlur(rng.normal(0,1,(hpx,wpx)).astype(np.float32),(0,0),9.0); bend_=bend_/bend_.std()*2.2       # strands lean this way and that
        g=strands(.75,6.0,1.0)+strands(1.6,9.0,.45)+strands(4.5,7.0,.35); g=cv2.remap(g,(gx+bend_).astype(np.float32),gy.astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT); tone=strands(.8,8.0,.5)+strands(3.0,10.0,.5)
        g=(np.argsort(np.argsort(g.ravel())).reshape(g.shape)/g.size); C0=lin(hexc(c)); C=C0*min(2.0,.50/max(C0.max(),1e-3)); layers=5; wl=np.clip(w2*1.25,0,1)**.8; fine_=strands(.55,5.0,1.0)
        for L in range(layers+1):
            base=L==0; u=0.0 if base else (L-.2)/layers; V=V2+N2*(.006 if base else length*u*wl)+np.array([0,-1.0,0])*drop*length*u*u*1.6*wl
            if base: cov=np.clip((np.clip((wm-.10)*2.6,0,1)-(1-g)*.92)/.10,0,1)        # a dense root layer, so no skin shows through the middle
            else: g2=np.roll(np.roll(g,37*L,1),23*L,0); dn=np.clip((wm-.12)*1.9,0,1)*(.78-.60*u); cov=np.clip((g2-(1-dn))/.06,0,1)*(dn>.02)
            t2=np.roll(np.roll(tone+fine_*.5,37*L,1),23*L,0); shade=(.50 if base else .62+.55*u)*np.clip(1+.34*t2,.35,1.9); a=np.dstack([srgb(np.clip(C*shade[...,None],0,1)),cov]); im=Image.fromarray((a*255).astype(np.uint8))
            keep=w2[:,0]; F3=[q for q in F2 if max(keep[v] for v in q)>.05+.10*u]; s.raw(V,F3,F3,U,W2,D2,im,dens*1.5,.66,'fur') if F3 else None
_mi=None
def mouth_ids():
    global _mi
    if _mi is None: i,d=mh.target(E_+'mouth-pursing'); n=np.linalg.norm(d,axis=1); _mi=i[n>n.max()*.45]
    return _mi
def keepf(F,arrs):
    ids=sorted({v for q in F for v in q}); r={v:i for i,v in enumerate(ids)}; B=[a[ids] for a in arrs]; return [[r[v] for v in q] for q in F],B[0],B[1],{k:B[2+i] for i,k in enumerate(SHD)},B[-2],B[-1]
def subdiv(F,arrs):          # one midpoint split, carrying every per-vertex array along
    ids=sorted({v for q in F for v in q}); r={v:i for i,v in enumerate(ids)}; B=[a[ids] for a in arrs]; E={}; F=[[r[v] for v in q] for q in F]; ex=[[] for _ in B]; n=len(ids)
    def mid(vs):
        k=tuple(sorted(vs))
        if k not in E:
            E[k]=n+len(E)
            for i,b in enumerate(B): ex[i].append(b[list(vs)].mean(0))
        return E[k]
    G=[]
    for q in F:
        c=mid(q); m=[mid((q[i],q[(i+1)%len(q)])) for i in range(len(q))]
        for i in range(len(q)): G.append((q[i],m[i],c,m[i-1]))
    B=[np.concatenate([b,np.array(e)]) for b,e in zip(B,ex)]; V,W=B[0],B[1]; D={k:B[2+i] for i,k in enumerate(SHD)}; return G,V,W,D,B[-2],B[-1]
def moustache(wd=.33,up=.0): return lambda ax,y,z,m,e: smooth(wd,wd-.10,ax)*smooth(-.02+-.12*ax*2,.05,y+up)*smooth(.30-.35*ax,.20-.35*ax,y)*smooth(-.5,.0,z)
def beard(low=-.75,side=.35,must=True):
    def f(ax,y,z,m,e):
        jaw=smooth(side+.05,side-.18,y+0*.4)*smooth(low,low+.25,y); mouth=np.hypot(ax/.36,(y+.02)/.17); a=jaw*smooth(.95,1.15,mouth)*(1-smooth(-.05,.15,y)*smooth(.60,.70,ax)*smooth(-.55,-.7,z)); cheek=1-smooth(-.55,-.1,y)*smooth(.75,.45,ax)*smooth(-.05,-.35,-np.abs(z)*0+(-.2)); lineh=smooth(.02,-.18,y-(-.10+.75*np.clip(ax-.35,0,1)*1.3)); a=a*np.maximum(lineh,smooth(.62,.72,ax)*(z<.2))*np.maximum(smooth(-.35,-.28,y),smooth(-.62,-.42,z)); a=a*smooth(-1.02,-.80,z); return np.maximum(a,moustache()(ax,y,z,m,e) if must else 0)
    return f
def pack(R,S):      # shelves
    o=sorted(range(len(R)),key=lambda i:-R[i][1]); x=y=h=0; P=[None]*len(R)
    for i in o:
        w,q=R[i]
        if w>S: return None
        if x+w>S: x=0; y+=h; h=0
        if y+q>S: return None
        P[i]=(x,y); x+=w; h=max(h,q)
    return P
def finish(s,SZ=2048,lods=True):
    SZ=getattr(s,"sz",SZ)
    A=s.A; foot=min(p['V'][p['T'].ravel()][:,1].min() for p in s.parts); info=[]
    for p in s.parts:
        V,T,VT,TT=p['V'],p['T'],p['VT'].copy(),p['TT']; W_,H_=p['img'].size; u=VT[TT.ravel()]; 
        if u.min()<-.01 or u.max()>1.01: VT=VT-np.floor(VT.min(0)) if np.ptp(u)<=1.01 else VT%1.0; u=VT[TT.ravel()]
        p['VT']=VT; lo=np.clip(u.min(0)-4/W_,0,1); hi=np.clip(u.max(0)+4/W_,0,1); a3=np.linalg.norm(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),axis=1).sum()/2; q=(VT[TT[:,1]]-VT[TT[:,0]]); r=(VT[TT[:,2]]-VT[TT[:,0]]); au=np.abs(q[:,0]*r[:,1]-q[:,1]*r[:,0]).sum()/2*W_*H_; k=math.sqrt(max(a3,1e-6)/max(au,1e-6)); info.append((lo,hi,k,W_,H_))
    # skin parts share a crop when identical source; density in pixels per decimetre
    g=560.0
    while True:
        R=[]
        for p,(lo,hi,k,W_,H_) in zip(s.parts,info): sc=min(1.7 if p['tag']=='skin' else (3.0 if p['tag'] in('fur','teeth') else 1.0),k*g*p['dens']); w=max(8,int((hi[0]-lo[0])*W_*sc)); h=max(8,int((hi[1]-lo[1])*H_*sc)); R.append((min(w,SZ)+4,min(h,SZ)+4))
        P=pack(R,SZ)
        if P: break
        g*=.97
    C=np.zeros((SZ,SZ,4),np.float32); NM=np.zeros((SZ,SZ,3),np.float32); NM[...]=(.5,.5,.8); pos=[];uv=[];nrm=[];col=[];wei=[];tri=[];D={k:[] for k in SHD}; off=0; allV=[];allT=[];vo=0
    for p in s.parts: allV+=[tuple(v) for v in p['V']]; allT+=[tuple(int(x)+vo for x in t) for t in p['T']]; vo+=len(p['V'])
    bvh=BVHTree.FromPolygons(allV,allT); dirs=rng.normal(0,1,(22,3)); dirs/=np.linalg.norm(dirs,axis=1,keepdims=True)
    for p,(lo,hi,k,W_,H_),(w,h),(x,y) in zip(s.parts,info,R,P):
        w-=4;h-=4; bx=(int(lo[0]*W_),int((1-hi[1])*H_),max(int(lo[0]*W_)+1,int(math.ceil(hi[0]*W_))),max(int((1-hi[1])*H_)+1,int(math.ceil((1-lo[1])*H_)))); a=np.asarray(p['img'].crop(bx)).astype(np.float32)/255
        if p['tag'] in('hair','brow','lash'):     # spread colour under the see-through parts, so edges stay clean
            m=(a[...,3:]>.5).astype(np.float32); s_=max(3,a.shape[0]/60); f=cv2.GaussianBlur(a[...,:3]*m,(0,0),s_); d=cv2.GaussianBlur(m[...,0],(0,0),s_)[...,None]; mean=(a[...,:3]*m).sum((0,1))/max(m.sum(),1); f=np.where(d>1e-3,f/np.maximum(d,1e-3),mean); a[...,:3]=a[...,:3]*m+f*(1-m)
        if p['tag']=='brow': a[...,3]=np.clip(a[...,3]*(2.6 if not getattr(s,'soft',0) else 1.7),0,1); bc_=np.array(hexc(s.browc)); a[...,:3]=np.clip(bc_*(.75+.6*(a[...,:3].mean(-1,keepdims=True)-a[...,:3].mean())),0,1)          # brows are thin hairs: let them count when seen small
        if p['tag']=='lash': a[...,3]=np.clip(a[...,3]*1.3,0,1)
        if p['tag']=='hair':     # no black holes in light hair
            l_=a[...,:3].max(-1,keepdims=True); mk=a[...,3]>.5; mc=np.median(a[...,:3][mk],0) if mk.any() else np.array([.3,.2,.1]); md=float(mc.max()); t_=np.clip((l_-md*.30)/(md*.45),0,1); a[...,:3]=a[...,:3]*t_+(mc*(.62+.9*np.clip(l_,0,md*.4)))*(1-t_)
        c=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA if a.shape[0]>h else cv2.INTER_CUBIC); c=c.reshape(h,w,4); im8=Image.fromarray((np.clip(c[...,:3],0,1)*255).astype(np.uint8)); nx,ny=hp_normal(im8,p['bump'])
        if p['tag']=='skin': po=cv2.GaussianBlur(rng.normal(0,1,(h,w)).astype(np.float32),(0,0),1.1); nx+=cv2.Sobel(po,-1,1,0)*.018; ny+=cv2.Sobel(po,-1,0,1)*.018; c[...,:3]*=(1+po[...,None]*.035)
        if p['nimg'] is not None: n=np.asarray(p['nimg'].resize((W_,H_)).crop(bx).resize((w,h),Image.LANCZOS)).astype(np.float32)/127.5-1; nx=np.clip(nx*.4+n[...,0],-.9,.9); ny=np.clip(ny*.4+n[...,1],-.9,.9)
        ro=np.full((h,w),p['rough'],np.float32)
        if p['tag'] not in('skin','skin2','eyes'): ro=np.where((ro>.44)&(ro<.61),.64,ro)
        x0,y0,x1,y1=max(0,x-0),max(0,y-0),min(SZ,x+w+4),min(SZ,y+h+4); C[y0:y1,x0:x1]=np.pad(c,((2,2),(2,2),(0,0)),mode='edge')[:y1-y0,:x1-x0]; NM[y0:y1,x0:x1]=np.pad(np.dstack([nx*.5+.5,ny*.5+.5,ro]),((2,2),(2,2),(0,0)),mode='edge')[:y1-y0,:x1-x0]
        key=np.unique(np.stack([p['T'].ravel(),p['TT'].ravel()],1),axis=0,return_inverse=True); K=key[0]; inv=key[1].reshape(-1); V=p['V'][K[:,0]]; U=p['VT'][K[:,1]]; px=x+2+(U[:,0]*W_-bx[0])/(bx[2]-bx[0])*w; py=y+2+((1-U[:,1])*H_-bx[1])/(bx[3]-bx[1])*h
        N=normals(p['V'],p['T'])[K[:,0]]; ao=np.ones(len(V))
        if p['tag'] in('hair','fur'):       # hair takes its light from the shape of the head, not from single cards
            c0=np.array([0,s.J['eye.L'][1]+.2,s.J['eye.L'][2]-.95]); q=V-c0; q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6); N=N*.25+q; N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-6)
        if p['tag'] not in('fur','lash','brow'):
            vk={}
            for i,vi in enumerate(K[:,0]):
                if vi in vk: ao[i]=vk[vi]; continue
                n_=N[i]; o=Vector(V[i]+n_*.03); hit=0; tot=0
                for d in dirs:
                    dt=float(d@n_); d_=d if dt>0 else -d; dt=abs(dt); tot+=dt; l,_,_,ds=bvh.ray_cast(o,Vector(d_),2.2)
                    if l is not None: hit+=dt*(1-ds/2.2)
                ao[i]=vk[vi]=1-hit/max(tot,1e-6)
            # smooth along the surface
            q=np.ones(len(p['V'])); q[list(vk)]=list(vk.values()); T=p['T']
            for _ in range(2):
                sm=np.zeros(len(q)); ct=np.zeros(len(q))
                for a_,b_ in((0,1),(1,2),(2,0)): np.add.at(sm,T[:,a_],q[T[:,b_]]); np.add.at(sm,T[:,b_],q[T[:,a_]]); np.add.at(ct,T[:,a_],1); np.add.at(ct,T[:,b_],1)
                q=np.where(ct>0,(q+sm/np.maximum(ct,1))/2,q)
            ao=q[K[:,0]]
        if p['tag']=='eyes': ao=ao*.35+.55
        if p['tag']=='hair': ao=.45+.55*ao
        w4=p['W'][K[:,0]].copy(); 
        for i in range(len(w4)): t=np.argsort(w4[i])[:-4]; w4[i][t]=0
        w4/=np.maximum(w4.sum(1,keepdims=True),1e-6)
        pos.append(V); uv.append(np.stack([px/SZ,py/SZ],1)); nrm.append(N); col.append(ao); wei.append(w4); tri.append(inv.reshape(-1,3)+off); off+=len(V)
        for k_ in SHD: D[k_].append(p['D'][k_][K[:,0]] if p['D'] else np.zeros((len(V),3)))
    pos=np.concatenate(pos); pos[:,1]-=foot; J={k:v-np.array([0,foot,0]) for k,v in s.J.items()}; export(s.name,pos*.1,np.concatenate(uv),np.concatenate(nrm),np.concatenate(col),np.concatenate(wei),np.concatenate(tri),{k:np.concatenate(v)*.1 for k,v in D.items()},{k:v*.1 for k,v in J.items()})
    Image.fromarray((np.clip(C,0,1)*255+.5).astype(np.uint8)).save(O+s.name+'.png'); Image.fromarray((np.clip(NM,0,1)*255+.5).astype(np.uint8)).save(O+s.name+'_n.png'); json.dump({'eye':float(J['eye.L'][1]*.1),'height':float(J['top'][1]*.1),'tris':int(sum(len(t) for t in tri))},open(O+s.name+'.json','w')); print({t:sum(len(p['T']) for p in s.parts if p['tag']==t) for t in {p['tag'] for p in s.parts}}); print(s.name,'tris',sum(len(t) for t in tri),'verts',len(pos),'px/dm',round(g))
def export(name,pos,uv,nrm,col,wei,tri,D,J):      # written straight as glTF: positions, bones without rotation, face shapes
    import struct
    buf=bytearray(); bv=[];ac=[]
    def add(a,ct,ty,tgt=None,mm=False):
        while len(buf)%4: buf.append(0)
        b=a.tobytes(); bv.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(b),**({'target':tgt} if tgt else {})}); buf.extend(b); d={'bufferView':len(bv)-1,'componentType':ct,'count':len(a),'type':ty}
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        ac.append(d); return len(ac)-1
    f=lambda a:np.ascontiguousarray(a,np.float32); ji=np.argsort(-wei,1)[:,:4]; jw=np.take_along_axis(wei,ji,1); jw/=jw.sum(1,keepdims=True)
    c4=np.stack([col,col,col,np.ones(len(col))],1)
    at={'POSITION':add(f(pos),5126,'VEC3',34962,True),'NORMAL':add(f(nrm),5126,'VEC3',34962),'TEXCOORD_0':add(f(uv),5126,'VEC2',34962),'COLOR_0':add((np.clip(c4,0,1)*255).astype(np.uint8),5121,'VEC4',34962),'JOINTS_0':add(ji.astype(np.uint8),5121,'VEC4',34962),'WEIGHTS_0':add(f(jw),5126,'VEC4',34962)}
    ac[at['COLOR_0']]['normalized']=True; ix=add(tri.astype(np.uint32).ravel(),5125,'SCALAR',34963); tg=[{'POSITION':add(f(d),5126,'VEC3',34962,True)} for d in D.values()]
    P=dict(BONES); nodes=[{'name':'rig','children':[1,len(BN)+1]}]
    for b in BN: nodes.append({'name':b.replace('.','_') if False else b,**({'translation':(lambda d:[d[0],-d[2],d[1]])((J[b]-J[P[b]]).tolist())} if P[b] else {'translation':J[b].tolist(),'rotation':[-math.sqrt(.5),0,0,math.sqrt(.5)]}),'children':[BN.index(c)+1 for c in BN if P[c]==b]}); 
    for n in nodes:
        if not n.get('children'): n.pop('children',None)
    ibm=np.tile(np.eye(4,dtype=np.float32),(len(BN),1,1)); 
    R=np.array([[1,0,0],[0,0,1],[0,-1,0]],np.float32)      # bone axes as Blender had them, so the old clips fit
    for i,b in enumerate(BN): M=np.eye(4); M[:3,:3]=R.T; M[:3,3]=-R.T@J[b]; ibm[i]=M.T
    im=add(np.ascontiguousarray(ibm.reshape(-1,16),np.float32),5126,'MAT4'); nodes.append({'name':'person','mesh':0,'skin':0})
    g={'asset':{'version':'2.0','generator':'firebox'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':nodes,'skins':[{'joints':list(range(1,len(BN)+1)),'inverseBindMatrices':im}],'materials':[{'name':'person'}],'meshes':[{'name':'person','primitives':[{'attributes':at,'indices':ix,'material':0,'targets':tg}],'weights':[0]*len(tg),'extras':{'targetNames':list(D)}}],'accessors':ac,'bufferViews':bv,'buffers':[{'byteLength':len(buf)}]}
    j=json.dumps(g).encode(); j+=b' '*(-len(j)%4); 
    while len(buf)%4: buf.append(0)
    open(O+name+'.glb','wb').write(b'glTF'+struct.pack('<II',2,12+8+len(j)+8+len(buf))+struct.pack('<I',len(j))+b'JSON'+j+struct.pack('<I',len(buf))+b'BIN\0'+bytes(buf))

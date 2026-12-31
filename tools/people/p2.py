# People, second generation: MakeHuman body (CC0) with photographic skins, hair cards and fitted clothes from the CC0 asset packs,
# packed into one sheet and one mesh per person. Same small skeleton as before, so every captured movement still fits.
import sys; sys.path[:0]=['/root/build/ppl']
import os,glob,math,json,re,numpy as np
import mh
from PIL import Image,ImageFilter
Image.MAX_IMAGE_PIXELS=None
PK='/root/ppl/packs/'; V0,VT0,F0,FT0,G0=mh.BASE; VT0=VT0.copy()
def bmap(b):
    s=b[-2:] if b[-2:] in('.L','.R') else ''; n=b[:-2] if s else b
    if n.startswith(('finger','metacarpal','wrist')): return 'hand'+s
    if n.startswith('lowerarm'): return 'arm2'+s
    if n.startswith('upperarm'): return 'arm1'+s
    if n.startswith(('clavicle','shoulder')): return 'clav'+s
    if n.startswith('upperleg'): return 'leg1'+s
    if n.startswith('lowerleg'): return 'leg2'+s
    if n.startswith(('foot','toe')): return 'foot'+s
    if n.startswith('pelvis') or n=='root': return 'hips'
    if n in('spine05','spine04'): return 'spine1'
    if n in('spine03','spine02'): return 'spine2'
    if n in('spine01',) or n.startswith('breast'): return 'chest'
    if n.startswith('neck'): return 'neck'
    return 'head'
BONES=[('hips',None),('spine1','hips'),('spine2','spine1'),('chest','spine2'),('neck','chest'),('head','neck')]
for s in('.L','.R'): BONES+=[('clav'+s,'chest'),('arm1'+s,'clav'+s),('arm2'+s,'arm1'+s),('hand'+s,'arm2'+s),('leg1'+s,'hips'),('leg2'+s,'leg1'+s),('foot'+s,'leg2'+s)]
BN=[b for b,_ in BONES]; BI={b:i for i,b in enumerate(BN)}
W0=np.zeros((len(V0),len(BN)))
for b,l in mh.WT.items(): a=np.array(l); W0[a[:,0].astype(int),BI[bmap(b)]]+=a[:,1]
W0/=np.maximum(W0.sum(1,keepdims=True),1e-6)
JH={'hips':'spine05____head','spine1':'spine05____head','spine2':'spine03____head','chest':'spine01____head','neck':'neck01____head','head':'head____head'}
JS={'clav':'clavicle','arm1':'upperarm01','arm2':'lowerarm01','hand':'wrist','leg1':'upperleg01','leg2':'lowerleg01','foot':'foot'}
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def lin(c): c=np.asarray(c,float); return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)
def srgb(c): c=np.clip(c,0,1); return np.where(c<.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055)
def hexc(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])
E_='expression/units/caucasian/'
SHAPES={'open':[('mouth-open',.75)],'smile':[('mouth-corner-puller',.9),('eye-left-slit',.35),('eye-right-slit',.35)],'blink':[('eye-left-closure',1),('eye-right-closure',1)],'brow':[('eyebrows-left-up',.9),('eyebrows-right-up',.9)],'round':[('mouth-pursing',.8),('mouth-protusion',.3)],
 'wide':[('mouth-retraction',.8),('mouth-part-later',.4)],'press':[('mouth-compression',.8)],'sad':[('mouth-depression',.8),('eyebrows-left-inner-up',1),('eyebrows-right-inner-up',1)],'angry':[('eyebrows-left-down',1),('eyebrows-right-down',1),('mouth-compression',.4),('nose-compression',.3)],'squint':[('eye-left-slit',.8),('eye-right-slit',.8)]}
SHD={k:sum(mh.delta(E_+q)*w for q,w in L) for k,L in SHAPES.items()}
def macro(sex,age,eth='caucasian',mu=.5,wt=.5,**k):     # age 0 young .. 1 old, mu/wt 0..1
    m={}; mus=[('minmuscle',max(0,1-2*mu)),('averagemuscle',1-abs(2*mu-1)),('maxmuscle',max(0,2*mu-1))]; wts=[('minweight',max(0,1-2*wt)),('averageweight',1-abs(2*wt-1)),('maxweight',max(0,2*wt-1))]
    for a,q in((('old',age),('young',1-age)) if age>=0 else (('child',-age),('young',1+age))):
        if q<=0: continue
        for e,ew in (eth.items() if isinstance(eth,dict) else [(eth,1)]): m['macrodetails/%s-%s-%s'%(e,sex,a)]=q*ew
        for mn,mw in mus:
            for wn,ww in wts:
                if mw*ww>0: m['macrodetails/universal-%s-%s-%s-%s'%(sex,a,mn,wn)]=q*mw*ww
    m.update({a.replace('__','/').replace('_','-'):b for a,b in k.items()}); return m
def obj(p):
    VT=[];F=[];FT=[];n=0
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t: continue
        if t[0]=='v': n+=1
        elif t[0]=='vt': VT.append([float(x) for x in t[1:3]])
        elif t[0]=='f': q=[x.split('/') for x in t[1:]]; F.append([int(x[0])-1 for x in q]); FT.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in q])
    return n,np.array(VT) if VT else np.zeros((1,2)),F,FT
def mhclo(p):
    d={'ref':[],'w':[],'off':[],'del':set()}; mode=''; 
    for l in open(p,errors='ignore'):
        t=l.split()
        if not t or t[0]=='#': continue
        if t[0] in('x_scale','y_scale','z_scale'): d[t[0]]=(int(t[1]),int(t[2]),float(t[3])); continue
        if t[0]=='obj_file': d['obj']=os.path.join(os.path.dirname(p),t[1]); continue
        if t[0]=='material': d['mat']=os.path.join(os.path.dirname(p),' '.join(t[1:])); continue
        if t[0]=='verts': mode='v'; continue
        if t[0]=='delete_verts': mode='d'; continue
        if t[0]=='weights': mode='w'; continue
        if not re.match(r'^[-\d]',t[0]): 
            if mode!='d': mode=''
            continue
        if mode=='v':
            if len(t)==1: d['ref'].append([int(t[0])]*3); d['w'].append([1,0,0]); d['off'].append([0,0,0])
            else: d['ref'].append([int(x) for x in t[:3]]); d['w'].append([float(x) for x in t[3:6]]); d['off'].append([float(x) for x in t[6:9]] if len(t)>=9 else [0,0,0])
        elif mode=='d':
            i=0
            while i<len(t):
                if i+2<len(t) and t[i+1]=='-': d['del'].update(range(int(t[i]),int(t[i+2])+1)); i+=3
                else: d['del'].add(int(t[i])); i+=1
    for k in('ref','w','off'): d[k]=np.array(d[k],int if k=='ref' else float)
    return d
def find(name):
    for q in('sys','hair01','hats01','suits01','shirts01','pants01','dress01','skirts01','shoes01'):
        L=[p for p in glob.glob(PK+q+'/*/'+name+'/*.mhclo')]
        if L: return L[0]
    raise SystemExit('no asset '+name)
def tex_of(matp):
    out={}
    if matp and os.path.exists(matp):
        for l in open(matp,errors='ignore'):
            t=l.split()
            if len(t)>1 and t[0] in('diffuseTexture','normalmapTexture'): 
                p=os.path.join(os.path.dirname(matp),' '.join(t[1:]))
                if os.path.exists(p): out[t[0]]=p
    return out
def tris(F,FT):
    A=[];B=[]
    for f,t in zip(F,FT):
        for i in range(1,len(f)-1): A.append((f[0],f[i],f[i+1])); B.append((t[0],t[i],t[i+1]))
    return np.array(A,int).reshape(-1,3),np.array(B,int).reshape(-1,3)
class P2:
    def __init__(s,name,mods,skin,**k):
        s.name=name; s.k=k; A=mh.shape(V0,mods); s.J={}; j=lambda q:mh.joint(A,q)
        for b,q in JH.items(): s.J[b]=j(q)
        for sd in('.L','.R'):
            for b,q in JS.items(): s.J[b+sd]=j(q+sd+'____head')
            s.J['tip'+sd]=j('finger3-3'+sd+'____tail'); s.J['toe'+sd]=j('toe1-2'+sd+'____tail'); s.J['eye'+sd]=j('eye'+sd+'____head')
        s.curl(A); s.A=A; s.J['top']=j('head____tail'); s.parts=[]; s.dele=set(); s.skin=skin
    def curl(s,A):
        j=lambda k:mh.joint(A,k)
        for sd,sg in(('.L',1),('.R',-1)):
            f=j('finger3-1'+sd+'____head')-j('wrist'+sd+'____head'); f/=np.linalg.norm(f); a=j('finger5-1'+sd+'____head')-j('finger2-1'+sd+'____head'); n=np.cross(f,a); n/=np.linalg.norm(n); n*=np.sign(n@np.array([-sg,-.6,0])) or 1; ax=np.cross(f,n); ax/=np.linalg.norm(ax)
            m=j('finger3-2'+sd+'____head')-j('finger3-1'+sd+'____head'); m-=n*(m@n); m/=np.linalg.norm(m)       # fingers side by side, not fanned out
            for d in(1,2,4,5):
                c=j('finger%d-1%s____head'%(d,sd)).copy(); q=j('finger%d-2%s____head'%(d,sd))-c; q-=n*(q@n); q/=np.linalg.norm(q); t=math.atan2(np.cross(q,m)@n,q@m)*(.40 if d==1 else .85); w=np.zeros(len(A))
                for k in range(1,4):
                    for i,v in mh.WT.get('finger%d-%d%s'%(d,k,sd),[]): w[int(i)]+=v
                K=np.array([[0,-n[2],n[1]],[n[2],0,-n[0]],[-n[1],n[0],0]]); R=np.eye(3)+math.sin(t)*K+(1-math.cos(t))*K@K; P=(A-c)@R.T+c; w=np.clip(w,0,1)[:,None]; A[:]=A*(1-w)+P*w
            for d in(1,2,3,4,5):
                an=[(4,8,8),(26,24,12),(30,27,13),(33,29,14),(36,30,15)][d-1]
                for k in(3,2,1):
                    c=j('finger%d-%d%s____head'%(d,k,sd)).copy(); w=np.zeros(len(A))
                    for q in range(k,4):
                        for i,v in mh.WT.get('finger%d-%d%s'%(d,q,sd),[]): w[int(i)]+=v
                    t=math.radians(an[k-1]); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); R=np.eye(3)+math.sin(t)*K+(1-math.cos(t))*K@K; P=(A-c)@R.T+c; w=np.clip(w,0,1)[:,None]; A[:]=A*(1-w)+P*w
    def raw(s,V,F,FT,VT,W,D,img,dens,rough,tag,nimg=None,bump=0.0,hide=True):
        T,TT=tris(F,FT); s.parts.append(dict(V=np.asarray(V,float),T=T,TT=TT,VT=np.asarray(VT,float),W=W,D=D,img=img,dens=dens,rough=rough,tag=tag,nimg=nimg,bump=bump)); return s.parts[-1]
    def fit(s,c):
        A=s.A; r=c['ref']; P=(A[r]*c['w'][:,:,None]).sum(1); o=c['off'].copy()
        for ax,k in enumerate(('x_scale','y_scale','z_scale')):
            if k in c: a,b,dn=c[k]; o[:,ax]*=abs(A[a,ax]-A[b,ax])/dn
        return P+o
    def wear(s,name,color=None,color2=None,white=None,plain=None,hi=6.0,dens=1.0,rough=.85,tag='cloth',keep=None,push=0.0,imgp=None,lum=1.0,bump=.5,sat=0.0,delete=True,region=None,contrast=1.0,mod=None):
        p=find(name); c=mhclo(p); n,VT,F,FT=obj(c['obj']); V=s.fit(c)
        if delete: s.dele|=c['del']
        W=(W0[c['ref']]*np.clip(c['w'],0,None)[:,:,None]).sum(1); W/=np.maximum(W.sum(1,keepdims=True),1e-6)
        if tag in('hair','hat','brow','lash','eyes','teeth','tongue'): 
            if tag not in('hair',): W[:]=0; W[:,BI['head']]=1
            else: k=smooth(s.J['neck'][1]-.4,s.J['neck'][1]+1.0,V[:,1]); W[:]=0; W[:,BI['head']]=k; W[:,BI['chest']]=1-k
        D={k:(d[c['ref']]*c['w'][:,:,None]).sum(1) for k,d in SHD.items()} if tag in('brow','lash','teeth','tongue','hair','eyes') else None
        if tag=='eyes': D=None
        if push or True:      # breathing room between layers
            T,_=tris(F,FT); N=normals(V,T); V=V+N*push
        if mod: V=mod(V)
        if keep is not None: ok=keep(V); sel=[i for i,f in enumerate(F) if ok[f].all()]; F=[F[i] for i in sel]; FT=[FT[i] for i in sel]
        t=tex_of(c.get('mat')); im=Image.open(imgp or t.get('diffuseTexture') or '/tmp/white.png').convert('RGBA'); 
        if plain: im=plain(color); VT=VT*1.0
        elif color2 is not None:      # two cloths in one picture: the coloured one and the white one
            a=np.asarray(im).astype(np.float32); mx=a[...,:3].max(-1); sa=(mx-a[...,:3].min(-1))/np.maximum(mx,1); m=smooth(.14,.26,sa)[...,None]; x=np.asarray(recolor(im,color,lum,sat,contrast)).astype(np.float32); y=np.asarray(recolor(im,color2,lum,sat,contrast*.6)).astype(np.float32); im=Image.fromarray((x*m+y*(1-m)).astype(np.uint8))
        elif white is not None:      # the bright cloth in the picture is the shirt
            a=np.asarray(im).astype(np.float32); g=a[...,:3].mean(-1); q=cvblur(smooth(150,185,g))[...,None]; x=np.asarray(recolor(im,color,lum,sat,contrast,hi)).astype(np.float32); y=a.copy(); y[...,:3]=a[...,:3].mean(-1,keepdims=True)/225*hexc(white)*255; im=Image.fromarray(np.clip(x*(1-q)+y*q,0,255).astype(np.uint8))
        elif color is not None: im=recolor(im,color,lum,sat,contrast,hi)
        nm=Image.open(t['normalmapTexture']).convert('RGB') if 'normalmapTexture' in t else None
        return s.raw(V,F,FT,VT,W,D,im,dens,rough,tag,nm,bump)
    def body(s,arms=False,neck=True,face_dens=1.0):
        # visible skin only: head, neck and hands (forearms when the sleeves are short)
        d=s.dele; A=s.A; dom=np.array(BN)[W0.argmax(1)]; ids=[i for i,g in enumerate(G0) if g=='body' and not any(v in d for v in F0[i])]
        def ok(f):
            c=A[f].mean(0); b=dom[f[0]]
            if b=='head' or b=='neck': return True
            if c[1]>s.J['neck'][1]-1.1 and abs(c[0])<1.5: return True
            if b[:4]=='hand': return True
            if b[:4]=='arm2': 
                if arms: return True
                h=s.J['hand'+b[-2:]]; e=s.J['arm2'+b[-2:]]; return np.dot(c-e,h-e)/np.dot(h-e,h-e)>.72
            if b[:4]=='arm1': return arms=='full'
            return False
        ids=[i for i in ids if ok(F0[i])]; F=[F0[i] for i in ids]; FT=[FT0[i] for i in ids]; im=skin_img(s.skin,s.k)
        hd=[(f,t) for f,t in zip(F,FT) if A[f].mean(0)[1]>s.J['neck'][1]-1.2 and abs(A[f].mean(0)[0])<2.2]; hn=[(f,t) for f,t in zip(F,FT) if not(A[f].mean(0)[1]>s.J['neck'][1]-1.2 and abs(A[f].mean(0)[0])<2.2)]
        for q in islands(hd): s.raw(A,[f for f,_ in q],[t for _,t in q],VT0,W0,SHD,im,face_dens if len(q)>900 else .35,.54,'skin' if len(q)>900 else 'skin2',None,1.0)
        for sd in('.L','.R'):
            q=[(f,t) for f,t in hn if (A[f].mean(0)[0]>0)==(sd=='.L')]
            for r in islands(q) if q else []: s.raw(A,[f for f,_ in r],[t for _,t in r],VT0,W0,None,im,.42,.56,'skin2',None,1.0)
        for g,c,ro in(('helper-upper-teeth','#d9cdb4',.30),('helper-lower-teeth','#d2c5ab',.30),('helper-tongue','#8a3f3c',.40)): 
            Q=[i for i,x in enumerate(G0) if x==g]; W=np.zeros((len(A),len(BN))); W[:,BI['head']]=1; a=np.ones((16,16,4),np.uint8)*255; a[...,:3]=(hexc(c)*255).astype(np.uint8); s.raw(A,[F0[i] for i in Q],[FT0[i] for i in Q],VT0,W,SHD,Image.fromarray(a),.1,ro,'teeth',None,0.0)
def islands(L):      # groups of faces that hang together on the texture sheet
    par={}
    def fd(x):
        while par.setdefault(x,x)!=x: par[x]=par[par[x]]; x=par[x]
        return x
    for _,t in L:
        for v in t[1:]: par[fd(v)]=fd(t[0])
    G={}
    for f,t in L: G.setdefault(fd(t[0]),[]).append((f,t))
    return list(G.values())
def normals(V,T):
    n=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); N=np.zeros_like(V)
    for i in range(3): np.add.at(N,T[:,i],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def recolor(im,c,lum=1.0,sat=0.0,contrast=1.0,hi=6.0):
    a=np.asarray(im).astype(np.float32)/255; L=lin(a[...,:3]); g=L@np.array([.3,.59,.11]); al=a[...,3]>.3; m=np.median(g[al]) if al.any() else g.mean(); k=np.clip(g/max(m,.004),0,hi)**contrast; C=lin(hexc(c))*lum; o=C*k[...,None]; o=o/(1+np.maximum(o.max(-1,keepdims=True)-.75,0)); o=o*(1-sat)+L*sat; return Image.fromarray((np.dstack([srgb(o),a[...,3]])*255+.5).astype(np.uint8))
def cvblur(m):
    import cv2; return cv2.GaussianBlur(m.astype(np.float32),(0,0),1.0)
_sk={}
def skin_img(name,k):
    p=[q for q in glob.glob(PK+'*/skins/'+name+'/*.png') if not re.search('norm|spec|bump|sss',q.lower())]; im=Image.open(p[0]).convert('RGB'); a=np.asarray(im).astype(np.float32)/255
    t=k.get('tone'); 
    if t: a=srgb(lin(a)*np.array(t))
    return Image.fromarray((np.dstack([a,np.ones(a.shape[:2])])*255+.5).astype(np.uint8))
def hp_normal(im,strength):       # fine relief from the picture itself
    a=np.asarray(im.convert('L')).astype(np.float32)/255; import cv2; a=a-cv2.GaussianBlur(a,(0,0),6); a=cv2.GaussianBlur(a,(0,0),.7); gx=np.zeros_like(a); gy=np.zeros_like(a); gx[:,1:-1]=(a[:,2:]-a[:,:-2]); gy[1:-1]=(a[2:]-a[:-2]); return np.clip(-gx*strength*4,-.6,.6),np.clip(gy*strength*4,-.6,.6)

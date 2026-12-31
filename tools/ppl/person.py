# Builds one person: shaped head and hands, period clothes, hair, baked textures, light mesh with skin weights and face shapes.
import sys; sys.path.insert(0,'/root/build/ppl')
import bpy, bmesh, mh, math, numpy as np, os
from mathutils import Vector, noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
V0,VT,F,FT,G=mh.BASE
BODY=[f for f,g in zip(F,G) if g=='body']; TI=[f for f,g in zip(F,G) if g=='helper-tights']; SK=[f for f,g in zip(F,G) if g=='helper-skirt']; EY=[f for f,g in zip(F,G) if g in('helper-l-eye','helper-r-eye')]; TE=[f for f,g in zip(F,G) if g=='helper-upper-teeth']
# ---- small skeleton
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
for b,l in mh.WT.items():
    a=np.array(l); W0[a[:,0].astype(int),BI[bmap(b)]]+=a[:,1]
W0/=np.maximum(W0.sum(1,keepdims=True),1e-6)
JH={'hips':'spine05____head','spine1':'spine05____head','spine2':'spine03____head','chest':'spine01____head','neck':'neck01____head','head':'head____head'}
JS={'clav':'clavicle','arm1':'upperarm01','arm2':'lowerarm01','hand':'wrist','leg1':'upperleg01','leg2':'lowerleg01','foot':'foot'}
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def nz(P,s,seed=0): return np.array([noise.noise(Vector((p[0]*s[0]+seed,p[1]*s[1]+seed*1.7,p[2]*s[2]))) for p in P])
def mk(name,V,F):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in V],[],[list(f) for f in F]); m.update(); o=bpy.data.objects.new(name,m); bpy.context.collection.objects.link(o); return o
def sub(V,F):      # keep only used vertices
    ids=sorted({v for f in F for v in f}); r={v:i for i,v in enumerate(ids)}; return V[ids],[[r[v] for v in f] for f in F],np.array(ids)
def act(o): 
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
def mod(o,t,**k):
    m=o.modifiers.new('m',t); [setattr(m,a,b) for a,b in k.items()]; act(o); bpy.ops.object.modifier_apply(modifier=m.name)
def cap(o):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.holes_fill(b,edges=[e for e in b.edges if e.is_boundary],sides=0); bmesh.ops.triangulate(b,faces=[f for f in b.faces if len(f.verts)>4])
    left=set(e for e in b.edges if e.is_boundary)
    while left:      # awkward openings: close them with a fan
        st=[left.pop()]; comp=[]
        while st:
            e=st.pop(); comp.append(e)
            for v in e.verts:
                for q in v.link_edges:
                    if q in left: left.discard(q); st.append(q)
        vs={v for e in comp for v in e.verts}; c=b.verts.new(sum((v.co for v in vs),Vector())/len(vs))
        for e in comp:
            try: b.faces.new((e.verts[0],e.verts[1],c))
            except ValueError: pass
    b.normal_update(); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free()
def join(L):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in L]; bpy.context.view_layer.objects.active=L[0]; bpy.ops.object.join(); return L[0]
def get(o): n=len(o.data.vertices); a=np.empty(n*3); o.data.vertices.foreach_get('co',a); return a.reshape(-1,3)
def nor(o): n=len(o.data.vertices); a=np.empty(n*3); o.data.vertices.foreach_get('normal',a); return a.reshape(-1,3)
def put(o,P): o.data.vertices.foreach_set('co',np.asarray(P).ravel()); o.data.update()
def col(o,C):      # rgb + roughness, linear
    a=o.data.color_attributes.new('c','FLOAT_COLOR','POINT') if 'c' not in o.data.color_attributes else o.data.color_attributes['c']; C=np.asarray(C,float); 
    if C.ndim==1: C=np.tile(C,(len(o.data.vertices),1))
    a.data.foreach_set('color',C.ravel())
def ellipse(c,r,n=24,m=16):
    V=[];Q=[]
    for j in range(m+1):
        for i in range(n): a=2*math.pi*i/n; b=math.pi*j/m; V.append((c[0]+r[0]*math.cos(a)*math.sin(b),c[1]+r[1]*math.sin(a)*math.sin(b),c[2]+r[2]*math.cos(b)))
    for j in range(m):
        for i in range(n): Q.append((j*n+i,(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n))
    return np.array(V),Q
def lathe(prof,c,n=40,sq=(1,1),tilt=0.0):   # prof: (r,z) up; squash x,y
    V=[];Q=[]; ct,st=math.cos(tilt),math.sin(tilt)
    for r,z in prof:
        for i in range(n): a=2*math.pi*i/n; x=r*math.cos(a)*sq[0]; y=r*math.sin(a)*sq[1]; V.append((c[0]+x,c[1]+y*ct-z*st,c[2]+z*ct+y*st))
    for j in range(len(prof)-1):
        for i in range(n): Q.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    return np.array(V),Q
def tube(P,R,n=10,sq=1.0):
    V=[];Q=[]; P=[Vector(p) for p in P]
    for i,p in enumerate(P):
        t=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); u=t.cross(Vector((0,1,0))); u=u.normalized() if u.length>1e-3 else Vector((1,0,0)); w=t.cross(u)
        for k in range(n): a=2*math.pi*k/n; V.append(p+u*math.cos(a)*R[i]*sq+w*math.sin(a)*R[i])
    for i in range(len(P)-1):
        for k in range(n): Q.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    Q.append(tuple(range(n))[::-1]); Q.append(tuple(range((len(P)-1)*n,len(P)*n))); return np.array([tuple(v) for v in V]),Q
def lin(h): h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return np.array([(x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4) for x in c])

class Person:
    def __init__(s,name,mods,**k):
        s.k=k; s.name=name; bpy.ops.wm.read_factory_settings(use_empty=True)
        A=mh.shape(V0,mods); s.V=mh.conv(A); s.J={b:mh.conv(mh.joint(A,q)) for b,q in JH.items()}
        for sd in('.L','.R'):
            for b,q in JS.items(): s.J[b+sd]=mh.conv(mh.joint(A,q+sd+'____head'))
            s.J['tip'+sd]=mh.conv(mh.joint(A,'finger3-3'+sd+'____tail')); s.J['toe'+sd]=mh.conv(mh.joint(A,'toe1-2'+sd+'____tail')); s.J['eye'+sd]=mh.conv(mh.joint(A,'eye'+sd+'____head'))
        s.curl(A); s.V=mh.conv(A); s.J['top']=mh.conv(mh.joint(A,'head____tail')); g=s.V[:13380,2].min()-.022; s.V[:,2]-=g
        for q in s.J: s.J[q]=s.J[q]-np.array([0,0,g])
        s.hi=[]; s.lo=[]; s.tag={}; s.H=s.J['top'][2]; b=mk('nb',s.V,BODY); s.N=nor(b)[:len(s.V)]; bpy.data.objects.remove(b); t=mk('nt',s.V,TI+SK); n2=nor(t); s.N2=n2; bpy.data.objects.remove(t)
        s.shapes={n:sum(mh.delta('expression/units/caucasian/'+q)*w for q,w in L)[:, [0,2,1]]*np.array([.1,-.1,.1]) for n,L in {'open':[('mouth-open',.8)],'smile':[('mouth-corner-puller',.8)],'blink':[('eye-left-closure',1),('eye-right-closure',1)],'brow':[('eyebrows-left-up',.8),('eyebrows-right-up',.8)],'round':[('mouth-pursing',.9)]}.items()}
        # nearest-body lookup for weights
        s.kd=KDTree(len(s.V)); [s.kd.insert(Vector(p),i) for i,p in enumerate(s.V) if W0[i].sum()>.5 and i<13380 or 15328<=i<18002]; s.kd.balance()
    def curl(s,A):      # relaxed hands instead of stiff flat ones
        j=lambda k:mh.joint(A,k)
        for sd,sg in(('.L',1),('.R',-1)):
            f=j('finger3-1'+sd+'____head')-j('wrist'+sd+'____head'); f/=np.linalg.norm(f); a=j('finger5-1'+sd+'____head')-j('finger2-1'+sd+'____head'); n=np.cross(f,a); n/=np.linalg.norm(n); n*=np.sign(n@np.array([-sg,-.6,0])) or 1; ax=np.cross(f,n); ax/=np.linalg.norm(ax)
            rot=lambda c,ax_,t,w: (lambda K:(A[:]).__setitem__(slice(None),A*(1-w)+((A-c)@(np.eye(3)+math.sin(t)*K+(1-math.cos(t))*K@K).T+c)*w))(np.array([[0,-ax_[2],ax_[1]],[ax_[2],0,-ax_[0]],[-ax_[1],ax_[0],0]]))
            m=j('finger3-2'+sd+'____head')-j('finger3-1'+sd+'____head'); m-=n*(m@n); m/=np.linalg.norm(m)       # fingers lie side by side, not fanned out
            for d in(1,2,4,5):
                c=j('finger%d-1%s____head'%(d,sd)).copy(); q=j('finger%d-2%s____head'%(d,sd))-c; q-=n*(q@n); q/=np.linalg.norm(q); an_=math.atan2(np.cross(q,m)@n,q@m); w=np.zeros(len(A))
                for k in range(1,4):
                    for i,v in mh.WT.get('finger%d-%d%s'%(d,k,sd),[]): w[int(i)]+=v
                rot(c,n,an_*(.45 if d==1 else .80),np.clip(w,0,1)[:,None])
            for d in(1,2,3,4,5):
                an=[(8,10,8),(16,24,14),(20,28,16),(23,30,18),(25,32,20)][d-1]
                for k in(3,2,1):
                    c=j('finger%d-%d%s____head'%(d,k,sd)).copy(); w=np.zeros(len(A))
                    for q in range(k,4):
                        for i,v in mh.WT.get('finger%d-%d%s'%(d,q,sd),[]): w[int(i)]+=v
                    t=math.radians(an[k-1]); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); R=np.eye(3)+math.sin(t)*K+(1-math.cos(t))*K@K; P=(A-c)@R.T+c; w=np.clip(w,0,1)[:,None]; A[:]=A*(1-w)+P*w
    # ---- skin parts
    def skin(s,tone,cheek=.5,stubble=0.0,hair='#6b5a48',brow=1.0,age=.5,keep_arm=False,lips=.5):
        zn=s.J['neck'][2]; c=np.array([s.V[f].mean(0) for f in BODY]); ax=np.abs(c[:,0]); xw=abs(s.J['hand.L'][0]); xe=abs(s.J['arm2.L'][0])
        head=(c[:,2]>zn-.055)&(ax<.115)|(c[:,2]>zn+.02)&(ax<.2); arm=(ax>(xe-.05 if keep_arm else xw-.035))&(c[:,2]>s.J['hips'][2]-.3)
        for nm,sel,tris in(('headm',head,4400),('hands',arm,1700 if keep_arm else 1300)):
            P,Q,ids=sub(s.V,[f for f,k in zip(BODY,sel) if k]); o=mk(nm,P,Q); mod(o,'SUBSURF',levels=1 if nm=='hands' else 2,render_levels=1); p=get(o); n=nor(o)
            # skin colour painted by place on the body
            t=lin(tone); C=np.tile(t,(len(p),1)); f=nz(p,(38,38,38),3)*.07+nz(p,(130,130,130),5)*.06; C*=(1+f)[:,None]; red=np.array([1.12,.80,.74]); R=np.full(len(p),.52); e=s.J['eye.L']; ey=e[1]
            if nm=='headm':
                x,y,z=p[:,0]/1,p[:,1],p[:,2]-e[2]; ax_=np.abs(x); front=smooth(.02,.6,-n[:,1])
                L=s.V[mh_ids('mouth')]; mc=L.mean(0); mx=ax_; mz=p[:,2]-mc[2]
                rk=np.exp(-((ax_-.042)/.022)**2-((z+.040)/.020)**2)*cheek+np.exp(-(ax_/.016)**2-((z+.040)/.018)**2)*front*cheek*.9+smooth(.068,.078,ax_)*.45
                C*=(1+(red-1)*np.clip(rk,0,1.2)[:,None])
                sock=np.exp(-((ax_-e[0])/.021)**2-((z+.006)/.014)**2)*(.28+.25*age); C*=(1-sock[:,None]*np.array([.75,.95,.9]))
                if stubble>0:
                    zone=smooth(-.034,-.052,z)*smooth(-.135,-.10,z)*smooth(.02,-.02,y+.045)*(1-smooth(.0,.012,.026-np.hypot(mx*.9,mz*2.0))); zone=np.maximum(zone,smooth(.05,.075,ax_)*smooth(.015,-.03,z)*smooth(-.02,-.05,y)*.6); nn=nz(p,(420,420,420),9); C=C*(1-(zone*stubble*(.42+.35*nn))[:,None])+lin(hair)*(zone*stubble*.16)[:,None]
                # lips from the geometry around the mouth line
                lw=.027; lipu=np.exp(-((mz-.0052)/.0042)**4)*(1-smooth(lw*.85,lw,mx*(1+18*np.abs(mz)))); lipl=np.exp(-((mz+.0065)/.0052)**4)*(1-smooth(lw*.72,lw*.92,mx)); lip=np.clip(np.maximum(lipu,lipl),0,1)*smooth(.1,.5,-n[:,1]); C=C*(1-lip[:,None]*lips)+(t*np.array([.72,.36,.33]))*(lip*lips*1.0)[:,None]; R-=lip*.12
                ins=(p[:,1]>mc[1]+.016)&(np.abs(mz)<.018)&(mx<.030)&(y<e[1]+.045)&(np.abs(mz)<.02); C[ins]=np.array([.10,.02,.02])
                # brows: hairs along an arc
                bz=z-(.0215+.004*np.sin(np.clip((ax_-.012)/.045,0,1)*math.pi)-.10*np.clip(ax_-.045,0,1)); hs=nz(np.stack([p[:,0]*1.0+p[:,2]*.6,p[:,2]*2.2,p[:,1]],1),(330,330,60),2); br=np.exp(-(bz/(.0048*(1.15-.5*smooth(.02,.058,ax_))))**4)*smooth(.009,.017,ax_)*(1-smooth(.050,.060,ax_))*front; br=np.clip(br*(.62+.9*hs)*brow,0,1); C=C*(1-br[:,None])+lin(hair)*.7*br[:,None]; p+=n*(br*.0016)[:,None]
                li=np.exp(-((np.hypot((ax_-e[0])*1.0,(z+.001)*2.3)-.0165)/.0022)**2)*smooth(.1,.4,-n[:,1])*(.55 if z is not None else 0); C*=(1-li*.65)[:,None]
                if age>.3: cr=np.clip(np.sin((z-.045)*560+nz(p,(12,1,12),4)*1.5),0,1)**4*smooth(.030,.042,z)*(1-smooth(.062,.075,z))*(1-smooth(.03,.055,ax_))*age; p-=n*(cr*.0012)[:,None]; C*=(1-cr*.12)[:,None]
                put(o,p)
            else:
                kn=nz(p,(90,90,90),8); C*=(1+kn*.10)[:,None]; C*=np.array([1.02,.93,.90])
            col(o,np.c_[np.clip(C,0,1),R]); lo=mk(nm+'_lo',P,Q); s._lowface(lo,tris,nm=='headm'); s.hi.append(o); s.tag[o.name]=nm; s.lo.append((lo,'skin',nm)); s.base_ids=ids
        P,Q,_=sub(s.V,EY); o=mk('eyes',P,Q); mod(o,'SUBSURF',levels=2,render_levels=2); p=get(o); L=[]; ic=lin(s.k.get('iris','#5b7a8c'))
        for sd in('.L','.R'): L.append(s.J['eye'+sd])
        c=np.where(p[:,:1]>0,L[0][None],L[1][None]); d=p-c; d/=np.linalg.norm(d,axis=1,keepdims=True); a=np.hypot(d[:,0],d[:,2]); an=np.arctan2(d[:,2],d[:,0]); C=np.tile(np.array([.56,.51,.47]),(len(p),1)); C*=(1-.35*smooth(.45,.9,a))[:,None]; ir=1-smooth(.44,.50,a); st=.75+.45*np.sin(an*23)*np.sin(an*7+1); C=C*(1-ir[:,None])+ic*(st*(1-.55*smooth(.34,.46,a)))[:,None]*ir[:,None]; pu=1-smooth(.17,.21,a); C*=(1-pu)[:,None]; C[d[:,1]>.2]=.3
        col(o,np.c_[C,np.full(len(p),.12)]); lo=mk('eyes_lo',P,Q); s.hi.append(o); s.tag[o.name]='eyes'; s.lo.append((lo,'head','eyes'))
        P,Q,_=sub(s.V,TE); o=mk('teeth',P,Q); col(o,[.52,.47,.38,.35]); lo=mk('teeth_lo',P,Q); s.hi.append(o); s.tag[o.name]='teeth'; s.lo.append((lo,'head','teeth'))
    def _lowface(s,o,tris,face):
        g=o.vertex_groups.new(name='k'); p=get(o); e=s.J['eye.L']
        for i,v in enumerate(p):
            w=1.0
            if face:
                f=v[1]<e[1]+.03; w=.25; 
                if f and abs(v[2]-e[2])<.02 and abs(abs(v[0])-e[0])<.024: w=1.0
                elif f and abs(v[0])<.032 and -.09<v[2]-e[2]<-.045: w=1.0
                elif f: w=.62
            g.add([i],w,'REPLACE')
        n=sum(len(q.vertices)-2 for q in o.data.polygons); mod(o,'DECIMATE',ratio=min(1,tris/n),vertex_group='k',use_collapse_triangulate=True)
    # ---- clothes from the fitted helper surface
    def cloth(s,legs=False,arms=True,tor=.02,arm_r=(.062,.050),leg_r=(.088,.082),hem=None,skirt=None,bot=None,sleeve=1.0,voxel=.0065,top=None,flare=0.0,drop=0.0,ztop=None):
        A=s.V.copy(); w=W0; dom=np.array(BN)[w.argmax(1)]; L=[]; N=np.zeros_like(A); nb=mk('x',A,TI+SK); N=nor(nb); bpy.data.objects.remove(nb)
        T=A+N*tor; larm=np.isin(dom,['arm1.L','arm1.R','arm2.L','arm2.R','hand.L','hand.R']); lleg=np.isin(dom,['leg1.L','leg1.R','leg2.L','leg2.R','foot.L','foot.R'])
        def rad(ids,pts,R0,R1,g):
            for i in ids:
                p=A[i]; best=None; acc=0; tot=sum(np.linalg.norm(pts[k+1]-pts[k]) for k in range(len(pts)-1))
                for k in range(len(pts)-1):
                    d=pts[k+1]-pts[k]; l=np.linalg.norm(d); u=np.clip(np.dot(p-pts[k],d)/l/l,0,1); q=pts[k]+d*u; r=np.linalg.norm(p-q)
                    if best is None or r<best[0]: best=(r,q,(acc+u*l)/tot)
                    acc+=l
                r,q,u=best; R=R0+(R1-R0)*u; v=(p-q)/max(r,1e-5); T[i]=q+v*max(r+g,R*(.94+.06*v[1]**2))
        for sd in('.L','.R'):
            if arms: rad([i for i in range(15328,18002) if dom[i] in('arm1'+sd,'arm2'+sd,'hand'+sd)],[s.J['arm1'+sd],s.J['arm2'+sd],s.J['hand'+sd]],arm_r[0],arm_r[1],.009)
            if legs: rad([i for i in range(15328,18002) if dom[i] in('leg1'+sd,'leg2'+sd,'foot'+sd)],[s.J['leg1'+sd],s.J['leg2'+sd],s.J['foot'+sd]],leg_r[0],leg_r[1],.010)
        def keep(f):
            c=A[f].mean(0); d=dom[f[0]]
            if ztop and c[2]>ztop: return False
            if d[:4] in('arm1','arm2','hand'): 
                if not arms: return False
                e=s.J['arm1'+d[-2:]]; h=s.J['hand'+d[-2:]]; return np.dot(c-e,h-e)/np.dot(h-e,h-e)<sleeve
            if d[:4] in('leg1','leg2','foot'): return legs and c[2]>(hem or .06) or (not legs and c[2]>s.J['hips'][2]-.12)
            if legs and not arms and top: return c[2]<top
            return bot is None or c[2]>bot
        if arms or top or not legs or True:
            P,Q,_=sub(T,[f for f in TI if keep(f)]); o=mk('t',P,Q); cap(o); L.append(o)
        if skirt is not None:
            B=A+N*(tor+.004); z0=s.J['hips'][2]+.02; k=np.clip((z0-B[:,2])/max(z0-skirt,.01),0,1.0); B[:,0]*=1+flare*k; B[:,1]=.015+(B[:,1]-.015)*(1+flare*k); B[18002:18722,2]-=drop*np.clip((z0-B[18002:18722,2])/.8,0,1); P,Q,_=sub(B,[f for f in SK if B[f][:,2].mean()>skirt]); o=mk('s',P,Q); cap(o); L.append(o)
        o=join(L) if len(L)>1 else L[0]; mod(o,'REMESH',mode='VOXEL',voxel_size=voxel); mod(o,'CORRECTIVE_SMOOTH',factor=.5,iterations=0) if False else None; mod(o,'SMOOTH',factor=.5,iterations=7); bpy.context.view_layer.update(); return o
    def folds(s,o,amt=.004,seed=1):
        p=get(o); n=nor(o); d=nz(p,(9,9,5),seed)*.9+nz(p,(24,24,12),seed+4)*.45
        for j,ax in(('arm2.L','arm1.L'),('arm2.R','arm1.R'),('leg2.L','leg1.L'),('leg2.R','leg1.R')):
            c=s.J[j]; u=c-s.J[ax]; u/=np.linalg.norm(u); q=(p-c)@u; r=np.linalg.norm(p-c-q[:,None]*u,axis=1); d+=np.exp(-(q/.055)**2)*(r<.13)*np.sin(q*95+nz(p,(11,11,11),seed+7)*5)*.55
        put(o,p+n*(d*amt)[:,None]); return o
    def add(s,o,C,tris,bone=None,tag=''):
        col(o,C) if C is not None else None
        lo=o.copy(); lo.data=o.data.copy(); bpy.context.collection.objects.link(lo); n=sum(len(q.vertices)-2 for q in lo.data.polygons); 
        if n>tris: mod(lo,'DECIMATE',ratio=tris/n,use_collapse_triangulate=True)
        s.hi.append(o); s.tag[o.name]=tag; s.lo.append((lo,bone,tag)); return o
    def detail(s,o,C,tag='top'): col(o,C); s.hi.append(o); s.tag[o.name]=tag      # shows only in the baked picture
_mi={}
def mh_ids(k):
    if k not in _mi: i,_=mh.target('expression/units/caucasian/mouth-pursing'); d=np.linalg.norm(mh.target('expression/units/caucasian/mouth-pursing')[1],axis=1); _mi[k]=i[d>d.max()*.45]
    return _mi[k]

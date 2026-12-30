# CMU motion capture (free to use) put onto our small skeleton. Every bone rests with no rotation, so one set of clips fits everybody.
import numpy as np, math
from person import BONES,BN
C=np.array([[1,0,0],[0,0,-1],[0,1,0]],float)     # y-up, facing +Z  ->  z-up, facing -Y
D='/root/ppl/cmu-mocap/data/'
def bvh(f):
    J=[];st=[];L=open(D+f+'.bvh').read().split('\n'); i=0
    while 'MOTION' not in L[i]:
        t=L[i].split()
        if t and t[0] in('ROOT','JOINT'): J.append({'n':t[1],'p':st[-1] if st else -1}); st.append(len(J)-1)
        elif t and t[0]=='End': st.append(-2)
        elif t and t[0]=='OFFSET' and st[-1]>=0: J[st[-1]]['o']=np.array([float(x) for x in t[1:]])
        elif t and t[0]=='CHANNELS': J[st[-1]]['c']=t[2:]
        elif t and t[0]=='}': st.pop()
        i+=1
    ft=float(L[i+2].split()[-1]); M=np.array([[float(x) for x in l.split()] for l in L[i+3:] if l.strip()]); return J,ft,M
def rx(a,k):
    c,s=np.cos(a),np.sin(a); o=np.zeros_like(a); e=np.ones_like(a); m={'X':[[e,o,o],[o,c,-s],[o,s,c]],'Y':[[c,o,s],[o,e,o],[-s,o,c]],'Z':[[c,-s,o],[s,c,o],[o,o,e]]}[k]; return np.moveaxis(np.array(m),-1,0)
def world(f,fps=20):
    J,ft,M=bvh(f); st=max(1,round(1/ft/fps)); M=M[1::st]; k=0; R=[]; P=[]
    for j in J:
        r=np.tile(np.eye(3),(len(M),1,1)); off=np.tile(j['o'],(len(M),1))
        for c in j['c']:
            v=M[:,k]; k+=1
            if 'position' in c: off[:,'XYZ'.index(c[0])]+=v
            else: r=r@rx(np.radians(v),c[0])
        if j['p']<0: R.append(r); P.append(off)
        else: R.append(R[j['p']]@r); P.append(P[j['p']]+np.einsum('nij,nj->ni',R[j['p']],off))
    n={j['n']:i for i,j in enumerate(J)}; rest={}; 
    for i,j in enumerate(J): rest[j['n']]=j['o']+(rest[J[j['p']]['n']] if j['p']>=0 else 0)
    return {a:C@R[i]@C.T for a,i in n.items()},{a:P[i]@C.T for a,i in n.items()},{a:C@v for a,v in rest.items()},1/(ft*st)
def arc(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
SRC={'hips':('Hips',None),'spine1':('LowerBack',None),'spine2':('Spine',None),'chest':('Spine1',None),'neck':('Neck1',None),'head':('Head',None)}
for s,q in(('.L','Left'),('.R','Right')): SRC.update({'clav'+s:(q+'Shoulder',None),'arm1'+s:(q+'Arm',(q+'Arm',q+'ForeArm','arm1'+s,'arm2'+s)),'arm2'+s:(q+'ForeArm',(q+'ForeArm',q+'Hand','arm2'+s,'hand'+s)),'hand'+s:(q+'Hand',(q+'Hand',q+'HandIndex1','hand'+s,'tip'+s)),'leg1'+s:(q+'UpLeg',(q+'UpLeg',q+'Leg','leg1'+s,'leg2'+s)),'leg2'+s:(q+'Leg',(q+'Leg',q+'Foot','leg2'+s,'foot'+s)),'foot'+s:(q+'Foot',(q+'Foot',q+'ToeBase','foot'+s,'toe'+s))})
def quat(R):
    from mathutils import Matrix; q=[Matrix(r.tolist()).to_quaternion() for r in R]
    for i in range(1,len(q)):
        if q[i].dot(q[i-1])<0: q[i].negate()
    return q
def clip(f,J,t0=0,t1=None,loop=True,face=True,walk=False,calm=None,win=None,fade=10):
    R,P,rest,fps=world(f); n=len(P['Hips']); a=int(t0*fps); b=int((t1 or 1e9)*fps); b=min(b,n-1)
    A={}
    for k,(sr,al) in SRC.items(): A[k]=np.eye(3) if al is None else arc(J[al[3]]-J[al[2]],rest[al[1]]-rest[al[0]])
    W={k:R[sr]@A[k] for k,(sr,al) in SRC.items()}; H=P['Hips'].copy()
    if win:      # the quietest stretch: feet planted, head up; for talking also the one with the most hand movement
        ln=int(win[0]*fps); sp=lambda q:np.r_[0,np.linalg.norm(np.diff(P[q],axis=0),axis=1)]; ft=sp('LeftFoot')+sp('RightFoot')+sp('Hips')*.5; hd=np.abs((R['Head']@np.array([0,-1,0]))[:,2]); hn=sp('LeftHand')+sp('RightHand'); cs=lambda x:np.r_[0,np.cumsum(x)]; F,Hh,Hn=cs(ft),cs(hd),cs(hn); best=min(range(fade,n-ln-int(4*fps)),key=lambda i:(F[i+ln]-F[i])*1.0+(Hh[i+ln]-Hh[i])*.25-win[1]*(Hn[i+ln]-Hn[i])*.10); a=best; b=min(n-1,best+ln+int(3*fps)); print(f,'window',a/fps)
    if walk:       # one full cycle: find when the left foot repeats itself
        q=(P['LeftFoot']-P['Hips']); v=(P['Hips'][-1]-P['Hips'][0]); v/=np.linalg.norm(v); s=q@v; mid=n//4; best=(9e9,0)
        for per in range(int(.8*fps),int(1.6*fps)):
            e=np.mean((s[mid:mid+per//2]-s[mid+per:mid+per+per//2])**2) if mid+per+per//2<n else 9e9; best=min(best,(e,per))
        a=mid; b=mid+best[1]; fade=5; speed=np.linalg.norm((H[b]-H[a])[:2])/((b-a)/fps)
    elif loop:     # end where the pose is most like the start
        cand=range(max(a+int(3*fps),b-int(4*fps)),b); e=[sum(np.abs(W[k][i]-W[k][a]).sum() for k in W)+np.abs(H[i]-H[a]).sum()*.3 for i in cand]; b=list(cand)[int(np.argmin(e))]
    idx=np.arange(a,b); m=np.mean([W['hips'][i]@np.array([0,-1,0]) for i in idx],0); yaw=math.atan2(m[0],-m[1]) if face else 0; Y=np.array([[math.cos(-yaw),-math.sin(-yaw),0],[math.sin(-yaw),math.cos(-yaw),0],[0,0,1]])
    leg=np.linalg.norm(rest['LeftUpLeg']-rest['LeftLeg'])+np.linalg.norm(rest['LeftLeg']-rest['LeftFoot']); mine=np.linalg.norm(J['leg1.L']-J['leg2.L'])+np.linalg.norm(J['leg2.L']-J['foot.L']); sc=mine/leg
    h=(Y@H[idx].T).T*sc
    if walk: u=np.linspace(0,1,len(idx))[:,None]; d=(Y@(H[b]-H[a]))*sc; h[:,:2]-=u*d[:2]; print('walk speed',speed*sc,'cycle',len(idx)/fps)
    h[:,:2]-=h[:,:2].mean(0); fz=np.minimum(P['LeftFoot'][idx][:,2],P['RightFoot'][idx][:,2]); ground=np.percentile(fz,5)*sc; h[:,2]+=J['foot.L'][2]-ground+.0; off=h-J['hips']      # hips keyed as an offset
    out={}
    par=dict(BONES); G={k:np.einsum('ij,njk->nik',Y,W[k][idx]) for k in W}
    from mathutils import Quaternion
    L={}
    for k in BN: L[k]=quat(G[k] if par[k] is None else np.einsum('nji,njk->nik',G[par[k]],G[k]))
    if loop or walk:
        m=len(idx)
        for k in BN:
            pre=quat((np.einsum('ij,njk->nik',Y,W[k][a-fade:a]) if par[k] is None else np.einsum('nji,njk->nik',np.einsum('ij,njk->nik',Y,W[par[k]][a-fade:a]),np.einsum('ij,njk->nik',Y,W[k][a-fade:a])))) if a>=fade else None
            if pre is not None:
                for i in range(fade): L[k][m-fade+i]=L[k][m-fade+i].slerp(pre[i],(i+1)/(fade+1)) if L[k][m-fade+i].dot(pre[i])>=0 else L[k][m-fade+i].slerp(-pre[i],(i+1)/(fade+1))
        d=off[0]-off[-1]; u=np.linspace(0,1,fade)[:,None]; off[-fade:]+=u*d*.9
    if calm:     # trunk, neck and head settle toward an upright stance; hands and arms keep the captured life
        for k in('hips','spine1','spine2','chest','neck','head'):
            m=L[k][0].copy()
            for q in L[k][1:]:
                m=m.slerp(q if m.dot(q)>=0 else -q,.02)
            t=Quaternion() if k!='hips' else Quaternion((1,0,0,0)); base=m.slerp(t if m.dot(t)>=0 else -t,.8); d=base@m.inverted()
            for i,q in enumerate(L[k]): v=m.slerp(q if m.dot(q)>=0 else -q,calm+.15); L[k][i]=d@v
            for i in range(1,len(L[k])):
                if L[k][i].dot(L[k][i-1])<0: L[k][i].negate()
        off[:,:2]*=calm; off[:,2]=off[:,2].mean()+(off[:,2]-off[:,2].mean())*calm
    return L,off,fps

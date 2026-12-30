from person import *
def ray(o,x,z,y=-1.0,d=(0,1,0)):
    h,l,n,_=o.ray_cast(Vector((x,y,z)),Vector(d)); return (np.array(l),np.array(n)) if h else (None,None)
class W:
    def __init__(w,s): 
        w.s=s; z=s.J['neck'][2]; w.zn=z; b=s.V[:13380]; e=s.J['eye.L']; m=b[(np.abs(b[:,2]-(e[2]+.065))<.012)]; w.hx=np.abs(m[:,0]).max(); w.hy0=m[:,1].min(); w.hy1=m[:,1].max(); w.hc=(w.hy0+w.hy1)/2; w.hr=(w.hy1-w.hy0)/2; w.ez=e[2]; w.crown=b[:,2].max()
        m=b[(np.abs(b[:,2]-(z+.035))<.012)&(np.abs(b[:,0])<.1)]; w.nx=np.abs(m[:,0]).max(); w.ny0=m[:,1].min(); w.ny1=m[:,1].max()
    def shoes(w,c='#1c1512',boot=False):
        s=w.s; L=[]
        P=s.V+s.N_all()*.010; f=[q for q in BODY if s.V[q][:,2].max()<(.30 if boot else .15)]; P,Q,_=sub(P,f); o=mk('sh',P,Q); cap(o); L.append(o)
        for sd in('.L','.R'):
            a=s.J['foot'+sd]; b=s.J['toe'+sd]; d=(b-a)[:2]; d/=np.linalg.norm(d); V=[];n=26
            for z in(-.0,.024):
                for i in range(n): t=2*math.pi*i/n; u=math.cos(t); v=math.sin(t); wd=.040+.010*max(0,u); q=a[:2]+d*(.075+u*.150)+np.array([-d[1],d[0]])*v*wd; V.append((q[0],q[1],z))
            Q=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))]; L.append(mk('so',np.array(V),Q))
        o=join(L); mod(o,'REMESH',mode='VOXEL',voxel_size=.004); mod(o,'SMOOTH',factor=.5,iterations=4); p=get(o); p[:,2]=np.maximum(p[:,2],0); put(o,p); C=np.tile(np.r_[lin(c),.42],(len(p),1)); C[p[:,2]<.022,:3]*=.45; g=nz(p,(60,60,60),2); C[:,:3]*=(1+g*.35)[:,None]; du=smooth(.10,.0,p[:,2])*.35; C[:,:3]=C[:,:3]*(1-du[:,None])+lin('#6e5b45')*du[:,None]*.5; s.add(o,C,700,None,'shoes')
    def armmask(w,p,lo=.10,wd=.03):      # 1 on the sleeves, 0 on the body
        s=w.s; M=np.zeros(len(p))
        for sd in('.L','.R'):
            a=s.J['arm1'+sd]; b=s.J['arm2'+sd]; h=s.J['hand'+sd]; d=(b-a); l=np.linalg.norm(d); d/=l; t=(p-a)@d; r=np.linalg.norm(p-a-t[:,None]*d,axis=1); m=smooth(lo*l,lo*l+wd,t)*smooth(.125,.10,r); d2=(h-b); l2=np.linalg.norm(d2); d2/=l2; t2=(p-b)@d2; r2=np.linalg.norm(p-b-t2[:,None]*d2,axis=1); M=np.maximum(M,np.maximum(m*(t<l*1.15),(t2>-.03)*(r2<.11)))
        return M
    def fabric(w,p,c,kind='plain',c2=None,rough=.88):
        C=np.tile(lin(c),(len(p),1)); C*=(1+nz(p,(5,5,5),1)*.10+nz(p,(210,210,210),2)*.16*(1-.65*lin(c).max()))[:,None]
        if kind=='stripe': k=np.abs(((p[:,0]*1.0+p[:,1]*.35)/.020)%1-.5); C=np.where((k<.06)[:,None],lin(c2)*.8+C*.2,C)
        if kind=='tweed': k=nz(p,(520,520,520),4)*.8+nz(p,(900,900,900),7)*.5; q=((np.floor(p[:,0]/.018+p[:,2]/.018)+np.floor(p[:,0]/.018-p[:,2]/.018))%2); C=C*(1+k[:,None]*.5)*(1+(q*.16-.08)[:,None]); C=C*(1-.55*smooth(.15,.4,k))[:,None]+lin(c2)*(.55*smooth(.15,.4,k))[:,None]
        if kind=='check': C=C*(1-.28*((np.abs((p[:,0]/.03)%1-.5)<.10)|(np.abs((p[:,2]/.03)%1-.5)<.10)))[:,None]
        return np.c_[np.clip(C,0,1),np.full(len(p),rough)]
    def trousers(w,c='#23262b',kind='plain',c2=None,seed=1):
        s=w.s; o=s.cloth(legs=True,arms=False,top=s.J['spine1'][2]+.02,hem=.075,tor=.009); s.folds(o,.0048,seed); p=get(o); C=w.fabric(p,c,kind,c2); C[:,:3]*=(1-.35*smooth(.25,.05,p[:,2])*np.clip(nz(p,(10,10,10),6)+.4,0,1))[:,None]; s.add(o,C,1500,None,'trousers')
    def top(w,c='#1f2a44',v=.0,vw=.05,lapel=.045,shirt='#e8e4da',vest=None,vestz=None,kind='plain',c2=None,hem=None,flare=.03,tor=.020,arm_r=(.064,.050),buttons=None,double=False,sleeve=.97,seed=3,belt=None,puff=0.0,ztop=.012,tris=2700,shirtarms=False,pockets=True,cuff=None,collarh=0.0):
        s=w.s; zn=w.zn; o=s.cloth(skirt=hem,flare=flare,tor=tor,arm_r=arm_r,sleeve=sleeve,ztop=zn+ztop,bot=None if hem else s.J['hips'][2]-.03); 
        if puff:
            p=get(o); n=nor(o); am=w.armmask(p,.02,.10)
            for sd in('.L','.R'): a=s.J['arm1'+sd]; b=s.J['arm2'+sd]; d=(b-a); l=np.linalg.norm(d); d/=l; q=(p-a)@d/l; p=p+n*(puff*np.exp(-((q-.42)/.36)**2)*am*(p[:,0]*(1 if sd=='.L' else -1)>0))[:,None]
            put(o,p)
        mod(o,'SUBSURF',levels=1,render_levels=1); s.folds(o,.0040,seed); p=get(o); n=nor(o); C=w.fabric(p,c,kind,c2); x=p[:,0]; ax=np.abs(x); z=p[:,2]; fr=smooth(.05,.35,-n[:,1])*(np.abs(p[:,0])<abs(s.J['arm1.L'][0])-.02); D=np.zeros(len(p)); zt=zn-.02
        if v>0:
            zb=zt-v; hw=np.where(z>zb,vw*np.clip((z-zb)/(zt-zb),0,1)**.85,0); ins=(ax<hw)&(z>zb)&(fr>.1); D-=smooth(0,.010,hw-ax)*.012*(fr>.1)*(z>zb)
            sh=np.tile(np.r_[lin(shirt),.8],(len(p),1)); 
            if vest: vz=vestz or zt-.13; vh=np.where(z<vz,1,0)|(ax>vw*.62*np.clip((z-vz)/(zt-vz),0,1)); q=w.fabric(p,vest,'plain'); sh=np.where(vh[:,None].astype(bool),q,sh); D+=np.where(ins&vh.astype(bool),.004,0)
            mi=(smooth(-.0016,.0016,hw-ax)*(z>zb)*(fr>.1))[:,None]; C=C*(1-mi)+sh*mi; lw=lapel*smooth(zb-.01,zb+.10,z)*(1-.0*z); la=(ax>=hw)&(ax<hw+lw)&(z>zb)&(fr>.05); D+=.0050*smooth(0,.0045,ax-hw)*smooth(0,.0045,hw+lw-ax)*(z>zb)*(fr>.05); ed=np.exp(-((ax-hw-lw)/.0022)**2)*(z>zb)*(fr>.05); C[:,:3]*=(1-ed*.45)[:,None]; no=np.abs(z-(zt-.055)-(ax-hw)*.5)<.0022; C[no&la,:3]*=.45
        else: zb=zt
        zlow=hem if hem else s.J['hips'][2]-.05
        off=.045 if double else .012; li=np.exp(-((x-off)/.0020)**2)*(z<zb+.0)*(z>zlow)*(fr>.2); D-=li*.0035; C[:,:3]*=(1-li*.55)[:,None]
        for q in(-1,1): se=np.exp(-((x-q*.105-.0*z)/.0018)**2)*(z<zt-.05)*(fr>.1)*.5; D-=se*.002; C[:,:3]*=(1-se*.3)[:,None]
        if pockets:
            pz=s.J['hips'][2]-.0; pk=(np.abs(ax-.112)<.068)&(np.abs(z-pz)<.022)&(n[:,1]<-.05); D+=pk*.0045; pe=(np.abs(ax-.112)<.070)&(np.abs(z-pz+.022)<.003)&(n[:,1]<-.05); C[pe,:3]*=.4
        for sd in('.L','.R'):
            a=s.J['arm2'+sd]; b=s.J['hand'+sd]; d=(b-a); l=np.linalg.norm(d); d/=l; q=(p-a)@d/l; r=np.linalg.norm(p-a-((p-a)@d)[:,None]*d,axis=1)<.1; cu=r*np.exp(-((q-(sleeve-.22))/.010)**2); D-=cu*.003; C[:,:3]*=(1-cu*.45)[:,None]
            if cuff: C[(r)&(q>sleeve-.22)]=np.r_[lin(cuff),.8]
        if belt: bz=s.J['spine1'][2]+.045; be=np.abs(z-bz)<.022; D+=be*.004; C[be&(ax<9)&(np.abs(p[:,0])<.21)]=np.r_[lin(belt),.45]
        if shirtarms:
            m=w.armmask(p,-.02,.016); k=smooth(.42,.58,m); q=w.fabric(p,shirt); C=C*(1-k[:,None])+q*k[:,None]; D-=k*.0045; C[:,:3]*=(1-.5*np.exp(-((m-.5)/.22)**2))[:,None]
        put(o,p+n*D[:,None]); s.add(o,C,tris,None,'top'); w.o=o; w.zb=zb
        if buttons:
            cnt,colr,rr=buttons; zz=np.linspace(zb-.03,(max(zlow+.06,s.J['hips'][2]-.02)),cnt)
            for zi in zz:
                for xx in((-.04,.04) if double else(0,)):
                    l,nn=ray(o,xx,zi)
                    if l is not None: P,Q=ellipse(l+nn*.002,(rr,rr*.55,rr),14,8); b=mk('b',P,Q); s.detail(b,np.r_[lin(colr),.3],'top')
        return o
    def collar(w,c='#efeae0',h=.034,gap=.0,rad=.0045):
        # follows the neck itself, so it sits like a real starched collar
        s=w.s; zn=w.zn; y0=s.J['neck'][1]; lv=lambda P:P[...,2]-(zn+.012+(P[...,1]-y0)*.42)
        f=[q for q in BODY if (lambda c,p:abs(c[0])<.10 and -.050<lv(c)<h+.03)(s.V[q].mean(0),0)]; P,Q,_=sub(s.V,f); o=mk('co',P,Q); mod(o,'SUBSURF',levels=2,render_levels=2); mod(o,'SMOOTH',factor=.5,iterations=12); p=get(o); d=lv(p); p[:,2]-=np.where((d>h)&(d<h+.007),d-h,0); put(o,p); d=np.where((d>h)&(d<h+.007),h,d); b=bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); bmesh.ops.delete(b,geom=[v for v,q in zip(b.verts,d) if q>h+1e-6 or q<-.045],context='VERTS'); b.to_mesh(o.data); b.free()
        p=get(o); n=nor(o); d=lv(p); ax=np.abs(p[:,0]); fr=(p[:,1]<y0); put(o,p+n*(rad+.0035*smooth(h,-.04,d))[:,None]); mod(o,'SOLIDIFY',thickness=.0022,offset=1); p=get(o); C=np.tile(np.r_[lin(c),.65],(len(p),1)); C[(ax_:=np.abs(p[:,0]))<.0014,:3]*=np.where(p[np.abs(p[:,0])<.0014,1]<y0,.5,1)[:,None]; s.add(o,C,420,'neckc','collar'); q=p[(np.abs(p[:,0])<.012)&(p[:,1]<y0)]; zz=zn+.012; q=q[q[:,2]<q[:,2].min()+.055]; w.cf=(q[:,1].min(),zn+.012+h*.42+(q[:,1].min()-y0)*.42)
    def tie(w,c='#5a1f22',bow=False):
        s=w.s; y,z=w.cf; L=[]
        if bow:
            for q in(-1,1): P,Q=ellipse((q*.021,y-.004,z),(.019,.007,.012),16,10); P[:,2]=z+(P[:,2]-z)*(.45+np.abs(P[:,0])/.04*.8); L.append(mk('t',P,Q))
            P,Q=ellipse((0,y-.008,z),(.0055,.006,.007),12,8); L.append(mk('t',P,Q))
        else:
            zs=np.array([z+.006,z-.004,z-.012,z-.030,z-.06,z-.10,z-.15,z-.20]); wd=np.array([.0115,.0110,.0085,.0105,.0135,.0165,.019,.020]); hit=[ray(w.o,0,q)[0] for q in zs]; g=[(q,h[1]) for q,h in zip(zs,hit) if h is not None and q<z-.02]; k=np.polyfit([a for a,_ in g],[b for _,b in g],2) if len(g)>3 else [0,0,y]; ys=np.minimum(np.polyval(k,zs)-.0045,y+.002); ys[:3]=[y-.0035,y-.006,y-.0045]
            V=[];Q=[];n=12
            for i in range(8):
                for j in range(n): t=2*math.pi*j/n; V.append((wd[i]*math.cos(t),ys[i]+math.sin(t)*(.0075 if i<2 else .0028),zs[i]))
            for i in range(7):
                for j in range(n): Q.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
            Q+=[tuple(range(n))[::-1],tuple(range(7*n,8*n))]; o=mk('t',np.array(V),Q); mod(o,'SUBSURF',levels=2,render_levels=2); L.append(o)
        o=join(L); p=get(o); s.add(o,w.fabric(p,c,'plain',rough=.55),260,'chest','tie')
    def hair(w,c='#77726b',thick=.010,front=.064,back=-.075,side=.012,bald=0.0,seed=1,wave=0.0,temple=.02):
        s=w.s; cc=np.array([s.V[f].mean(0) for f in BODY]); e=s.J['eye.L']; hy=lambda P:(P[:,1]-w.hy0)/(w.hy1-w.hy0)
        def line(P):
            u=np.clip(hy(P),0,1); f=front-smooth(.0,.22,u)*0-smooth(.28,.46,u)*(front-side)-smooth(.52,.72,u)*(side-back); return P[:,2]-e[2]-f-temple*smooth(.03,.055,np.abs(P[:,0]))*(u<.3)
        k=(line(cc)>-.012)&(cc[:,2]>w.zn+.03)&(np.abs(cc[:,0])<w.hx+.004+.004); P,Q,_=sub(s.V,[f for f,q in zip(BODY,k) if q]); o=mk('ha',P,Q); mod(o,'SUBSURF',levels=3,render_levels=3); p=get(o); n=nor(o); d=line(p); ed=smooth(-.004,.016,d+nz(p,(160,160,160),4)*.006); u=np.arctan2(p[:,0],p[:,1]-w.hc); up=np.hypot(p[:,0],p[:,1]-w.hc)/w.hx; st=nz(np.stack([u,p[:,2],up],1),(26,9,3),seed); st2=nz(np.stack([u,p[:,2],up],1),(7,7,2),seed+3); T=thick*(1+.16*st+.35*st2+wave*np.sin(p[:,2]*75+st2*3))
        if bald: T*=1-smooth(.10-.055*bald,.10,p[:,2]-e[2]); ed*=1-smooth(.085,.105,p[:,2]-e[2])*(bald>0)
        put(o,p+n*(ed*T-.0035*(1-ed)-.010*smooth(-.002,-.012,d))[:,None]); b=lin(c); C=b*(1+st*.75+st2*.35)[:,None]; C=np.clip(C,b*.25,b*2.2+.02); s.add(o,np.c_[C,np.full(len(p),.5)],1300,'head','hair')
    def bun(w,c,r=.05,z=.075,y=.035):
        P,Q=ellipse((0,w.hc+y,w.ez+z+r*.5),(r*1.05,r,r*.8),40,30); o=mk('bu',P,Q); p=get(o); n=nor(o); d=p-np.array([0,w.hc+y,w.ez+z+r*.5]); a=np.arctan2(d[:,1],d[:,0]); st=nz(np.stack([np.linalg.norm(d[:,:2],axis=1)*1+a*.012,d[:,2]*.5,a*.02],1),(330,330,330),5); put(o,p+n*(st*.004)[:,None]); b=lin(c); w.s.add(o,np.c_[np.clip(b*(1+st*.8)[:,None],b*.25,1),np.full(len(p),.5)],360,'head','hair')
    def moustache(w,c='#8e8a84',ln=.034,th=.0085,droop=.012,beard=0.0):
        s=w.s; e=s.J['eye.L']; ids=mh_ids('mouth'); mc=s.V[ids].mean(0); L=[]
        hd=[o for o in s.hi if o.name.startswith('headm')][0]
        for q in(-1,1):
            pts=[];R=[]
            for k in range(12):
                u=k/11; x=q*(.001+ln*u); z=mc[2]+.0135-droop*u**1.6+.004*math.sin(u*math.pi); l,nn=ray(hd,x,z); y=l[1] if l is not None else mc[1]; pts.append((x,y-.0012,z)); R.append(th*(1-.75*u**2.2)*(.85+.3*math.sin(min(1,u*2)*math.pi/2)))
            P,Q=tube(pts,R,14,1.0); L.append(mk('m',P,Q))
        o=join(L); mod(o,'SUBSURF',levels=3,render_levels=3); p=get(o); n=nor(o); st=nz(np.stack([p[:,0]*.35+p[:,2]*.25*np.sign(p[:,0]),p[:,2],p[:,1]*.4],1),(500,850,300),3); put(o,p+n*(st*.0022)[:,None]); b=lin(c); s.add(o,np.c_[np.clip(b*(1+st*.9)[:,None],b*.2,1),np.full(len(p),.6)],420,'lip','moustache')
    def hat(w,kind='cap',c='#1c2540',band='#0d0f16',badge='#c79a3e',tilt=-.10):
        s=w.s; n=48; z0=w.ez+.062; rx=w.hx+.010; ry=w.hr+.012; c0=(0,w.hc,z0); L=[]
        def ob(P,Q,C): o=mk('h',P,Q); mod(o,'SUBSURF',levels=2,render_levels=2); p=get(o); L.append((o,C(p) if callable(C) else np.r_[lin(C),.5]))
        fb=lambda k,c2=None:(lambda p:w.fabric(p,c,k,c2))
        if kind=='cap':
            ob(*lathe([(1.0*1,-.004),(1.02,.002),(1.02,.030),(1.0,.034)],(0,0,0),n),band); o,C=L.pop(); p=get(o); p=np.c_[p[:,0]*rx,w.hc+p[:,1]*ry,z0+p[:,2]]; put(o,p); L.append((o,C))
            P,Q=lathe([(1.0,.028),(1.06,.045),(1.12,.066),(1.08,.082),(.8,.090),(.3,.092),(.0,.092)],(0,0,0),n); P=np.c_[P[:,0]*rx,w.hc+P[:,1]*ry-.004,z0+P[:,2]+P[:,1]*-.012]; ob(P,Q,fb('plain'))
            V=[];Q=[];m=22
            for th in(0,.003):
                for r in(0,.5,1):
                    for i in range(m+1): a=math.pi*(1.18+.64*i/m); d=.052*r*math.sin((a-math.pi)*1.0)**.5 if math.sin(a-math.pi)>0 else 0; V.append((rx*1.01*math.cos(a)*(1+.10*r),w.hc+ry*1.01*math.sin(a)-d,z0+.004-.020*r**1.5-th))
            for t in range(2):
                for j in range(2):
                    for i in range(m): b=t*3*(m+1)+j*(m+1)+i; Q.append((b,b+1,b+m+2,b+m+1) if t==0 else (b,b+m+1,b+m+2,b+1))
            for i in range(m): b=2*(m+1)+i; Q.append((b,b+1,b+1+3*(m+1),b+3*(m+1)))
            o=mk('v',np.array(V),Q); L.append((o,np.r_[lin('#0a0a0c'),.18]))
            P,Q=ellipse((0,w.hc-ry*1.04,z0+.047),(.017,.004,.013),18,10); L.append((mk('bd',P,Q),np.r_[lin(badge),.28]))
            for q in(-1,1): P,Q=ellipse((q*rx*.86,w.hc-ry*.56,z0+.010),(.006,.006,.006),12,8); L.append((mk('bd',P,Q),np.r_[lin(badge),.28]))
        elif kind=='flat':
            P,Q=lathe([(1.0,-.006),(1.03,.004),(1.10,.022),(1.16,.040),(1.08,.058),(.75,.070),(.3,.074),(0,.074)],(0,0,0),n); fwd=-P[:,1]; P=np.c_[P[:,0]*rx,w.hc+P[:,1]*ry-np.clip(P[:,2]/.05,0,1)*.022,z0+P[:,2]*(1-.35*np.clip(fwd,0,1.2))+np.clip(-fwd,0,1)*.004]; ob(P,Q,fb('tweed',band)); o,_=L[-1]; p=get(o); nn=nor(o); put(o,p+nn*(nz(p,(28,28,28),3)*.004)[:,None])
            V=[];Q=[];m=22
            for th in(0,.005):
                for r in(0,.5,1):
                    for i in range(m+1): a=math.pi*(1.16+.68*i/m); d=.046*r*max(0,math.sin(a-math.pi))**.6; V.append((rx*1.03*math.cos(a)*(1+.05*r),w.hc+ry*1.04*math.sin(a)-d,z0+.008-.013*r-th))
            for t in range(2):
                for j in range(2):
                    for i in range(m): b=t*3*(m+1)+j*(m+1)+i; Q.append((b,b+1,b+m+2,b+m+1) if t==0 else (b,b+m+1,b+m+2,b+1))
            for i in range(m): b=2*(m+1)+i; Q.append((b,b+1,b+1+3*(m+1),b+3*(m+1)))
            ob(np.array(V),Q,fb('tweed',band))
        else:
            br=1.42 if kind=='bowler' else 1.95; up=.022 if kind=='bowler' else .012; hh=.112 if kind=='bowler' else .085
            P,Q=lathe([(1.0,-.002),(1.2,-.004),(br,up*.6),(br+.01,up),(br-.01,up*.9),(1.2,.003),(1.03,.006),(1.03,.035),(1.02,hh*.66),(.86,hh*.92),(.5,hh*1.03),(0,hh*1.05)],(0,0,0),n); P=np.c_[P[:,0]*rx,w.hc+P[:,1]*ry*(1.0 if kind=='bowler' else .92),z0+P[:,2]+np.clip(np.hypot(P[:,0],P[:,1])-1.05,0,1)*(.055*P[:,0]**2/br**2-.02*np.abs(P[:,1]))]; ob(P,Q,fb('plain')); P,Q=lathe([(1.035,.006),(1.05,.008),(1.05,.032),(1.035,.034)],(0,0,0),n); ob(np.c_[P[:,0]*rx,w.hc+P[:,1]*ry*(1.0 if kind=='bowler' else .92),z0+P[:,2]],Q,band)
            if kind=='lady':
                for i in range(5): a=.6+i*.5; P,Q=ellipse((rx*1.05*math.cos(a+2.2),w.hc+ry*math.sin(a+2.2),z0+.035),(.022,.022,.018),16,10); o=mk('fl',P,Q); p=get(o); put(o,p+nor(o)*(nz(p,(110,110,110),i)*.007)[:,None]); L.append((o,np.r_[lin(['#b8505a','#d8b0a0','#8a2f3a'][i%3]),.8]))
        ca,sa=math.cos(tilt),math.sin(tilt)
        for o,C in L: 
            p=get(o); y=p[:,1]-w.hc; z=p[:,2]-z0; p=np.c_[p[:,0],w.hc+y*ca-z*sa,z0+y*sa+z*ca]; put(o,p); col(o,C)
        o=join([o for o,_ in L]); s.add(o,None,900,'head','hat')
    def specs(w,c='#b08a3a'):
        s=w.s; L=[]
        for sd,q in(('.L',1),('.R',-1)):
            e=s.J['eye'+sd]; pts=[(e[0]+.019*math.cos(t),e[1]-.026+abs(math.cos(t))*.002,e[2]-.004+.015*math.sin(t)) for t in np.linspace(0,2*math.pi,25)]; P,Q=tube(pts,[.0010]*25,6); L.append(mk('g',P,Q)); P,Q=tube([(e[0]+q*.019,e[1]-.024,e[2]),(q*(w.hx-.002),w.hc-.045,e[2]+.004),(q*(w.hx+.001),w.hc+.005,e[2]+.002)],[.0009]*3,6); L.append(mk('g',P,Q))
        a=s.J['eye.L'];P,Q=tube([(a[0]-.019,a[1]-.026,a[2]),(0,a[1]-.032,a[2]+.004),(-a[0]+.019,a[1]-.026,a[2])],[.001]*3,6); L.append(mk('g',P,Q)); o=join(L); s.add(o,np.r_[lin(c),.25],560,'head','specs')
    def chain(w,c='#c79a3e',z=None):
        s=w.s; z=z or s.J['spine1'][2]+.10; pts=[]
        for k in range(15): u=k/14; x=-.07+.14*u; zz=z-.028*math.sin(u*math.pi); l,nn=ray(w.o,x,zz); pts.append(tuple(l+nn*.004))
        P,Q=tube(pts,[.0024*(1+.35*(k%2)) for k in range(15)],6); s.detail(mk('ch',P,Q),np.r_[lin(c),.25],'top')
Person.N_all=lambda s:(lambda a:(a.__setitem__(slice(0,len(s.N)),s.N),a)[1])(np.zeros((len(s.V),3)))

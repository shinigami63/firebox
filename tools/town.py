# The town: saloon, general store, stable, church, hotel, smithy, barn, farmhouse, the father's shed, warehouse, grain elevator, wind pump, hitching post, and small things.
import sys,random; sys.path.insert(0,'/root/firebox/tools'); from kit import *
from infra import gable,win,door
O='/root/firebox/models/'
def wall(p,ax,c,a0,a1,z0,z1,holes,mat,t=.16,inner=None):      # a wall with real openings. ax 'x': runs along x at y=c. holes: (u0,u1,v0,v1)
    us=sorted({a0,a1,*[h[0] for h in holes],*[h[1] for h in holes]}); vs=sorted({z0,z1,*[h[2] for h in holes],*[h[3] for h in holes]})
    for i in range(len(us)-1):
        run=None
        for j in range(len(vs)-1):
            u0,u1,v0,v1=us[i],us[i+1],vs[j],vs[j+1]; um,vm=(u0+u1)/2,(v0+v1)/2
            if any(h[0]<um<h[1] and h[2]<vm<h[3] for h in holes): continue
            q=((um,c,vm),(u1-u0,t,v1-v0)) if ax=='x' else ((c,um,vm),(t,u1-u0,v1-v0)); p.box(q[0],q[1],mat)
def siding(p,ax,c,a0,a1,z0,z1,sg,mat='cream',step=.2,holes=()):     # clapboards: every board throws its own small shadow
    if FAR:
        zs=sorted({z0,z1,*[min(z1,max(z0,h[i])) for h in holes for i in(2,3)]})
        for a,b in zip(zs[:-1],zs[1:]):
            if b-a<.02: continue
            zm=(a+b)/2; segs=[(a0,a1)]
            for h in holes:
                if h[2]-.02<zm<h[3]+.02: segs=[q for s in segs for q in ((s[0],min(s[1],h[0])),(max(s[0],h[1]),s[1])) if q[1]-q[0]>.04]
            for u0,u1 in segs:
                o=c+sg*.02; q=[(u0,o,a),(u1,o,a),(u1,o,b),(u0,o,b)] if ax=='x' else [(o,u0,a),(o,u1,a),(o,u1,b),(o,u0,b)]
                if (ax=='x')==(sg>0): q=q[::-1]
                p._add(q,[(0,1,2,3)],mat)
        return
    n=max(1,round((z1-z0)/step))
    for k in range(n):
        z=z0+(k+.5)*(z1-z0)/n; segs=[(a0,a1)]
        for h in holes:
            if h[2]-.02<z<h[3]+.02: segs=[q for s in segs for q in ((s[0],min(s[1],h[0])),(max(s[0],h[1]),s[1])) if q[1]-q[0]>.04]
        for s in segs:
            m=(s[0]+s[1])/2; L=s[1]-s[0]; h2=(z1-z0)/n; o=.028
            if ax=='x': P=[(s[0],c,z-h2/2),(s[0],c+sg*o,z-h2/2),(s[0],c+sg*.004,z+h2/2),(s[0],c,z+h2/2)]; p.poly(P,(L,0,0),mat)
            else: P=[(c,s[0],z-h2/2),(c+sg*o,s[0],z-h2/2),(c+sg*.004,s[0],z+h2/2),(c,s[0],z+h2/2)]; p.poly(P,(0,L,0),mat)
def sash(p,ax,u,c,z,w,h,sg,fr='white',pane='glass',sh=None,bars=(1,1)):      # window with frame, sill, bars and shutters
    def B(q,off,zz,dw,dt,dh,m,b=.0): p.box((q,c+sg*off,zz) if ax=='x' else (c+sg*off,q,zz),(dw,dt,dh) if ax=='x' else (dt,dw,dh),m,b)
    B(u,-.03,z,w,.02,h,pane)
    for s in(-1,1): B(u+s*(w/2+.05),.03,z,.10,.12,h+.2,fr,.008); B(u,.03,z+s*(h/2+.05),w+.2,.12,.10,fr,.008)
    B(u,.09,z-h/2-.11,w+.34,.2,.06,fr,.01); B(u,.06,z+h/2+.13,w+.30,.16,.07,fr,.01)
    for k in range(bars[0]): B(u-w/2+w*(k+1)/(bars[0]+1),-.005,z,.035,.03,h,fr)
    for k in range(bars[1]): B(u,-.005,z-h/2+h*(k+1)/(bars[1]+1),w,.03,.035,fr)
    if sh:
        for s in(-1,1):
            q=u+s*(w/2+.10+w*.24); B(q,.05,z,w*.46,.05,h+.08,sh,.006)
            for k in range(int(h/.13)): B(q,.08,z-h/2+.1+k*.13,w*.36,.02,.06,sh)
def rdoor(p,ax,u,c,z,w,h,sg,mat='red',fr='white',glass=False,open_=False):
    def B(q,off,zz,dw,dt,dh,m,b=.0): p.box((q,c+sg*off,zz) if ax=='x' else (c+sg*off,q,zz),(dw,dt,dh) if ax=='x' else (dt,dw,dh),m,b)
    for s in(-1,1): B(u+s*(w/2+.06),.03,z+h/2+.05,.12,.14,h+.1,fr,.008)
    B(u,.03,z+h+.08,w+.24,.16,.14,fr,.01)
    if open_: return
    B(u,-.04,z+h/2,w,.05,h,mat)
    for a,b_ in((.27,.36),(.73,.36)):
        for s in(-1,1): B(u+s*w*.22,-.005,z+h*a,w*.33,.03,h*b_,'glass' if glass and a>.5 else mat,.012)
    B(u+w*.38,.03,z+h*.47,.05,.08,.05,'brass',.012)
def porch(p,x0,x1,y,dep,z,h,mat='white',posts=4,rail=True,gap=None,roof='roof',brk=True):     # y = wall, porch goes to y-dep
    p.box(((x0+x1)/2,y-dep/2,z-.06),(x1-x0,dep,.12),'plank')
    n=int((x1-x0)/.16)
    for k in range(n): p.box((x0+(k+.5)*(x1-x0)/n,y-dep/2,z+.005),((x1-x0)/n-.014,dep+.03,.03),'plank')
    p.box(((x0+x1)/2,y-dep+.08,z-.28),(x1-x0,.10,.36),'plank'); X=[x0+.1+(x1-x0-.2)*k/(posts-1) for k in range(posts)]
    for x in X:
        p.box((x,y-dep+.12,z+.16),(.17,.17,.32),mat,.01); p.lathe([(0,.045),(.1,.075),(.25,.055),(h-.75,.05),(h-.62,.075),(h-.5,.05)],(x,y-dep+.12,z+.32),(0,0,1),mat,10); p.box((x,y-dep+.12,z+h-.09),(.17,.17,.18),mat,.01)
        if brk:
            for s in(-1,1): p.poly([(x+s*.08,y-dep+.12,z+h),(x+s*.45,y-dep+.12,z+h),(x+s*.36,y-dep+.12,z+h-.10),(x+s*.16,y-dep+.12,z+h-.22),(x+s*.08,y-dep+.12,z+h-.42)],(0,.04,0),mat)
    p.box(((x0+x1)/2,y-dep+.12,z+h+.09),(x1-x0,.16,.18),mat,.01); p.poly([(x0-.25,y-dep-.25,z+h+.18),(x0-.25,y,z+h+.78),(x0-.25,y,z+h+.88),(x0-.25,y-dep-.25,z+h+.26)],(x1-x0+.5,0,0),roof)
    if rail:
        for a,b in zip(X[:-1],X[1:]):
            if gap is not None and a<gap<b: continue
            p.box(((a+b)/2,y-dep+.12,z+.92),(b-a,.07,.06),mat,.01); p.box(((a+b)/2,y-dep+.12,z+.18),(b-a,.05,.05),mat); m=int((b-a)/.17)
            for k in range(1,m): p.cyl((a+(b-a)*k/m,y-dep+.12,z+.18),(a+(b-a)*k/m,y-dep+.12,z+.92),.018,mat,6)
def cornice(p,x0,x1,y,z,mat='white',n=9):
    p.box(((x0+x1)/2,y-.10,z),(x1-x0+.2,.34,.12),mat,.02); p.box(((x0+x1)/2,y-.18,z+.13),(x1-x0+.42,.52,.13),mat,.03); p.box(((x0+x1)/2,y-.05,z-.42),(x1-x0+.06,.12,.10),mat,.01)
    for k in range(n): x=x0+.2+(x1-x0-.4)*k/(n-1); p.poly([(x-.05,y-.02,z-.06),(x-.05,y-.26,z-.06),(x-.05,y-.24,z-.16),(x-.05,y-.08,z-.38),(x-.05,y-.02,z-.38)],(.10,0,0),mat)
def barrel(p,x,y,z,r=.28,h=.8,m='wood'): 
    p.lathe([(0,0),(0,r*.8),(h*.25,r*.97),(h*.5,r),(h*.75,r*.97),(h,r*.8),(h-.03,r*.76),(h-.03,0)],(x,y,z),(0,0,1),m,16)
    for q in(.12,.32,.68,.88): p.lathe([(h*q-.02,r*(.80+.2*(1-(2*q-1)**2))+.012),(h*q+.02,r*(.80+.2*(1-(2*q-1)**2))+.012)],(x,y,z),(0,0,1),'iron',16)
def crate(p,x,y,z,s=.6,r=0,m='plank'):
    R=M.Rotation(r,4,'Z'); p.box((x,y,z+s/2),(s,s,s),m,.0,R)
    for a in(-1,1):
        for b in(-1,1): q=R@V((a*(s/2+.01),b*(s/2+.01),0)); p.box((x+q.x,y+q.y,z+s/2),(.08,.08,s+.03),'wood',.006,R)
    for zz in(.05,s-.05):
        for a in(-1,1): q=R@V((0,a*(s/2+.012),0)); p.box((x+q.x,y+q.y,z+zz),(s,.03,.09),'wood',.004,R); q=R@V((a*(s/2+.012),0,0)); p.box((x+q.x,y+q.y,z+zz),(.03,s,.09),'wood',.004,R)
def sack(p,x,y,z,r=0): R=M.Rotation(r,4,'Z'); p.box((x,y,z+.14),(.75,.45,.28),'canvas',.13,R)
def lamp(p,x,y,z): p.lathe([(0,.05),(.05,.10),(.26,.12),(.34,.05),(.40,.07),(.42,0)],(x,y,z),(0,0,1),'lamp',10); p.lathe([(.24,.14),(.27,.14),(.40,.03)],(x,y,z),(0,0,1),'black',10)
def chimney(p,x,y,z0,z1,w=.62): p.box((x,y,(z0+z1)/2),(w,w,z1-z0),'brick',.01); p.box((x,y,z1-.12),(w+.12,w+.12,.12),'brick'); p.box((x,y,z1+.02),(w+.2,w+.2,.09),'stone'); p.cyl((x,y,z1+.06),(x,y,z1+.32),.12,'brick',10)
def table(p,x,y,z,r=.5): p.lathe([(.72,0),(.72,r),(.76,r),(.76,0)],(x,y,z),(0,0,1),'wood',20); p.lathe([(0,.28),(.04,.26),(.08,.06),(.6,.05),(.72,.16)],(x,y,z),(0,0,1),'wood',12)
def chair(p,x,y,z,r=0):
    R=M.Rotation(r,4,'Z'); c=lambda a,b,h:tuple(V((x,y,z+h))+R@V((a,b,0)))
    p.box(c(0,0,.45),(.42,.42,.04),'wood',.012,R)
    for a in(-1,1):
        p.cyl(c(a*.17,-.17,0),c(a*.17,-.17,.45),.02,'wood',7); p.cyl(c(a*.17,.17,0),c(a*.19,.23,.98),.02,'wood',7)
    for h in(.62,.78,.92): p.box(c(0,.205,h),(.36,.02,.07),'wood',.006,R)
def bottle(p,x,y,z,c='glass',h=1.0): p.lathe([(0,0),(0,.04),(.17*h,.04),(.22*h,.015),(.30*h,.014),(.30*h,0)],(x,y,z),(0,0,1),c,8)
def shell(p,w,d,h,front,side,back,ext='cream',trim='white',ins='plank',floor='plank',z=.35,rh=None,sid=True):
    t=.16; p.box((0,0,z/2-.35),(w+.2,d+.2,z+.6),'stone',.02); y0=-d/2; y1=d/2
    for ax,c,a0,a1,H,sg in(('x',y0,-w/2,w/2,front,-1),('x',y1,-w/2,w/2,back,1),('y',-w/2,y0,y1,side,-1),('y',w/2,y0,y1,side,1)):
        wall(p,ax,c-sg*t/2,a0,a1,z,z+h,H,ins); 
        if sid: siding(p,ax,c,a0,a1,z,z+h,sg,ext,holes=H)
    for a in(-1,1):
        for b in(-1,1): p.box((a*(w/2+.02),b*(d/2+.02),z+h/2),(.16,.16,h),trim,.008)
def saloon():
    swing=[]
    reset(); random.seed(3); p=Part('body'); I=Part('inside'); w,d,h,z=11.0,12.0,6.4,.45; y0=-d/2; fh=[(-1.0,1.0,z,z+2.6),(-4.6,-1.9,z+.7,z+2.5),(1.9,4.6,z+.7,z+2.5)]; up=[(x-.55,x+.55,z+4.0,z+5.6) for x in(-3.6,-1.2,1.2,3.6)]
    shell(p,w,d,h,fh+up,[(-3,-2,z+1,z+2.5),(1,2,z+1,z+2.5)],[],ext='red',z=z)
    p.box((0,y0-.03,z+h+.9),(w+.3,.22,1.9),'plank'); siding(p,'x',y0-.14,-w/2-.12,w/2+.12,z+h-.05,z+h+1.75,-1,'red'); cornice(p,-w/2-.12,w/2+.12,y0-.16,z+h+1.9,n=11); p.box((0,y0-.18,z+h+2.25),(3.2,.2,.5),'white',.06); p.lathe([(0,.0),(0,.9),(.2,.9),(.2,0)],(0,y0-.08,z+h+2.2),(0,-1,0),'white',24)
    p.box((0,y0-.20,z+h+.85),(7.4,.08,1.15),'white',.02); p.quad([(-3.55,y0-.25,z+h+.40),(3.55,y0-.25,z+h+.40),(3.55,y0-.25,z+h+1.30),(-3.55,y0-.25,z+h+1.30)],'sign')
    porch(p,-w/2,w/2,y0,2.6,z,3.0,posts=6,gap=0.0); porch_up=z+3.0+.95
    for u0,u1,v0,v1 in fh[1:]: sash(p,'x',(u0+u1)/2,y0,(v0+v1)/2,u1-u0,v1-v0,-1,bars=(3,1),pane='pane')
    for u0,u1,v0,v1 in up: sash(p,'x',(u0+u1)/2,y0,(v0+v1)/2,u1-u0,v1-v0,-1,sh='paint')
    for x in(-3.6,0,3.6): sash(p,'x',x,d/2,z+4.8,1.0,1.5,1)
    for x in(-3.6,3.6): sash(p,'x',x,d/2,z+1.8,1.0,1.4,1)
    rdoor(p,'x',0,d/2,z,1.1,2.2,1,'wood'); p.box((0,d/2+.5,z/2),(1.8,1.0,z),'stone',.02); [barrel(p,x,d/2+.45,0) for x in(-1.6,-2.3,1.7)]; crate(p,2.5,d/2+.5,0,.62,.2)
    for sg in(-1,1):
        for yy in(-2.5,1.5): sash(p,'y',yy,sg*w/2,z+1.75,1.0,1.5,sg,pane='pane')
        for yy in(-4,-1,2,4.4): sash(p,'y',yy,sg*w/2,z+4.8,.9,1.4,sg)
    rdoor(p,'x',0,y0,z,2.0,2.6,-1,open_=True)
    for s in(-1,1):       # swing doors
        q=Part('swing%d'%(s+2),(s*.985,y0+.1,z)); swing.append(q)
        for k in range(9): q.box((s*(.12+k*.1),y0+.1,z+1.15),(.085,.03,.95+.12*math.sin(k/8*math.pi)),'wood',.004)
        q.box((s*.5,y0+.1,z+.78),(.94,.045,.09),'wood',.01); q.box((s*.5,y0+.1,z+1.5),(.94,.045,.09),'wood',.01); [q.box((s*.965,y0+.1,z+zz),(.05,.07,.10),'iron',.005) for zz in(.78,1.5)]
    gable(p,-d/2+.1,d/2,w,z+h,2.0,.35,'roof') if False else None
    p.poly([(-w/2-.3,y0+.1,z+h),(w/2+.3,y0+.1,z+h),(0,y0+.1,z+h+2.0)],(0,.2,0),'plank'); p.poly([(-w/2-.3,d/2,z+h),(w/2+.3,d/2,z+h),(0,d/2,z+h+2.0)],(0,-.2,0),'plank')
    for s in(-1,1): p.poly([(s*(w/2+.45),y0+.1,z+h-.12),(0,y0+.1,z+h+2.12),(0,y0+.1,z+h+2.26),(s*(w/2+.45),y0+.1,z+h+.04)],(0,d+.25,0),'roof')
    chimney(p,-3.6,3.4,z+h,z+h+2.9); barrel(p,-4.9,y0-1.9,z); barrel(p,-4.3,y0-2.0,z,.25,.7); chair(p,3.4,y0-1.0,z,3.1); chair(p,4.4,y0-1.1,z,2.8); lamp(p,-1.35,y0-.25,z+2.2); lamp(p,1.35,y0-.25,z+2.2)
    # ---- inside: floor, bar, shelves, tables, piano, stove, lamps
    I.box((0,0,z-.05),(w-.3,d-.3,.1),'plank'); I.box((0,0,z+3.35),(w-.3,d-.3,.1),'plank')
    for k in range(7): I.box((-w/2+.9+k*1.55,0,z+3.22),(.16,d-.3,.2),'wood')
    for ax,c,a0,a1 in(('x',d/2-.18,-w/2+.2,w/2-.2),('y',-w/2+.18,y0+.2,d/2-.2),('y',w/2-.18,y0+.2,d/2-.2)): 
        q=((a0+a1)/2,c,z+.5) if ax=='x' else (c,(a0+a1)/2,z+.5); I.box(q,(a1-a0,.05,1.0) if ax=='x' else (.05,a1-a0,1.0),'wood'); q=(q[0],q[1],z+1.03); I.box(q,(a1-a0,.09,.07) if ax=='x' else (.09,a1-a0,.07),'wood',.01)
    bx=-3.2; I.box((bx,2.4,z+.55),(.62,5.6,1.1),'wood',.01); I.box((bx,2.4,z+1.13),(.82,5.8,.07),'wood',.02); I.cyl((bx+.46,-.3,z+.18),(bx+.46,5.1,z+.18),.03,'brass',10)
    for k in range(6): I.box((bx+.325,.1+k*.92,z+.55),(.03,.72,.72),'red',.01)
    I.box((-w/2+.42,2.4,z+.5),(.45,5.4,1.0),'wood',.01); I.box((-w/2+.24,2.4,z+1.95),(.06,3.0,1.35),'steel'); 
    for zz in(1.25,1.65,2.05,2.45):
        for a,b in((-.35,.85),(3.95,5.1)): I.box((-w/2+.36,(a+b)/2,z+zz),(.3,b-a,.035),'wood')
        for k in range(16):
            yy=-.3+k*.15 if k<8 else 3.98+(k-8)*.15
            if random.random()<.9: bottle(I,-w/2+.36+random.uniform(-.05,.05),yy,z+zz+.02,random.choice(['paint','brass','red','paint','cream','black']),random.uniform(.8,1.05))
    for yy in(.9,3.9): I.box((-w/2+.30,yy,z+1.95),(.16,.12,1.6),'wood',.02)
    I.box((-w/2+.30,2.4,z+2.78),(.2,3.3,.16),'wood',.03)
    for k in range(7): bottle(I,bx+random.uniform(-.2,.2),.3+k*.75,z+1.17,random.choice(['paint','brass','red']),.9)
    for k in range(4): I.lathe([(0,0),(0,.16),(.03,.16),(.06,.035),(.70,.035),(.72,.17),(.77,.17),(.77,0)],(bx+.95,.4+k*1.3,z),(0,0,1),'wood',12)
    for tx,ty in((1.4,-3.3),(3.6,-1.2),(1.5,.9),(3.6,3.2)):
        table(I,tx,ty,z,.55); a0=random.random()*3
        for k in range(4 if ty<2 else 3): a=a0+k*math.pi/2; chair(I,tx+math.cos(a)*.95,ty+math.sin(a)*.95,z,a-math.pi/2)
        bottle(I,tx+.1,ty,z+.76,'brass',.9); [I.cyl((tx+random.uniform(-.35,.35),ty+random.uniform(-.35,.35),z+.76),(tx+random.uniform(-.35,.35)*0+tx*0+0,0,0),.0,'glass') if False else None]
        for k in range(5): I.box((tx+random.uniform(-.3,.3),ty+random.uniform(-.3,.3),z+.765),(.06,.09,.004),'white',0,M.Rotation(random.random()*3,4,'Z'))
    I.lathe([(0,.0),(0,.15),(.03,.15),(.06,.03),(.42,.03),(.44,.18),(.50,.18),(.50,0)],(4.2,4.16,z),(0,0,1),'wood',14)      # piano stool
    I.box((4.2,5.3,z+.62),(1.5,.6,1.25),'wood',.02); I.box((4.2,4.93,z+.74),(1.4,.3,.06),'wood',.01); I.box((4.2,4.86,z+.785),(1.25,.16,.02),'white'); [I.box((3.63+k*.098,4.9,z+.80),(.035,.10,.02),'black') for k in range(13)]
    I.lathe([(.12,.0),(.12,.26),(.3,.32),(.62,.30),(.72,.22),(.78,.24),(.8,0)],(-.6,4.6,z),(0,0,1),'iron',18); I.cyl((-.6,4.6,z+.78),(-.6,4.6,z+3.3),.07,'iron',10); [I.cyl((-.6+a*.18,4.6+b*.18,z),(-.6+a*.18,4.6+b*.18,z+.16),.02,'iron',6) for a in(-1,1) for b in(-1,1)]
    for lx,ly in((1.6,-2.4),(2.6,1.6),(-3.2,1.2),(-3.2,3.8)): I.cyl((lx,ly,z+2.75),(lx,ly,z+3.3),.012,'brass',6); lamp(I,lx,ly,z+2.38)
    for x,yy,W,H in((w/2-.2,0,1.4,.9),(w/2-.2,3.4,.8,1.0)): I.box((x,yy,z+2.0),(.04,W,H),'brass',.01); I.box((x-.025,yy,z+2.0),(.02,W-.14,H-.14),'canvas')
    return finish([p,I]+swing,O+'saloon.glb',samples=24,dist=2.2)
def store():
    reset(); random.seed(5); p=Part('body'); I=Part('inside'); w,d,h,z=9.0,11.0,3.6,.45; y0=-d/2; H=[(-.65,.65,z,z+2.5),(-3.8,-1.3,z+.6,z+2.6),(1.3,3.8,z+.6,z+2.6)]
    shell(p,w,d,h,H,[(-1,0,z+1.1,z+2.4)],[],ext='cream',trim='paint',z=z); siding(p,'x',y0-.14,-w/2-.1,w/2+.1,z+h-.05,z+h+1.7,-1,'cream'); p.box((0,y0-.03,z+h+.82),(w+.2,.2,1.75),'plank'); cornice(p,-w/2-.1,w/2+.1,y0-.16,z+h+1.8,'paint',9); p.box((0,y0-.2,z+h+.78),(6.4,.08,1.0),'paint',.02); p.quad([(-3.05,y0-.25,z+h+.36),(3.05,y0-.25,z+h+.36),(3.05,y0-.25,z+h+1.12),(-3.05,y0-.25,z+h+1.12)],'sign')
    for x in(-2.9,2.9): sash(p,'x',x,d/2,z+1.8,.9,1.2,1)
    rdoor(p,'x',0,d/2,z,1.1,2.2,1,'wood'); p.box((0,d/2+.5,z/2),(1.8,1.0,z),'stone',.02); crate(p,1.6,d/2+.5,0,.7,.1); crate(p,1.75,d/2+.55,.7,.5,.5); crate(p,-1.7,d/2+.5,0,.6,-.2)
    porch(p,-w/2,w/2,y0,2.4,z,2.75,'paint',4,False,brk=True); rdoor(p,'x',0,y0,z,1.3,2.5,-1,fr='paint',open_=True)
    for u0,u1,v0,v1 in H[1:]: sash(p,'x',(u0+u1)/2,y0,(v0+v1)/2,u1-u0,v1-v0,-1,fr='paint',bars=(2,1),pane='pane')
    for sg in(-1,1): sash(p,'y',-.5,sg*w/2,z+1.75,1.0,1.3,sg,fr='paint',pane='pane')
    p.poly([(-w/2-.3,y0+.1,z+h),(w/2+.3,y0+.1,z+h),(0,y0+.1,z+h+1.6)],(0,.2,0),'plank'); p.poly([(-w/2-.3,d/2,z+h),(w/2+.3,d/2,z+h),(0,d/2,z+h+1.6)],(0,-.2,0),'plank')
    for s in(-1,1): p.poly([(s*(w/2+.4),y0+.1,z+h-.1),(0,y0+.1,z+h+1.7),(0,y0+.1,z+h+1.84),(s*(w/2+.4),y0+.1,z+h+.05)],(0,d+.25,0),'roof')
    for q in((-3.9,-1.6,.6,.2),(-3.2,-1.8,.5,.6)): crate(p,q[0],y0+q[1]+.4,z,q[2],q[3])
    sack(p,-2.3,y0-.7,z,.3); sack(p,-2.2,y0-.75,z+.26,-.2); barrel(p,3.9,y0-.7,z); barrel(p,3.3,y0-.6,z,.26,.72); [p.cyl((2.4+.14*k,y0-.35,z),(2.4+.14*k,y0-.1,z+1.35),.016,'wood',6) for k in range(4)]; chimney(p,3.2,3.6,z+h,z+h+2.3)
    I.box((0,0,z-.05),(w-.3,d-.3,.1),'plank'); I.box((0,0,z+h-.1),(w-.3,d-.3,.1),'plank')
    for s in(-1,1):      # shelves full of goods on both long walls and the back
        for zz in(.12,.62,1.12,1.62,2.12,2.62):
            I.box((s*(w/2-.42),1.2,z+zz),(.45,7.4,.035),'wood')
            yy=-2.4
            while yy<4.7:
                k=random.choice(['tin','box','jar','bolt','book']); c=random.choice(['red','paint','cream','brass','canvas','white','plank','iron'])
                if k=='tin': r=random.uniform(.05,.09); I.cyl((s*(w/2-.42),yy+r,z+zz+.02),(s*(w/2-.42),yy+r,z+zz+.02+r*2.4),r,c,10); yy+=r*2+.03
                elif k=='box': q=random.uniform(.12,.3); I.box((s*(w/2-.42),yy+q/2,z+zz+.02+.13),(.3,q,.26),c,.006); yy+=q+.03
                elif k=='jar': I.lathe([(0,0),(0,.08),(.2,.08),(.24,.05),(.27,.06),(.28,0)],(s*(w/2-.42),yy+.08,z+zz+.02),(0,0,1),'glass',10); yy+=.2
                elif k=='bolt': I.cyl((s*(w/2-.6),yy+.09,z+zz+.11),(s*(w/2-.25),yy+.09,z+zz+.11),.085,c,10); yy+=.2
                else: I.box((s*(w/2-.42),yy+.13,z+zz+.09),(.28,.25,.14),c,.01); yy+=.3
        for yy in(-2.5,0,2.5,4.9): I.box((s*(w/2-.42),yy,z+1.4),(.46,.05,2.8),'wood')
    I.box((0,3.6,z+.48),(4.6,.65,.96),'wood',.01); I.box((0,3.6,z+.99),(4.8,.82,.06),'wood',.02); [I.box((-1.9+k*.95,3.26,z+.48),(.75,.03,.62),'cream',.01) for k in range(5)]
    I.box((1.4,3.6,z+1.2),(.42,.4,.36),'brass',.04); I.box((1.4,3.42,z+1.33),(.3,.03,.14),'white',.01); [I.lathe([(0,0),(0,.09),(.24,.09),(.30,.06),(.33,.07),(.34,0)],(-1.8+k*.25,3.65,z+1.02),(0,0,1),'glass',10) for k in range(4)]
    I.cyl((.3,3.6,z+1.02),(.3,3.6,z+1.45),.015,'brass',6); I.box((.3,3.6,z+1.45),(.5,.02,.02),'brass'); [I.lathe([(0,0),(0,.1),(.02,.11)],(.3+s*.24,3.6,z+1.2),(0,0,1),'brass',12) for s in(-1,1)]
    barrel(I,-1.5,-1.4,z); barrel(I,-2.1,-1.0,z); sack(I,1.6,-1.6,z,.4); sack(I,1.7,-1.5,z+.26,.1); sack(I,2.3,-1.2,z,1.2); crate(I,1.7,.4,z,.55,.2); crate(I,-1.8,.8,z,.6,-.15); crate(I,-1.75,.85,z+.6,.45,.3)
    for lx,ly in((0,-1.5),(0,2.2)): I.cyl((lx,ly,z+2.65),(lx,ly,z+h-.1),.012,'brass',6); lamp(I,lx,ly,z+2.28)
    for k in range(5): I.cyl((-1.2+k*.6,1.2,z+2.75),(-1.2+k*.6,1.2,z+h-.1),.008,'iron',5); I.lathe([(0,.0),(.03,.13),(.2,.15),(.22,.15)],(-1.2+k*.6,1.2,z+2.55),(0,0,1),random.choice(['iron','steel','brass']),12)
    return finish([p,I],O+'store.glb',samples=24,dist=2.0)
def stable():
    reset(); random.seed(8); p=Part('body'); I=Part('inside'); w,d,h=12.0,16.0,4.2; y0=-d/2; z=.1; H=[(-2.0,2.0,z,z+3.6)]
    wall(p,'x',y0,-w/2,w/2,z,z+h,H,'plank'); wall(p,'x',d/2,-w/2,w/2,z,z+h,H,'plank'); 
    for s in(-1,1): wall(p,'y',s*w/2,y0,d/2,z,z+h,[(yy-.6,yy+.6,z+1.4,z+2.5) for yy in(-5.5,-1.8,1.9,5.6)],'plank')
    for s in(-1,1):
        for yy in(-5.5,-1.8,1.9,5.6): [p.box((s*(w/2+.04),yy+a*.65,z+1.95),(.12,.12,1.3),'white') for a in(-1,1)]; [p.box((s*(w/2+.04),yy,z+1.95+a*.6),(.12,1.4,.12),'white') for a in(-1,1)]
    for k in range(int(w/.3)+1):
        for yy,sg in((y0,-1),(d/2,1)):
            x=-w/2+k*.3; top=z+h+(1-abs(x)/(w/2))*3.4
            if abs(x)<2.0: p.box((x,yy+sg*.1,(z+3.6+top)/2),(.05,.05,top-z-3.6),'plank')
            else: p.box((x,yy+sg*.1,(z+top)/2),(.05,.05,top-z),'plank')
    for yy in(y0,d/2): p.poly([(-w/2,yy-.08,z+h),(w/2,yy-.08,z+h),(3.4,yy-.08,z+h+2.6),(0,yy-.08,z+h+3.6),(-3.4,yy-.08,z+h+2.6)],(0,.16,0),'plank')
    for s in(-1,1):
        p.poly([(s*(w/2+.5),y0-.5,z+h-.25),(s*3.4,y0-.5,z+h+2.62),(s*3.4,y0-.5,z+h+2.76),(s*(w/2+.5),y0-.5,z+h-.10)],(0,d+1.0,0),'roof'); p.poly([(s*3.4,y0-.5,z+h+2.62),(0,y0-.5,z+h+3.66),(0,y0-.5,z+h+3.80),(s*3.4,y0-.5,z+h+2.76)],(0,d+1.0,0),'roof')
    p.box((0,y0-.14,z+h+1.4),(1.5,.1,1.6),'red',.01); [p.box((a*.72,y0-.2,z+h+1.4),(.12,.06,1.6),'white') for a in(-1,1)]; [p.box((0,y0-.2,z+h+1.4+a*.76),(1.5,.06,.12),'white') for a in(-1,1)]; p.box((0,y0-.9,z+h+2.9),(.18,1.8,.2),'wood'); p.cyl((0,y0-1.5,z+h+2.0),(0,y0-1.5,z+h+2.8),.015,'iron',5)
    p.box((0,y0-.12,z+4.05),(4.8,.08,.75),'white',.02); p.quad([(-2.3,y0-.17,z+3.75),(2.3,y0-.17,z+3.75),(2.3,y0-.17,z+4.34),(-2.3,y0-.17,z+4.34)],'sign')
    for s in(-1,1):       # big doors, slid open
        p.box((s*3.15,y0-.2,z+1.8),(2.1,.09,3.5),'red',.01); [p.box((s*3.15+a*.98,y0-.26,z+1.8),(.14,.05,3.5),'white') for a in(-1,1)]; [p.box((s*3.15,y0-.26,z+1.8+a*1.68),(2.1,.05,.14),'white') for a in(-1,0,1)]; R=M.Rotation(s*.72,4,'Y'); p.box((s*3.15,y0-.255,z+.92),(.12,.04,2.4),'white',0,R)
    p.box((0,y0-.24,z+3.72),(8.6,.06,.08),'iron')
    I.box((0,0,z-.08),(w-.04,d-.04,.12),'canvas')
    for s in(-1,1):
        for k in range(5): I.box((s*(w/2-1.7),y0+.7+k*3.65,z+.75),(3.2,.08,1.5),'plank'); I.box((s*2.75,y0+.7+k*3.65,z+1.9),(.2,.2,3.9),'wood',.01)
        for k in range(4):
            yy=y0+.7+(k+.5)*3.65; I.box((s*2.75,yy+.6,z+.65),(.07,2.3,1.2),'plank'); I.box((s*2.70,yy+.6,z+1.27),(.12,2.4,.09),'wood',.01); I.box((s*(w/2-.4),yy,z+.75),(.5,1.6,.45),'wood',.02); I.box((s*(w/2-.4),yy,z+1.0),(.4,1.5,.12),'canvas',.05)
    for k in range(6): I.box((random.uniform(-5,5),random.uniform(-6,6),z+3.9),(1.1,.6,.5),'canvas',.05,M.Rotation(random.random()*3,4,'Z'))
    I.box((0,0,z+3.6),(w-.3,d-.3,.1),'plank'); barrel(I,2.2,y0+1,z); I.box((-3.9,y0+.17,z+1.95),(2.2,.05,.14),'wood',.01); [(I.cyl((x,y0+.17,z+1.95),(x,y0+.36,z+1.99),.02,'wood',6),I.lathe([(-.05,.17),(-.02,.225),(.03,.225),(.06,.17),(.03,.12),(-.02,.12),(-.05,.17)],(x,y0+.27,z+1.80),(0,1,.12),'black',14)) for x in(-4.6,-3.9,-3.2)]      # horse collars on their pegs
    return finish([p,I],O+'stable.glb',samples=16,dist=2.5)
def church():
    reset(); p=Part('body'); w,d,h,z=8.0,14.0,4.6,.4; y0=-d/2; W=[(yy-.45,yy+.45,z+1.2,z+3.2) for yy in(-4,-1,2,5)]
    shell(p,w,d,h,[(-.8,.8,z,z+2.7)],W,[],ext='white',z=z)
    for s in(-1,1):
        for yy in(-4,-1,2,5): sash(p,'y',yy,s*w/2,z+2.2,.9,2.0,s,bars=(1,3)); p.poly([(s*(w/2+.03),yy-.5,z+3.25),(s*(w/2+.03),yy+.5,z+3.25),(s*(w/2+.03),yy,z+3.95)],(s*.1,0,0),'white')
    for yy in(y0,d/2): p.poly([(-w/2,yy-.08,z+h),(w/2,yy-.08,z+h),(0,yy-.08,z+h+3.6)],(0,.16,0),'plank'); 
    for k in range(17):
        zz=z+h+.1+k*.2; hw=(w/2)*(1-(k*.2+.1)/3.6)
        for yy,sg in((y0,-1),(d/2,1)): siding(p,'x',yy+sg*.09,-hw,hw,zz-.1,zz+.1,sg,'white',.2)
    for s in(-1,1): p.poly([(s*(w/2+.45),y0-.35,z+h-.4),(0,y0-.35,z+h+3.6),(0,y0-.35,z+h+3.78),(s*(w/2+.45),y0-.35,z+h-.2)],(0,d+.7,0),'roof')
    rdoor(p,'x',0,y0,z,1.6,2.7,-1,'wood'); p.box((0,y0-.7,z-.15),(2.8,1.4,.3),'stone',.02); p.box((0,y0-1.6,z-.32),(3.2,.6,.2),'stone',.02); p.lathe([(0,.0),(0,.55),(.05,.62),(.10,.55),(.1,0)],(0,y0-.05,z+4.6),(0,-1,0),'white',24); p.lathe([(.06,.5),(.08,0)],(0,y0-.05,z+4.6),(0,-1,0),'glass',24)
    tz=z+h+2.2; p.box((0,y0+1.4,tz+1.0),(2.3,2.3,2.6),'plank'); [siding(p,a,(y0+1.4+b*1.15) if a=='x' else b*1.15,(-1.15 if a=='x' else y0+.25),(1.15 if a=='x' else y0+2.55),tz-.3,tz+2.3,b,'white') for a in 'xy' for b in(-1,1)]; p.box((0,y0+1.4,tz+2.35),(2.7,2.7,.14),'white',.02)
    for a in(-1,1):
        for b in(-1,1): p.box((a*.95,y0+1.4+b*.95,tz+3.2),(.2,.2,1.6),'white',.01)
    p.lathe([(0,.0),(0,.45),(.1,.40),(.45,.28),(.6,.08),(.62,0)],(0,y0+1.4,tz+2.9),(0,0,1),'brass',16); p.box((0,y0+1.4,tz+4.05),(2.6,2.6,.14),'white',.02); p.lathe([(0,1.75),(5.4,.03)],(0,y0+1.4,tz+4.1),(0,0,1),'roof',4,math.pi/4,math.pi/4+2*math.pi); p.box((0,y0+1.4,tz+9.9),(.07,.07,1.1),'brass'); p.box((0,y0+1.4,tz+10.05),(.5,.07,.07),'brass')
    return finish([p],O+'church.glb',samples=16,dist=2.2)
def hotel():
    reset(); p=Part('body'); w,d,h,z=13.0,11.0,9.4,.45; y0=-d/2; shell(p,w,d,h,[(-.8,.8,z,z+2.6)],[],[],ext='paint',z=z)
    for f in range(3):
        for k,x in enumerate((-5,-3,3,5) if f==0 else (-5.1,-3.06,-1.02,1.02,3.06,5.1)): sash(p,'x',x,y0,z+1.75+f*3.1,1.05 if f else 1.4,1.7,-1,sh='red' if f else None)
        for s in(-1,1):
            for yy in(-3.6,-1.2,1.2,3.6): sash(p,'y',yy,s*w/2,z+1.75+f*3.1,.95,1.6,s)
    rdoor(p,'x',0,y0,z,1.6,2.6,-1,'wood',glass=True); porch(p,-w/2,w/2,y0,2.8,z,2.9,posts=8,gap=0.0,brk=True); zz=z+3.95
    for f in range(3):      # the back: windows, a kitchen door and outside stairs
        for x in (-5.1,-3.06,-1.02,1.02,3.06,5.1):
            if f>0 or abs(x)>2: sash(p,'x',x,d/2,z+1.75+f*3.1,.95,1.6,1)
    rdoor(p,'x',0,d/2,z,1.1,2.2,1,'wood'); p.box((0,d/2+.5,z/2),(1.8,1.0,z),'stone',.02); p.box((0,d/2+.55,z+2.55),(2.2,1.1,.08),'roof',.01); [p.box((s_*1.0,d/2+.5,z+2.3),(.08,.9,.08),'wood') for s_ in(-1,1)]
    for s_ in(-1,1): p.cyl((s_*(w/2-.12),d/2+.12,z),(s_*(w/2-.12),d/2+.12,z+h),.06,'iron',8)
    p.box((0,y0-1.4,zz),(w,2.6,.1),'plank'); [p.box((x,y0-2.6,zz+.5),(.1,.1,1.0),'white') for x in(-6.4,-4.3,-2.1,0,2.1,4.3,6.4)]; p.box((0,y0-2.6,zz+1.0),(w,.08,.07),'white'); [p.cyl((-6.4+k*.2,y0-2.6,zz+.1),(-6.4+k*.2,y0-2.6,zz+1.0),.016,'white',5) for k in range(65)]
    p.box((0,0,z+h+.3),(w+.3,d+.3,.6),'plank'); cornice(p,-w/2-.1,w/2+.1,y0-.1,z+h+.6,n=15); [p.box((s*(w/2+.15),0,z+h+.62),(.4,d+.3,.2),'white',.03) for s in(-1,1)]; p.box((0,0,z+h+.7),(w,d,.1),'roof'); p.box((0,y0-.25,z+h-.35),(6.2,.08,.8),'white',.02); p.quad([(-3,y0-.31,z+h-.68),(3,y0-.31,z+h-.68),(3,y0-.31,z+h-.02),(-3,y0-.31,z+h-.02)],'sign')
    chimney(p,4,2,z+h,z+h+2.6); chimney(p,-4,2,z+h,z+h+2.6); [chair(p,x,y0-1.2,z,3.1) for x in(-4.8,-3.9,3.6,4.6)]; [lamp(p,s*1.15,y0-.25,z+2.2) for s in(-1,1)]
    return finish([p],O+'hotel.glb',samples=16,dist=2.2)
def smithy():
    reset(); random.seed(4); p=Part('body'); w,d,h,z=8.5,8.0,3.4,.1; y0=-d/2; wall(p,'x',d/2,-w/2,w/2,z,z+h,[],'plank'); [wall(p,'y',s*w/2,y0+1.5,d/2,z,z+h,[(1,2.2,z+1.2,z+2.3)] if s>0 else [],'plank') for s in(-1,1)]; [p.box((x,y0+.2,z+h/2),(.24,.24,h),'wood',.02) for x in(-w/2+.1,-1.4,1.4,w/2-.1)]; p.box((0,y0+.2,z+h+.1),(w+.2,.26,.26),'wood',.01)
    for yy in(y0,d/2): p.poly([(-w/2,yy,z+h+.2),(w/2,yy,z+h+.2),(0,yy,z+h+2.4)],(0,.14,0),'plank')
    for s in(-1,1): p.poly([(s*(w/2+.5),y0-.5,z+h-.05),(0,y0-.5,z+h+2.4),(0,y0-.5,z+h+2.54),(s*(w/2+.5),y0-.5,z+h+.1)],(0,d+1,0),'roof')
    p.box((0,0,z-.06),(w,d,.1),'stone'); p.box((-2.4,2.6,z+.45),(2.0,1.5,.9),'brick',.02); p.box((-2.4,2.6,z+.92),(1.3,.9,.08),'coal'); p.box((-2.4,2.6,z+.97),(.7,.5,.05),'glow'); p.poly([(-3.4,1.85,z+1.7),(-1.4,1.85,z+1.7),(-2.0,1.85,z+3.0),(-2.8,1.85,z+3.0)],(0,1.5,0),'brick'); chimney(p,-2.4,2.7,z+2.8,z+h+3.6,.8)
    p.cyl((.2,.6,z),(.2,.6,z+.62),.26,'wood',14); p.box((.2,.6,z+.70),(.5,.22,.16),'iron',.03); p.box((.2,.6,z+.86),(.75,.2,.14),'iron',.03); p.lathe([(0,.10),(.38,.01)],(.55,.6,z+.86),(1,0,0),'iron',10); barrel(p,1.9,1.9,z); p.box((3.4,1.6,z+.9),(.8,3.0,.1),'wood',.01); [p.box((3.4+a*.3,1.6+b*1.35,z+.43),(.1,.1,.86),'wood') for a in(-1,1) for b in(-1,1)]
    for k in range(7): x=-.9+k*.35; p.cyl((x,d/2-.18,z+1.5),(x,d/2-.18,z+2.2),.02,'iron',6); p.box((x,d/2-.2,z+2.25),(.16,.08,.1),'iron')
    for k in range(9): a=k/8*math.pi; p.box((2.4+math.cos(a)*.10+0,d/2-.12,z+2.2+math.sin(a)*.12),(.04,.03,.04),'iron')
    p.lathe([(-.05,.62),(.05,.62),(.05,.55),(-.05,.55),(-.05,.62)],(-3.7,y0-.1,z+.62),(.25,1,0),'wood',22); [p.cyl((-3.7,y0-.1,z+.62),(-3.7+math.cos(k*math.pi/5)*.57*.97,y0-.1,z+.62+math.sin(k*math.pi/5)*.57),.02,'wood',5) for k in range(10)]; p.box((0,y0-.35,z+h+1.0),(3.6,.08,.7),'white',.02); p.quad([(-1.7,y0-.40,z+h+.72),(1.7,y0-.40,z+h+.72),(1.7,y0-.40,z+h+1.28),(-1.7,y0-.40,z+h+1.28)],'sign')
    return finish([p],O+'smithy.glb',samples=16,dist=2.2)
def barn():
    reset(); p=Part('body'); w,d,h,z=10.0,14.0,4.0,.1; y0=-d/2
    for yy,sg in((y0,-1),(d/2,1)):
        wall(p,'x',yy,-w/2,w/2,z,z+h,[],'red'); p.poly([(-w/2,yy-.08,z+h),(w/2,yy-.08,z+h),(2.9,yy-.08,z+h+2.6),(0,yy-.08,z+h+3.7),(-2.9,yy-.08,z+h+2.6)],(0,.16,0),'red')
        for k in range(int(w/.32)+1): x=-w/2+k*.32; t=z+h+(3.7-1.1*abs(x)/2.9 if abs(x)<2.9 else 2.6*(1-(abs(x)-2.9)/(w/2-2.9))); p.box((x,yy+sg*.1,(z+t)/2),(.05,.05,t-z),'red')
        p.box((0,yy+sg*.13,z+1.7),(3.6,.08,3.4),'red',.01)
        for a in(-1,1):
            [p.box((a*.9+b*.86,yy+sg*.19,z+1.7),(.13,.05,3.4),'white') for b in(-1,1)]; [p.box((a*.9,yy+sg*.19,z+1.7+b*1.63),(1.8,.05,.13),'white') for b in(-1,1)]; [p.box((a*.9,yy+sg*.185,z+1.7),(.12,.04,3.55),'white',0,M.Rotation(b*.47,4,'Y')) for b in(-1,1)]
        p.box((0,yy+sg*.13,z+h+1.5),(1.3,.08,1.3),'dark',.01); [p.box((b*.66,yy+sg*.17,z+h+1.5),(.12,.05,1.4),'white') for b in(-1,1)]; [p.box((0,yy+sg*.17,z+h+1.5+b*.66),(1.4,.05,.12),'white') for b in(-1,1)]
    for s in(-1,1):
        wall(p,'y',s*w/2,y0,d/2,z,z+h,[],'red'); [p.box((s*(w/2+.1),y0+k*.32,z+h/2),(.05,.05,h),'red') for k in range(int(d/.32)+1)]; [sash(p,'y',yy,s*(w/2+.08),z+2.0,.8,.8,s) for yy in(-4,0,4)]
        p.poly([(s*(w/2+.45),y0-.45,z+h-.28),(s*2.9,y0-.45,z+h+2.62),(s*2.9,y0-.45,z+h+2.76),(s*(w/2+.45),y0-.45,z+h-.12)],(0,d+.9,0),'roof'); p.poly([(s*2.9,y0-.45,z+h+2.62),(0,y0-.45,z+h+3.76),(0,y0-.45,z+h+3.9),(s*2.9,y0-.45,z+h+2.76)],(0,d+.9,0),'roof')
    p.box((0,0,z+h+4.2),(1.1,1.1,.9),'white',.02); p.lathe([(0,.95),(.7,.05)],(0,0,z+h+4.6),(0,0,1),'roof',4,math.pi/4,math.pi/4+2*math.pi)
    return finish([p],O+'barn.glb',samples=14,dist=2.4)
def shed():
    # the father's engine shed: a leaning wooden house for one dead engine
    reset(); random.seed(12); p=Part('body'); I=Part('inside'); w,d,h,z=8.0,23.0,5.4,.0; y0=-d/2; wall(p,'x',d/2,-w/2,w/2,z,z+h,[],'plank'); wall(p,'x',y0,-w/2,w/2,z,z+h,[(-2.6,2.6,z,z+5.0)],'plank')
    for s in(-1,1):
        wall(p,'y',s*w/2,y0,d/2,z,z+h,[(yy-1.0,yy+1.0,z+2.0,z+3.6) for yy in(-7,0,7)],'plank'); 
        for yy in(-7,0,7): sash(p,'y',yy,s*w/2,z+2.8,2.0,1.6,s,fr='plank',bars=(3,1),pane='pane')
        for k in range(int(d/.36)): 
            yy=y0+k*.36
            if any(abs(yy-q)<1.15 for q in(-7,0,7)): p.box((s*(w/2+.1),yy,z+.95),(.05,.06,1.9),'plank'); p.box((s*(w/2+.1),yy,z+4.6),(.05,.06,1.6),'plank')
            elif random.random()<.94: p.box((s*(w/2+.1),yy,z+h/2),(.05,.06,h),'plank')
        L=[(s*(w/2+.45),h-.25),(0,h+2.5)]; k=0; yy=y0-.5
        while yy<d/2+.5:      # roof boards, a few gone
            if random.random()<.96: p.poly([(L[0][0],yy,z+L[0][1]),(0,yy,z+L[1][1]),(0,yy,z+L[1][1]+.08),(L[0][0],yy,z+L[0][1]+.08)],(0,.47,0),'roof')
            yy+=.5
    for yy in(y0,d/2): p.poly([(-w/2,yy-.07,z+h),(w/2,yy-.07,z+h),(0,yy-.07,z+h+2.45)],(0,.14,0),'plank')
    for k in range(6): yy=y0+.4+k*(d-.8)/5; I.box((0,yy,z+h+.05),(w-.3,.2,.24),'wood',.01); [I.box((s*(w/2-.2),yy,z+h/2),(.2,.2,h),'wood',.01) for s in(-1,1)]; I.box((0,yy,z+h+1.2),(.16,.16,2.2),'wood')
    p.box((-3.95,y0-1.35,z+2.5),(.12,2.6,4.9),'plank',.01) if False else None
    for s in(-1,1): R=M.Rotation(s*1.9,4,'Z'); c=V((s*2.6,y0,0))+R@V((-s*1.28,0,0)); p.box((c.x,c.y-.05,z+2.45),(2.55,.10,4.85),'plank',.01,R); [p.box((c.x,c.y-.05,z+q),(2.5,.17,.18),'wood',.01,R) for q in(.6,2.4,4.3)]
    I.box((0,0,z-.04),(w-.2,d-.2,.08),'canvas'); I.box((w/2-.75,4.5,z+.9),(.9,5.0,.1),'wood',.01); [I.box((w/2-.75+a*.35,4.5+b*2.3,z+.42),(.1,.1,.85),'wood') for a in(-1,1) for b in(-1,1)]
    for k in range(12): I.box((w/2-.75+random.uniform(-.3,.3),2.4+k*.37,z+1.0),(random.uniform(.1,.35),random.uniform(.05,.14),random.uniform(.04,.14)),random.choice(['iron','steel','wood','brass','iron']),.01,M.Rotation(random.random()*3,4,'Z'))
    for k in range(9): I.cyl((w/2-.16,2.6+k*.45,z+1.6),(w/2-.16,2.6+k*.45+.05,z+2.0+.3*(k%3)),.022,'iron',6)
    barrel(I,-w/2+.6,-6,z); barrel(I,-w/2+.65,-5.3,z,.26,.75); crate(I,-w/2+.7,-3.9,z,.6,.2); crate(I,-w/2+.75,3,z,.65,.1); sack(I,-w/2+.8,5,z,1.3); I.box((-w/2+.4,8,z+1.2),(.08,2.6,.3),'wood',.01); lamp(I,w/2-.6,2.0,z+.95)
    return finish([p,I],O+'shed.glb',samples=20,dist=2.4)
def warehouse():
    reset(); p=Part('body'); w,d,h,z=22.0,11.0,5.2,.9; y0=-d/2; p.box((0,0,z/2-.3),(w+.2,d+.2,z+.6),'stone',.02); holes=[(x-1.3,x+1.3,z,z+3.2) for x in(-7,0,7)]
    for yy,sg in((y0,-1),(d/2,1)): wall(p,'x',yy,-w/2,w/2,z,z+h,[],'brick',.3); [p.box((x,yy+sg*.18,z+1.6),(2.6,.12,3.2),'paint',.01) for x in(-7,0,7)]; [[p.box((x+a*1.2,yy+sg*.26,z+1.6),(.16,.06,3.2),'wood') for a in(-1,1)] for x in(-7,0,7)]; [p.box((x,yy+sg*.2,z+3.35),(3.0,.24,.3),'stone',.02) for x in(-7,0,7)]; [sash(p,'x',x,yy+sg*.15,z+4.3,1.2,.9,sg,bars=(2,0)) for x in(-3.5,3.5)]; [p.box((x,yy+sg*.2,z+h/2),(.5,.2,h),'brick') for x in(-10.7,-3.5-1.8,3.5+1.8,10.7)]
    for s in(-1,1): wall(p,'y',s*w/2,y0,d/2,z,z+h,[],'brick',.3); p.poly([(s*(w/2-.15),y0,z+h),(s*(w/2-.15),d/2,z+h),(s*(w/2-.15),0,z+h+2.6)],(s*.3,0,0),'brick'); p.poly([(-w/2-.4,s*(d/2+.5),z+h-.2),(-w/2-.4,0,z+h+2.6),(-w/2-.4,0,z+h+2.75),(-w/2-.4,s*(d/2+.5),z+h)],(w+.8,0,0),'roof')
    p.box((0,y0-1.4,z-.1),(w,2.6,.2),'plank'); [p.box((x,y0-2.5,z/2-.1),(.25,.25,z),'wood') for x in range(-10,11,4)]; p.poly([(-w/2,y0-2.9,z+3.6),(-w/2,y0,z+4.1),(-w/2,y0,z+4.2),(-w/2,y0-2.9,z+3.7)],(w,0,0),'roof'); random.seed(2); [crate(p,random.uniform(-10,10),y0-1.0,z,random.uniform(.5,.8),random.random()) for k in range(9)]; [barrel(p,-3.6+k*.62,y0-1.1,z) for k in range(4)]
    p.box((0,y0-.32,z+h-.55),(7,.08,.8),'white',.02); p.quad([(-3.4,y0-.37,z+h-.88),(3.4,y0-.37,z+h-.88),(3.4,y0-.37,z+h-.22),(-3.4,y0-.37,z+h-.22)],'sign')
    return finish([p],O+'warehouse.glb',samples=14,dist=2.2)
def elevator():
    reset(); p=Part('body'); w,d,h=8.5,8.5,15.0; z=.2
    for ax,c,sg in(('x',-d/2,-1),('x',d/2,1),('y',-w/2,-1),('y',w/2,1)): wall(p,ax,c,-w/2,w/2,z,z+h,[],'red'); siding(p,ax,c+sg*.08,-w/2,w/2,z,z+h,sg,'red',.28)
    [p.poly([(s*(w/2+.4),-d/2-.4,z+h-.2),(s*2.2,-d/2-.4,z+h+2.6),(s*2.2,-d/2-.4,z+h+2.75),(s*(w/2+.4),-d/2-.4,z+h)],(0,d+.8,0),'roof') for s in(-1,1)]; [p.poly([(-w/2,yy,z+h),(w/2,yy,z+h),(2.2,yy,z+h+2.6),(-2.2,yy,z+h+2.6)],(0,.12,0),'red') for yy in(-d/2,d/2-.12)]
    p.box((0,0,z+h+3.9),(4.2,6.4,3.2),'red'); [siding(p,'y',s*2.1,-3.2,3.2,z+h+2.3,z+h+5.5,s,'red',.28) for s in(-1,1)]; [sash(p,'y',yy,s*2.12,z+h+4.2,.8,1.0,s) for s in(-1,1) for yy in(-1.6,1.6)]; [p.poly([(s*2.5,-3.6,z+h+5.4),(0,-3.6,z+h+7.0),(0,-3.6,z+h+7.15),(s*2.5,-3.6,z+h+5.55)],(0,7.2,0),'roof') for s in(-1,1)]; [p.poly([(-2.1,yy,z+h+5.5),(2.1,yy,z+h+5.5),(0,yy,z+h+6.9)],(0,.1,0),'red') for yy in(-3.2,3.1)]
    p.box((w/2+3.2,0,z+2.0),(6.4,5.0,4.0),'plank'); [p.poly([(w/2,s*2.9,z+3.8),(w/2,0,z+5.4),(w/2,0,z+5.5),(w/2,s*2.9,z+3.95)],(6.8,0,0),'roof') for s in(-1,1)]; p.box((w/2+3.2,-2.55,z+1.6),(3.2,.1,3.0),'white',.01); p.tube([(-1,-d/2-.2,z+9),(-1,-d/2-2.0,z+6.4),(-1,-d/2-2.6,z+4.4)],.16,'iron',10,.8); p.box((0,-d/2-.14,z+h-2.0),(6.8,.08,1.6),'white',.02); p.quad([(-3.3,-d/2-.20,z+h-2.7),(3.3,-d/2-.20,z+h-2.7),(3.3,-d/2-.20,z+h-1.3),(-3.3,-d/2-.20,z+h-1.3)],'sign')
    return finish([p],O+'elevator.glb',samples=12,dist=2.4)
def windpump():
    reset(); p=Part('body'); H=9.0; [p.tube([(a*1.4,b*1.4,0),(a*.25,b*.25,H)],.06,'wood',6) for a in(-1,1) for b in(-1,1)]
    for k in range(1,5):
        t=k/5; r=1.4-(1.15)*t; r2=1.4-1.15*(k-1)/5; z=H*t; z2=H*(k-1)/5
        for a,b in((1,1),(1,-1),(-1,-1),(-1,1)): c,e=(b,-a); p.cyl((a*r,b*r,z),(c*r,e*r,z),.03,'wood',5); p.cyl((a*r2,b*r2,z2),(c*r,e*r,z),.02,'wood',5)
    p.cyl((0,0,.0),(0,0,H),.03,'iron',6); p.lathe([(0,0),(0,1.3),(.05,1.32),(.7,1.32),(.7,1.26),(.1,1.26),(.1,0)],(2.6,0,0),(0,0,1),'wood',22); p.lathe([(.58,1.26),(.58,0)],(2.6,0,0),(0,0,1),'glass',22); p.tube([(0,0,1.0),(1.0,0,1.0),(1.7,0,.9)],.035,'iron',6)
    R_=Part('fan',(0,-.5,H+.3),None); p.box((0,.7,H+.3),(.05,2.0,.08),'iron'); p.poly([(0,1.2,H+.0),(0,2.4,H-.2),(0,2.4,H+.9),(0,1.2,H+.6)],(.03,0,0),'red'); p.box((0,0,H+.3),(.25,.7,.25),'iron',.03)
    for k in range(18): a=2*math.pi*k/18; c,s=math.cos(a),math.sin(a); u=V((c,0,s)); t=V((-s,0,c)); o=V((0,-.5,H+.3)); q=[o+u*.4-t*.05,o+u*.4+t*.05+V((0,.05,0)),o+u*1.35+t*.17+V((0,.12,0)),o+u*1.35-t*.17-V((0,.02,0))]; R_._add([tuple(x) for x in q],[(0,1,2,3),(3,2,1,0)],'steel')
    for r in(.7,1.2): R_.tube([(math.cos(2*math.pi*k/24)*r,-.48,H+.3+math.sin(2*math.pi*k/24)*r) for k in range(25)],.012,'iron',4)
    return finish([p,R_],O+'windpump.glb',samples=12,dist=2)
def farm():
    reset(); random.seed(6); p=Part('body'); w,d,h,z=9.5,7.0,5.6,.4; y0=-d/2; shell(p,w,d,h,[(-.6,.6,z,z+2.3)],[],[],ext='white',z=z); rh=2.7
    for f in range(2):
        for x in((-3,3) if f==0 else (-3,0,3)): sash(p,'x',x,y0,z+1.7+f*2.8,1.0,1.5,-1,sh='paint'); sash(p,'x',x,d/2,z+1.7+f*2.8,1.0,1.5,1)
        for s in(-1,1): [sash(p,'y',yy,s*w/2,z+1.7+f*2.8,.95,1.4,s) for yy in(-1.7,1.7)]
    for s in(-1,1): p.poly([(s*w/2-.08*s,y0,z+h),(s*w/2-.08*s,d/2,z+h),(s*w/2-.08*s,0,z+h+rh)],(s*.16,0,0),'plank'); [siding(p,'y',s*w/2+s*.09,-(d/2)*(1-(k*.2+.1)/rh),(d/2)*(1-(k*.2+.1)/rh),z+h+k*.2,z+h+k*.2+.2,s,'white',.2) for k in range(13)]; p.poly([(-w/2-.45,s*(d/2+.5),z+h-.38),(-w/2-.45,0,z+h+rh),(-w/2-.45,0,z+h+rh+.15),(-w/2-.45,s*(d/2+.5),z+h-.2)],(w+.9,0,0),'roof')
    rdoor(p,'x',0,y0,z,1.2,2.3,-1,'red'); porch(p,-w/2,w/2,y0,2.2,z,2.6,posts=4,gap=0.0); chimney(p,-3.4,0,z+h+1.2,z+h+rh+1.2); chimney(p,3.4,0,z+h+1.2,z+h+rh+1.2); chair(p,-3,y0-1.0,z,3.0); barrel(p,4.2,y0-.6,z,.25,.7)
    return finish([p],O+'farm.glb',samples=16,dist=2.2)
def small():
    reset(); p=Part('body'); [p.box((x,0,.55),(.14,.14,1.3),'wood',.02) for x in(-1.6,1.6)]; p.cyl((-1.8,0,1.05),(1.8,0,1.05),.055,'wood',8); [p.box((0,1.0+q*.26,.28),(2.6,.05,.5),'wood',.008) for q in(-1,1)]; [p.box((q*1.28,1.0,.28),(.05,.50,.5),'wood',.008) for q in(-1,1)]; p.box((0,1.0,.06),(2.5,.5,.05),'wood'); [p.box((q*.9,1.0,.03),(.12,.62,.08),'dark') for q in(-1,1)]; p.box((0,1.0,.43),(2.5,.47,.02),'paint'); finish([p],O+'hitch.glb',samples=12,dist=1.0)
    if len(sys.argv)>2 and sys.argv[2]=='hitch': return
    reset(); p=Part('body'); p.cyl((0,0,0),(0,0,1.25),.025,'wood',6); p.poly([(0,0,1.22),(.42,0,1.17),(.42,0,.95),(0,0,.92)],(0,.012,0),'red'); finish([p],O+'stake.glb',samples=8,dist=.5)
    reset(); random.seed(1); p=Part('body')      # a farm wagon
    p.box((0,0,1.0),(3.2,1.25,.08),'plank'); [p.box((0,s*.62,1.25),(3.2,.05,.45),'plank',.004) for s in(-1,1)]; [p.box((s*1.6,0,1.25),(.05,1.25,.45),'plank',.004) for s in(-1,1)]; [p.box((x,s*.67,1.2),(.07,.06,.6),'wood') for x in(-1.2,0,1.2) for s in(-1,1)]; p.box((0,0,.85),(2.6,.14,.14),'wood'); p.tube([(1.5,0,.72),(3.9,0,.8)],.045,'wood',7); p.box((1.35,0,1.75),(.4,1.2,.06),'wood',.01)
    for x,r in((-1.05,.62),(1.05,.50)):
        p.cyl((x,-.8,r),(x,.8,r),.05,'iron',8)
        for s in(-1,1): c=(x,s*.82,r); p.lathe([(-.04,r),(.04,r),(.04,r-.08),(-.04,r-.08),(-.04,r)],c,(0,1,0),'wood',26); p.lathe([(-.045,r+.012),(.045,r+.012)],c,(0,1,0),'iron',26); p.cyl((x,s*.72,r),(x,s*.94,r),.09,'wood',10); [p.cyl(c,(x+math.cos(k*math.pi/6)*(r-.04),s*.82,r+math.sin(k*math.pi/6)*(r-.04)),.02,'wood',5) for k in range(12)]
    finish([p],O+'cart.glb',samples=12,dist=1.2)
    for nm,f in(('barrel',lambda p:barrel(p,0,0,0)),('crate',lambda p:crate(p,0,0,0,.7)),('sacks',lambda p:[sack(p,0,0,0,.1),sack(p,.1,.5,0,-.1),sack(p,.05,.25,.27,.3)])): reset(); p=Part('body'); f(p); finish([p],O+nm+'.glb',samples=12,dist=1.0)
if __name__=='__main__':
    for n in sys.argv[1:]: n in globals() and globals()[n]()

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
def jar(p,x,y,z,m): p.lathe([(0,0),(0,.075),(.03,.08),(.17,.08),(.205,.055)],(x,y,z),(0,0,1),m,12); p.lathe([(.205,.055),(.225,.05),(.23,.06),(.262,.06),(.268,0)],(x,y,z),(0,0,1),'iron',12); p.box((x,y-.079,z+.10),(.075,.006,.07),'white')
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
    I.box((-w/2+.42,2.4,z+.5),(.45,5.4,1.0),'wood',.01); I.box((-w/2+.24,2.4,z+1.95),(.06,3.0,1.35),'steel'); I.box((-w/2+.22,2.4,z+1.12),(.05,3.0,.55),'wood'); 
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
    dy=y0+.08; p.box((0,dy,z+2.14),(1.3,.10,.08),'paint',.008); p.box((0,dy,z+2.33),(1.3,.012,.30),'pane'); D_=Part('swing1',(-.615,dy,z)); B=lambda x,zz,du,dt,dz,m,b=0,o=0: D_.box((x,dy+o,z+zz),(du,dt,dz),m,b)      # the door of the shop: glass above, a card on it
    [B(x,1.06,.12,.045,2.06,'paint',.006) for x in(-.555,.555)]; [B(0,zz,1.0,.045,dz,'paint',.006) for zz,dz in((.14,.24),(.90,.14),(2.03,.12))]; B(0,.52,1.0,.022,.62,'paint'); [B(0,.52,.80,.012,.44,'paint',.005,o) for o in(-.016,.016)]
    B(0,1.47,1.0,.010,1.0,'pane'); B(0,1.47,.03,.03,1.0,'paint'); [B(-.61,zz,.03,.055,.12,'brass',.004) for zz in(.3,1.1,1.8)]; B(.20,1.50,.26,.004,.17,'white',0,-.012)
    for o in(-1,1): D_.cyl((.555,dy+o*.02,z+1.0),(.555,dy+o*.065,z+1.0),.010,'brass',6); D_.lathe([(0,.012),(.012,.028),(.035,.030),(.048,.0)],(.555,dy+o*.055,z+1.0),(0,o,0),'brass',10)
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
                elif k=='jar': jar(I,s*(w/2-.42),yy+.08,z+zz+.02,random.choice(['red','fresh','dust','cream','bark','leaf','paint'])); yy+=.2
                elif k=='bolt': I.cyl((s*(w/2-.6),yy+.09,z+zz+.11),(s*(w/2-.25),yy+.09,z+zz+.11),.085,c,10); yy+=.2
                else: I.box((s*(w/2-.42),yy+.13,z+zz+.09),(.28,.25,.14),c,.01); yy+=.3
        for yy in(-2.5,0,2.5,4.9): I.box((s*(w/2-.42),yy,z+1.4),(.46,.05,2.8),'wood')
    I.box((0,3.6,z+.48),(4.6,.65,.96),'wood',.01); I.box((0,3.6,z+.99),(4.8,.82,.06),'wood',.02); [I.box((-1.9+k*.95,3.26,z+.48),(.75,.03,.62),'cream',.01) for k in range(5)]
    I.box((1.4,3.6,z+1.2),(.42,.4,.36),'brass',.04); I.box((1.4,3.42,z+1.33),(.3,.03,.14),'white',.01); [jar(I,-1.8+k*.25,3.65,z+1.02,['red','fresh','leaf','cream'][k%4]) for k in range(4)]
    I.cyl((.3,3.6,z+1.02),(.3,3.6,z+1.45),.015,'brass',6); I.box((.3,3.6,z+1.45),(.5,.02,.02),'brass'); [I.lathe([(0,0),(0,.1),(.02,.11)],(.3+s*.24,3.6,z+1.2),(0,0,1),'brass',12) for s in(-1,1)]
    barrel(I,-1.5,-1.4,z); barrel(I,-2.1,-1.0,z); sack(I,1.6,-1.6,z,.4); sack(I,1.7,-1.5,z+.26,.1); sack(I,2.3,-1.2,z,1.2); crate(I,1.7,.4,z,.55,.2); crate(I,-1.8,.8,z,.6,-.15); crate(I,-1.75,.85,z+.6,.45,.3)
    for lx,ly in((0,-1.5),(0,2.2)): I.cyl((lx,ly,z+2.65),(lx,ly,z+h-.1),.012,'brass',6); lamp(I,lx,ly,z+2.28)
    for k in range(5): I.cyl((-1.2+k*.6,1.2,z+2.75),(-1.2+k*.6,1.2,z+h-.1),.008,'iron',5); I.lathe([(0,.0),(.03,.13),(.2,.15),(.22,.15)],(-1.2+k*.6,1.2,z+2.55),(0,0,1),random.choice(['iron','steel','brass']),12)
    return finish([p,I,D_],O+'store.glb',samples=24,dist=2.0)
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
def pq(p,pts,nor,mat):      # one flat piece that is only ever seen from one side
    a,b,c=[V(q) for q in pts[:3]]; pts=pts if (b-a).cross(c-a).dot(V(nor))>0 else pts[::-1]; p.quad(pts,mat)
def lining(p,ax,c,sg,a0,a1,z0,z1,holes,mat,stripe=None):      # the inner face of a wall, papered, with its windows left open. sg = which way the room is
    us=sorted({a0,a1,*[min(a1,max(a0,h[i])) for h in holes for i in(0,1)]}); vs=sorted({z0,z1,*[min(z1,max(z0,h[i])) for h in holes for i in(2,3)]})
    def Q(u0,u1,v0,v1,o,m): P=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)]; pq(p,[(u,c+sg*o,v) if ax=='x' else (c+sg*o,u,v) for u,v in P],(0,sg,0) if ax=='x' else (sg,0,0),m)
    for u0,u1 in zip(us[:-1],us[1:]):
        v=None
        for v0,v1 in zip(vs[:-1],vs[1:]):
            if any(h[0]<(u0+u1)/2<h[1] and h[2]<(v0+v1)/2<h[3] for h in holes): continue
            Q(u0,u1,v0,v1,0,mat)
    if stripe:
        n=round((a1-a0)/.42)
        for k in range(n):
            u=a0+(k+.5)*(a1-a0)/n; w=.034; H=[h for h in holes if h[0]-w<u<h[1]+w]; cuts=[z0]+[q for h in sorted(H,key=lambda h:h[2]) for q in(h[2],h[3])]+[z1]
            for v0,v1 in zip(cuts[::2],cuts[1::2]):
                if v1-v0>.05: Q(u-w/2,u+w/2,v0,v1,.004,stripe)
def leg(p,c,w,d,h,m,R=None):      # an upright whose ends nobody ever sees
    R=R.to_3x3() if R else M.Identity(3); v=[V(c)+R@V((i*w/2,j*d/2,k*h/2)) for k in(-1,1) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; r=p._add(v,[(k,(k+1)%4,4+(k+1)%4,4+k) for k in range(4)],m); p.ex+=r[1]
def bx(p,ax,u,c,z,du,dt,dz,m,b=0): p.box((u,c,z) if ax=='x' else (c,u,z),(du,dt,dz) if ax=='x' else (dt,du,dz),m,b)
def panel(p,ax,c,sg,u,z,w,h,m='wood',o=.012,e=.025):      # a raised field on a board: a face and four slopes
    F=lambda a,b,q:(u+a,c+sg*q,z+b) if ax=='x' else (c+sg*q,u+a,z+b); n=(0,sg,0) if ax=='x' else (sg,0,0); a,b=w/2,h/2; O=[F(i*a,j*b,0) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; T=[F(i*(a-e),j*(b-e),o) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; pq(p,T,n,m); [pq(p,[O[k],O[(k+1)%4],T[(k+1)%4],T[k]],n,m) for k in range(4)]
def fl(p,x,y,z,w,d,m,r=0): R=M.Rotation(r,4,'Z'); pq(p,[tuple(V((x,y,z))+R@V((i*w/2,j*d/2,0))) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))],(0,0,1),m)
def wains(p,ax,c,sg,a0,a1,z,gaps=(),h=.84):      # panelled boarding along the foot of a wall
    e=[a0]+[q for g in sorted(gaps) for q in g]+[a1]
    for u0,u1 in zip(e[::2],e[1::2]):
        L=u1-u0; m=(u0+u1)/2
        if L<.06: continue
        panel(p,ax,c+sg*.0,sg,m,z+h/2,L,h,'wood',.024,.001); bx(p,ax,m,c+sg*.03,z+.08,L,.06,.16,'wood'); bx(p,ax,m,c+sg*.034,z+h,L,.068,.05,'wood')
        n=max(1,round(L/.62)); w=L/n
        if w>.3: [panel(p,ax,c+sg*.024,sg,u0+(k+.5)*w,z+.48,w-.13,.50) for k in range(n)]
def casing(p,ax,c,sg,h,sill=True):      # the wooden frame round a window or a doorway, seen from the room
    u=(h[0]+h[1])/2; w=h[1]-h[0]; [bx(p,ax,u+s*(w/2+.045),c+sg*.025,(h[2]+h[3])/2+(.0 if sill else .02),.10,.05,h[3]-h[2]+(.0 if sill else .04),'wood') for s in(-1,1)]; bx(p,ax,u,c+sg*.03,h[3]+.06,w+.26,.06,.12,'wood')
    if sill: bx(p,ax,u,c+sg*.04,h[2]-.02,w+.26,.09,.04,'wood')
    if sill:      # the boards in the thickness of the wall
        for a,b,n in(((h[0],h[2]),(h[0],h[3]),(1,0,0)),((h[1],h[2]),(h[1],h[3]),(-1,0,0)),((h[0],h[2]),(h[1],h[2]),(0,0,1)),((h[0],h[3]),(h[1],h[3]),(0,0,-1))): n=V(n); q=[(a[0],-sg*.12,a[1]),(a[0],sg*.002,a[1]),(b[0],sg*.002,b[1]),(b[0],-sg*.12,b[1])]; q=[V((u_,c+o,v_)) if ax=='x' else V((c+o,u_,v_)) for u_,o,v_ in q]; n=n if ax=='x' else V((n.y,n.x,n.z)); pq(p,[e+n*.004 for e in q],n,'wood')
def curtain(p,ax,c,sg,h,top,mat='red'):      # a rod and two gathered curtains
    u=(h[0]+h[1])/2; w=h[1]-h[0]; P=lambda a,o,z:(a,c+sg*o,z) if ax=='x' else (c+sg*o,a,z); p.tube([P(u-w/2-.2,.12,top),P(u+w/2+.2,.12,top)],.014,'brass',5)
    for s in(-1,1):
        bx(p,ax,u+s*(w/2+.17),c+sg*.06,top,.03,.12,.03,'brass'); n=6; F=[]
        for k in range(n): F.append((u+s*(w/2+.15-.06*k),.12+(.028 if k%2 else -.028)))
        for z0,z1,q0,q1 in((h[2]+.34,top-.01,.60,1.0),(h[2]-.10,h[2]+.34,.85,.60)):      # drawn together a little by a band
            e=u+s*(w/2+.15); f=lambda a,q:e+(a-e)*q
            for (a,o),(b,o2) in zip(F[:-1],F[1:]):
                R=[P(f(a,q0),o,z0),P(f(b,q0),o2,z0),P(f(b,q1),o2,z1),P(f(a,q1),o,z1)]; pq(p,R,(0,sg,0) if ax=='x' else (sg,0,0),mat); pq(p,R,(0,-sg,0) if ax=='x' else (-sg,0,0),mat)
        e=u+s*(w/2+.15-.095); bx(p,ax,e,c+sg*.12,h[2]+.34,.215,.080,.028,'brass')
def dchair(p,x,y,z,r,seat='red'):      # a dining chair, seat 45 cm. at r=0 the back is at +y
    R=M.Rotation(r,4,'Z'); c=lambda a,b,h:tuple(V((x,y,z+h))+R@V((a,b,0)))
    p.box(c(0,0,.415),(.43,.42,.05),'wood',.0,R); S=[c(i*.20,-.005+j*.19,.44) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; S2=[c(i*.165,-.005+j*.155,.462) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; pq(p,S2,(0,0,1),seat); [pq(p,[S[k],S[(k+1)%4],S2[(k+1)%4],S2[k]],V(S[k])+V(S[(k+1)%4])-2*V(c(0,0,.40)),seat) for k in range(4)]
    for a in(-1,1):
        leg(p,c(a*.185,-.18,.20),.036,.036,.40,'wood',R); T=M.Rotation(r,4,'Z')@M.Rotation(-.13,4,'X'); leg(p,c(a*.185,.185,.20),.036,.036,.40,'wood',R); p.box(c(a*.185,.222,.70),(.034,.03,.60),'wood',0,T); p.box(c(a*.185,0,.17),(.02,.34,.02),'wood',0,R)
    T=M.Rotation(r,4,'Z')@M.Rotation(-.13,4,'X'); p.box(c(0,.252,.94),(.42,.026,.11),'wood',0,T); p.box(c(0,.212,.62),(.34,.02,.04),'wood',0,T); [p.box(c(a*.09,.23,.77),(.03,.014,.27),'wood',0,T) for a in(-1,0,1)]
def easy(p,x,y,z,r,w=.56,mat='red'):      # an armchair, or a sofa when w is more. seat 45 cm. at r=0 the back is at +y
    R=M.Rotation(r,4,'Z'); c=lambda a,b,h:tuple(V((x,y,z+h))+R@V((a,b,0))); T=R@M.Rotation(-.16,4,'X'); W=w+.26; n=max(1,round(w/.6))
    p.box(c(0,.02,.21),(W,.66,.18),mat,0,R); p.box(c(0,.02,.115),(W-.03,.62,.03),'wood',0,R); [p.box(c(a*(W/2-.06),b,.05),(.05,.05,.10),'wood',0,R) for a in(-1,1) for b in(-.25,.29)]
    for k in range(n): p.box(c(-w/2+(k+.5)*w/n,-.045,.375),(w/n-.012,.56,.15),mat,.045,R)
    p.box(c(0,.315,.66),(W-.10,.13,.80),mat,.05,T); p.box(c(0,.385,1.07),(W-.16,.05,.05),'wood',0,T)
    for k in range(n): p.box(c(-w/2+(k+.5)*w/n,.235,.67),(w/n-.03,.09,.44),mat,.04,T)
    for a in(-1,1): p.box(c(a*(w/2+.065),.0,.42),(.12,.60,.28),mat,0,R); p.box(c(a*(w/2+.065),-.02,.585),(.14,.60,.07),mat,.03,R); p.box(c(a*(w/2+.065),-.305,.44),(.09,.02,.30),'wood',0,R)
def cover(p,x,y,z,r):      # one place laid: plate, cup, knife and fork. at r=0 the guest sits at -y
    R=M.Rotation(r,4,'Z'); c=lambda a,b,h:tuple(V((x,y,z+h))+R@V((a,b,0))); p.lathe([(.0,.06),(.020,.118),(.009,.066),(.009,0)],c(0,0,0),(0,0,1),'cream',11)
    p.lathe([(0,.03),(.014,.064),(.007,.0)],c(.19,.12,0),(0,0,1),'cream',9); p.lathe([(.008,.022),(.03,.036),(.07,.040),(.058,0)],c(.19,.12,0),(0,0,1),'cream',8); [pq(p,[c(a+i*w_,b+j*l_,h_) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))],(0,0,1),m) for a,b,w_,l_,h_,m in((.19,.12,.0,.0,.06,'coal'),(-.165,-.02,.006,.08,.003,'steel'),(-.165,.075,.012,.026,.0035,'steel'),(.150,-.045,.007,.045,.004,'white'),(.150,.05,.009,.055,.003,'steel')) if w_]
def laid(p,x,y,z,rad,rs):      # a round table under a white cloth, laid for the guests at the angles rs
    p.lathe([(.0,.24),(.03,.23),(.07,.045),(.735,.05)],(x,y,z),(0,0,1),'wood',9); N=24; v=[(x,y,z+.762)]      # the cloth falls in soft folds
    for q,rr,zz in((0,rad-.02,.762),(1,rad+.012,.752),(2,rad+.03,.52)):
        for k in range(N): a=2*math.pi*k/N; w=(1.0 if k%2 else -1.0)*(.026 if q==2 else 0); v.append((x+math.cos(a)*(rr+w),y+math.sin(a)*(rr+w),z+zz+(.02*math.cos(a*4) if q==2 else 0)))
    F=[(0,1+k,1+(k+1)%N) for k in range(N)]+[(1+q*N+k,1+(q+1)*N+k,1+(q+1)*N+(k+1)%N,1+q*N+(k+1)%N) for q in(0,1) for k in range(N)]; r=p._add(v,F,'white'); p.ex+=r[1]
    for r in rs: d=M.Rotation(r,4,'Z')@V((0,-(rad-.15),0)); cover(p,x+d.x,y+d.y,z+.763,r)
    p.lathe([(0,.035),(.05,.045),(.10,.022),(.13,.030)],(x,y,z+.763),(0,0,1),'paint',8)
    for k in range(4):
        u=V((math.cos(k*1.3),math.sin(k*1.3),0)); t=V((-u.y,u.x,0))*.006; o=V((x,y,z+.87)); e=V((x,y,z+1.0+.02*(k%2)))+u*.05; [pq(p,[o-t,o+t,e+t,e-t],g*(u-V((0,0,.3))),'leaf') for g in(1,-1)]; p.box(tuple(e+V((0,0,.012))),(.036,.036,.028),['white','cream','brass'][k%3],0,M.Rotation(k,4,'Z'))
def fern(p,x,y,z,s=1.0,seed=0):      # a palm in a pot on the floor
    q=random.Random(seed); p.lathe([(0,.13*s),(.30*s,.18*s),(.30*s,.20*s),(.35*s,.20*s),(.33*s,.165*s)],(x,y,z),(0,0,1),'brick',10); p.lathe([(.315*s,.165*s),(.33*s,0)],(x,y,z),(0,0,1),'coal',10)
    for k in range(12):
        a=k*2.4+q.uniform(-.2,.2); L=q.uniform(.42,.66)*s; H=q.uniform(.55,1.15)*s; u=V((math.cos(a),math.sin(a),0)); t=V((-math.sin(a),math.cos(a),0)); C=[V((x,y,z+.32*s))+u*L*(i/4)**1.25+V((0,0,H*math.sin(i/4*1.95)/math.sin(1.95)*(1-.10*(i/4)**3))) for i in range(5)]; W=[.008,.045,.062,.045,.004]
        for i in range(4):
            Q=[C[i]-t*W[i]*s,C[i]+t*W[i]*s,C[i+1]+t*W[i+1]*s,C[i+1]-t*W[i+1]*s]; pq(p,Q,(0,0,1),'leaf'); pq(p,Q,(0,0,-1),'leaf')
def hang(p,x,y,z,top,arms=0):      # a lamp on a rod from the ceiling, with arms when there are several
    if not arms: p.cyl((x,y,z+.38),(x,y,top),.011,'brass',6); lamp(p,x,y,z); return
    p.tube([(x,y,z+.12),(x,y,top)],.016,'brass',6); p.lathe([(0,.0),(.03,.05),(.08,.03),(.12,.045),(.16,.012)],(x,y,z+.02),(0,0,1),'brass',8); p.lathe([(-.05,.03),(-.03,.09),(0,.10)],(x,y,top),(0,0,1),'brass',10)
    for k in range(arms):
        a=2*math.pi*k/arms+.5; u=V((math.cos(a),math.sin(a),0)); C=V((x,y,z)); p.tube([C+V((0,0,.12)),C+u*.12+V((0,0,.05)),C+u*.26+V((0,0,.015)),C+u*.36+V((0,0,.05)),C+u*.38+V((0,0,.14))],.010,'brass',4); e=C+u*.38
        p.lathe([(.12,.018),(.15,.05),(.155,.0)],e,(0,0,1),'brass',6); p.lathe([(.15,.035),(.20,.05),(.33,.028)],e,(0,0,1),'lamp',7); v=[tuple(e+V((math.cos(2*math.pi*i/9)*r_,math.sin(2*math.pi*i/9)*r_,h_))) for r_,h_ in((.13,.255),(.05,.35)) for i in range(9)]; r=p._add(v+v,[(i,(i+1)%9,9+(i+1)%9,9+i) for i in range(9)]+[(18+i,27+i,27+(i+1)%9,18+(i+1)%9) for i in range(9)],'white'); p.ex+=r[1]
def hotel():
    reset(); random.seed(17); p=Part('body'); w,d,h,z=13.0,11.0,9.4,.45; y0=-d/2; pn='glass' if FAR else 'pane'; FW=[(x-.7,x+.7,z+.9,z+2.6) for x in(-5,-3,3,5)]; SW=[(yy-.475,yy+.475,z+.95,z+2.55) for yy in(-3.6,-1.2)]
    shell(p,w,d,h,[(-.8,.8,z,z+2.6)]+([] if FAR else FW),[] if FAR else SW,[],ext='paint',z=z)
    for f in range(3):
        for k,x in enumerate((-5,-3,3,5) if f==0 else (-5.1,-3.06,-1.02,1.02,3.06,5.1)): sash(p,'x',x,y0-(.06 if f or FAR else 0),z+1.75+f*3.1,1.05 if f else 1.4,1.7,-1,sh='red' if f else None,pane='glass' if f else pn)      # glass that has no hole behind it stands proud of the boards
        for s in(-1,1):
            for yy in(-3.6,-1.2,1.2,3.6): sash(p,'y',yy,s*(w/2+(0 if f==0 and yy<0 and not FAR else .06)),z+1.75+f*3.1,.95,1.6,s,pane=pn if f==0 and yy<0 else 'glass')
    rdoor(p,'x',0,y0,z,1.6,2.6,-1,'wood',glass=True,open_=not FAR); porch(p,-w/2,w/2,y0,2.8,z,2.9,posts=8,gap=0.0,brk=True); zz=z+3.95
    for f in range(3):      # the back: windows, a kitchen door and outside stairs
        for x in (-5.1,-3.06,-1.02,1.02,3.06,5.1):
            if f>0 or abs(x)>2: sash(p,'x',x,d/2+.06,z+1.75+f*3.1,.95,1.6,1)
    rdoor(p,'x',0,d/2,z,1.1,2.2,1,'wood'); p.box((0,d/2+.5,z/2),(1.8,1.0,z),'stone',.02); p.box((0,d/2+.55,z+2.55),(2.2,1.1,.08),'roof',.01); [p.box((s_*1.0,d/2+.5,z+2.3),(.08,.9,.08),'wood') for s_ in(-1,1)]
    for s_ in(-1,1): p.cyl((s_*(w/2-.12),d/2+.12,z),(s_*(w/2-.12),d/2+.12,z+h),.06,'iron',8)
    p.box((0,y0-1.4,zz),(w,2.6,.1),'plank'); [p.box((x,y0-2.6,zz+.5),(.1,.1,1.0),'white') for x in(-6.4,-4.3,-2.1,0,2.1,4.3,6.4)]; p.box((0,y0-2.6,zz+1.0),(w,.08,.07),'white'); [p.cyl((-6.4+k*.2,y0-2.6,zz+.1),(-6.4+k*.2,y0-2.6,zz+1.0),.016,'white',5) for k in range(65)]
    p.box((0,0,z+h+.3),(w+.3,d+.3,.6),'plank'); cornice(p,-w/2-.1,w/2+.1,y0-.1,z+h+.6,n=15); [p.box((s*(w/2+.15),0,z+h+.62),(.4,d+.3,.2),'white',.03) for s in(-1,1)]; p.box((0,0,z+h+.7),(w,d,.1),'roof'); p.box((0,y0-.25,z+h-.35),(6.2,.08,.8),'white',.02); p.quad([(-3,y0-.31,z+h-.68),(3,y0-.31,z+h-.68),(3,y0-.31,z+h-.02),(-3,y0-.31,z+h-.02)],'sign')
    chimney(p,4,2,z+h,z+h+2.6); chimney(p,-4,2,z+h,z+h+2.6); [chair(p,x,y0-1.2,z,3.1) for x in(-4.8,-3.9,3.6,4.6)]; [lamp(p,s*1.15,y0-.25,z+2.2) for s in(-1,1)]
    if FAR: return finish([p],O+'hotel.glb',samples=16,dist=2.2)
    # ---- the front door: two leaves with glass above, a fixed light over them
    swing=[]; dy=y0+.08; p.box((0,dy,z+.012),(1.6,.18,.03),'wood'); p.box((0,dy,z+2.16),(1.6,.10,.08),'wood',.008); p.box((0,dy,z+2.40),(1.6,.012,.40),'pane'); p.box((0,dy,z+2.40),(.05,.05,.40),'wood'); [p.box((s*.785,dy,z+1.3),(.03,.12,2.6),'wood') for s in(-1,1)]; p.box((0,dy,z+2.585),(1.6,.12,.03),'wood')
    for s in(-1,1):
        q=Part('swing%d'%(s+2),(s*.768,dy,z)); swing.append(q); B=lambda u,zz,du,dt,dz,m,b=0,o=0: q.box((s*u,dy+o,z+zz),(du,dt,dz),m,b)
        B(.715,1.07,.10,.045,2.08,'wood',.006); B(.058,1.07,.10,.045,2.08,'wood',.006); [B(.387,zz,.56,.045,dz,'wood',.006) for zz,dz in((.14,.22),(.93,.14),(2.05,.12))]; B(.387,.555,.56,.022,.62,'wood'); [B(.387,.555,.40,.012,.46,'wood',.005,o) for o in(-.016,.016)]
        B(.387,1.495,.56,.010,1.0,'pane'); B(.387,1.495,.022,.03,1.0,'wood'); [B(.768,zz,.03,.055,.12,'brass',.004) for zz in(.3,1.1,1.9)]
        for o in(-1,1): q.cyl((s*.075,dy+o*.02,z+1.0),(s*.075,dy+o*.065,z+1.0),.010,'brass',6); q.lathe([(0,.012),(.012,.028),(.035,.030),(.048,.0)],(s*.075,dy+o*.055,z+1.0),(0,o,0),'brass',10); B(.075,1.0,.045,.006,.16,'brass',0,o*.025)
    # ---- the lobby. everything below is in one room from the front wall back to a partition at y 2.40; the kitchen lies behind it
    I=Part('inside'); xl,xr,yf,yb,ce=-6.335,6.335,-5.335,2.40,z+3.0; W_='paint'; st=(-6.335,-2.85,1.24)      # the opening in the ceiling over the stairs: x0, x1, y0
    pq(I,[(xl,yf-.09,z),(xr,yf-.09,z),(xr,yb,z),(xl,yb,z)],(0,0,1),'plank'); [pq(I,q,(0,0,-1),'cream') for q in([(xl,yf,ce),(xr,yf,ce),(xr,st[2],ce),(xl,st[2],ce)],[(st[1],st[2],ce),(xr,st[2],ce),(xr,yb,ce),(st[1],yb,ce)])]
    DR=(-.80,.80,z-.1,z+2.6); lining(I,'x',yf,1,xl,xr,z,ce,FW+[DR],W_,'cream'); lining(I,'y',xl,1,yf,yb,z,z+5.5,SW,W_,'cream'); lining(I,'y',xr,-1,yf,yb,z,ce,SW,W_,'cream'); lining(I,'x',yb,-1,xl,st[1],z,z+5.5,[],W_,'cream'); lining(I,'x',yb,-1,st[1],xr,z,ce,[],W_,'cream')
    wains(I,'x',yf,1,xl,xr,z,[(-.90,.90)]); wains(I,'y',xl,1,yf,1.24,z); wains(I,'y',xr,-1,yf,yb,z); wains(I,'x',yb,-1,-1.32,xr,z,[(-1.26,-.24),(3.25,5.05)])
    for H in FW: casing(I,'x',yf,1,H); curtain(I,'x',yf,1,H,z+2.76)
    for s in(-1,1): 
        for H in SW: casing(I,'y',s*xr,-s,H); curtain(I,'y',s*xr,-s,H,z+2.74)
    casing(I,'x',yf,1,(-.80,.80,z,z+2.6),False)
    for ax,c,sg,a0,a1 in(('x',yf,1,xl,xr),('y',xl,1,yf,st[2]),('y',xr,-1,yf,yb),('x',yb,-1,st[1],xr)): bx(I,ax,(a0+a1)/2,c+sg*.05,ce-.05,a1-a0,.10,.10,'wood')
    # stairs up to the rooms, seventeen steps of 18 cm, along the back wall; the way up is roped off
    sx,rs,tr,n=-1.45,3.1/17,.255,17; ya,yc=1.30,2.395; hz=lambda x:z+(sx-x)/tr*rs
    for k in range(n):
        x=sx-k*tr; zt=z+(k+1)*rs; 
        if k<n-1: [pq(I,q,n_,'wood') for q,n_ in(([(x-tr,ya-.03,zt),(x+.024,ya-.03,zt),(x+.024,yb,zt),(x-tr,yb,zt)],(0,0,1)),([(x+.024,ya-.03,zt-.036),(x+.024,yb,zt-.036),(x+.024,yb,zt),(x+.024,ya-.03,zt)],(1,0,0)),([(x-tr,ya-.03,zt-.036),(x+.024,ya-.03,zt-.036),(x+.024,ya-.03,zt),(x-tr,ya-.03,zt)],(0,-1,0)))]
        pq(I,[(x,ya,zt-rs),(x,yb,zt-rs),(x,yb,zt),(x,ya,zt)],(1,0,0),'cream')
        if k<n-1: pq(I,[(x-tr,ya,z),(x,ya,z),(x,ya,zt),(x-tr,ya,zt)],(0,-1,0),'wood'); ym=(ya+yb)/2; [pq(I,q,n_,'red') for q,n_ in(([(x-tr,ym-.31,zt+.006),(x+.030,ym-.31,zt+.006),(x+.030,ym+.31,zt+.006),(x-tr,ym+.31,zt+.006)],(0,0,1)),([(x+.030,ym-.31,zt-rs),(x+.030,ym+.31,zt-rs),(x+.030,ym+.31,zt+.006),(x+.030,ym-.31,zt+.006)],(1,0,0)))]
    xt=sx-(n-1)*tr; pq(I,[(xl,ya,z+3.1),(xt,ya,z+3.1),(xt,yb,z+3.1),(xl,yb,z+3.1)],(0,0,1),'plank'); pq(I,[(xl,ya,z),(xt,ya,z),(xt,ya,z+3.1),(xl,ya,z+3.1)],(0,-1,0),'wood')
    a,b=(sx+.02,z+.02),(xt,z+3.0); I.poly([(a[0],ya-.03,a[1]),(b[0],ya-.03,b[1]-.02),(b[0],ya-.03,b[1]-.26),(a[0]-.30,ya-.03,a[1])],(0,.03,0),'wood'); I.box(((xl+sx)/2,ya-.02,z+.08),(sx-xl,.04,.16),'wood')
    ux=-5.15; I.box((ux,ya-.02,z+.99),(.74,.04,1.90),'wood',.008); [panel(I,'x',ya-.04,-1,ux,z+zz,.50,hh) for zz,hh in((.55,.70),(1.40,.72))]; [I.box((ux+s*.41,ya-.03,z+1.0),(.08,.06,2.0),'wood') for s in(-1,1)]; I.box((ux,ya-.035,z+2.0),(.94,.07,.10),'wood',.01); I.lathe([(0,.012),(.03,.028),(.045,0)],(ux+.29,ya-.045,z+1.0),(0,-1,0),'brass',8)
    nx=sx+.0; I.box((nx,ya,z+.58),(.13,.13,1.16),'wood'); I.box((nx,ya,z+1.19),(.18,.18,.05),'wood',.015); I.lathe([(0,.04),(.03,.065),(.09,.07),(.14,.04),(.155,0)],(nx,ya,z+1.21),(0,0,1),'wood',9); I.box((nx,ya,z+.10),(.17,.17,.20),'wood')
    rl=[(nx,ya,z+1.08),(xt+.02,ya,z+3.1+.90),(xl+.02,ya,z+3.1+.90)]; I.tube(rl,.034,'wood',8,.10)
    for k in range(n-1):
        for q in(.25,.75):
            x=sx-(k+q)*tr; zt=z+(k+1)*rs; top=z+1.08+(nx-x)/(nx-xt-.02)*(3.1+.90-1.08)
            if abs(x-nx)>.09: leg(I,(x,ya,(zt+top)/2),.026,.026,top-zt,'cream')
    wr=[(nx-.05,yb-.07,z+1.02),(xt,yb-.07,z+3.1+.86)]; I.tube(wr,.024,'wood',6); [I.box((nx-.3-q*1.25,yb-.035,z+1.02+(.25+q*1.25)/(nx-.05-xt)*(3.1+.86-1.02)-.03),(.03,.07,.03),'brass') for q in range(4)]
    I.box((nx,yb-.035,z+.92),(.06,.07,.10),'brass',.006); I.tube([(nx,ya+.05,z+.93),(nx,ya+.14,z+.92),*[(nx,ya+.14+(yb-ya-.26)*t,z+.92-.17*math.sin(math.pi*t)) for t in(.2,.4,.6,.8)],(nx,yb-.12,z+.92),(nx,yb-.06,z+.93)],.019,'red',6); I.lathe([(0,.026),(.05,.026)],(nx,ya+.065,z+.93),(0,1,0),'brass',8); I.lathe([(0,.026),(.05,.026)],(nx,yb-.115,z+.92),(0,1,0),'brass',8)
    # above the stairs: walls, a ceiling, the door to the passage and a lamp, so there is something to look up at
    cu=z+5.5; pq(I,[(st[0],st[2],cu),(st[1],st[2],cu),(st[1],yb,cu),(st[0],yb,cu)],(0,0,-1),'cream'); pq(I,[(st[1],st[2],ce),(st[1],yb,ce),(st[1],yb,cu),(st[1],st[2],cu)],(-1,0,0),W_); pq(I,[(st[0],st[2],ce),(st[1],st[2],ce),(st[1],st[2],cu),(st[0],st[2],cu)],(0,1,0),W_)
    bx(I,'x',(st[0]+st[1])/2,st[2]-.0,ce+.10,st[1]-st[0],.05,.30,'wood'); bx(I,'y',(st[2]+yb)/2,st[1]-.0,ce+.10,yb-st[2],.05,.30,'wood'); I.box((-5.92,st[2]+.03,z+4.10),(.72,.05,2.0),'wood',.01); [I.box((-5.92+s*.40,st[2]+.035,z+4.12),(.08,.07,2.06),'cream') for s in(-1,1)]; I.box((-4.4,yb-.03,z+4.35),(.10,.06,.18),'brass',.01); I.tube([(-4.4,yb-.05,z+4.32),(-4.4,yb-.14,z+4.30),(-4.4,yb-.14,z+4.38)],.010,'brass',6); I.lathe([(0,.05),(.04,.06),(.14,.055),(.28,.03),(.28,0)],(-4.4,yb-.14,z+4.36),(0,0,1),'lamp',7)
    # the desk with its flap, the bell, the guest book, a lamp; keys and letters on the wall behind
    x0,x1,yd=-.10,2.45,.72; I.box(((x0+x1)/2,yd+.29,z+.53),(x1-x0,.50,1.06),'wood',.01); I.box(((x0+x1)/2,yd+.28,z+1.085),(x1-x0+.10,.66,.05),'wood',.018); I.box(((x0+x1)/2,yd+.03,z+.07),(x1-x0+.03,.05,.14),'wood',.008); [panel(I,'x',yd+.04,-1,x0+(k+.5)*(x1-x0)/4,z+.58,(x1-x0)/4-.12,.72,'wood',.02) for k in range(4)]; [I.box((x0+k*(x1-x0)/4,yd+.03,z+.56),(.06,.05,.98),'wood') for k in range(5)]
    I.box((x1-.09,1.86,z+.53),(.18,1.06,1.06),'wood',.01); I.box((x1-.09,1.865,z+1.085),(.30,1.05,.05),'wood',.012); I.box((x0+.06,1.86,z+.50),(.04,1.04,.94),'wood',.008); I.box((x0+.06,1.86,z+1.0),(.07,1.05,.05),'wood',.01)      # a low gate at the open end
    zt=z+1.11; bxx=1.50; I.lathe([(0,.0),(0,.075),(.012,.075),(.02,.02)],(bxx,yd+.16,zt),(0,0,1),'wood',14); I.lathe([(.02,.062),(.035,.060),(.055,.045),(.066,.018),(.07,.010),(.085,.010),(.088,0)],(bxx,yd+.16,zt),(0,0,1),'brass',16)
    R=M.Rotation(.10,4,'Z'); gx,gy=.95,yd+.22; I.box((gx,gy,zt+.008),(.56,.38,.016),'red',0,R); [I.box((gx+s*.135*math.cos(.10),gy+s*.135*math.sin(.10),zt+.026),(.262,.35,.022),'white',.006,R@M.Rotation(s*.05,4,'Y')) for s in(-1,1)]; [fl(I,gx+s*.135*math.cos(.1)-(k*.036-.12)*math.sin(.1),gy+s*.135*math.sin(.1)+(k*.036-.12)*math.cos(.1),zt+.0395,.17+.05*((k*7+s)%2),.006,'dark',.1) for s in(-1,1) for k in range(8) if s<0 or k>3]
    I.lathe([(0,.045),(.03,.045),(.05,.02),(.055,.0)],(1.28,yd+.33,zt),(0,0,1),'black',10); I.tube([(1.29,yd+.33,zt+.04),(1.36,yd+.36,zt+.24)],.005,'white',4); I.lathe([(0,.08),(.02,.075),(.04,.02),(.16,.018),(.18,.055)],(.22,yd+.30,zt),(0,0,1),'brass',9); I.lathe([(.18,.035),(.22,.05),(.30,.04),(.42,.026),(.42,0)],(.22,yd+.30,zt),(0,0,1),'lamp',8); I.lathe([(.27,.15),(.40,.05),(.40,.045),(.27,.145)],(.22,yd+.30,zt),(0,0,1),'paint',12); [I.box((2.05+.01*k,yd+.30-.01*k,zt+.006+.012*k),(.24,.17,.011),['white','cream'][k%2],0,M.Rotation(.2*k-.2,4,'Z')) for k in range(4)]
    kx=1.12; I.box((kx,yb-.03,z+1.72),(1.86,.05,1.04),'wood',.01); [I.box((kx,yb-.09,z+1.22+k*.25),(1.86,.13,.024),'wood') for k in range(5)]; [I.box((kx-.92+k*.23,yb-.09,z+1.72),(.022,.13,1.0),'wood') for k in range(9)]; I.box((kx,yb-.10,z+2.27),(1.98,.18,.06),'wood',.015)
    for r in range(4):
        for k in range(8):
            x=kx-.805+k*.23; zz=z+1.232+r*.25; g=random.random()
            if (r*8+k)%7!=2: pq(I,[(x-.015,yb-.172,zz-.045),(x+.015,yb-.172,zz-.045),(x+.015,yb-.158,zz-.002),(x-.015,yb-.158,zz-.002)],(0,-1,.2),'brass'); pq(I,[(x-.006,yb-.171,zz-.115),(x+.006,yb-.171,zz-.115),(x+.006,yb-.171,zz-.04),(x-.006,yb-.171,zz-.04)],(0,-1,0),'brass')      # a key on its hook under every hole
            if g<.45: I.box((x+.02*(g-.2),yb-.085,zz+(.055 if g<.2 else .007)),(.010,.10,.11) if g<.2 else (.13,.10,.012),['white','cream','canvas'][int(g*20)%3],0,M.Rotation(.35 if g<.2 else 0,4,'Y'))
    # clock on the wall over the keys: the game turns its hands
    cx,cy,cz=kx,yb-.09,z+2.60; I.lathe([(.0,.235),(.08,.230),(.10,.195),(.05,.17)],(cx,yb,cz),(0,-1,0),'wood',18); r=I._add([(cx,yb-.052,cz)]+[(cx+math.sin(k*math.pi/9)*.176,yb-.052,cz+math.cos(k*math.pi/9)*.176) for k in range(18)],[(0,1+(k+1)%18,1+k) for k in range(18)],'white'); r[1][0].normal_update(); [f_.normal_flip() for f_ in r[1] if r[1][0].normal.y>0]; I.ex+=r[1]; [pq(I,[tuple(V((cx,yb-.0545,cz))+M.Rotation(k*math.pi/6,4,'Y')@V((i*(.004 if k%3 else .007),0,.142+j*(.016 if k%3 else .022)))) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))],(0,-1,0),'black') for k in range(12)]
    hh=Part('swing_h',(cx,yb-.060,cz)); hh.box((cx,yb-.060,cz+.035),(.014,.003,.105),'black'); hm=Part('swing_m',(cx,yb-.066,cz)); hm.box((cx,yb-.066,cz+.052),(.008,.003,.155),'black'); hm.lathe([(-.004,.012),(.006,.012),(.006,0)],(cx,yb-.066,cz),(0,-1,0),'brass',8); swing+=[hh,hm]
    # the door to the kitchen
    I.box((-.75,yb-.02,z+1.04),(.86,.04,2.08),'cream',.0); [panel(I,'x',yb-.04,-1,-.75+s*.19,z+zz,.28,hz_,'cream',.014) for s in(-1,1) for zz,hz_ in((.55,.72),(1.48,.90))]; [I.box((-.75+s*.47,yb-.03,z+1.05),(.10,.06,2.1),'wood') for s in(-1,1)]; I.box((-.75,yb-.035,z+2.13),(1.10,.07,.11),'wood',.012); I.lathe([(0,.012),(.04,.028),(.055,0)],(-.42,yb-.04,z+1.0),(0,-1,0),'brass',10)
    # the fireplace, under the chimney
    fx=4.15; f0=yb-.36; [I.box((fx+s*.66,yb-.18,z+.62),(.38,.36,1.24),'brick') for s in(-1,1)]; I.box((fx,yb-.18,z+1.07),(.94,.36,.34),'brick'); I.box((fx,yb-.16,z+2.15),(1.5,.30,1.72),'cream'); I.box((fx,yb-.02,z+.45),(.94,.03,.9),'coal'); [I.poly([(fx+s*.47,f0,z),(fx+s*.47,yb-.03,z),(fx+s*.33,yb-.03,z)],(0,0,.9),'coal') for s in(-1,1)]; I.box((fx,yb-.2,z+.01),(.94,.36,.03),'stone'); I.box((fx,f0-.23,z+.025),(1.7,.46,.05),'stone',.01)
    [I.box((fx+s*.66,f0-.02,z+.66),(.24,.05,1.22),'wood',.012) for s in(-1,1)]; I.box((fx,f0-.025,z+1.16),(1.62,.06,.20),'wood',.012); I.box((fx,f0+.05,z+1.30),(1.90,.52,.06),'wood',.02); I.box((fx,f0+.02,z+1.25),(1.74,.40,.05),'wood',.012)
    [I.box((fx+s*.20,yb-.24,z+.075),(.03,.30,.03),'iron') for s in(-1,1)]; [I.lathe([(0,.012),(.16,.012),(.18,.026),(.22,.0)],(fx+s*.26,f0+.02,z+.02),(0,0,1),'brass',8) for s in(-1,1)]
    for q in((-.24,.10,.13,.25,.14,.052),(-.22,.20,.13,.24,.19,.050),(-.18,.17,.23,.22,.12,.045)): I.tube([(fx+q[0],yb-q[1]-.05,z+q[2]),(fx+q[3],yb-q[4]-.05,z+q[2]+.02)],q[5],'wood',8)
    I.box((fx,yb-.20,z+.055),(.52,.24,.05),'glow',.02); [I.box((fx+q,yb-.20+.05*(k%2),z+.085),(.07,.06,.04),'glow',0,M.Rotation(k,4,'Z')) for k,q in enumerate((-.2,-.1,.02,.12,.21))]
    fm=Part('swing_f',(fx,yb-.20,z+.12))      # the flames; the game makes them move
    for k,(ox,oy,ww,hh_) in enumerate(((-.13,.0,.20,.34),(.02,.05,.26,.50),(.15,-.02,.18,.30),(-.03,-.06,.20,.26))):
        F=[(ox-ww*.30,0),(ox-ww*.5,hh_*.25),(ox-ww*.28,hh_*.62),(ox+ww*.06,hh_),(ox+ww*.26,hh_*.60),(ox+ww*.5,hh_*.25),(ox+ww*.28,0)]; r=fm._add([(fx+a,yb-.20+oy,z+.12+b_) for a,b_ in F],[(0,1,5,6),(1,2,4,5),(2,3,4)],'glow',uvs=[(.2,0),(0,.25),(.22,.62),(.5,1),(.76,.6),(1,.25),(.8,0)]); fm.ex+=r[1]
    swing.append(fm)
    I.lathe([(0,.10),(.02,.09),(.05,.055),(.16,.05),(.20,.02),(.23,.0)],(fx-.55,f0+.06,z+1.33),(0,0,1),'brass',9); [I.lathe([(0,.045),(.03,.014),(.10,.012),(.12,.030),(.135,.011),(.30,.010),(.30,0)],(fx+q,f0+.04,z+1.33),(0,0,1),'brass',7) for q in(.42,.66)]; I.box((fx,yb-.322,z+2.02),(1.04,.030,.80),'brass',.010); 
    I.lathe([(.0,.10),(.02,.10),(.03,.012),(.62,.012),(.66,.0)],(fx+1.02,yb-.30,z),(0,0,1),'iron',8); [I.tube([(fx+1.02+q*.05,yb-.30,z+.03),(fx+1.02+q*.035,yb-.30,z+.62)],.008,'brass' if k else 'iron',5) for k,q in enumerate((-1.2,1.2))]      # poker and tongs
    I.lathe([(0,.13),(.26,.16),(.26,.145),(.16,.13)],(fx-1.0,yb-.32,z),(0,0,1),'brass',11); [I.tube([(fx-1.0+math.cos(k*2.1)*.05,yb-.32+math.sin(k*2.1)*.05,z+.05),(fx-1.0+math.cos(k*2.1)*.09,yb-.32+math.sin(k*2.1)*.09,z+.40+.04*(k%2))],.030,'wood',6) for k in range(3)]      # logs in a bucket
    # where people sit by the fire
    I.box((4.15,-.05,z+.006),(2.9,2.3,.012),'red'); [fl(I,4.15+s*1.33,-.05,z+.0135,.05,2.08,'cream') for s in(-1,1)]; [fl(I,4.15,-.05+s*1.03,z+.0135,2.71,.05,'cream') for s in(-1,1)]; [fl(I,4.15+s*1.20,-.05,z+.0135,.09,1.82,'paint') for s in(-1,1)]; [fl(I,4.15,-.05+s*.90,z+.0135,2.49,.09,'paint') for s in(-1,1)]; fl(I,4.15,-.05,z+.0135,.9,.9,'cream',math.pi/4); fl(I,4.15,-.05,z+.0150,.74,.74,'paint',math.pi/4)
    easy(I,4.15,-1.42,z,math.pi,1.34); easy(I,2.62,.12,z,math.pi/2+.42,.56); easy(I,5.62,.12,z,-math.pi/2-.42,.56)
    I.lathe([(.44,.10),(.44,.36),(.475,.37),(.48,0)],(4.15,-.05,z),(0,0,1),'wood',14); I.lathe([(.0,.20),(.03,.19),(.06,.05),(.425,.05)],(4.15,-.05,z+.017),(0,0,1),'wood',9); I.box((4.06,-.02,z+.486),(.30,.21,.010),'white',0,M.Rotation(.5,4,'Z')); I.box((4.08,-.03,z+.494),(.26,.19,.004),'cream',0,M.Rotation(.38,4,'Z')); [fl(I,4.08,-.03+(k-2)*.03,z+.4968,.20,.008,'dark',.38) for k in range(5)]; I.lathe([(0,.03),(.008,.06),(.012,.06),(.012,.022),(.03,.034),(.07,.036),(.07,0)],(4.34,-.18,z+.48),(0,0,1),'cream',10)
    # the dining corner
    for x,y,rad,rs in((-4.72,-3.82,.46,(0,math.pi)),(-2.75,-3.82,.46,(0,math.pi)),(-3.95,-.75,.58,(.0,math.pi/2,math.pi,-math.pi/2))):
        laid(I,x,y,z,rad,rs)
        for r in rs: e=M.Rotation(r,4,'Z')@V((0,-(rad+.30),0)); dchair(I,x+e.x,y+e.y,z,r+math.pi)
    sy=-2.40; I.box((-6.07,sy,z+.46),(.46,1.22,.86),'wood',.012); I.box((-6.065,sy,z+.91),(.52,1.30,.045),'wood',.015); [panel(I,'y',-5.84,1,sy+s*.30,z+zz,.50,hh_,'wood',.016) for s in(-1,1) for zz,hh_ in((.36,.56),(.77,.15))]; [I.lathe([(0,.008),(.02,.016),(.03,0)],(-5.825,sy+s*q,z+zz),(1,0,0),'brass',8) for s in(-1,1) for q,zz in((.30,.77),(.10,.40))]
    T=z+.933; I.lathe([(0,.075),(.03,.03),(.06,.03),(.10,.105),(.26,.115),(.35,.08),(.38,.03),(.42,.02),(.43,0)],(-6.08,sy+.36,T),(0,0,1),'iron',10); [I.tube([(-6.08,sy+.36+s*.10,T+.24),(-6.08,sy+.36+s*.155,T+.22),(-6.08,sy+.36+s*.10,T+.14)],.010,'dark',4) for s in(-1,1)]; I.tube([(-5.98,sy+.36,T+.13),(-5.90,sy+.36,T+.13)],.010,'brass',5); I.box((-5.90,sy+.36,T+.15),(.012,.012,.05),'brass'); [I.lathe([(0,.06),(.013,.115),(.010,.0)] if k==4 else [(0,.06),(.013,.115),(.013,.10)],(-6.08,sy-.02,T+k*.013),(0,0,1),'cream',10) for k in range(5)]; [I.lathe([(0,.022),(.03,.036),(.07,.04),(.05,.0)],(-6.12+.11*(k%2),sy-.24-.10*(k//2),T),(0,0,1),'cream',8) for k in range(4)]; I.box((-6.05,sy-.50,T+.045),(.14,.17,.09),'canvas',.035)
    # writing table at the window, plants, coats, luggage
    I.box((5.98,-3.60,z+.745),(.62,1.10,.035),'wood'); I.box((5.99,-3.60,z+.67),(.54,1.0,.11),'wood'); [I.box((5.98+a*.26,-3.60+b*.50,z+.36),(.045,.045,.73),'wood') for a in(-1,1) for b in(-1,1)]; I.box((5.90,-3.62,z+.765),(.21,.30,.004),'white',0,M.Rotation(.12,4,'Z')); [pq(I,[(5.838+k*.02,-3.72,z+.768),(5.842+k*.02,-3.72,z+.768),(5.842+k*.02,-3.52-.02*(k%3),z+.768),(5.838+k*.02,-3.52-.02*(k%3),z+.768)],(0,0,1),'dark') for k in range(6)]; I.lathe([(0,.035),(.03,.035),(.045,.015),(.05,0)],(6.10,-3.40,z+.763),(0,0,1),'black',8); I.lathe([(0,.06),(.02,.055),(.03,.014),(.12,.014),(.13,.045)],(6.12,-4.00,z+.763),(0,0,1),'brass',8); I.lathe([(.13,.03),(.17,.045),(.25,.035),(.34,.022),(.34,0)],(6.12,-4.00,z+.763),(0,0,1),'lamp',9); dchair(I,5.42,-3.60,z,math.pi/2)
    fern(I,6.02,-4.98,z,.95,3); fern(I,-6.02,-5.0,z,.95,5)
    hx,hy=1.62,-5.02; I.lathe([(0,.045),(.05,.05),(.10,.026),(1.70,.022),(1.74,.035),(1.80,.0)],(hx,hy,z+.06),(0,0,1),'wood',10); [I.tube([(hx,hy,z+.16),(hx+math.cos(a)*.15,hy+math.sin(a)*.15,z+.09),(hx+math.cos(a)*.26,hy+math.sin(a)*.26,z+.014)],.017,'wood',6) for a in(.5,2.07,3.64,5.21)]
    for k in (0,2,4): a=k*math.pi/3+.2; u=V((math.cos(a),math.sin(a),0)); c=V((hx,hy,z+1.66-.16*(k%2))); I.tube([c,c+u*.10-V((0,0,.02)),c+u*.16+V((0,0,.05))],.009,'brass',4)
    def coat(a,zh,L,m):      # it hangs from its hook by the collar and falls close to the stand
        u=V((math.cos(a),math.sin(a),0)); t=V((-math.sin(a),math.cos(a),0)); c=V((hx,hy,0))+u*.150; pr=[(0,.03,.03),(.05,.09,.045),(.12,.17,.06),(.45,.17,.075),(L,.21,.085)]; N=10; v=[]; f=[]
        for q,ra,rb in pr:
            for i in range(N): b=2*math.pi*i/N; k_=1+(.10 if i%2 else -.06)*(q>.3); v.append(c+t*math.cos(b)*ra*k_+u*math.sin(b)*rb*k_+V((0,0,zh-q)))
        for j in range(len(pr)-1): f+=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for i in range(N)]
        f.append(tuple(range(N))); f.append(tuple(range((len(pr)-1)*N,len(pr)*N))); I._add(v,f,m)
        for s in(-1,1): I.tube([c+t*s*.14+V((0,0,zh-.12)),c+t*s*.215+u*.02+V((0,0,zh-.36)),c+t*s*.225+u*.05+V((0,0,zh-.62))],.047,m,5)
    coat(.2+2*math.pi/3,z+1.70,1.02,'dark'); coat(.2+4*math.pi/3,z+1.70,.92,'canvas'); a=.2; c=V((hx+math.cos(a)*.155,hy+math.sin(a)*.155,z+1.675)); I.lathe([(0,.165),(.010,.17),(.018,.10),(.10,.098),(.135,.06),(.14,0)],c,(.12,.0,1),'black',14)
    tx,ty=2.86,1.98
    I.box((tx,ty,z+.22),(.50,.72,.40),'canvas'); I.box((tx,ty,z+.445),(.51,.73,.06),'canvas'); [I.box((tx,ty+q,z+.24),(.522,.045,.47),'wood') for q in(-.24,.24)]; I.box((tx-.262,ty,z+.36),(.02,.09,.10),'brass',.005); I.box((tx+.01,ty+.02,z+.585),(.26,.50,.22),'red',.06); I.tube([(tx+.01,ty-.10,z+.68),(tx+.01,ty-.08,z+.76),(tx+.01,ty+.12,z+.76),(tx+.01,ty+.14,z+.68)],.012,'dark',6,.03)
    # a runner from the door to the desk, a mat, lamps, frames for the pictures
    I.box((.35,-2.35,z+.006),(1.10,4.9,.012),'red'); [fl(I,.35+s*.47,-2.35,z+.0135,.05,4.7,'cream') for s in(-1,1)]; [fl(I,.35,-2.35+s*2.33,z+.0135,.99,.05,'cream') for s in(-1,1)]
    hang(I,.35,-1.9,z+2.16,ce,3); hang(I,-3.7,-2.5,z+2.16,ce,3); hang(I,4.15,-2.55,z+2.30,ce,3)
    for s,yy,zz in((1,.55,z+1.90),(-1,.35,z+1.90)): x=s*(xr-.03); I.box((x,yy,zz),(.03,.70 if s>0 else .92,.90 if s>0 else .66),'brass',.01)
    return finish([p,I]+swing,O+'hotel.glb',samples=24,dist=2.0)
def cottage():      # the engine driver's cottage: one room and a stove, with everything a working man owns in it
    reset(); random.seed(23); p=Part('body'); w,d,h,z=6.4,5.6,2.6,.3; y0=-d/2; pn='glass' if FAR else 'pane'; rh=1.95; m_=rh/(d/2)
    FW=[(x-.45,x+.45,z+.85,z+2.05) for x in(-1.85,1.85)]; LW=[(-1.07,-.23,z+.95,z+2.05)]; RW=[(-.97,-.03,z+.95,z+2.05)]; BW=[(-.72,.12,z+1.0,z+2.0)]; DR=(-.53,.53,z,z+2.05)
    p.box((0,0,z/2-.35),(w+.2,d+.2,z+.6),'stone',.02)
    for ax,c,a0,a1,H,sg in(('x',y0,-w/2,w/2,[DR]+FW,-1),('x',d/2,-w/2,w/2,BW,1),('y',-w/2,y0,d/2,LW,-1),('y',w/2,y0,d/2,RW,1)): HH=[DR] if FAR and sg<0 and ax=='x' else ([] if FAR else H); wall(p,ax,c-sg*.08,a0,a1,z,z+h,HH,'plank'); siding(p,ax,c,a0,a1,z,z+h,sg,'cream',.19,holes=HH)
    for a in(-1,1):
        for b in(-1,1): p.box((a*(w/2+.02),b*(d/2+.02),z+h/2),(.14,.14,h),'white',.008)
    f_=.06 if FAR else 0
    for x in(-1.85,1.85): sash(p,'x',x,y0-f_,z+1.45,.9,1.2,-1,sh='paint',pane=pn)
    sash(p,'y',-.65,-w/2-f_,z+1.5,.84,1.1,-1,pane=pn); sash(p,'y',-.5,w/2+f_,z+1.5,.94,1.1,1,pane=pn); sash(p,'x',-.3,d/2+f_,z+1.5,.84,1.0,1,pane=pn); rdoor(p,'x',0,y0,z,1.06,2.05,-1,'paint',open_=not FAR)
    for s in(-1,1): p.poly([(s*w/2-.08*s,y0,z+h),(s*w/2-.08*s,d/2,z+h),(s*w/2-.08*s,0,z+h+rh)],(s*.10,0,0),'plank'); [siding(p,'y',s*w/2+s*.03,-(d/2)*(1-(k*.195+.1)/rh),(d/2)*(1-(k*.195+.1)/rh),z+h+k*.195,z+h+k*.195+.195,s,'cream',.195) for k in range(9)]; p.box((s*(w/2+.06),0,z+h+.95),(.05,.5,.62),'plank'); [p.box((s*(w/2+.09),0,z+h+.74+k*.14),(.03,.44,.05),'white') for k in range(4)]
    for s,o in((-1,.16),(1,.46)): Z=lambda y:z+h+rh-m_*y; e=d/2+o; p.poly([(-w/2-.38,s*e,Z(e)),(-w/2-.38,0,Z(0)),(-w/2-.38,0,Z(0)+.13),(-w/2-.38,s*e,Z(e)+.13)],(w+.76,0,0),'roof'); [p.poly([(a*(w/2+.38),s*e,Z(e)-.02),(a*(w/2+.38),0,Z(0)-.02),(a*(w/2+.38),0,Z(0)+.15),(a*(w/2+.38),s*e,Z(e)+.15)],(a*.05,0,0),'white') for a in(-1,1)]
    p.box((0,0,z+h+rh+.14),(w+.84,.20,.05),'roof'); chimney(p,1.25,1.95,z+h+.35,z+h+rh+.75,.56)
    # the porch: boards, four posts and a roof of its own
    dep=1.6; yp=y0-dep; p.box((0,y0-dep/2,z-.06),(w,dep,.12),'plank'); n=40; [p.box((-w/2+(k+.5)*w/n,y0-dep/2,z+.005),(w/n-.014,dep+.03,.03),'plank') for k in range(n)]; p.box((0,yp+.06,z-.24),(w,.08,.34),'plank'); [p.box((x,yp-.22-.0,z-.24),(1.5,.34,.07),'plank') for x in(0,)]; [p.box((s*.66,yp-.20,z-.40),(.07,.34,.30),'wood') for s in(-1,1)]
    for x in(-3.05,-1.05,1.05,3.05): p.box((x,yp+.12,z+1.06),(.12,.12,2.12),'white',.012); [p.poly([(x+s*.06,yp+.12,z+2.10),(x+s*.36,yp+.12,z+2.10),(x+s*.06,yp+.12,z+1.78)],(0,.05,0),'white') for s in(-1,1) if abs(x+s*.3)<3.1]
    p.box((0,yp+.12,z+2.17),(w,.13,.14),'white',.008); p.poly([(-w/2-.3,yp-.18,z+2.17),(-w/2-.3,y0,z+2.53),(-w/2-.3,y0,z+2.61),(-w/2-.3,yp-.18,z+2.25)],(w+.6,0,0),'roof')
    p.box((-2.1,y0-.30,z+.44),(1.3,.34,.05),'plank',.008); [p.box((-2.1+s*.52,y0-.30,z+.21),(.06,.30,.42),'wood') for s in(-1,1)]; barrel(p,2.85,y0-.36,z,.24,.72)      # a bench, the rain barrel
    if FAR: return finish([p],O+'cottage.glb',samples=12,dist=2.0)
    swing=[]; dy=y0+.08; p.box((0,dy,z+.012),(1.06,.18,.03),'wood'); [p.box((s*.525,dy,z+1.02),(.03,.12,2.05),'wood') for s in(-1,1)]; p.box((0,dy,z+2.04),(1.06,.12,.03),'wood')
    q=Part('swing1',(-.505,dy,z)); swing.append(q); [q.box((-.505+.10+k*.202,dy,z+1.02),(.2035,.038,2.0),'paint',.004) for k in range(5)]; [q.box((0,dy+.028,z+zz),(.92,.022,.13),'paint',.005) for zz in(.28,1.02,1.76)]; R=M.Rotation(-.62,4,'Y'); [q.box((0,dy+.027,z+zz),(.98,.02,.11),'paint',0,R) for zz in(.65,1.39)]; [q.box((-.30,dy-.022,z+zz),(.40,.008,.035),'iron') for zz in(.28,1.76)]
    for o in(-1,1): q.lathe([(0,.012),(.02,.010),(.035,.028),(.055,.030),(.066,0)],(.40,dy+o*.018,z+1.0),(0,o,0),'iron',8)
    # ---- the room
    I=Part('inside'); xl,xr,yf,yb,ce=-3.035,3.035,-2.635,2.635,z+2.56; pq(I,[(xl,yf-.09,z),(xr,yf-.09,z),(xr,yb,z),(xl,yb,z)],(0,0,1),'plank'); pq(I,[(xl,yf,ce),(xr,yf,ce),(xr,yb,ce),(xl,yb,ce)],(0,0,-1),'plank'); [I.box((x,0,ce-.07),(.11,yb-yf,.14),'wood') for x in(-2.0,-.67,.67,2.0)]
    DD=(-.53,.53,z-.1,z+2.05); SD=(('x',yf,1,xl,xr,FW+[DD]),('x',yb,-1,xl,xr,BW),('y',xl,1,yf,yb,LW),('y',xr,-1,yf,yb,RW))
    for ax,c,sg,a0,a1,H in SD:
        lining(I,ax,c,sg,a0,a1,z+.88,ce,H,'paint'); lining(I,ax,c,sg,a0,a1,z,z+.88,H,'wood')
        g=[(-.63,.63)] if c==yf else []; e=[a0]+[q_ for g_ in g for q_ in g_]+[a1]
        for u0,u1 in zip(e[::2],e[1::2]): bx(I,ax,(u0+u1)/2,c+sg*.022,z+.89,u1-u0,.044,.05,'wood'); bx(I,ax,(u0+u1)/2,c+sg*.016,z+.07,u1-u0,.032,.14,'wood'); [bx(I,ax,u0+(k+.5)*(u1-u0)/max(1,round((u1-u0)/.19))+.095,c+sg*.003,z+.50,.010,.006,.74,'dark') for k in range(max(1,round((u1-u0)/.19))-1)]
        for q_ in H: casing(I,ax,c,sg,q_,q_ is not DD)
    # the bed in the back corner, head to the wall: iron frame, a straw mattress and a grey blanket, or the good one
    bxx,by=-2.46,1.60; 
    for yy,hh in((yb-.06,1.15),(.62,.78)):
        for s in(-1,1): I.cyl((bxx+s*.47,yy,z),(bxx+s*.47,yy,z+hh),.020,'iron',7); I.lathe([(0,.022),(.02,.032),(.05,.030),(.065,0)],(bxx+s*.47,yy,z+hh),(0,0,1),'brass',8)
        I.tube([(bxx-.47,yy,z+hh-.06),(bxx+.47,yy,z+hh-.06)],.014,'iron',6); I.tube([(bxx-.47,yy,z+.36),(bxx+.47,yy,z+.36)],.014,'iron',6); [I.cyl((bxx+k*.155,yy,z+.36),(bxx+k*.155,yy,z+hh-.06),.008,'iron',5) for k in range(-2,3)]
    [I.box((bxx+s*.46,1.60,z+.34),(.03,1.92,.06),'iron') for s in(-1,1)]; I.box((bxx,1.60,z+.35),(.90,1.90,.03),'plank')
    b0=Part('swing_bed0'); b0.box((bxx,1.60,z+.42),(.90,1.88,.12),'canvas',.04); b0.box((bxx,2.33,z+.52),(.62,.34,.11),'canvas',.05); b0.box((bxx+.01,1.34,z+.500),(.97,1.30,.05),'slack',.022); b0.box((bxx+.485,1.34,z+.40),(.02,1.28,.20),'slack',.006); b0.box((bxx,2.00,z+.515),(.96,.22,.05),'cream',.02); fl(b0,bxx,.98,z+.527,.90,.05,'red'); fl(b0,bxx,.86,z+.527,.90,.03,'red')
    b1=Part('swing_bed1'); b1.box((bxx,1.60,z+.45),(.92,1.88,.20),'white',.06); [b1.box((bxx,2.34-k*.05,z+.62+k*.10),(.70,.38,.14),'white',.06,M.Rotation(.18,4,'X')) for k in range(2)]; b1.box((bxx+.005,1.30,z+.565),(.99,1.36,.07),'red',.03); b1.box((bxx+.497,1.30,z+.42),(.025,1.32,.28),'red',.008); b1.box((bxx,1.99,z+.585),(.98,.20,.06),'white',.02)
    for a in range(4):
        for b in range(6):
            if (a+b)%2==0: fl(b1,bxx-.36+a*.24,.76+b*.22,z+.6015,.17,.16,['cream','paint','white','brass'][(a*2+b)%4],math.pi/4)
    swing+=[b0,b1]
    # his trunk at the foot of the bed
    I.box((-2.50,.24,z+.21),(.86,.46,.38),'wood',.01); I.lathe([(-.43,.0),(-.43,.235),(.43,.235),(.43,0)],(-2.50,.24,z+.40),(1,0,0),'wood',10,0,math.pi) ; I.box((-2.50,.24,z+.40),(.88,.48,.03),'wood'); [I.box((-2.50+s*.27,.24,z+.22),(.05,.475,.42),'iron') for s in(-1,1)]; I.box((-2.50,.0,z+.36),(.10,.02,.12),'brass',.004); [I.tube([(-2.50+s*.44,.16,z+.28),(-2.50+s*.475,.18,z+.25),(-2.50+s*.475,.30,z+.25),(-2.50+s*.44,.32,z+.28)],.010,'dark',4) for s in(-1,1)]
    # washstand with jug and basin, a towel, a small looking glass
    wx,wy=-2.76,-1.66; I.box((wx,wy,z+.74),(.48,.74,.035),'wood',.008); I.box((wx,wy,z+.18),(.42,.66,.03),'wood'); [leg(I,(wx+a*.20,wy+b*.33,z+.36),.045,.045,.73,'wood') for a in(-1,1) for b in(-1,1)]; I.box((wx-.225,wy,z+.84),(.02,.74,.18),'wood',.006); I.lathe([(0,.07),(.03,.10),(.10,.185),(.115,.20),(.115,.185),(.04,.08),(.04,0)],(wx+.02,wy-.10,z+.758),(0,0,1),'white',16); I.lathe([(.072,.137),(.072,0)],(wx+.02,wy-.10,z+.758),(0,0,1),'steel',16)
    I.lathe([(0,.06),(.02,.075),(.12,.095),(.20,.08),(.26,.05),(.31,.06),(.33,.065),(.30,.045),(.10,.05)],(wx+.0,wy+.22,z+.758),(0,0,1),'white',12); I.tube([(wx,wy+.30,z+1.02),(wx,wy+.365,z+.98),(wx,wy+.36,z+.88),(wx,wy+.305,z+.84)],.012,'white',5); I.box((wx+.12,wy-.31,z+.775),(.09,.06,.03),'cream',.012); I.lathe([(0,.10),(.22,.14),(.22,.13),(.02,.09)],(wx+.02,wy+.05,z+.195),(0,0,1),'iron',12)
    I.tube([(xl+.05,wy-.82,z+1.10),(xl+.05,wy-.46,z+1.10)],.010,'wood',5); I.box((xl+.055,wy-.64,z+.90),(.03,.26,.42),'white',.010); [I.box((xl+.055,wy-.64,z+.74+k*.03),(.033,.262,.010),'red') for k in range(2)]; I.box((xl+.015,wy,z+1.42),(.03,.36,.48),'wood',.01); pq(I,[(xl+.032,wy-.14,z+1.22),(xl+.032,wy+.14,z+1.22),(xl+.032,wy+.14,z+1.62),(xl+.032,wy-.14,z+1.62)],(1,0,0),'steel')
    # the stove: cast iron, a fire door, kettle and pan, the pipe up through the ceiling, coal in a bucket
    sx,sy=1.25,2.20; I.box((sx,sy,z+.012),(1.16,.84,.024),'stone'); [I.lathe([(0,.045),(.02,.05),(.05,.022),(.16,.035)],(sx+a*.34,sy+b*.21,z+.024),(0,0,1),'iron',7) for a in(-1,1) for b in(-1,1)]; f0=sy-.28
    I.box((sx,sy+.25,z+.46),(.80,.04,.56),'iron'); [I.box((sx+s*.385,sy,z+.46),(.03,.52,.56),'iron') for s in(-1,1)]; I.box((sx,sy,z+.19),(.80,.54,.03),'iron'); I.box((sx,sy,z+.755),(.90,.62,.04),'black',.010); I.box((sx+.19,f0+.02,z+.46),(.40,.035,.54),'iron'); I.box((sx-.21,f0+.02,z+.68),(.40,.035,.11),'iron'); I.box((sx-.21,f0+.02,z+.245),(.40,.035,.11),'iron'); [I.box((sx-.21+s*.175,f0+.02,z+.46),(.05,.035,.33),'iron') for s in(-1,1)]
    panel(I,'x',f0+.002,-1,sx+.19,z+.46,.33,.42,'black',.018); I.lathe([(0,.010),(.03,.018),(.045,0)],(sx+.07,f0-.014,z+.46),(0,-1,0),'brass',7); [I.box((sx-.21-.11+k*.055,f0+.012,z+.46),(.014,.014,.33),'black') for k in range(5)]; I.box((sx-.21,sy+.12,z+.46),(.38,.02,.50),'soot'); I.box((sx-.01,sy-.02,z+.46),(.02,.46,.50),'soot'); I.box((sx-.20,sy-.05,z+.27),(.34,.34,.07),'coal',.02); I.box((sx,f0-.09,z+.20),(.84,.14,.02),'black')
    [I.lathe([(0,.10),(.006,.10),(.006,.0)],(sx+a*.2,sy+b*.13,z+.775),(0,0,1),'iron',12) for a,b in((-1,-1),(1,-1),(1,1))]; I.cyl((sx-.2,sy+.14,z+.77),(sx-.2,sy+.14,ce),.068,'black',12); I.lathe([(-.03,.11),(0,.11),(0,.068)],(sx-.2,sy+.14,ce),(0,0,1),'black',12); I.lathe([(0,.085),(.03,.072)],(sx-.2,sy+.14,z+.775),(0,0,1),'black',12); I.lathe([(-.02,.078),(.02,.078)],(sx-.2,sy+.14,z+1.55),(0,0,1),'black',12)
    I.lathe([(0,.095),(.02,.11),(.09,.105),(.13,.06),(.145,.055),(.15,.015),(.175,.018),(.185,0)],(sx+.2,sy+.12,z+.782),(0,0,1),'soot',12); I.tube([(sx+.10,sy+.12,z+.88),(sx+.10,sy+.12,z+1.02),(sx+.30,sy+.12,z+1.02),(sx+.30,sy+.12,z+.88)],.008,'iron',5,.05); I.tube([(sx+.28,sy+.07,z+.84),(sx+.34,sy+.02,z+.87),(sx+.37,sy-.01,z+.93)],.014,'soot',6)
    I.lathe([(0,.10),(.045,.125),(.045,.115),(.01,.095),(.01,0)],(sx-.19,sy-.13,z+.782),(0,0,1),'iron',13); I.tube([(sx-.29,sy-.20,z+.82),(sx-.46,sy-.31,z+.84)],.010,'iron',5); I.lathe([(0,.10),(.26,.145),(.26,.13),(.02,.09)],(1.93,2.34,z),(0,0,1),'iron',11); [I.box((1.93+math.cos(k*2.3)*.055,2.34+math.sin(k*2.3)*.055,z+.235+.015*(k%2)),(.09,.08,.07),'coal',0,M.Rotation(k*1.3,4,'Z')) for k in range(5)]; I.tube([(1.80,2.34,z+.25),(1.80,2.30,z+.40),(2.06,2.30,z+.40),(2.06,2.34,z+.25)],.006,'iron',4); I.cyl((.72,2.56,z),(.72,2.58,z+.62),.008,'iron',5)
    fm=Part('swing_f',(sx-.21,sy-.06,z+.30))      # its flames, behind the bars
    for k,(ox,oy,ww,hh_) in enumerate(((-.09,.0,.13,.22),(.02,.05,.17,.29),(.10,-.02,.12,.20))):
        F=[(ox-ww*.30,0),(ox-ww*.5,hh_*.25),(ox-ww*.28,hh_*.62),(ox+ww*.06,hh_),(ox+ww*.26,hh_*.60),(ox+ww*.5,hh_*.25),(ox+ww*.28,0)]; r=fm._add([(sx-.21+a,sy-.06+oy,z+.30+b_) for a,b_ in F],[(0,1,5,6),(1,2,4,5),(2,3,4)],'glow',uvs=[(.2,0),(0,.25),(.22,.62),(.5,1),(.76,.6),(1,.25),(.8,0)]); fm.ex+=r[1]
    swing.append(fm)
    # his socks and a cloth drying on a rail behind the stove, two pans on the wall
    I.tube([(1.34,yb-.07,z+1.34),(1.98,yb-.07,z+1.34)],.009,'brass',6); [I.box((1.34+k*.64,yb-.035,z+1.34),(.025,.07,.025),'brass') for k in range(2)]
    for k,(x_,m__) in enumerate(((1.45,'cream'),(1.57,'cream'),(1.73,'slack'))): I.box((x_,yb-.07,z+1.21-.01*k),(.075,.035,.28),m__,.014); I.box((x_+.035,yb-.07,z+1.085-.01*k),(.15,.035,.07),m__,.016)
    I.box((1.89,yb-.07,z+1.20),(.13,.022,.30),'canvas',.008); [(I.lathe([(0,r_),(.035,r_+.012),(.035,r_),(.006,r_-.01),(.006,0)],(x_,yb-.005,z+1.74),(0,-1,0),'iron',13),I.box((x_,yb-.022,z+1.74+r_+.10),(.022,.012,.20),'iron')) for x_,r_ in((1.52,.105),(1.84,.085))]
    # the dresser in the back right corner: plates, tins, jars, a loaf under a cloth
    X,Y=2.58,2.44; I.box((X,Y,z+.42),(.86,.36,.80),'wood',.01); I.box((X,Y-.01,z+.84),(.92,.42,.035),'wood',.01); [panel(I,'x',Y-.18,-1,X+s*.21,z+.40,.36,.60) for s in(-1,1)]; [I.lathe([(0,.008),(.02,.014),(.03,0)],(X+s*.05,Y-.19,z+.46),(0,-1,0),'brass',7) for s in(-1,1)]; [I.box((X+s*.44,yb-.10,z+1.42),(.03,.20,1.14),'wood') for s in(-1,1)]; [I.box((X,yb-.10,z+zz),(.88,.20,.025),'wood') for zz in(1.24,1.60)]; I.box((X,yb-.11,z+1.99),(.96,.24,.04),'wood',.01); pq(I,[(X-.43,yb-.008,z+.86),(X+.43,yb-.008,z+.86),(X+.43,yb-.008,z+1.98),(X-.43,yb-.008,z+1.98)],(0,-1,0),'wood')
    [I.lathe([(0,.045),(.006,.08),(.014,.105),(.010,0)],(X-.27+k*.235,yb-.055,z+1.725),(0,-1,.22),'white',13) for k in range(3)]; [I.lathe([(0,.024),(.03,.034),(.07,.038),(.05,.0)],(X-.33+k*.11,yb-.12,z+1.255),(0,0,1),['cream','white','cream'][k],8) for k in range(3)]; [I.cyl((X+.05+k*.10,yb-.11,z+1.253),(X+.05+k*.10,yb-.11,z+1.253+[.13,.13,.11,.15][k]),.040,['red','cream','steel','paint'][k],10) for k in range(4)]; [bottle(I,X-.36+k*.11,yb-.10,z+.857,['paint','dark'][k%2],.9) for k in range(2)]
    I.box((X+.02,Y-.05,z+.90),(.30,.17,.085),'bark',.035); I.lathe([(0,.07),(.16,.08),(.17,.05),(.19,.05),(.20,0)],(X+.33,Y+.03,z+.857),(0,0,1),'cream',10); I.box((X-.24,Y-.10,z+.866),(.26,.17,.018),'plank',.004); I.box((X-.25,Y-.10,z+.8785),(.17,.022,.006),'steel')
    # the table under the right window, two chairs that don't match, a lamp, a cup, yesterday's paper
    tx,ty=2.12,-.50; I.box((tx,ty,z+.745),(1.02,.74,.035),'plank',.006); I.box((tx,ty,z+.68),(.88,.60,.09),'wood'); [leg(I,(tx+a*.42,ty+b*.28,z+.36),.055,.055,.72,'wood') for a in(-1,1) for b in(-1,1)]; chair(I,tx-.05,ty+.64,z,.12); chair(I,tx+.02,ty-.66,z,math.pi-.25)
    I.lathe([(0,.07),(.015,.065),(.03,.02),(.05,.055),(.10,.06),(.13,.025),(.15,.028)],(tx+.30,ty+.08,z+.763),(0,0,1),'brass',11); I.lathe([(.15,.026),(.20,.042),(.27,.030),(.36,.020)],(tx+.30,ty+.08,z+.763),(0,0,1),'lamp',10); I.lathe([(0,.022),(.03,.036),(.085,.038),(.07,0)],(tx-.20,ty-.16,z+.763),(0,0,1),'steel',9); I.lathe([(0,.05),(.014,.10),(.008,.0)],(tx-.12,ty+.16,z+.763),(0,0,1),'cream',12); I.box((tx+.08,ty-.20,z+.767),(.30,.21,.008),'white',0,M.Rotation(.3,4,'Z')); [fl(I,tx+.08-math.sin(.3)*(k-2.5)*.03,ty-.20+math.cos(.3)*(k-2.5)*.03,z+.7725,.24,.009 if k<5 else .02,'dark',.3) for k in range(6)]
    # under the back window a bench with his tools: lantern, oil can, a spanner, books
    I.box((-.30,2.44,z+.46),(1.20,.34,.04),'plank',.006); [I.box((-.30+s*.52,2.44,z+.22),(.05,.30,.44),'wood') for s in(-1,1)]; I.box((-.30,2.50,z+.16),(1.0,.22,.025),'plank'); I.lathe([(0,.075),(.05,.08),(.06,.05)],(-.70,2.44,z+.48),(0,0,1),'black',10); I.lathe([(.06,.05),(.12,.06),(.19,.045)],(-.70,2.44,z+.48),(0,0,1),'white',10); I.lathe([(.19,.05),(.21,.07),(.25,.03),(.27,0)],(-.70,2.44,z+.48),(0,0,1),'black',10); I.tube([(-.765,2.44,z+.56),(-.765,2.44,z+.80),(-.635,2.44,z+.80),(-.635,2.44,z+.56)],.006,'black',5,.05)
    I.lathe([(0,.07),(.08,.075),(.13,.03),(.15,.018)],(-.44,2.42,z+.48),(0,0,1),'brass',10); I.tube([(-.44,2.42,z+.62),(-.40,2.38,z+.72),(-.31,2.29,z+.76)],.007,'brass',5); [I.box((-.10+.008*k,2.45-.006*k,z+.495+k*.034),(.24-.02*k,.17,.030),['red','paint','dark'][k],.004,M.Rotation(.1*k-.1,4,'Z')) for k in range(3)]; I.box((.16,2.42,z+.487),(.26,.035,.014),'steel',0,M.Rotation(.5,4,'Z')); [I.box((-.62+k*.30,2.50,z+.24),(.22,.18,.14),['wood','iron','plank'][k],.008) for k in range(3)]
    # pegs by the bed: his coat and cap; boots under them
    I.box((-1.42,yb-.015,z+1.66),(.72,.03,.09),'wood',.006); [I.tube([(-1.68+k*.26,yb-.03,z+1.66),(-1.68+k*.26,yb-.10,z+1.68)],.012,'wood',6) for k in range(3)]
    for cx_,zh,L,mt in((-1.68,z+1.64,.98,'dark'),(-1.20,z+1.64,.72,'canvas')):
        pr=[(0,.04,.03),(.05,.10,.05),(.13,.18,.06),(.45,.18,.07),(L,.22,.085)]; N=10; v=[]; f=[]
        for q_,ra,rb in pr:
            for i in range(N): b=2*math.pi*i/N; k_=1+(.10 if i%2 else -.06)*(q_>.3); v.append(V((cx_+math.cos(b)*ra*k_,yb-.115+math.sin(b)*rb*k_,zh-q_)))
        for j in range(len(pr)-1): f+=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for i in range(N)]
        f.append(tuple(range(N))); f.append(tuple(range((len(pr)-1)*N,len(pr)*N))); I._add(v,f,mt); [I.tube([(cx_+s*.15,yb-.12,zh-.12),(cx_+s*.225,yb-.14,zh-.36),(cx_+s*.235,yb-.16,zh-.60)],.046,mt,5) for s in(-1,1)]
    I.lathe([(0,.13),(.035,.14),(.085,.12),(.10,0)],(-1.43,yb-.13,z+1.66),(0,-.3,1),'black',12); [(I.box((-1.55+s*.13,2.44,z+.04),(.095,.27,.07),'dark',.025),I.cyl((-1.55+s*.13,2.50,z+.05),(-1.55+s*.13,2.51,z+.30),.052,'dark',9)) for s in(0,1)]
    # a shelf with the clock between the front window and the corner, and the frame for the photograph over the trunk
    I.box((xl+.016,-.0+.24,z+1.62),(.032,.46,.58),'wood',.01); I.box((xr-.09,1.10,z+1.48),(.18,.62,.03),'wood',.006); [I.box((xr-.05,1.10+s*.24,z+1.42),(.10,.025,.10),'wood') for s in(-1,1)]; I.box((xr-.09,1.10,z+1.62),(.11,.20,.25),'wood',.012); I.poly([(xr-.145,1.0,z+1.745),(xr-.145,1.20,z+1.745),(xr-.145,1.10,z+1.84)],(.11,0,0),'wood'); I.lathe([(0,.075),(.006,.075),(.006,0)],(xr-.146,1.10,z+1.645),(-1,0,0),'white',14); I.box((xr-.1535,1.10,z+1.672),(.002,.007,.055),'black'); I.box((xr-.1535,1.125,z+1.645),(.002,.05,.008),'black'); [I.lathe([(0,.03),(.01,.012),(.07,.012),(.08,.022),(.15,.011),(.15,0)],(xr-.09,1.10+s*.23,z+1.495),(0,0,1),'brass' if s<0 else 'white',7) for s in(-1,1)]
    # what stands in the front right corner until there is money for an armchair
    c0=Part('swing_crate'); crate(c0,2.42,-2.02,z,.52,.15); c0.lathe([(0,.09),(.14,.11),(.14,.10),(.02,.08)],(2.36,-2.0,z+.52),(0,0,1),'iron',10); sack(c0,2.50,-2.04,z+.50,.4) if False else None; c0.box((2.56,-2.10,z+.55),(.20,.28,.05),'canvas',.02); [c0.box((2.74+.012*(k%3),-1.66-.01*(k%2),z+.016+k*.030),(.32,.25,.028),['white','cream','canvas'][k%3],0,M.Rotation(.12*(k%4)-.2,4,'Z')) for k in range(9)]; swing.append(c0)
    c1=Part('swing_chair'); easy(c1,2.42,-2.02,z,math.pi+.62,.50); c1.box((2.42,-2.02,z+.475),(.30,.28,.06),'cream',.03,M.Rotation(.9,4,'Z')); swing.append(c1)
    u=Part('swing_cur'); [curtain(u,'x',yf,1,H,z+2.24) for H in FW]; curtain(u,'y',xl,1,LW[0],z+2.24); curtain(u,'y',xr,-1,RW[0],z+2.24); curtain(u,'x',yb,-1,BW[0],z+2.20); swing.append(u)
    g=Part('swing_rug'); g.box((-.35,-.10,z+.006),(1.9,1.35,.012),'red'); [fl(g,-.35+s*.84,-.10,z+.0135,.06,1.19,'cream') for s in(-1,1)]; [fl(g,-.35,-.10+s*.565,z+.0135,1.62,.06,'cream') for s in(-1,1)]; [fl(g,-.35+k*.44,-.10,z+.0135,.30,.30,['cream','paint','cream'][k+1],math.pi/4) for k in(-1,0,1)]; [fl(g,-.35+k*.44,-.10,z+.0145,.17,.17,['red','cream','red'][k+1],math.pi/4) for k in(-1,0,1)]; [g.box((-.35+s*.97,-.10+(k-5)*.12,z+.004),(.05,.012,.006),'cream') for s in(-1,1) for k in range(11)]; swing.append(g)
    l=Part('swing_lamp'); hang(l,.35,.25,z+1.78,ce); l.lathe([(.27,.20),(.40,.055),(.40,.05),(.27,.195)],(.35,.25,z+1.78),(0,0,1),'paint',14); swing.append(l)
    fr=Part('swing_pic'); fr.box((xl+.015,1.60,z+1.62),(.03,.92,.66),'brass',.01); fr.box((-.30,yf+.0,z+.2),(.001,.001,.001),'brass'); fr.box((xr-.015,-1.72,z+1.55),(.03,.46,.58),'brass',.01); swing.append(fr)
    return finish([p,I]+swing,O+'cottage.glb',samples=24,dist=1.6)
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
def warehouse():      # the middle door stands open: a floor of goods inside
    reset(); random.seed(6); p=Part('body'); I=Part('inside'); w,d,h,z=22.0,11.0,5.2,.9; y0=-d/2; p.box((0,0,z/2-.3),(w+.2,d+.2,z+.6),'stone',.02); holes=[(x-1.3,x+1.3,z,z+3.2) for x in(-7,0,7)]
    for yy,sg in((y0,-1),(d/2,1)): wall(p,'x',yy,-w/2,w/2,z,z+h,[(-1.3,1.3,z,z+3.2)] if sg<0 else [],'brick',.3); D=(-7,7) if sg<0 else(-7,0,7); [p.box((x,yy+sg*.18,z+1.6),(2.6,.12,3.2),'paint',.01) for x in D]; [[p.box((x+a*1.2,yy+sg*.26,z+1.6),(.16,.06,3.2),'wood') for a in(-1,1)] for x in D]; [p.box((x,yy+sg*.2,z+3.35),(3.0,.24,.3),'stone',.02) for x in(-7,0,7)]; [sash(p,'x',x,yy+sg*.15,z+4.3,1.2,.9,sg,bars=(2,0)) for x in(-3.5,3.5)]; [p.box((x,yy+sg*.2,z+h/2),(.5,.2,h),'brick') for x in(-10.7,-3.5-1.8,3.5+1.8,10.7)]
    for s in(-1,1): wall(p,'y',s*w/2,y0,d/2,z,z+h,[],'brick',.3); p.poly([(s*(w/2-.15),y0,z+h),(s*(w/2-.15),d/2,z+h),(s*(w/2-.15),0,z+h+2.6)],(s*.3,0,0),'brick'); p.poly([(-w/2-.4,s*(d/2+.5),z+h-.2),(-w/2-.4,0,z+h+2.6),(-w/2-.4,0,z+h+2.75),(-w/2-.4,s*(d/2+.5),z+h)],(w+.8,0,0),'roof')
    p.box((0,y0-1.4,z-.1),(w,2.6,.2),'plank'); [p.box((x,y0-2.5,z/2-.1),(.25,.25,z),'wood') for x in range(-10,11,4)]; p.poly([(-w/2,y0-2.9,z+3.6),(-w/2,y0,z+4.1),(-w/2,y0,z+4.2),(-w/2,y0-2.9,z+3.7)],(w,0,0),'roof'); p.poly([(-w/2,y0-2.92,z+3.58),(-w/2,y0,z+4.08),(-w/2,y0,z+4.05),(-w/2,y0-2.92,z+3.55)],(w,0,0),'plank'); p.box((0,y0-2.93,z+3.64),(w+.06,.05,.22),'wood'); [crate(p,x,y0-.75,z,s,r) for x,s,r in((-9.9,.8,.1),(-9.0,.7,-.1),(9.2,.8,.12),(10.0,.65,-.2),(4.6,.7,.1))]; [barrel(p,-4.9+k*.62,y0-.6,z) for k in range(3)]
    for s in(-1,1): p.box((s*2.05,y0-.24,z+1.6),(1.36,.09,3.2),'paint',.01); [p.box((s*2.05+a*.6,y0-.31,z+1.6),(.14,.05,3.2),'wood') for a in(-1,1)]; p.box((s*1.36,y0,z+1.6),(.12,.36,3.2),'wood')
    p.box((0,y0-.28,z+3.24),(5.6,.10,.10),'iron'); [p.box((0,y0-2.75-k*.30,z*.75-k*z*.25-.35),(2.4,.32,z*.0+.7),'wood') for k in range(3)]
    I.box((0,0,z-.02),(w-.32,d-.32,.08),'plank'); [I.box((0,s*(d/2-.17),z+h/2),(w-.32,.05,h),'plank') for s in(1,)]; [I.box((s*(w/2-.17),0,z+h/2),(.05,d-.32,h),'plank') for s in(-1,1)]; [I.box((s*6.05,-d/2+.17,z+h/2),(9.5,.05,h),'plank') for s in(-1,1)]; I.box((0,-d/2+.17,z+4.2),(2.6,.05,2.0),'plank'); I.box((0,0,z+h+.02),(w-.32,d-.32,.06),'plank')
    for x in(-7.2,-3.6,3.6,7.2): I.box((x,0,z+h/2),(.26,.26,h),'wood',.02); I.box((x,0,z+h-.2),(.22,d-.4,.3),'wood'); [I.poly([(x-.08,s*.13,z+h-1.1),(x-.08,s*1.0,z+h-.35),(x-.08,s*.13,z+h-.35)],(.16,0,0),'wood') for s in(-1,1)]
    for i in range(4):      # crates, two and three high
        for j in range(2):
            for k in range(2+(i+j)%2): crate(I,-9.9+i*.98,4.6-j*.98,z+k*.86,.84,random.uniform(-.08,.08))
    for i in range(4):
        for j in range(2):
            for k in range(3): sack(I,-9.9+i*.80,-4.4+j*.50,z+.02+k*.24,random.uniform(-.1,.1)+(k%2)*.12)
    for i in range(5):
        for j in range(2): barrel(I,10.2-j*.62,4.7-i*.62,z,.28,.8); j==0 and i<4 and barrel(I,10.2,4.4-i*.62,z+.81,.28,.8)
    I.box((8.6,-3.2,z+.98),(2.6,.9,.08),'plank'); [I.box((8.6+a*1.15,-3.2+b*.35,z+.47),(.1,.1,.94),'wood') for a in(-1,1) for b in(-1,1)]; I.box((9.2,-3.3,z+1.08),(.34,.26,.10),'cream',.01); lamp(I,7.7,-3.4,z+1.02); I.box((5.6,3.6,z+.12),(1.3,1.0,.2),'iron',.02); I.box((5.6,4.2,z+.75),(.14,.14,1.3),'iron'); I.box((5.6,4.1,z+1.35),(.9,.08,.12),'brass',.01)
    for k in range(3): I.box((1.6+k*.2,4.9,z+1.0+k*.02),(.9,.12,1.9),'plank',0,M.Rotation(.06*k,4,'X'))
    p.box((0,y0-.32,z+h-.55),(7,.08,.8),'white',.02); p.quad([(-3.4,y0-.37,z+h-.88),(3.4,y0-.37,z+h-.88),(3.4,y0-.37,z+h-.22),(-3.4,y0-.37,z+h-.22)],'sign')
    return finish([p,I],O+'warehouse.glb',samples=18,dist=2.2)
def elevator():      # the wagon shed at its side is open at both ends: drive in over the grate, tip, drive out
    reset(); random.seed(3); p=Part('body'); w,d,h=8.5,8.5,15.0; z=.2
    for ax,c,sg in(('x',-d/2,-1),('x',d/2,1),('y',-w/2,-1),('y',w/2,1)): wall(p,ax,c,-w/2,w/2,z,z+h,[],'red'); siding(p,ax,c+sg*.08,-w/2,w/2,z,z+h,sg,'red',.28)
    [p.poly([(s*(w/2+.4),-d/2-.4,z+h-.2),(s*2.2,-d/2-.4,z+h+2.6),(s*2.2,-d/2-.4,z+h+2.75),(s*(w/2+.4),-d/2-.4,z+h)],(0,d+.8,0),'roof') for s in(-1,1)]; [p.poly([(-w/2,yy,z+h),(w/2,yy,z+h),(2.2,yy,z+h+2.6),(-2.2,yy,z+h+2.6)],(0,.12,0),'red') for yy in(-d/2,d/2-.12)]
    p.box((0,0,z+h+3.9),(4.2,6.4,3.2),'red'); [siding(p,'y',s*2.1,-3.2,3.2,z+h+2.3,z+h+5.5,s,'red',.28) for s in(-1,1)]; [sash(p,'y',yy,s*2.12,z+h+4.2,.8,1.0,s) for s in(-1,1) for yy in(-1.6,1.6)]; [p.poly([(s*2.5,-3.6,z+h+5.4),(0,-3.6,z+h+7.0),(0,-3.6,z+h+7.15),(s*2.5,-3.6,z+h+5.55)],(0,7.2,0),'roof') for s in(-1,1)]; [p.poly([(-2.1,yy,z+h+5.5),(2.1,yy,z+h+5.5),(0,yy,z+h+6.9)],(0,.1,0),'red') for yy in(-3.2,3.1)]
    [p.box((w/2+6.3,s*0,z+2.0),(.12,5.0,4.0),'plank') for s in(1,)]; p.box((w/2+3.2,0,z-.06),(6.4,5.0,.14),'plank'); [p.box((x,s*2.45,z+2.0),(.24,.24,4.0),'wood') for x in(w/2+1.0,w/2+5.6) for s in(-1,1)]; [p.box((w/2+3.3,s*2.45,z+3.75),(6.0,.2,.5),'plank') for s in(-1,1)]; [p.box((w/2+.55,s*2.45,z+1.9),(.9,.1,3.6),'plank') for s in(-1,1)]; [p.box((w/2+6.0,s*2.45,z+1.9),(.6,.1,3.6),'plank') for s in(-1,1)]; [p.poly([(w/2+x,-2.5,z+3.95),(w/2+x,2.5,z+3.95),(w/2+x,0,z+5.35)],(.1,0,0),'plank') for x in(6.25,)]; [p.box((w/2+3.3,-.7+k*.2,z+.03),(1.6,.06,.05),'iron') for k in range(8)]; p.box((w/2+3.3,0,z+.012),(1.7,1.7,.01),'dark'); [p.box((w/2+.75,1.4-k*.55,z+.17),(.75,.45,.28),'canvas',.13) for k in range(3)]; p.box((w/2+.72,.6,z+.44),(.75,.45,.28),'canvas',.13); p.cyl((w/2+.3,-1.2,z+.02),(w/2+.15,-1.2,z+1.5),.02,'wood',5); p.box((w/2+.3,-1.2,z+.15),(.05,.3,.36),'iron'); [p.poly([(w/2,s*2.9,z+3.8),(w/2,0,z+5.4),(w/2,0,z+5.5),(w/2,s*2.9,z+3.95)],(6.8,0,0),'roof') for s in(-1,1)]; [p.poly([(w/2,s*2.92,z+3.76),(w/2,0,z+5.37),(w/2,0,z+5.35),(w/2,s*2.92,z+3.73)],(6.82,0,0),'plank') for s in(-1,1)]; [p.box((w/2+3.4,s*2.93,z+3.85),(6.84,.05,.2),'wood') for s in(-1,1)]; p.tube([(-1,-d/2-.2,z+9),(-1,-d/2-2.0,z+6.4),(-1,-d/2-2.6,z+4.4)],.16,'iron',10,.8); p.box((0,-d/2-.14,z+h-2.0),(6.8,.08,1.6),'white',.02); p.quad([(-3.3,-d/2-.20,z+h-2.7),(3.3,-d/2-.20,z+h-2.7),(3.3,-d/2-.20,z+h-1.3),(-3.3,-d/2-.20,z+h-1.3)],'sign')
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

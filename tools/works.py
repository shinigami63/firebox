# Places of work you can walk into: the sawmill, its log piles and stacks of boards, the smithy, the mine head. python3 works.py NAME, and again with FAR=1
# Pieces whose name starts with 'swing' move (game/labour.gd turns them); the light version leaves them out.
from town import *
import kit
if kit.FAR: kit.SUB=6.
O='/root/firebox/models/'; pi=math.pi
def log(p,a,b,r,seg=9,flat=None,rim=True):      # a felled trunk: bark round it, pale sawn ends. flat = (axis vector, distance): one side sawn off already
    a,b=V(a),V(b); x=(b-a).normalized(); u=x.cross(V((0,0,1))); u=u.normalized() if u.length>.1 else V((1,0,0)); w=u.cross(x); seg=6 if kit.FAR else seg
    c=[(u*math.cos(k*2*pi/seg)+w*math.sin(k*2*pi/seg)) for k in range(seg)]
    if flat:
        n,d=V(flat[0]),flat[1]; c2=[]
        for k in range(seg):
            q,s=c[k]*r,c[(k+1)%seg]*r; c2.append(q) if q.dot(n)<=d else None
            if (q.dot(n)<=d)!=(s.dot(n)<=d): t=(d-q.dot(n))/(s.dot(n)-q.dot(n)); c2.append(q+(s-q)*t)
        c=[q/r for q in c2]; seg=len(c)
    for k in range(seg):
        q,s=c[k]*r,c[(k+1)%seg]*r; fl=flat and abs(q.dot(V(flat[0]))-flat[1])<1e-4 and abs(s.dot(V(flat[0]))-flat[1])<1e-4
        if fl or k==0 or True: p._add([a+q,a+s,b+s,b+q],[(0,1,2,3)],'fresh' if fl else 'bark')
    for e,d in((a,-1),(b,1)):
        p._add([e]+[e+q*r for q in c],[((0,k+1,(k+1)%seg+1) if d<0 else (0,(k+1)%seg+1,k+1)) for k in range(seg)],'bark' if rim and not kit.FAR else 'fresh')
        if rim and not kit.FAR: h=e+x*d*.009+c[0]*r*.05; p._add([h]+[h+q*r*.30 for q in c],[((0,k+1,(k+1)%seg+1) if d<0 else (0,(k+1)%seg+1,k+1)) for k in range(seg)],'dust')
        if rim and not kit.FAR: e2=e+x*d*.006; p._add([e2]+[e2+q*r*(.90 if not flat else .93) for q in c],[((0,k+1,(k+1)%seg+1) if d<0 else (0,(k+1)%seg+1,k+1)) for k in range(seg)],'fresh')
def heap(p,c,r,h,mat,n=14,s=1,lumps=0):       # sawdust, coal, waste rock: a heap that slumped by itself
    random.seed(s); R=[(0,.0),(.28,.10),(.55,.38),(.80,.75),(1.,1.),(1.12,1.18)]; v=[V(c)+V((0,0,h))]; f=[]; n=8 if kit.FAR else n; ph=random.random()*6
    for t,k in R[1:]:
        for i in range(n): a=2*pi*i/n; q=r*t*(1+.10*math.sin(3*a+ph)+random.uniform(-.05,.05)); v.append(V(c)+V((math.cos(a)*q,math.sin(a)*q,h*(1-k)+random.uniform(-.035,.035)*h)))
    for i in range(n): f.append((0,1+i,1+(i+1)%n))
    for j in range(len(R)-2):
        for i in range(n): q=(i+1)%n; f.append((1+j*n+i,1+(j+1)*n+i,1+(j+1)*n+q,1+j*n+q))
    p._add(v,f,mat)
    for _ in range(0 if kit.FAR else lumps):      # loose pieces lying on it, more and bigger ones near the foot
        a=random.random()*6.28; t=random.random()**.6*1.08; k=next((R[j][1]+(R[j+1][1]-R[j][1])*(t-R[j][0])/(R[j+1][0]-R[j][0]) for j in range(5) if t<=R[j+1][0]),1.); q=V(c)+V((math.cos(a)*r*t,math.sin(a)*r*t,h*(1-k)*.99)); g=random.uniform(.05,.11)*(.6+t*.8)*min(1.6,max(.6,r/2.2)); M_=M.Rotation(random.random()*6,3,'Z')@M.Rotation(random.random()*6,3,'X')
        w=[q+M_@V(o)*g*random.uniform(.7,1.3) for o in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,.8),(0,0,-.8))]; p._add(w,[(0,2,4),(2,1,4),(1,3,4),(3,0,4),(2,0,5),(1,2,5),(3,1,5),(0,3,5)],mat)
def soffit(p,x0,x1,y,z,zr,cy=0):     # boards under a gable roof: from the eaves (y, z) up to the ridge zr, both sides, and a board along every edge
    for s in(-1,1):
        p.poly([(x0,cy+s*y,z),(x0,cy,zr),(x0,cy,zr-.03),(x0,cy+s*y,z-.03)],(x1-x0,0,0),'plank'); p.box(((x0+x1)/2,cy+s*(y+.05),z+.04),(x1-x0+.08,.05,.24),'wood')
        for x in(x0-.03,x1+.03): beam(p,(x,cy+s*(y+.06),z+.03),(x,cy-s*.04,zr+.10),.05,.26,'wood')
def beam(p,a,b,w,h,mat):     # a squared timber from a to b
    a,b=V(a),V(b); d=b-a; p.box((a+b)/2,(d.length,w,h),mat,0,d.to_track_quat('X','Z').to_matrix().to_4x4())
def wheel(p,c,r,mat='wood',spokes=10,ax=(0,1,0),w=.07,rim='iron'):
    c=V(c); p.lathe([(-w/2,r),(w/2,r),(w/2,r-.07),(-w/2,r-.07),(-w/2,r)],c,ax,mat,20); p.lathe([(-w/2-.004,r+.012),(w/2+.004,r+.012)],c,ax,rim,20); A=V(ax); p.cyl(c-A*.09,c+A*.09,.075,mat,8); e1=A.cross(V((0,0,1))).normalized(); e2=V((0,0,1))
    for k in range(spokes): a=2*pi*k/spokes; p.cyl(c,c+(e1*math.cos(a)+e2*math.sin(a))*(r-.04),.02,mat,4)
F=.14
def sawmill():      # front = -y, open. The log rides on a carriage along x past the blade, the board lies down on the rollers behind it
    reset(); random.seed(5); p=Part('body'); f=F
    p.box((0,0,f-.05),(24.5,10.5,.10),'plank')
    for yy in(-5.3,5.3): p.box((0,yy,f-.10),(24.6,.16,.24),'wood')
    for x in(-12.27,12.27): p.box((x,0,f-.10),(.16,10.5,.24),'wood')
    X=[-12+4*i for i in range(7)]
    for x in X:
        for s in(-1,1): p.box((x,s*5,(f+5.1)/2),(.26,.26,5.1-f),'wood',.02); p.box((x,s*5,f+.05),(.36,.36,.10),'wood')
        beam(p,(x,-5.2,5.0),(x,5.2,5.0),.2,.28,'wood'); p.box((x,0,6.3),(.16,.16,2.5),'wood')
        for s in(-1,1): beam(p,(x,s*5.1,5.05),(x,0,7.62),.12,.18,'wood'); beam(p,(x,s*4.95,3.9),(x,s*3.8,4.95),.10,.12,'wood')
    for s in(-1,1):
        beam(p,(-12.6,s*5,5.02),(12.6,s*5,5.02),.2,.24,'wood')
        for x in X[:-1] if not FAR else []: beam(p,(x+.1,s*5,4.0),(x+.9,s*5,4.92),.09,.11,'wood'); beam(p,(x+3.9,s*5,4.0),(x+3.1,s*5,4.92),.09,.11,'wood')
        for k in(.3,.65): beam(p,(-12.6,s*5*(1-k),5.16+2.6*k),(12.6,s*5*(1-k),5.16+2.6*k),.10,.12,'wood')
    gable(p,-12,12,10,5.18,2.6,.8,'roof')
    a=math.atan2(2.6,5)       # boards under the shingles
    soffit(p,-12.8,12.8,5.8,4.755,7.77)
    for x in(-12,12): p.poly([(x-.05,-5,5.1),(x-.05,5,5.1),(x-.05,0,7.7)],(.1,0,0),'plank'); FAR or [p.box((x+(.07 if x>0 else -.07),-4.5+k*.6,5.05+(1-abs(-4.5+k*.6)/5)*1.3),(.03,.06,(1-abs(-4.5+k*.6)/5)*2.55),'plank') for k in range(16)]
    H=[(-10.6,-9.0,f+1.1,f+2.6),(-6.4,-4.8,f+1.1,f+2.6),(4.9,6.5,f+1.1,f+2.6)]; wall(p,'x',5.02,-12,12,f,5.0,H,'plank',.07)
    for u0,u1,v0,v1 in H: [p.box((u,5.08,(v0+v1)/2),(.10,.09,v1-v0+.2),'wood') for u in(u0,u1)]; [p.box(((u0+u1)/2,5.08,v),(u1-u0+.2,.09,.10),'wood') for v in(v0,v1)]; p.box(((u0+u1)/2,5.0,(v0+v1)/2),(.05,.04,v1-v0),'wood')
    for k in range(41):
        x=-11.8+k*.59
        if not FAR and not any(h[0]-.05<x<h[1]+.05 for h in H): p.box((x,5.075,2.56),(.05,.04,4.8),'plank')
    for x,y0 in((-12,2.0),(12,1.2)): p.box((x,(y0+5)/2,2.55),(.07,5-y0,4.9),'plank'); p.box((x,y0,2.55),(.2,.2,4.9),'wood'); FAR or [p.box((x+(.05 if x>0 else -.05),y0+.3+k*.55,2.55),(.04,.05,4.9),'plank') for k in range(int((5-y0)/.55)+1)]
    # rails, sleepers and the frame of the saw
    for k in range(9): p.box((-5.2+k*1.3,.88,f+.03),(.16,1.35,.07),'wood')
    for y in(.45,1.28): p.box((0,y,f+.10),(11.4,.05,.07),'iron')
    for x in(-5.72,5.72): [p.box((x,y,f+.22),(.18,.22,.44),'wood',.01) for y in(.45,1.28)]
    for y in(1.72,2.72): p.box((0,y,f+.21),(1.5,.18,.42),'wood',.01); p.box((0,y,f+.49),(.30,.20,.17),'iron',.02)
    for x in(-.68,.68): p.box((x,2.22,f+.16),(.16,1.1,.3),'wood')
    p.box((0,1.5,f+.004),(1.7,.10,.012),'dark')
    for y in(1.66,2.58): p.box((3.15,y,f+.50),(4.4,.09,.16),'wood',.008); [p.box((x,y,f+.21),(.10,.10,.42),'wood') for x in(1.05,2.4,3.8,5.25)]
    for k in range(0 if FAR else 9): p.cyl((1.15+k*.5,1.62,f+.55),(1.15+k*.5,2.62,f+.55),.05,'iron',8)
    for k in range(8): p.box((3.12+random.uniform(-.05,.05),2.12+random.uniform(-.03,.03),f+.625+k*.046),(4.2,.30,.043),'fresh')
    # the deck where the next logs wait
    for x in(-4.5,-1.8): beam(p,(x,-4.7,f+.62),(x,.22,f+.50),.18,.20,'wood'); [p.box((x,y,f+.25),(.18,.18,.5),'wood') for y in(-4.5,-2.3,.0)]; p.box((x,.16,f+.70),(.16,.12,.26),'iron')
    for k,(y,r) in enumerate(((-.22,.30),(-.86,.31),(-1.50,.29),(-4.05,.32))): z=f+.61+(-y)*.0245+r; log(p,(-5.25+random.uniform(-.1,.1),y,z),(-1.15+random.uniform(-.1,.1),y,z),r)
    for x in(-4.5,-1.8): p.box((x,-3.62,f+.80),(.14,.16,.16),'wood')
    # the portable engine: boiler on wheels, its stack goes out through the roof
    ey=3.85; ez=f+1.30
    p.cyl((8.3,ey,ez),(10.9,ey,ez),.42,'soot',16); p.cyl((10.85,ey,ez),(11.4,ey,ez),.455,'soot',16); p.cyl((11.39,ey,ez),(11.43,ey,ez),.38,'iron',16); [p.lathe([(-.03,.43),(.03,.43)],(x,ey,ez),(1,0,0),'brass',16) for x in(8.9,9.7,10.4)]
    p.box((8.02,ey,f+1.13),(.86,.92,1.50),'soot',.05); p.cyl((7.6,ey,ez-.0),(8.4,ey,ez+.30),.40,'soot',12) if False else None; p.box((7.57,ey,f+1.05),(.05,.42,.36),'iron',.01); p.box((7.55,ey+.12,f+1.05),(.05,.05,.12),'steel'); p.box((8.0,ey,f+.42),(.8,.8,.10),'iron')
    p.lathe([(0,.24),(.10,.20),(.16,.165),(7.9,.165),(7.9,.27),(8.1,.30),(8.35,.30),(8.35,.24),(8.1,.20)],(11.12,ey,ez+.38),(0,0,1),'soot',12); p.lathe([(0,.36),(.05,.36),(.20,.20)],(11.12,ey,6.02),(0,0,1),'soot',12); p.lathe([(0,.40),(.35,.40),(.36,.22)],(11.12,ey,5.55),(0,0,1),'soot',10)
    for x,r in((8.35,.52),(10.75,.40)): p.cyl((x,ey-.66,r+f),(x,ey+.66,r+f),.045,'iron',6); [wheel(p,(x,ey+s*.64,r+f),r,'red',10,w=.09) for s in(-1,1)]; p.box((x,ey,(r+f+ez-.35)/2),(.18,.5,max(.1,ez-.35-r-f)),'iron')
    p.cyl((7.95,ey-.32,f+2.06),(8.62,ey-.32,f+2.06),.16,'paint',12); p.box((8.28,ey-.32,f+1.86),(.62,.34,.26),'iron'); [p.cyl((x,ey-.32,f+2.06),(x+.05,ey-.32,f+2.06),.19,'iron',12) for x in(7.93,8.60)]; p.box((8.28,ey-.08,f+2.02),(.42,.16,.22),'paint',.01); p.cyl((8.62,ey-.32,f+2.06),(9.25,ey-.32,f+2.06),.025,'steel',6); [p.box((9.2,ey-.32,f+2.06+s*.11),(.75,.08,.035),'steel') for s in(-1,1)]
    for y in(ey-.62,ey+.42): p.box((10.5,y,f+1.88),(.26,.12,.36),'iron',.01)
    p.lathe([(0,.10),(.2,.10),(.28,.17),(.42,.17),(.48,.08),(.62,.03)],(9.3,ey,ez+.40),(0,0,1),'brass',12); p.cyl((8.9,ey+.2,ez+.38),(8.9,ey+.2,ez+.75),.03,'brass',6)
    for k in range(0 if FAR else 3): [log(p,(6.7+random.uniform(-.03,.03),3.4+j*.17-(k%2)*.08,f+.09+k*.155),(7.25,3.4+j*.17-(k%2)*.08,f+.09+k*.155),.08,6) for j in range(6)]       # firewood
    # belt from the flywheel to the saw
    c1,r1,c2,r2=V((0,2.98,f+.50)),.25,V((10.5,2.98,f+2.06)),.74; d=(c2-c1); L=d.length; u=d/L; n=V((-u.z,0,u.x)); s_=(r2-r1)/L; q_=math.sqrt(1-s_*s_)
    for sg in(1,-1):
        m=n*q_*sg-u*s_; A,B=c1+m*r1,c2+m*r2; pr=None
        for k in range(11): t=k/10; q=A.lerp(B,t)-V((0,0,1))*(.16 if sg>0 else .22)*4*t*(1-t); pr is not None and beam(p,pr,q,.15,.012,'canvas'); pr=q
    for x in(2.2,5.0,7.0): p.box((x,3.35,f+.45),(.09,.09,.9),'wood')
    p.box((4.6,3.35,f+.86),(5.0,.05,.10),'wood'); p.box((4.6,3.35,f+.45),(5.0,.04,.09),'wood')
    # on the wall, on the floor
    for x,z in() if FAR else((-3.2,2.5),(-1.0,2.9)): p.poly([(x-.9,4.93,z),(x-.5,4.93,z-.13),(x+.5,4.93,z-.13),(x+.9,4.93,z),(x+.9,4.93,z+.05),(x-.9,4.93,z+.05)],(0,-.012,0),'blade'); [p.cyl((x+s*.95,4.93,z-.06),(x+s*.95,4.93,z+.26),.022,'wood',6) for s in(-1,1)]
    for k in range(3): x=1.2+k*.4; p.cyl((x,4.9,1.6),(x,4.9,2.5),.02,'wood',6); p.box((x+.06,4.9,2.45),(.20,.03,.12),'iron')
    p.box((-9.4,4.4,f+.86),(3.0,.8,.08),'plank'); [p.box((-9.4+a*1.35,4.4+b*.3,f+.41),(.10,.10,.82),'wood') for a in(-1,1) for b in(-1,1)]; p.box((-9.0,4.3,f+.95),(.5,.2,.10),'iron',.02); p.box((-10.1,4.45,f+1.0),(.42,.3,.22),'wood',.01); barrel(p,-7.3,4.4,f); barrel(p,11.2,1.75,f,.28,.8)
    heap(p,(-.75,2.55,f-.03),.85,.42,'dust',12,2); heap(p,(.1,4.2,f-.03),1.1,.62,'dust',12,3); heap(p,(-15.0,3.2,-.35),2.3,1.95,'dust',18,4)
    for x,y,r in() if FAR else((-1.6,-.1,.5),(.9,.1,.42),(1.4,1.2,.35),(-.3,-1.6,.6)): heap(p,(x,y,f-.01),r,.035,'dust',9,int(r*50))
    for k in range(0 if FAR else 7): R=M.Rotation(random.random()*3,4,'Z'); p.box((random.uniform(.9,6.5),random.uniform(-4.4,-2.6),f+.02),(random.uniform(.5,1.4),random.uniform(.05,.12),.03),'fresh',0,R)      # slabs and offcuts
    p.box((0,-5.28,4.42),(5.0,.08,.72),'cream',.02); p.quad([(-2.42,-5.33,4.10),(2.42,-5.33,4.10),(2.42,-5.33,4.74),(-2.42,-5.33,4.74)],'sign'); [p.box((x,-5.25,4.85),(.06,.04,.3),'iron') for x in(-2.0,2.0)]
    # ---- what moves
    S=Part('swing_saw',(0,1.5,f+.50)); n=40; steel_='blade'; c=V((0,1.5,f+.5)); P=lambda a,r,y=0: c+V((math.cos(a)*r,y,math.sin(a)*r)); S.lathe([(-.006,0),(-.006,.71),(.006,.71),(.006,0)],c,(0,1,0),'blade',40)
    for k in range(n): a=2*pi*k/n; S._add([P(a,.70),P(a+2*pi/n,.70),P(a+2*pi/n*.15,.775)],[(0,1,2)],'blade'); S._add([P(a,.70,.004),P(a+2*pi/n,.70,.004),P(a+2*pi/n*.15,.775,.004)],[(2,1,0)],'blade')
    for k in range(4): a=pi/2*k+.3; [S._add([P(a,.30,y),P(a+.10,.30,y),P(a+.05,.55,y)],[(0,1,2)],'dark') for y in(-.0075,.0075)]
    S.cyl((0,1.44,f+.5),(0,1.56,f+.5),.12,'iron',12); S.cyl((0,1.42,f+.5),(0,3.12,f+.5),.035,'steel',8); S.lathe([(-.10,.24),(.10,.24),(.10,.20),(-.10,.20),(-.10,.24)],(0,2.98,f+.5),(0,1,0),'iron',16); [S.box((0,2.98,f+.5),(.44,.05,.06),'iron',0,M.Rotation(k*pi/3,4,'Y')) for k in range(3)]
    G=Part('swing_fly',(10.5,2.98,f+2.06)); c=V((10.5,2.98,f+2.06)); G.lathe([(-.09,.73),(.09,.73),(.09,.63),(-.09,.63),(-.09,.73)],c,(0,1,0),'red',28); G.cyl(c-V((0,.12,0)),c+V((0,.12,0)),.09,'iron',10); [G.box(c,(1.30,.05,.08),'red',0,M.Rotation(k*pi/3,4,'Y')) for k in range(3)]; G.cyl((10.5,2.9,f+2.06),(10.5,4.4,f+2.06),.035,'steel',8); G.box((10.58,ey-.42,f+2.06),(.34,.05,.12),'iron',.01); G.cyl((10.68,ey-.45,f+2.06),(10.68,ey-.25,f+2.06),.03,'steel',8)
    Q=Part('swing_rod',(10.68,ey-.32,f+2.06)); beam(Q,(9.55,ey-.32,f+2.06),(10.68,ey-.32,f+2.06),.03,.07,'steel'); Q.cyl((10.68,ey-.35,f+2.06),(10.68,ey-.28,f+2.06),.065,'brass',10); Q.cyl((9.55,ey-.36,f+2.06),(9.55,ey-.28,f+2.06),.05,'steel',8)
    C=Part('swing_carr',(0,.88,f+.14)); [C.box((0,y,f+.30),(4.9,.14,.16),'wood',.01) for y in(.42,1.28)]; [C.box((x,.85,f+.34),(.16,1.10,.12),'wood',.008) for x in(-2.3,-1.2,0,1.2,2.3)]; [C.cyl((x,y-.05,f+.20),(x,y+.05,f+.20),.085,'iron',12) for x in(-1.9,0,1.9) for y in(.45,1.28)]
    for x in(-1.6,0,1.6): C.box((x,.90,f+.43),(.14,.95,.06),'iron'); C.box((x,.62,f+.80),(.13,.10,.80),'iron',.01); beam(C,(x,.34,f+.44),(x,.60,f+1.05),.07,.07,'iron'); C.poly([(x-.02,.62,f+1.12),(x-.02,.98,f+1.13),(x-.02,1.05,f+1.04),(x-.02,.62,f+1.05)],(.04,0,0),'steel')
    log(C,(-2.1,1.165,f+.785),(2.1,1.165,f+.785),.325,12,flat=((0,1,0),.32))
    D=Part('swing_board',(0,1.532,f+.785)); D.box((0,1.532,f+.785),(4.2,.043,.30),'fresh')
    E=Part('swing_lever',(.30,-.08,f)); E.cyl((.30,-.08,f),(.30,-.08,f+1.08),.022,'iron',6); E.cyl((.30,-.08,f+.90),(.30,-.08,f+1.12),.032,'wood',8); p.box((.30,-.08,f+.06),(.30,.20,.12),'iron',.01)
    return finish([p,S,G,Q,C,D,E],O+'sawmill.glb',samples=20,dist=2.6)
def logpile():      # 9 m long, on two bearers that go down into the earth, so it rests on any slope
    reset(); random.seed(11); p=Part('body'); n=6
    for x in(-3.0,3.0): p.box((x,0,-.22),(.30,4.0,.64),'bark'); [p.box((x,s*1.86,.32),(.16,.16,1.0),'bark') for s in(-1,1)]
    for r in range(4):
        for j in range(n-r): R=.27*random.uniform(.88,1.06); y=(j-(n-r-1)/2)*.56+random.uniform(-.01,.01); z=.10+.28+r*.475; o=random.uniform(-.25,.25); log(p,(-4.3+o,y,z),(4.3+o,y,z+random.uniform(-.03,.03)),R)
    return finish([p],O+'logpile.glb',samples=20,dist=1.5)
def boards():       # sawn boards stacked to dry, with sticks between the layers
    reset(); random.seed(3); p=Part('body')
    for x in(-1.9,0,1.9): p.box((x,0,-.24),(.24,1.7,.68),'wood')
    for k in range(9):
        z=.125+k*.155; w=1.5/5
        for x in() if FAR else(-1.8,0,1.8): k and p.box((x,0,z-.055),(.05,1.6,.045),'fresh')
        if FAR: p.box((0,0,z+.01),(4.6,1.5,.11),'fresh'); continue
        for j in range(5): p.box((random.uniform(-.07,.07),-.75+w*(j+.5),z+.01),(4.6,w-.018,.085),'fresh')
    for q in range(3): p.box((random.uniform(-.3,.3),.12*q-.2,.125+9*.155+.0+q*.047),(4.2,.26,.045),'fresh',0,M.Rotation(.05*q-.04,4,'Z'))
    return finish([p],O+'boards.glb',samples=20,dist=1.2)
def smithy():
    reset(); random.seed(4); p=Part('body'); w,d,h,z=8.5,8.0,3.4,.1; y0=-d/2; p.box((0,0,z-.06),(w+.2,d+.2,.12),'stone')
    wall(p,'x',d/2,-w/2,w/2,z,z+h+.24,[(.7,1.9,z+1.3,z+2.3)],'plank'); [wall(p,'y',s*w/2,y0+1.5,d/2,z,z+h+.16,[(1,2.2,z+1.2,z+2.3)] if s>0 else [],'plank') for s in(-1,1)]
    for s in(-1,1): p.box((s*w/2,y0+1.5,z+h/2),(.22,.22,h),'wood'); [p.box((s*(w/2+.10),y0+1.8+k*.5,z+h/2),(.04,.05,h),'plank') for k in range(12) if not(s>0 and .8<y0+1.8+k*.5<2.4)]
    [p.box((-w/2+.3+k*.5,d/2+.10,z+h/2),(.05,.04,h),'plank') for k in range(17) if not .5<-w/2+.3+k*.5<2.1]
    [p.box((x,y0+.2,z+h/2),(.24,.24,h),'wood',.02) for x in(-w/2+.1,w/2-.1)]; p.box((0,y0+.2,z+h+.1),(w+.2,.26,.30),'wood',.01); [beam(p,(s*(w/2-.15),y0+.2,z+h-1.0),(s*(w/2-1.1),y0+.2,z+h),.12,.14,'wood') for s in(-1,1)]
    for yy in(0,2.0): p.box((0,yy,z+h+.1),(w,.18,.22),'wood'); p.box((0,yy,z+h+1.2),(.14,.14,2.1),'wood')
    for yy in(y0,d/2): p.poly([(-w/2,yy-.07,z+h+.2),(w/2,yy-.07,z+h+.2),(0,yy-.07,z+h+2.4)],(0,.14,0),'plank'); [p.box((x,yy+(-.09 if yy<0 else .09),z+h+.2+(1-abs(x)/(w/2))*1.05),(.05,.04,(1-abs(x)/(w/2))*2.1),'plank') for x in[-3.5+k*.5 for k in range(15)] if yy>0 or abs(x)>2.0]
    for s in(-1,1): p.poly([(s*(w/2+.5),y0-.5,z+h-.05),(0,y0-.5,z+h+2.4),(0,y0-.5,z+h+2.54),(s*(w/2+.5),y0-.5,z+h+.1)],(0,d+1,0),'roof'); p.poly([(s*(w/2+.5),y0-.5,z+h-.06),(0,y0-.5,z+h+2.39),(0,y0-.5,z+h+2.36),(s*(w/2+.5),y0-.5,z+h-.09)],(0,d+1,0),'plank'); p.box((s*(w/2+.53),0,z+h),(.05,d+1.1,.22),'wood'); [beam(p,(s*(w/2+.55),yy,z+h+.0),(-s*.04,yy,z+h+2.49),.05,.24,'wood') for yy in(y0-.53,d/2+.53)]
    # the forge: a brick hearth with a hood, coals in a hollow, the bellows beside it
    fx,fy=-2.35,2.75; p.box((fx,fy,z+.38),(2.1,1.6,.76),'brick',.02)
    for q in((fx,fy-.70,2.1,.2),(fx,fy+.70,2.1,.2)): p.box((q[0],q[1],z+.83),(q[2],q[3],.14),'brick',.01)
    for q in((fx-.95,fy,.2,1.4),(fx+.95,fy,.2,1.4)): p.box((q[0],q[1],z+.83),(q[2],q[3],.14),'brick',.01)
    heap(p,(fx,fy,z+.70),.80,.13,'slack',12,2,40); p.box((fx,fy-.83,z+.30),(.5,.06,.36),'dark')
    [p.box((fx+a*.95,fy+.68,z+1.35),(.2,.2,1.1),'brick') for a in(-1,1)]; p.box((fx,fy+.72,z+1.3),(2.0,.14,1.0),'brick')
    A=[(fx-1.05,fy-.85,z+1.78),(fx+1.05,fy-.85,z+1.78),(fx+1.05,fy+.80,z+1.78),(fx-1.05,fy+.80,z+1.78)]; B=[(fx-.40,fy-.05,z+3.0),(fx+.40,fy-.05,z+3.0),(fx+.40,fy+.75,z+3.0),(fx-.40,fy+.75,z+3.0)]
    p._add(A+B,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],'brick'); p._add([V(q)*1 for q in A+B],[(4,5,1,0),(5,6,2,1),(6,7,3,2),(7,4,0,3)],'soot'); [p.box((fx,fy-.85,z+1.80),(2.2,.10,.12),'iron'),p.box((fx-1.05,fy,z+1.80),(.10,1.7,.12),'iron'),p.box((fx+1.05,fy,z+1.80),(.10,1.7,.12),'iron')]
    chimney(p,fx,fy+.35,z+2.95,z+h+3.6,.8); p.box((-3.95,fy-.1,z+.35),(.5,1.5,.12),'wood'); [p.box((-3.95,fy-.1+a*.65,z+.17),(.45,.10,.35),'wood') for a in(-1,1)]
    p.poly([(-4.12,fy-.75,z+.70),(-3.62,fy-.75,z+.70),(-3.45,fy+.4,z+.70),(-3.75,fy+.75,z+.70),(-4.15,fy+.55,z+.70)],(0,0,.05),'wood'); p.box((-3.9,fy-.05,z+.55),(.42,1.0,.32),'canvas',.05); p.cyl((-3.55,fy+.1,z+.78),(-3.2,fy+.05,z+.80),.045,'iron',8)
    # the anvil on its block, horn to the side
    ax,ay=.35,-.10; p.lathe([(0,.27),(.05,.29),(.56,.26),(.58,.24),(.58,0)],(ax,ay,z),(0,0,1),'bark',14); p.lathe([(.12,.292),(.17,.290)],(ax,ay,z),(0,0,1),'iron',14); p.lathe([(.45,.27),(.50,.268)],(ax,ay,z),(0,0,1),'iron',14)
    p.poly([(ax-.22,ay-.13,z+.58),(ax+.22,ay-.13,z+.58),(ax+.12,ay-.13,z+.67),(ax+.10,ay-.13,z+.74),(ax+.22,ay-.13,z+.82),(ax-.24,ay-.13,z+.82),(ax-.11,ay-.13,z+.74),(ax-.13,ay-.13,z+.67)],(0,.26,0),'iron'); p.box((ax-.01,ay,z+.865),(.50,.17,.09),'blade',.012); p.lathe([(0,.075),(.10,.068),(.26,.035),(.33,.006)],(ax+.24,ay,z+.865),(1,0,.12),'iron',10)
    # water, bench, vice, tools on the wall, shoes on their pegs
    barrel(p,1.75,2.2,z,.34,.78); p.cyl((1.75,2.2,z+.66),(1.75,2.2,z+.67),.30,'glass',14); p.box((3.72,1.6,z+.88),(.85,3.2,.08),'plank'); [p.box((3.72+a*.33,1.6+b*1.45,z+.42),(.10,.10,.84),'wood') for a in(-1,1) for b in(-1,1)]; p.box((3.72,1.6,z+.25),(.75,3.0,.05),'plank')
    p.box((3.42,.55,z+.96),(.15,.10,.10),'soot',.01); p.box((3.31,.55,z+1.03),(.035,.12,.09),'soot'); p.box((3.40,.55,z+1.03),(.035,.12,.09),'soot'); p.cyl((3.18,.55,z+.98),(3.32,.55,z+.98),.02,'steel',6); p.cyl((3.18,.45,z+.98),(3.18,.65,z+.98),.012,'steel',5)
    for y_,a_,m in((1.3,.3,'iron'),(1.7,-.5,'steel'),(2.2,.1,'iron')): R=M.Rotation(a_,4,'Z'); p.box((3.72,y_,z+.945),(.34,.035,.03),'wood',0,R); q=R@V((.17,0,0)); p.box((3.72+q.x,y_+q.y,z+.95),(.06,.12,.05),m,.005,R)
    p.box((3.72,2.75,z+1.03),(.45,.4,.22),'wood',.01); p.box((-.35,d/2-.12,z+1.95),(1.6,.05,.12),'wood')
    for k in range(6):
        x=-1.0+k*.26; L=.55+.12*(k%3); p.cyl((x-.02,d/2-.17,z+1.93),(x-.02,d/2-.17,z+1.93-L),.011,'iron',5); p.cyl((x+.03,d/2-.17,z+1.93),(x+.015,d/2-.17,z+1.93-L*.95),.011,'iron',5) if k%2 else p.box((x-.02,d/2-.17,z+1.90-L),(.13,.05,.07),'iron',.005)
    def shoe(c,r=.075,ax='y'):
        c=V(c); q=[c+(V((math.cos(t)*r,0,math.sin(t)*r*1.2)) if ax=='y' else V((0,math.cos(t)*r,math.sin(t)*r*1.2))) for t in[.0-1.1+k*(pi+2.2)/8 for k in range(9)]]; kit.FAR or p.tube(q,.013,'iron',4)
    for k in range(8): shoe((2.35+(k%4)*.24,d/2-.12,z+2.62-(k//4)*.30))
    p.box((2.70,d/2-.11,z+2.72),(1.1,.04,.05),'wood'); p.box((2.70,d/2-.11,z+2.42),(1.1,.04,.05),'wood')
    for k in range(5): shoe((-w/2+.12,-.6+k*.24,z+2.1),ax='x')
    p.box((-w/2+.11,-.12,z+2.2),(.04,1.3,.05),'wood'); [p.cyl((-3.95+k*.09,-1.2-k*.05,z),(-4.12+k*.02,-1.15,z+1.9-.2*k),.016,'iron',5) for k in range(5)]
    wheel(p,(3.55,-1.35,z+.62),.60,'wood',12,ax=V((1,.0,.0)),w=.06) if False else None; wheel(p,(-3.55,-2.35,z+.62),.60,'wood',12,ax=(.97,-.0,0),w=.06)
    p.box((0,y0-.35,z+h+1.0),(3.6,.08,.7),'white',.02); p.quad([(-1.7,y0-.40,z+h+.72),(1.7,y0-.40,z+h+.72),(1.7,y0-.40,z+h+1.28),(-1.7,y0-.40,z+h+1.28)],'sign'); [p.box((x,y0-.2,z+h+1.0),(.06,.3,.06),'iron') for x in(-1.5,1.5)]
    heap(p,(3.3,-2.5,z-.02),.85,.42,'slack',12,5,70); Bm=Part('swing_bel',(-3.75,fy+.65,z+.98)); Bm.poly([(-4.12,fy-.80,z+1.0),(-3.62,fy-.80,z+1.0),(-3.45,fy+.4,z+1.0),(-3.75,fy+.70,z+1.0),(-4.15,fy+.55,z+1.0)],(0,0,.04),'wood'); Bm.box((-3.88,fy-.05,z+.90),(.44,1.05,.18),'canvas',.05); Bm.cyl((-3.87,fy-.75,z+1.02),(-3.87,fy-1.15,z+1.02),.018,'wood',6)
    return finish([p,Bm],O+'smithy.glb',samples=18,dist=2.0)
def mine():
    reset(); random.seed(9); p=Part('body'); H=17; q=lambda t:(3-1.6*t,2.4-1.1*t,H*t)
    for sx in(-1,1):
        for sy in(-1,1): p.tube([(sx*3.03,sy*2.42,-1.2),(sx*1.4,sy*1.3,H)],.2,'wood',6); p.box((sx*3.0,sy*2.4,-.35),(.9,.9,1.1),'stone',.03)
    N=3 if FAR else 5
    for k in range(N):
        a,b=q(k/N),q((k+1)/N)
        for s in(-1,1):
            if k: p.tube([(-a[0],s*a[1],a[2]),(b[0],s*b[1],b[2])],.09,'wood',5); p.tube([(s*a[0],-a[1],a[2]),(s*b[0],b[1],b[2])],.09,'wood',5)
            p.tube([(-b[0],s*b[1],b[2]),(b[0],s*b[1],b[2])],.11,'wood',5); p.tube([(s*b[0],-b[1],b[2]),(s*b[0],b[1],b[2])],.11,'wood',5)
    p.box((0,0,H),(3.6,3.3,.25),'wood'); [p.box((0,s*.45,H+.9),(.3,.2,1.8),'wood') for s in(-1,1)]; [beam(p,(-1.3,s*.45,H+.1),(0,s*.45,H+1.6),.14,.14,'wood') for s in(-1,1)]; [beam(p,(1.3,s*.45,H+.1),(0,s*.45,H+1.6),.14,.14,'wood') for s in(-1,1)]
    for s in(-1,1): p.tube([(s*1.5,s*1.6,H+.1),(s*1.5,s*1.6,H+1.0)],.05,'wood',4)
    for y in(-1.6,1.6): p.box((0,y,H+1.0),(3.5,.06,.08),'wood')
    # the mouth of the shaft: timbered, boarded over, the cage standing in it behind a gate
    p.box((0,0,.06),(3.6,3.2,.9),'wood'); [p.box((0,-1.35+k*.30,.53),(3.5,.28,.05),'plank') for k in range(10)]
    for x,y in((-1.1,-1.0),(1.1,-1.0),(-1.1,1.0),(1.1,1.0)): p.box((x,y,2.0),(.16,.16,3.0),'wood')
    for y in(-1.0,1.0): p.box((0,y,3.45),(2.4,.16,.18),'wood')
    for x in(-1.1,1.1): p.box((x,0,3.45),(.16,2.1,.18),'wood'); [p.box((x,0,.8+k*.5),(.05,1.9,.14),'plank') for k in range(5)]
    p.box((0,1.0,1.9),(2.1,.05,2.6),'plank'); [p.box((-.85+k*.34,-1.0,1.15),(.05,.05,1.2),'iron') for k in range(6)]; [p.box((0,-1.0,zz),(2.1,.06,.08),'iron') for zz in(.65,1.70)]
    p.box((0,0,.60),(1.7,1.6,.08),'iron'); [p.box((a*.8,b*.72,1.65),(.07,.07,2.1),'iron') for a in(-1,1) for b in(-1,1)]; p.box((0,0,2.72),(1.7,1.6,.06),'iron'); p.box((0,.55,1.2),(1.5,.05,1.2),'dark'); p.tube([(0,0,2.75),(1.0,0,3.4),(1.5,0,H+1.7)] if False else [(0,0,2.75),(0,0,H+.2)],.028,'dark',4)
    # the house of the winding engine
    p.tube([(.2,0,H+3.28),(15.4,0,4.9)],.03,'dark',4); p.box((17.5,0,1.7),(7,6,5.2),'brick'); gable(p,14,21,6,4.3,1.8,.5,'roof'); soffit(p,13.5,21.5,3.5,3.985,6.08); [p.poly([(x,-3,4.3),(x,3,4.3),(x,0,6.0)],(.1,0,0),'brick') for x in(14.0,20.9)]; win(p,16.2,-3,2.2,1.3,1.6,-1); win(p,19.6,-3,2.2,1.3,1.6,-1); door(p,17.9,-3,.0,-1,w=1.1,h=2.2,m='wood'); p.box((13.98,0,5.0),(.12,.5,.7),'dark'); p.box((17.9,-3.5,-.45),(1.8,1.1,.94),'stone')
    chimney(p,19.8,1.6,4.6,9.6,.8)
    # the tipple where the wagons are loaded
    p.box((-9,-6,8.0),(9,8,5.5),'plank'); gable(p,-13.5,-4.5,8,10.75,2.4,.5,'roof',cy=-6); soffit(p,-14.0,-4.0,4.5,10.435,13.13,cy=-6); [p.poly([(x,-10,10.75),(x,-2,10.75),(x,-6,13.1)],(.1,0,0),'plank') for x in(-13.5,-4.6)]
    for k in range(0 if FAR else 18): [p.box((-13.3+k*.505,y,8.0),(.05,.04,5.5),'plank') for y in(-10.03,-1.97)]
    for x in(-13,-9,-5):
        for y in(-9.6,-2.4): p.box((x,y,2.2),(.35,.35,6.4),'wood',.02); p.box((x,y,-.35),(.8,.8,1.0),'stone',.02)
        p.tube([(x,-9.6,.6),(x,-2.4,5)],.1,'wood',5)
    p.poly([(-10.2,-9.9,6.6),(-7.8,-9.9,6.6),(-8.2,-13.6,4.6),(-9.8,-13.6,4.6)],(0,0,-.15),'iron'); [p.poly([(-9+s*1.2,-9.9,6.5),(-9+s*.8,-13.6,4.5),(-9+s*.8,-13.6,5.0),(-9+s*1.2,-9.9,7.2)],(s*.05,0,0),'iron') for s in(-1,1)]
    [win(p,x,-10,8.4,1.1,1.3,-1) for x in(-12,-6)]
    # the old way in: a bank of waste rock with a timbered mouth, shut by a gate, and the track out of it
    mx,my=6.6,10.4; heap(p,(mx,my+2.6,-.8),5.4,4.9,'waste',20,7,150)
    random.seed(6)
    for k in range(0 if FAR else 16): a=random.uniform(-2.9,-.2); r=random.uniform(4.6,6.0); s=random.uniform(.2,.6); abs(math.cos(a)*r)>2.0 and p.box((mx+math.cos(a)*r,my+2.6+math.sin(a)*r,s*.2),(s,s*.8,s*.7),'waste',.06,M.Rotation(random.random()*3,4,'Z')@M.Rotation(random.random(),4,'X'))
    y1=my-3.55; p.box((mx,y1+1.9,1.05),(2.5,3.6,2.9),'dark'); p.box((mx,y1+1.6,2.75),(3.1,3.6,.25),'wood')
    for s in(-1,1): p.box((mx+s*1.25,y1,1.0),(.30,.30,3.4),'wood',.02); p.box((mx+s*1.45,y1+1.7,1.0),(.14,3.4,3.3),'plank'); beam(p,(mx+s*1.2,y1-.02,1.9),(mx+s*.6,y1-.02,2.6),.14,.16,'wood')
    p.box((mx,y1,2.78),(3.3,.34,.34),'wood',.02); p.box((mx,y1-.06,3.35),(3.0,.10,.70),'plank'); [p.box((mx-1.2+k*.3,y1-.12,3.35),(.04,.03,.7),'plank') for k in range(9)]
    for s in(-1,1):       # two leaves of iron bars
        for k in range(5): p.box((mx+s*(.12+k*.235),y1+.02,1.28),(.04,.04,2.3),'iron')
        for zz in(.35,1.25,2.3): p.box((mx+s*.58,y1+.02,zz),(1.05,.05,.07),'iron')
    p.box((mx,y1-.03,1.3),(.18,.06,.16),'brass',.01)
    L0,L1=y1+.1,-3.4
    for k in range(int((L0-L1)/.75)+1): p.box((mx,L0-.4-k*.75,.02),(1.25,.17,.12),'wood')
    for s in(-1,1): p.box((mx+s*.38,(L0+L1)/2,.12),(.05,L0-L1,.08),'iron')
    p.box((mx,L1+.1,.30),(1.2,.22,.6),'wood',.01)
    for k in range(3): p.cyl((mx+2.3+k*.02,1.2+k*.32,0.02),(mx+2.7,1.25+k*.32,1.35),.022,'wood',5); p.box((mx+2.72,1.25+k*.32,1.36),(.42,.05,.05),'iron',0,M.Rotation(.25,4,'Y'))      # picks against a rack
    p.box((mx+2.75,1.6,1.15),(.08,1.5,.08),'wood'); [p.box((mx+2.75,1.6+s*.7,.5),(.08,.08,1.4),'wood') for s in(-1,1)]
    log_=[(random.uniform(-.08,.08),j,k) for k in range(3) for j in range(4-k)]; [log(p,(mx-6.4+o,8.0+j*.27+k*.135,.12+k*.23),(mx-3.6+o,8.0+j*.27+k*.135,.12+k*.23),.125,7) for o,j,k in log_]      # pit props
    heap(p,(-6,13,-.8),5.2,4.3,'slack',26,16,300); heap(p,(13.2,9.5,-.7),3.2,2.5,'slack',20,12,210)
    W=Part('swing_sheave',(0,0,H+1.7)); c=V((0,0,H+1.7)); W.lathe([(-.12,1.45),(-.12,1.62),(-.04,1.54),(.04,1.54),(.12,1.62),(.12,1.45),(-.12,1.45)],c,(0,1,0),'iron',28); [W.tube([c+V((math.cos(t)*.1,0,math.sin(t)*.1)),c+V((math.cos(t)*1.5,0,math.sin(t)*1.5))],.045,'iron',5) for t in[2*pi*i/8 for i in range(8)]]; W.cyl((0,-.5,H+1.7),(0,.5,H+1.7),.08,'steel',8)
    return finish([p,W],O+'mine.glb',samples=20,dist=3)
def pitcart():       # a small wagon for the mine, on its own four wheels
    reset(); random.seed(2); p=Part('body')
    for s in(-1,1): p.poly([(-.62,s*.46,.42),(.62,s*.46,.42),(.70,s*.56,1.02),(-.70,s*.56,1.02)],(0,s*.04,0),'iron'); [p.box((x,s*.545,.74),(.06,.05,.60),'iron',0,M.Rotation(-s*.16,4,'X')) for x in(-.45,0,.45)]
    for s in(-1,1): p.poly([(s*.62,-.46,.42),(s*.62,.46,.42),(s*.70,.56,1.02),(s*.70,-.56,1.02)],(s*.04,0,0),'iron')
    p.box((0,0,.42),(1.30,.96,.06),'iron'); p.box((0,0,.33),(1.5,.5,.12),'wood'); heap(p,(-.18,0,.66),.50,.48,'slack',12,3,50); heap(p,(.22,0,.66),.46,.44,'slack',12,4,45)
    for x in(-.38,.38): p.cyl((x,-.44,.17),(x,.44,.17),.03,'iron',6); [p.lathe([(-.03,0),(-.03,.17),(.03,.17),(.03,0)],(x,s*.38,.17),(0,1,0),'iron',12) for s in(-1,1)]
    p.cyl((-.78,-.40,.95),(-.78,.40,.95),.022,'steel',6); [p.cyl((-.70,s*.38,.95),(-.78,s*.38,.95),.018,'steel',5) for s in(-1,1)]
    return finish([p],O+'pitcart.glb',samples=16,dist=.8)
if __name__=='__main__':
    for n in sys.argv[1:]:
        if n in globals():
            globals()[n]()
            if os.environ.get('PIC'): import json as _j; a=_j.loads(os.environ['PIC']); [preview('/tmp/E/m_%s_%d.png'%(n,i),q[0],q[1],lens=q[2] if len(q)>2 else 28) for i,q in enumerate(a)]

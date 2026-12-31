from kit import *
import sys; sys.path.insert(0,'/root/firebox/tools')
from infra import gable,win,door
O='/root/firebox/models/'
def factory():
    reset(); p=Part('body'); w,d,h=34,14,7.4
    p.box((0,0,-.8),(w+.4,d+.4,2.0),'stone',.03); p.box((0,0,.2+h/2),(w,d,h),'brick'); H=.2+h
    n=5; s=w/n
    for i in range(n):       # saw-tooth roof
        x0=-w/2+i*s; p.poly([(x0,-d/2,H),(x0+s,-d/2,H),(x0+.02,-d/2,H+2.6)],(0,d,0),'brick'); a=math.atan2(2.6,s); L=math.hypot(s,2.6)
        p.box((x0+s/2,0,H+1.38),(L+.2,d+.7,.14),'roof',.0,M.Rotation(a,4,'Y')); 
        for k in range(4): y=(k-1.5)*3.2; win(p,y,x0+.0,H+1.25,2.5,1.5,-1,'white',axis='x')
    for f in range(2):
        for sd in(-1,1):
            for k in range(9):
                x=(k-4)*3.6
                if f==0 and sd<0 and k in(4,): p.box((x,sd*d/2-.05,1.9),(3.2,.12,3.4),'dark'); [p.box((x+q*1.7,sd*d/2-.1,1.95),(.24,.24,3.7),'stone') for q in(-1,1)]; p.box((x,sd*d/2-.1,3.8),(3.9,.3,.3),'stone')
                else: win(p,x,sd*d/2,2.2+f*3.3,1.7,2.0,sd,'white')
        for sd in(-1,1):
            for k in range(3): win(p,(k-1)*4.1,sd*w/2,2.2+f*3.3,1.6,2.0,sd,'white',axis='x')
    p.box((0,0,3.95),(w+.24,d+.24,.22),'stone')
    for x,y,t in((w/2+4.5,2.5,24),(w/2+9.5,-1.5,20)):
        p.box((x,y,1.4),(3.4,3.4,4.0),'brick',.03); p.cyl((x,y,3.2),(x,y,t),1.25,'brick',18,.78); p.cyl((x,y,t-.9),(x,y,t-.4),.98,'stone',18); p.cyl((x,y,t-.2),(x,y,t+.1),.95,'black',18,.9)
    p.box((w/2+5,-5.5,2.0),(9,5,4.4),'brick',.02); gable(p,w/2+.5,w/2+9.5,5,4.2,1.6,.4,'roof',cy=-5.5); [win(p,w/2+2.8+i*2.4,-8,2.2,1.2,1.5,-1,'white') for i in range(3)]
    # loading platform with crates
    p.box((-4,-d/2-2.0,.1),(20,3.6,1.5),'plank',.02)
    for i,(x,y,z,q) in enumerate([(-11,-9,1.4,1.1),(-9.7,-9.2,1.4,1.1),(-10.4,-9.1,2.4,1.0),(-7.2,-8.6,1.35,.9),(3.4,-9.0,1.4,1.1),(4.6,-8.8,1.3,.9)]): p.box((x,y,z),(q,q,q),'wood',.03,M.Rotation(i*.4,4,'Z'))
    finish([p],O+'factory.glb',samples=24)
def ship():
    reset(); p=Part('body'); N=26; L=62.0; B=9.4; st=[]
    def hw(u): # half width along the hull, u 0 stern .. 1 bow
        return B/2*(1-max(0,(u-.62)/.38)**2.2)*(1-.55*max(0,(.16-u)/.16)**2)
    secs=[(-3.0,.72),(-1.2,.93),(1.2,1.0),(4.2,1.03),(5.2,1.05)]
    v=[];f=[]
    for i in range(N+1):
        u=i/N; x=-L/2+L*u; sh=1.9*max(0,(u-.6)/.4)**2+.8*max(0,(.2-u)/.2)**2
        for sd in(-1,1):
            for z,k in secs: v.append((x+(.0 if u<1 else (z+3)*.28),sd*max(.03,hw(u)*k),z+(sh if z>1 else 0)))
    m=len(secs); 
    for i in range(N):
        for s_ in(0,1):
            for j in range(m-1): a=i*2*m+s_*m+j; q=(a,a+1,a+2*m+1,a+2*m); f.append(q if s_ else q[::-1])
    for mat,lo in(('red',0),('black',1)):
        fs=[q for q in f if (min(q)%m)==0] if lo==0 else [q for q in f if (min(q)%m) in(1,2)]; p._add(v,fs,mat)
    p._add(v,[q for q in f if (min(q)%m)==3],'cream')
    for i in range(N): a=i*2*m+3; b=a+m; p._add([V(v[a]),V(v[b]),V(v[b+2*m]),V(v[a+2*m])],[(0,1,2,3)],'plank')
    a=0*2*m; p._add([v[a+j] for j in range(m)]+[v[a+m+j] for j in range(m)],[(j,j+1,m+j+1,m+j) for j in range(m-1)],'black')
    p.box((-4,0,5.6),(17,7.4,2.8),'white',.05); p.box((-4,0,7.05),(18,8.2,.16),'plank'); p.box((2.2,0,8.4),(4.4,6.4,2.5),'white',.05); p.box((2.2,0,9.75),(5.2,8.6,.16),'wood')
    for sd in(-1,1):
        for k in range(7): win(p,-11+k*2.3,sd*3.7,5.8,.8,.9,sd,'wood')
        for k in range(3): win(p,.9+k*1.3,sd*3.2,8.6,.8,.9,sd,'wood')
        p.tube([(-12.6,sd*4,8.0),(4.8,sd*4,8.0)],.035,'white',5); [p.cyl((x,sd*4,7.1),(x,sd*4,8.0),.035,'white',5) for x in range(-12,5,2)]
        for x in(-10,-5.5): p.lathe([(-2.2,.05),(-1.5,.55),(0,.8),(1.5,.55),(2.2,.05)],(x,sd*4.0,8.4),(1,0,0),'cream',12)
    for k in range(3): win(p,(k-1)*1.9,4.4,8.6,1.3,1.0,1,'wood',axis='x')
    p.cyl((-5,0,7.0),(-5.9,0,15.6),1.35,'cream',22); p.cyl((-5.72,0,13.6),(-5.92,0,15.8),1.38,'black',22); p.cyl((-5.6,0,12.4),(-5.72,0,13.6),1.37,'red',22)
    for x,h in((17,17),(-21,16)):
        p.cyl((x,0,4.6),(x-.6,0,h),.24,'wood',10,.12); p.tube([(x-.5,0,h-1),(x+11 if x>0 else x-8,0,6.5)],.03,'black',4); p.tube([(x-.5,0,h-1),(x-9,0,8)],.03,'black',4)
        for sd in(-1,1): p.tube([(x-.5,0,h-2.2),(x,sd*3.9,5.4)],.03,'black',4); p.cyl((x,0,6.4),(x+(5 if x>0 else -5),sd*2.4,11),.11,'wood',8)
    for x in(11,22,-17): p.box((x,0,5.6),(4.6,4.0,.9),'wood',.05); 
    for k in range(9): p.box((9+k%3*1.5,-1+k//3*1.0,6.5),(1.2,.9,.9),'canvas' if k%2 else 'wood',.05)
    finish([p],O+'ship.glb',samples=24,dist=2.0)
def pier():
    reset(); p=Part('body'); p.box((0,0,1.1),(70,7,.28),'plank')
    for x in range(-34,35,4):
        for y in(-3,3): p.cyl((x,y,-6),(x,y,1.6 if y<0 else 1.0),.22,'wood',8)
        p.box((x,0,.85),(.35,6.8,.35),'wood')
    for i in range(16): a=random.random; x=-30+i*3.4+a(); y=1.6+a()*1.2; q=.8+a()*.5; p.box((x,y,1.25+q/2),(q,q,q),'wood',.03,M.Rotation(a(),4,'Z')); 
    for i in range(9): x=-28+i*6.3; p.lathe([(0,.0),(0,.28),(.45,.36),(.9,.28),(.9,0)],(x,.7,1.25),(0,0,1),'canvas',12)
    # hand crane
    p.cyl((12,-1.2,1.2),(12,-1.2,7.6),.26,'iron',10); p.tube([(12,-1.2,7.2),(12,-8.4,9.6)],.17,'iron',8); p.tube([(12,-1.2,3.0),(12,-8.0,9.3)],.09,'iron',6); p.tube([(12,-8.3,9.5),(12,-8.3,4.4)],.03,'black',4); p.box((12,-8.3,3.8),(1.3,1.3,1.2),'wood',.03); p.lathe([(-.35,0),(-.35,.5),(.35,.5),(.35,0)],(12,-.8,2.9),(1,0,0),'iron',14)
    for x in(-26,-8,28): p.cyl((x,2.9,1.2),(x,2.9,4.4),.07,'black',6); p.box((x,2.9,4.65),(.36,.36,.5),'lamp',.03); p.box((x,2.9,4.98),(.5,.5,.12),'black',.02)
    finish([p],O+'pier.glb',samples=24)
import random; random.seed(3)
for f in sys.argv[1:]: globals()[f]()

from kit import *
import sys,random,json,numpy as np
random.seed(8); O='/root/firebox/models/'
def gable(p,x0,x1,w,z,h,ov,mat,ry=0,cy=0):
    t=.12
    for sd in(-1,1):
        L=math.hypot(w/2+ov,h*(1+ov/(w/2))); a=math.atan2(h,w/2); c=V(((x0+x1)/2,cy+sd*(w/2+ov)/2,z+h-(w/2+ov)/2*math.tan(a)+t/2)); p.box(c,(x1-x0+2*ov,(w/2+ov)/math.cos(a),t),mat,.0,M.Rotation(-sd*a,4,'X'))
    p.cyl((x0-ov,cy,z+h+.1),(x1+ov,cy,z+h+.1),.09,mat,8)
def win(p,x,y,z,w,h,sd,frame='cream',axis='y'):
    def B(c,d,m): p.box(c if axis=='y' else (c[1],c[0],c[2]),d if axis=='y' else (d[1],d[0],d[2]),m)
    B((x,y+sd*.03,z),(w,.04,h),'glass')
    for q in(-1,1): B((x+q*w/2,y+sd*.06,z),(.1,.1,h+.18),frame); B((x,y+sd*.06,z+q*h/2),(w+.22,.12,.1),frame)
    B((x,y+sd*.06,z),(.05,.06,h),frame); B((x,y+sd*.06,z),(w,.06,.05),frame); B((x,y+sd*.11,z-h/2-.08),(w+.3,.2,.06),frame)
def door(p,x,y,z,sd,axis='y',w=1.0,h=2.1,m='wood'):
    def B(c,d,m): p.box(c if axis=='y' else (c[1],c[0],c[2]),d if axis=='y' else (d[1],d[0],d[2]),m,.01)
    B((x,y+sd*.04,z+h/2),(w,.08,h),m); [B((x+q*(w/2+.06),y+sd*.06,z+h/2),(.12,.12,h+.1),'cream') for q in(-1,1)]; B((x,y+sd*.06,z+h+.08),(w+.3,.14,.14),'cream')
def station():
    # track runs along X at y=0 ; platform on -Y side (right hand going forward). origin: rail top
    reset(); p=Part('body'); PL=130; y0=-1.85
    p.box((0,y0-3.5,.05),(PL,7,1.0),'stone',.03); p.box((0,y0-.2,.56),(PL+.1,.55,.07),'cream',.02); p.box((0,y0-3.7,.555),(PL-.2,6.3,.04),'plank')
    for sd in(-1,1): p.poly([(sd*PL/2,y0-7,.55),(sd*PL/2,y0-.05,.55),(sd*(PL/2+6),y0-.05,-.5),(sd*(PL/2+6),y0-7,-.5)],(0,0,-.3),'stone')
    # main building
    cx,cy=-6,y0-10.2; w,d,h=18,7.2,4.0; z=.55
    p.box((cx,cy,z-.47),(w+.4,d+.4,.92),'stone',.03); I=Part('inside'); fy,by=cy+d/2,cy-d/2; X0,X1=cx-w/2,cx+w/2
    def wall(ax,c,a0,a1,holes,mats,sg):       # a real wall with openings: brick outside, panelling and plaster inside. sg = which way is outside
        hs=sorted(holes); lay=[(p,mats[0],.20,sg*-.10,0,h)] if mats[0] else []; lay+=[(I,'cream',.08,-sg*.24 if mats[0] else -.04,0,h)]+([] if mats[0] else [(I,'cream',.08,.04,0,h)])
        for q,m,t,off,z0,z1 in lay:
            def seg(u0,u1,v0,v1):
                if u1-u0<.01 or v1-v0<.01: return
                n=max(1,round((u1-u0)/1.1)); k=max(1,round((v1-v0)/1.1)) if q is I else 1
                for i in range(n if q is I else 1):
                    N=n if q is I else 1
                    for j in range(k): uu0=u0+(u1-u0)*i/N; uu1=u0+(u1-u0)*(i+1)/N; vv0=v0+(v1-v0)*j/k; vv1=v0+(v1-v0)*(j+1)/k; C=((uu0+uu1)/2,c+off,z+(vv0+vv1)/2); D=(uu1-uu0,t,vv1-vv0); q.box(C if ax=='x' else (C[1],C[0],C[2]),D if ax=='x' else (D[1],D[0],D[2]),m)
            u=a0
            for hx,hw,z_0,z_1 in hs: seg(u,hx-hw/2,z0,z1); seg(hx-hw/2,hx+hw/2,z0,z_0); seg(hx-hw/2,hx+hw/2,z_1,z1); u=hx+hw/2
            seg(u,a1,z0,z1)
        for off,s2 in ([(-sg*.29,-sg)] if mats[0] else [(-.09,-1),(.09,1)]):     # wainscot and rails
            u=a0
            for hx,hw,z_0,z_1 in hs+[(a1,0,0,0)]:
                e=hx-hw/2 if z_0<.5 or hw==0 else None
                if e is None: continue
                if e-u>.05:
                    for zz,hh,tt,mm in((.52,1.0,.03,'wood'),(1.05,.09,.06,'dark'),(.09,.18,.05,'dark')): C=((u+e)/2,c+off,z+zz); D=(e-u,tt,hh); I.box(C if ax=='x' else (C[1],C[0],C[2]),D if ax=='x' else (D[1],D[0],D[2]),mm)
                    for k in range(int((e-u)/.42)+1): C=(min(u+.05+k*.42,e-.03),c+off+s2*.012,z+.55); D=(.05,.03,.9); I.box(C if ax=='x' else (C[1],C[0],C[2]),D if ax=='x' else (D[1],D[0],D[2]),'wood')
                u=hx+hw/2
    def owin(ax,x,c,sg,W=1.15,H=1.9,zc=1.9):    # window you can look through, both ways
        def B(q,x_,o,zz,dw,dt,dh,m):
            lo,hi=sorted((o-dt/2,o+dt/2)); sp=-.05*sg       # the half inside the room belongs to the room, so it takes the room's light
            for a,b in ((lo,min(hi,sp)),(max(lo,sp),hi)):
                if b-a<.004: continue
                q2=I if ((a+b)/2-sp)*sg<0 else q; C=(x_,c+(a+b)/2,z+zz); D=(dw,b-a,dh); q2.box(C if ax=='x' else (C[1],C[0],C[2]),D if ax=='x' else (D[1],D[0],D[2]),m)
        for q in(-1,1): B(p,x+q*W/2,-sg*.10,zc,.10,.34,H+.18,'cream'); B(p,x,-sg*.10,zc+q*H/2,W+.22,.36,.10,'cream')
        B(p,x,-sg*.02,zc,.05,.06,H,'cream'); B(p,x,-sg*.02,zc,W,.06,.05,'cream'); B(p,x,sg*.06,zc-H/2-.08,W+.3,.24,.07,'cream')
        Q=[(x-W/2,c-sg*.03,z+zc-H/2),(x+W/2,c-sg*.03,z+zc-H/2),(x+W/2,c-sg*.03,z+zc+H/2),(x-W/2,c-sg*.03,z+zc+H/2)]; Q=[q if ax=='x' else (q[1],q[0],q[2]) for q in Q]; p.quad(Q,'pane')
    W_=(1.15,.95,2.85); xs=[cx+x for x in(-7.2,-4.4,-1.6,1.6,4.4,7.2)]
    wall('x',fy,X0,X1,[(x,*W_) if i not in(2,3) else (x,1.34,0,2.42) for i,x in enumerate(xs)],('brick',),1); wall('x',by,X0,X1,[(x,*W_) for x in xs],('brick',),-1)
    for i,x in enumerate(xs):
        for c,sg in((fy,1),(by,-1)):
            if i in(2,3) and sg>0:
                for q in(-1,1): p.box((x+q*.70,c+.02,z+1.2),(.12,.12,2.4),'cream'); I.box((x+q*.70,c-.17,z+1.2),(.12,.26,2.4),'cream')
                p.box((x,c+.02,z+2.46),(1.6,.14,.14),'cream'); I.box((x,c-.17,z+2.46),(1.6,.26,.14),'cream'); hx=x-.62 if i==2 else x+.62; sx=-1 if i==2 else 1     # door leaf standing open inside
                I.box((hx+sx*.03,c-.30-.60,z+1.19),(.05,1.2,2.36),'wood',.01); [I.box((hx+sx*.03,c-.30-.60,z+q_),(.07,.85,h_),'plank') for q_,h_ in((.55,.7),(1.55,1.0))]; I.lathe([(0,.012),(.03,.03),(.06,.028),(.075,0)],(hx+sx*.0,c-.30-1.1,z+1.05),(-sx,0,0),'brass',10)
            else: owin('x',x,c,sg)
    for sd in(-1,1):
        wall('y',X0 if sd<0 else X1,by,fy,[(cy,*W_)],('brick',),sd); owin('y',cy,X0 if sd<0 else X1,sd)
        p.poly([(cx+sd*(w/2-.2),cy-d/2,z+h),(cx+sd*(w/2-.2),cy+d/2,z+h),(cx+sd*(w/2-.2),cy,z+h+2.6)],(sd*.2,0,0),'brick')
        for q in(-1,1): p.box((cx+sd*(w/2-.02),cy+q*(d/2-.05),z+h/2),(.5,.4,h),'stone',.02)
    PX=(-9.9,-2.1)
    for x in PX:
        wall('y',x,by+.28,fy-.28,[(-10.2,1.3,0,2.5)],(None,),1)
        for q in(-1,1): I.box((x,-10.2+q*.68,z+1.25),(.24,.10,2.5),'wood',.01)
        I.box((x,-10.2,z+2.55),(.28,1.56,.14),'wood',.01)
    # floor boards, ceiling, beams
    for i in range(20):
        for j in range(8): I.box((X0+.28+(i+.5)*(w-.56)/20,by+.28+(j+.5)*(d-.56)/8,z-.012),((w-.56)/20,(d-.56)/8,.03),'plank')
    for i in range(18):
        for j in range(7): I.box((X0+(i+.5)*w/18,by+(j+.5)*d/7,z+h-.36),(w/18,d/7,.04),'white')
    p.box((cx,cy,z+h-.1),(w-.3,d-.3,.1),'wood')
    for i in range(7): I.box((X0+1.2+i*2.6,cy,z+h-.46),(.16,d-.6,.2),'wood',.015)
    lamps=[]
    def lamp(x,y,zz=2.62): I.cyl((x,y,z+zz+.3),(x,y,z+h-.38),.012,'brass',6); I.lathe([(0,.05),(.06,.09),(.13,.10),(.18,.05)],(x,y,z+zz-.06),(0,0,1),'brass',14); I.lathe([(.18,.045),(.24,.075),(.34,.05),(.42,.04)],(x,y,z+zz-.06),(0,0,1),'lamp',14); I.lathe([(.30,.24),(.38,.10),(.42,.05)],(x,y,z+zz),(0,0,1),'cream',20)
    for x,y in((-6,-11.3),(-12.4,-11.6),(.3,-11.2)): lamp(x,y)
    def counter(x0,x1,y,dp=.62,top='wood'):
        I.box(((x0+x1)/2,y,z+.52),(x1-x0,dp-.12,1.04),'wood'); I.box(((x0+x1)/2,y,z+1.07),(x1-x0+.06,dp,.06),'dark',.012); n=max(2,int((x1-x0)/.75))
        for i in range(n): xx=x0+(i+.5)*(x1-x0)/n; I.box((xx,y+dp/2-.05,z+.55),((x1-x0)/n-.16,.03,.70),'plank'); I.box((xx-(x1-x0)/n/2+.04,y+dp/2-.04,z+.52),(.07,.05,1.0),'dark')
        I.box(((x0+x1)/2,y+dp/2-.03,z+.06),(x1-x0,.05,.12),'dark')
    def papers(x,y,zz,n=3):
        for i in range(n): I.box((x+random.uniform(-.05,.05),y+random.uniform(-.04,.04),z+zz+.004*i),(.21,.29,.003),'cream',0,M.Rotation(random.uniform(-.4,.4),4,'Z'))
    def bottle(x,y,zz): I.lathe([(0,.026),(.045,.026),(.05,.012),(.066,.014)],(x,y,z+zz),(0,0,1),'black',10); I.cyl((x,y,z+zz+.05),(x+.05,y+.02,z+zz+.24),.004,'white',5)
    def book(x,y,zz,W=.30,D=.38,H=.05,m='red',r=0): I.box((x,y,z+zz+H/2),(W,D,H),m,.004,M.Rotation(r,4,'Z')); I.box((x+.006,y,z+zz+H/2),(W-.005,D-.03,H-.016),'cream',0,M.Rotation(r,4,'Z'))
    def chair(x,y,r=0):
        R=M.Rotation(r,4,'Z'); C=V((x,y,z)); T=lambda a,b,m,t=.02: I.cyl(C+R@V(a),C+R@V(b),t,m,8)
        for a in(-1,1):
            for b_ in(-1,1): T((a*.17,b_*.17,.0),(a*.15,b_*.15,.45),'dark')
            T((a*.17,-.18,.45),(a*.19,-.24,.98),'dark')
        I.box(C+R@V((0,0,.46)),(.44,.44,.045),'wood',.015,R); I.box(C+R@V((0,-.235,.94)),(.44,.03,.13),'wood',.01,R); [T((a*.09,-.20,.47),(a*.10,-.235,.9),'wood',.012) for a in(-1,0,1)]
    def clock(x,y,zz,s_=1,r=.19): I.lathe([(0,r+.05),(.05,r+.05),(.07,r+.02),(.055,r)],(x,y,z+zz),(0,s_,0),'wood',28); I.lathe([(.05,r),(.052,0)],(x,y,z+zz),(0,s_,0),'white',28); I.box((x,y+s_*.06,z+zz+.05),(.014,.008,.13),'black'); I.box((x+.04,y+s_*.06,z+zz-.02),(.10,.008,.014),'black',0,M.Rotation(.5,4,'Y')); [I.box((x+math.cos(t*math.pi/6)*(r-.025),y+s_*.056,z+zz+math.sin(t*math.pi/6)*(r-.025)),(.012,.004,.022),'black',0,M.Rotation(-t*math.pi/6+math.pi/2,4,'Y')) for t in range(12)]
    def frame(x,y,zz,W,H,s_=1,ax='x',m='cream',lines=0):
        def B(u,o,vz,a,t,b_,mm): I.box((x+u,y+s_*o,z+zz+vz) if ax=='x' else (x+s_*o,y+u,z+zz+vz),(a,t,b_) if ax=='x' else (t,a,b_),mm)
        B(0,.015,0,W,.02,H,m); [B(q*W/2,.02,0,.05,.045,H+.05,'wood') for q in(-1,1)]; [B(0,.02,q*H/2,W+.05,.045,.05,'wood') for q in(-1,1)]
        for k in range(lines): B(random.uniform(-.06,.0)*W,.027,H*.40-k*H*.8/max(lines,1),W*random.uniform(.55,.8),.003,.012,'dark')
    # booking hall: tickets and telegraph
    counter(-8.9,-3.1,-13.0)
    for q in(-1,1):       # brass grille either side of the open window
        for i in range(9): x=-6+q*(.75+i*.24); I.cyl((x,-13.0,z+1.1),(x,-13.0,z+1.95),.009,'brass',6)
        I.box((-6+q*1.72,-13.0,z+1.97),(2.0,.05,.05),'wood',.01); I.cyl((-6+q*.72,-13.0,z+1.1),(-6+q*.72,-13.0,z+2.0),.02,'wood',8)
    papers(-6.9,-12.95,1.105); papers(-4.9,-13.05,1.105,4); bottle(-6.55,-13.1,1.10); book(-5.2,-13.1,1.10,r=.2); I.lathe([(0,.055),(.01,.055),(.05,.035),(.06,.008),(.075,.008)],(-6.35,-12.85,z+1.10),(0,0,1),'brass',16)
    I.box((-7.6,-13.05,z+1.115),(.22,.12,.03),'wood',.005); I.cyl((-7.68,-13.05,z+1.15),(-7.54,-13.05,z+1.155),.008,'brass',6); I.cyl((-7.54,-13.05,z+1.15),(-7.54,-13.05,z+1.18),.018,'black',10); I.lathe([(0,.03),(.05,.03)],(-7.72,-13.05,z+1.13),(0,0,1),'brass',12)
    I.box((-6,-15.18,z+1.55),(1.5,.24,1.5),'wood'); [I.box((-6.6+i*.24,-15.05,z+.94+j*.24),(.20,.05,.19),'dark') for i in range(6) for j in range(6)]; [I.box((-6.6+random.randrange(6)*.24,-15.01,z+.90+random.randrange(6)*.24),(.15,.04,.09),'cream') for i in range(20)]
    clock(-6,-15.33,2.95); frame(-8.98,-15.33,1.9,.0,.0) if False else None
    frame(-9.80,-12.1,1.95,1.15,1.35,1,'y',lines=16); frame(-2.20,-12.2,1.95,.85,1.15,-1,'y','plank',lines=8)
    for y in(-11.9,): 
        for sx,x in((1,-9.52),(-1,-2.48)): [I.box((x-sx*.02+sx*.11*k,y-0,z+.45),(.10,1.7,.035),'wood') for k in range(4)]; [I.box((x-sx*.10,y,z+.62+.13*k),(.03,1.7,.10),'wood') for k in range(3)]; [I.box((x+sx*.13,y+q,z+.22),(.44,.05,.44),'iron') for q in(-.75,.75)]
    I.lathe([(0,.26),(.04,.27),(.06,.20),(.12,.22),(.55,.25),(.80,.20),(.86,.22),(.90,.22),(.95,.08),(1.0,.0)],(-9.35,-9.35,z),(0,0,1),'iron',18); I.cyl((-9.35,-9.35,z+.9),(-9.35,-9.35,z+h-.3),.07,'iron',12); I.box((-9.35+.24,-9.35,z+.38),(.03,.17,.15),'black',.01); I.box((-9.35+.25,-9.35,z+.38),(.03,.09,.05),'glow')
    # station master's office
    I.box((-12.4,-13.1,z+.76),(1.9,.95,.05),'wood',.012); [I.box((-12.4+q*.66,-13.1,z+.37),(.5,.85,.74),'wood',.01) for q in(-1,1)]; [I.box((-12.4+q*.66,-12.665,z+.16+.23*k),(.42,.02,.19),'plank',.005) for q in(-1,1) for k in range(3)]; I.box((-12.4,-13.1,z+.79),(1.2,.6,.006),'leaf')
    papers(-12.2,-13.0,.80,4); book(-13.0,-13.1,.79,r=.15); bottle(-11.85,-13.25,.79); I.lathe([(0,.07),(.02,.07),(.03,.015),(.30,.012)],(-11.6,-13.2,z+.79),(0,0,1),'brass',14); I.lathe([(.26,.13),(.36,.06),(.38,.0)],(-11.6,-13.2,z+.79),(0,0,1),'leaf',18); I.lathe([(.25,.05),(.27,.0)],(-11.6,-13.2,z+.79),(0,0,1),'lamp',12)
    chair(-12.9,-11.4,math.pi+.2); chair(-14.2,-14.6,1.1); frame(-14.70,-10.7,1.95,1.7,1.25,1,'y',lines=0)
    for k in range(26): u=k/25; I.box((-14.665,-11.4+1.4*u,z+1.6+.75*u+.10*math.sin(u*9)),(.006,.07,.022),'dark')
    for u in(.05,.35,.96): I.box((-14.66,-11.4+1.4*u,z+1.6+.75*u+.10*math.sin(u*9)),(.012,.06,.06),'red')
    I.box((-10.15,-13.4,z+1.0),(.36,1.5,2.0),'wood'); [I.box((-10.35,-13.4,z+.18+k*.4),(.06,1.42,.03),'wood') for k in range(5)]
    for k in range(4):
        y=-14.05
        while y<-12.8: t=random.uniform(.03,.06); hh=random.uniform(.22,.31); I.box((-10.40,y,z+.2+k*.4+hh/2),(.16,t-.004,hh),random.choice(['red','leaf','dark','canvas','black']),.002); y+=t+.002
    clock(-13.9,-15.33,2.35,1,.15); I.cyl((-10.3,-9.0,z),(-10.3,-9.0,z+1.75),.022,'dark',10); [I.tube([(-10.3,-9.0,z+1.6),(-10.3+math.cos(a)*.12,-9.0+math.sin(a)*.12,z+1.62),(-10.3+math.cos(a)*.17,-9.0+math.sin(a)*.17,z+1.72)],.010,'brass',5) for a in(0,1.57,3.14,4.71)]; I.lathe([(0,.2),(.03,.2),(.04,.03)],(-10.3,-9.0,z),(0,0,1),'iron',14)
    # the bank's window
    counter(-1.95,2.55,-12.5)
    for q in(-1,1):
        for i in range(8): x=.3+q*(.62+i*.21); I.cyl((x,-12.5,z+1.1),(x,-12.5,z+1.9),.008,'brass',6)
        I.box((.3+q*1.36,-12.5,z+1.93),(1.56,.05,.06),'dark',.01); I.cyl((.3+q*.58,-12.5,z+1.1),(.3+q*.58,-12.5,z+1.96),.018,'brass',8)
    book(-.35,-12.55,1.10,.34,.44,.05,'leaf',.1); papers(.85,-12.5,1.105); bottle(.62,-12.6,1.10); [I.lathe([(0,.016),(.004*n,.016)],(1.15+k*.045,-12.45,z+1.10),(0,0,1),'brass',10) for k,n in enumerate((5,8,4,11))]
    I.box((1.75,-14.75,z+.72),(1.0,.85,1.35),'black',.03); I.box((1.75,-14.30,z+.74),(.84,.05,1.16),'iron',.02); I.lathe([(0,.10),(.03,.10),(.04,.03),(.07,.03)],(1.6,-14.27,z+.85),(0,1,0),'brass',20); [I.cyl((1.95,-14.22,z+.75),(1.95+math.cos(a)*.10,-14.22,z+.75+math.sin(a)*.10),.010,'brass',6) for a in(.5,2.6,4.7)]; [I.box((2.20,-14.29,z+.35+k*.78),(.05,.05,.14),'steel',.01) for k in(0,1)]
    clock(-.5,-15.33,2.55,1,.17); frame(2.70,-10.8,1.9,.7,.9,-1,'y',lines=7); frame(-1.98,-13.9,1.9,.6,.8,1,'y','plank',lines=0); chair(-1.2,-14.7,.5)
    gable(p,cx-w/2,cx+w/2,d,z+h,2.6,.7,'roof',cy=cy)
    for x in(-5,5): p.box((cx+x,cy-.3,z+h+2.9),(.9,.7,2.0),'brick',.02); p.box((cx+x,cy-.3,z+h+3.95),(1.1,.9,.18),'stone',.02); [p.cyl((cx+x+q,cy-.3,z+h+4),(cx+x+q,cy-.3,z+h+4.5),.13,'brick',10,.1) for q in(-.22,.22)]
    # platform canopy with iron columns
    cz=z+3.35; yc=y0-4.0
    for i in range(9):
        x=cx-16+i*4; p.lathe([(0,.2),(.25,.2),(.35,.11),(2.6,.085),(2.75,.15),(2.9,.15),(3.0,.1)],(x,y0-2.3,z),(0,0,1),'paint',14)
        for sd in(-1,1): p.tube([(x,y0-2.3,z+2.3),(x+sd*.45,y0-2.3,z+2.95),(x+sd*1.2,y0-2.3,z+3.25)],.035,'paint',6,.3)
        p.tube([(x,y0-2.3,z+2.3),(x,y0-1.7,z+3.0),(x,y0-1.0,z+3.2)],.035,'paint',6,.3); p.box((x,y0-3.9,cz+.05),(.12,6.0,.16),'wood')
    p.box((cx,y0-2.3,cz),(34,.16,.2),'paint',.01); p.poly([(cx-17.5,y0-.7,cz+.08),(cx-17.5,y0-6.7,cz+.75),(cx-17.5,y0-6.7,cz+.87),(cx-17.5,y0-.7,cz+.2)],(35,0,0),'roof')
    for i in range(88): p.box((cx-17.4+i*.4,y0-.66,cz-.06),(.3,.03,.34 if i%2 else .26),'cream')
    # name boards (texture put on in game), lamps, benches, luggage
    for x in(-48,40): 
        [p.box((x+q,y0-5.2,z+1.2),(.12,.12,2.4),'wood',.01) for q in(-1.6,1.6)]; p.box((x,y0-5.2,z+1.9),(3.7,.08,.95),'dark',.02); s_=1; p.quad([(x+1.8,y0-5.15,z+1.47),(x-1.8,y0-5.15,z+1.47),(x-1.8,y0-5.15,z+2.33),(x+1.8,y0-5.15,z+2.33)],'sign')
    p.box((cx,y0-.60,cz-.42),(3.9,.08,.62),'dark',.01); p.quad([(cx+1.85,y0-.55,cz-.70),(cx-1.85,y0-.55,cz-.70),(cx-1.85,y0-.55,cz-.14),(cx+1.85,y0-.55,cz-.14)],'sign')
    for x in(-58,-40,-28,16,28,46,58):
        p.lathe([(0,.16),(.2,.16),(.3,.08),(2.8,.05),(2.85,.09),(2.9,.05)],(x,y0-2.2,z),(0,0,1),'paint',12); p.lathe([(2.95,.10),(3.35,.17)],(x,y0-2.2,z),(0,0,1),'lamp',6); p.lathe([(3.35,.2),(3.5,.12),(3.62,.03),(3.7,0)],(x,y0-2.2,z),(0,0,1),'paint',6); p.lathe([(2.9,.1),(2.96,.11)],(x,y0-2.2,z),(0,0,1),'paint',6)
    for x in(-20,-14,2,8):
        yb=y0-6.2; [p.box((cx*0+x,yb+.12*k,z+.45),(1.8,.1,.04),'wood') for k in range(4)]; [p.box((x,yb-.06,z+.62+.13*k),(1.8,.03,.1),'wood') for k in range(3)]; [p.box((x+q,yb+.15,z+.24),(.06,.45,.46),'iron') for q in(-.75,.75)]
    for k in range(14): s=random.uniform(.5,.95); p.box((24+random.uniform(-3,4),y0-4.4+random.uniform(-1.2,1),z+s/2),(s,s*.8,s),'plank',.02,M.Rotation(random.uniform(-.4,.4),4,'Z'))
    for k in range(7): p.lathe([(0,.24),(.1,.27),(.4,.3),(.7,.27),(.8,.24),(.8,0)],(32+random.uniform(-1.5,1.5),y0-4.3+random.uniform(-1,1),z),(0,0,1),'wood',12)
    return finish([p,I],O+'station.glb',samples=24,dist=3)
def watertower():
    reset(); p=Part('body')      # stands at -Y... spout reaches to y=0
    cx,cy=0,4.6
    for a in range(8): t=2*pi*a/8+.39; p.box((cx+math.cos(t)*1.75,cy+math.sin(t)*1.75,2.2),(.26,.26,5.6),'wood',.02)
    for zz in(1.2,3.4):
        for a in range(8): t=2*pi*a/8+.39;u=t+pi/4; A=V((cx+math.cos(t)*1.75,cy+math.sin(t)*1.75,zz-.9));B=V((cx+math.cos(u)*1.75,cy+math.sin(u)*1.75,zz+.9)); p.tube([A,B],.045,'iron',5)
    p.lathe([(0,0),(0,2.35),(.2,2.35),(.2,0)],(cx,cy,5.0),(0,0,1),'wood',20)
    n=32
    for i in range(n): t=2*pi*i/n; p.box((cx+math.cos(t)*2.15,cy+math.sin(t)*2.15,6.95),(.1,2*pi*2.15/n-.015,3.5),'plank',.01,M.Rotation(t,4,'Z'))
    for z in(5.5,6.1,6.8,7.6,8.4): p.lathe([(-.05,2.19),(-.05,2.23),(.05,2.23),(.05,2.19)],(cx,cy,z),(0,0,1),'iron',32)
    p.lathe([(0,2.55),(.08,2.55),(1.5,.15),(1.7,0)],(cx,cy,8.65),(0,0,1),'roof',16); p.cyl((cx,cy,10.3),(cx,cy,10.9),.05,'iron',8)
    p.tube([(cx,cy-1.9,5.3),(cx,cy-2.6,5.2),(cx,cy-3.4,4.95)],.17,'iron',12,.2)
    q=Part('spout',(cx,cy-3.3,4.95)); q.tube([(cx,cy-3.3,4.95),(cx,cy-3.35,7.3)],.16,'iron',12); parts=[p,q]
    for k in range(20): p.box((cx+2.35,cy,.2+k*.42),(.03,.42,.03),'iron')
    for s in(-1,1): p.box((cx+2.35,cy+s*.21,4.4),(.04,.04,8.8),'iron')
    return finish(parts,O+'watertower.glb',samples=24,dist=2.5)
pi=math.pi
def coalstage():
    reset(); p=Part('body'); cy=5.0
    for x in(-3,-1,1,3):
        for y in(-1.6,1.6): p.box((x,cy+y,1.8),(.28,.28,5.2),'wood',.02)
    for sd in(-1,1):
        for x in(-2,0,2): p.tube([(x-1,cy+sd*1.6,.2),(x+1,cy+sd*1.6,3.9)],.06,'wood',5)
    p.poly([(-3.4,cy-1.9,4.4),(-3.4,cy+1.9,5.2),(-3.4,cy+1.9,7.2),(-3.4,cy-1.9,7.2)],(6.8,0,0),'plank'); p.box((0,cy,7.25),(7.1,4.1,.15),'wood',.02)
    gable(p,-3.4,3.4,3.9,8.9,1.2,.35,'roof',cy=cy)
    for x in(-3.2,0,3.2): [p.box((x,cy+y,8.1),(.18,.18,1.7),'wood') for y in(-1.7,1.7)]
    p.poly([(-.6,cy-1.8,4.75),(.6,cy-1.8,4.75),(.45,cy-4.0,4.05),(-.45,cy-4.0,4.05)],(0,0,-.08),'iron'); [p.poly([(s*.6,cy-1.8,4.7),(s*.45,cy-4.0,4.0),(s*.45,cy-4.0,4.35),(s*.6,cy-1.8,5.1)],(s*.03,0,0),'iron') for s in(-1,1)]
    for k in range(60): r=random.random()**.6*2.4;t=random.uniform(0,2*pi); s=random.uniform(.15,.4); p.box((5.6+r*math.cos(t),cy+r*math.sin(t)*.8,-.4+(2.4-r)*.55),(s,s,s),'coal',0,M.Rotation(random.uniform(0,3),4,V((random.random(),random.random(),.4)).normalized()))
    p.lathe([(0,2.7),(1.2,.4),(1.35,0)],(5.6,cy,-.55),(0,0,1),'coal',14)
    return finish([p],O+'coalstage.glb',samples=20,dist=2.5)
def house(i):
    reset(); random.seed(50+i); p=Part('body'); w,d,h=[(8,6,3.0),(9,6.5,5.4),(7,5.6,3.0),(11,7,5.2)][i]; m=['cream','brick','plank','stone'][i]; r=['roof','roof','roof','roof'][i]; z=0
    p.box((0,0,-.6),(w+.3,d+.3,1.5),'stone',.03); p.box((0,0,z+.15+h/2),(w,d,h),m); H=z+.15+h; rh=d*.42
    for sd in(-1,1): p.poly([(sd*w/2,-d/2,H),(sd*w/2,d/2,H),(sd*w/2,0,H+rh)],(-sd*.2,0,0),m)
    gable(p,-w/2,w/2,d,H,rh,.5,r); p.box((w*.28,.2,H+rh),(.7,.7,2.2),'brick',.02); p.box((w*.28,.2,H+rh+1.15),(.9,.9,.15),'stone')
    fl=1 if h<4 else 2
    for f in range(fl):
        for sd in(-1,1):
            n=3
            for k in range(n):
                x=(k-1)*w*.32
                if f==0 and k==1 and sd<0: door(p,x,-d/2,z+.15,-1); p.box((0,-d/2-.6,.1),(1.8,1.1,.2),'stone',.02)
                else: win(p,x,sd*d/2,z+1.75+f*2.6,.95,1.25,sd,'white' if i!=2 else 'cream')
            win(p,0,sd*w/2,z+1.75+f*2.6,.9,1.2,sd,'white',axis='x')
    if i in(0,2): p.poly([(-w/2,-d/2-2,2.55),(-w/2,-d/2,3.1),(-w/2,-d/2,3.2),(-w/2,-d/2-2,2.65)],(w,0,0),'roof'); [p.box((x,-d/2-1.85,1.3),(.13,.13,2.6),'cream') for x in(-w/2+.2,-w/6,w/6,w/2-.2)]; p.box((0,-d/2-1,.02),(w,2,.2),'plank')
    return finish([p],O+f'house{i}.glb',samples=20,dist=2.5)
def sawmill():
    reset(); p=Part('body')
    for x in[-12+4*i for i in range(7)]:
        for y in(-5,5): p.box((x,y,2.4),(.32,.32,5.4),'wood',.02)
        p.box((x,0,5.0),(.22,10.2,.3),'wood'); [p.tube([(x,s*5,5.1),(x,0,7.6)],.1,'wood',5) for s in(-1,1)]; p.cyl((x,0,5),(x,0,7.6),.08,'wood',6)
    gable(p,-12,12,10,5.1,2.6,.8,'roof'); p.box((0,4.95,2.4),(24,.08,4.9),'plank'); [p.box((s*12,2.5,2.4),(.08,5,4.9),'plank') for s in(-1,1)]
    p.box((0,0,.5),(16,1.2,.3),'wood',.02); p.lathe([(-.01,0),(-.01,.9),(.01,.9),(.01,0)],(1,0,1.0),(0,1,0),'steel',30)
    def pile(cx,cy,n,L,ax):
        for r in range(n):
            for j in range(n-r): R=.27; q=(j-(n-r-1)/2)*.55; a=(cx-L/2,cy+q,R+r*.47); c=(cx+L/2,cy+q,R+r*.47); p.cyl(a,c,R*random.uniform(.85,1),'wood',9); [p.cyl(V(e),V(e)+V((s*.012,0,0)),R*.82,'cream',9) for e,s in((a,-1),(c,1))]
    pile(-6,-11,7,9,0); pile(6,-11.5,6,9,0); pile(20,-2,6,8,0)
    for q in range(4):
        for k in range(9): p.box((18+random.uniform(-.1,.1),4+q*2.2,.12+k*.2),(5,1.5,.12),'cream')
    p.lathe([(0,.55),(9,.38),(9.05,.45),(9.3,.45),(9.3,.3)],(-14.5,3,0),(0,0,1),'iron',14); p.box((-14.5,3,1),(3.5,3,2.6),'brick',.02)
    return finish([p],O+'sawmill.glb',samples=20,dist=3)
def mine():
    reset(); p=Part('body'); H=17
    for sx in(-1,1):
        for sy in(-1,1): p.tube([(sx*3,sy*2.4,-.5),(sx*1.4,sy*1.3,H)],.2,'wood',6)
    for k in range(5):
        t0,t1=k/5,(k+1)/5; q=lambda t:(3-1.6*t,2.4-1.1*t,H*t)
        a,b=q(t0),q(t1)
        for s in(-1,1): p.tube([(-a[0],s*a[1],a[2]),(b[0],s*b[1],b[2])],.09,'wood',5); p.tube([(s*a[0],-a[1],a[2]),(s*b[0],b[1],b[2])],.09,'wood',5); p.tube([(-b[0],s*b[1],b[2]),(b[0],s*b[1],b[2])],.11,'wood',5); p.tube([(s*b[0],-b[1],b[2]),(s*b[0],b[1],b[2])],.11,'wood',5)
    p.box((0,0,H),(3.4,3.2,.25),'wood'); 
    p.lathe([(-.12,1.45),(-.12,1.6),(.12,1.6),(.12,1.45),(-.12,1.45)],(0,0,H+1.7),(0,1,0),'iron',28); [p.tube([(math.cos(t)*.1,0,H+1.7+math.sin(t)*.1),(math.cos(t)*1.5,0,H+1.7+math.sin(t)*1.5)],.04,'iron',5) for t in[2*pi*i/8 for i in range(8)]]; [p.box((0,s*.4,H+.9),(.3,.2,1.8),'wood') for s in(-1,1)]
    p.tube([(1.55,0,H+1.7),(16,0,2.5)],.03,'dark',4); p.box((17.5,0,2),(7,6,4.6),'brick'); gable(p,14,21,6,4.3,1.8,.5,'roof'); win(p,17.5,-3,2.2,1.4,1.6,-1); 
    # tipple building bridging out to the track (track at y=-14)
    p.box((-9,-6,8.0),(9,8,5.5),'plank'); gable(p,-13.5,-4.5,8,10.75,2.4,.5,'roof',cy=-6)
    for x in(-13,-9,-5):
        for y in(-9.6,-2.4): p.box((x,y,2.5),(.35,.35,6),'wood',.02)
        p.tube([(x,-9.6,0),(x,-2.4,5)],.1,'wood',5)
    p.poly([(-10.2,-9.9,6.6),(-7.8,-9.9,6.6),(-8.2,-13.6,4.6),(-9.8,-13.6,4.6)],(0,0,-.15),'iron'); [p.poly([(-9+s*1.2,-9.9,6.5),(-9+s*.8,-13.6,4.5),(-9+s*.8,-13.6,5.0),(-9+s*1.2,-9.9,7.2)],(s*.05,0,0),'iron') for s in(-1,1)]
    [win(p,x,-10,8.4,1.1,1.3,-1) for x in(-12,-6)]
    p.lathe([(0,7.5),(5.5,.6),(5.7,0)],(6,14,-.6),(0,0,1),'coal',18); p.lathe([(0,5),(3.6,.4),(3.7,0)],(-6,13,-.6),(0,0,1),'coal',16)
    return finish([p],O+'mine.glb',samples=20,dist=4)
def portal():
    # tunnel mouth at x=0 facing -X (train enters going +X)
    reset(); p=Part('body'); r=2.75; zc=3.1; t=1.4; n=20
    arch=[(math.cos(pi*i/n)*r,zc+math.sin(pi*i/n)*r*1.05) for i in range(n+1)]
    W,T=9.5,9.6; 
    for sd in(-1,1):
        A=[(y,z) for y,z in arch if y*sd>=-1e-6]; A.sort(key=lambda q:q[1])
        pts=[(0,sd*r,-1.0)]+[(0,y,z) for y,z in A]+[(0,0,T),(0,sd*W,T),(0,sd*W,-1.0)]
        # triangulate as quads from arch to rim
        rim=lambda y,z:(sd*W,z) if z<zc else ((sd*W,T) if False else None)
        prev=(sd*r,-1.0); pr=(sd*W,-1.0)
        for k,(y,z) in enumerate(A):
            f=(k+1)/len(A); q=(sd*W,-1+(T+1)*min(1,f*1.6)) if f<.625 else (sd*W*(1-(f-.625)/.375),T)
            p.poly([(0,*prev),(0,y,z),(0,*q),(0,*pr)],(t,0,0),'stone'); prev,pr=(y,z),q
    for i in range(n): # voussoirs
        a=pi*(i+.5)/n; p.box((-.08,math.cos(a)*(r+.32),zc+math.sin(a)*(r*1.05+.32)),(.36,.62,.40),'stone',.03,M.Rotation(a,4,'X'))
    p.box((-.15,0,zc+r*1.05+.45),(.5,.5,.95),'cream',.05); p.box((.5,0,T+.1),(2.2,2*W+.6,.4),'stone',.05); p.box((.5,0,T-.7),(1.75,2*W+.1,.2),'stone',.04); p.quad([(-.03,1.5,T-1.9),(-.03,-1.5,T-1.9),(-.03,-1.5,T-1.0),(-.03,1.5,T-1.0)],'cream')
    for sd in(-1,1):
        p.box((-.2,sd*(r+.55),1.3),(.4,.7,4.8),'stone',.04)
        p.poly([(0,sd*W,-1),(0,sd*W,T),(-13,sd*(W+3.5),1.2),(-13,sd*(W+3.5),-1)],(0,-sd*.7,0),'stone')
        p.poly([(0,sd*(W-3),-1),(0,sd*(W-3),T-1),(0,sd*W,T),(0,sd*W,-1)],(.5,0,0),'stone')
    return finish([p],O+'portal.glb',samples=20,dist=3)
def small():
    reset(); p=Part('body') # telegraph pole
    p.cyl((0,0,-1),(0,0,7.4),.14,'wood',8,.10)
    for z in(6.9,6.3): p.box((0,0,z),(.1,2.2,.12),'wood'); [p.lathe([(0,.05),(.08,.055),(.12,.03),(.15,.03)],(0,y,z+.06),(0,0,1),'glass',7) for y in(-1,-.6,.6,1)]
    finish([p],O+'pole.glb',samples=16)
    reset(); p=Part('body') # semaphore signal
    p.lathe([(0,.18),(.3,.18),(.35,.1),(6.6,.07),(6.7,.12),(6.95,.02)],(0,0,-.3),(0,0,1),'white',12); [p.box((.12,s*.16,3),(.03,.03,6.2),'iron') for s in(-1,1)]; [p.box((.12,0,.3+k*.33),(.02,.32,.025),'iron') for k in range(18)]; p.box((0,.25,5.9),(.2,.22,.3),'black',.02); p.cyl((-.1,.25,5.9),(-.14,.25,5.9),.07,'lamp',10)
    q=Part('arm',(0,.0,6.0)); q.box((-.12,-.85,6.0),(.03,1.5,.26),'red',.005); q.box((-.14,-1.35,6.0),(.01,.12,.26),'white'); q.cyl((-.12,.25,6.0),(-.09,.25,6.0),.12,'red',12)
    finish([p,q],O+'signal.glb',samples=16)
    reset(); p=Part('body') # fence 4m
    for x in(-2,0): p.box((x,0,.5),(.12,.12,1.3),'wood',.01)
    for z in(.45,.95): p.box((0,.07,z),(4,.04,.14),'wood',.005)
    finish([p],O+'fence.glb',samples=12)
    reset(); p=Part('body') # rock
    random.seed(2)
    import bmesh as B
    B.ops.create_icosphere(p.bm,subdivisions=3,radius=1); p.mi('stone')
    for v in p.bm.verts:
        n=v.co.normalized(); s=1+.22*math.sin(n.x*3.1+1)*math.cos(n.y*2.7)+.14*math.sin(n.z*6+n.x*5)+random.uniform(-.03,.03); v.co=V((n.x*s*1.25,n.y*s,n.z*s*.72))
    finish([p],O+'rock.glb',samples=16)
    reset(); p=Part('body') # buffer stop
    [p.poly([(-1.6,s*.72-.08,0),(.1,s*.72-.08,0),(.1,s*.72-.08,1.35),(-.1,s*.72-.08,1.35)],(0,.16,0),'iron') for s in(-1,1)]; p.box((.2,0,1.05),(.25,2.7,.4),'red',.02); [p.cyl((.3,s*.85,1.05),(.62,s*.85,1.05),.16,'steel',14) for s in(-1,1)]
    finish([p],O+'buffer.glb',samples=12)
W_=json.load(open('/root/firebox/world/world.json')); Tk=np.fromfile('/root/firebox/world/track.bin','<f4').reshape(-1,3); HM=np.fromfile('/root/firebox/world/height.bin','<f4').reshape(1025,1025)
def bridge():
    """built in world space (Godot x,y,z -> Blender x,-z,y), relative to its middle"""
    reset(); p=Part('body'); a,b=[int(v/2) for v in W_['bridge']]; a-=3;b+=3; c=(a+b)//2; org=Tk[c]
    P=lambda i:V((Tk[i][0]-org[0],-(Tk[i][2]-org[2]),Tk[i][1]-org[1]))
    up=V((0,0,1)); n=b-a; step=6
    def fr(i): t=(P(min(i+1,len(Tk)-1))-P(i-1)).normalized(); s=t.cross(up).normalized(); return P(i),t,s
    g=lambda q:HM[int(round((-(q.y)+org[2]+2048)/4)),int(round((q.x+org[0]+2048)/4))]-org[1]
    # stone arches: 12 m spans
    span=8; piers=list(range(a,b+1,span)); w=2.6
    for k in range(len(piers)-1):
        i0,i1=piers[k],piers[k+1]; p0,t0,s0=fr(i0);p1,t1,s1=fr(i1); m=10; prev=None
        for j in range(m+1):
            f=j/m; q=p0.lerp(p1,f); s=s0.lerp(s1,f); ar=-1.6-6.0*(1-math.sqrt(max(0,1-((f-.5)/.41)**2))) if abs(f-.5)<.41 else -7.6; cur=(q,s,ar)
            if prev:
                for sd in(-1,1):
                    A,sa,ha=prev;B_,sb,hb=cur; o=sd*w; vs=[A+sa*o+up*(-.55),B_+sb*o+up*(-.55),B_+sb*o+up*hb,A+sa*o+up*ha]; r=p._add(vs,[(0,1,2,3) if sd<0 else (3,2,1,0)],'stone'); p.ex+=r[1]
                A,sa,ha=prev;B_,sb,hb=cur; r=p._add([A+sa*w+up*ha,B_+sb*w+up*hb,B_-sb*w+up*hb,A-sa*w+up*ha],[(3,2,1,0)],'stone'); p.ex+=r[1]
                r=p._add([A+sa*(w+.3)+up*-.55,B_+sb*(w+.3)+up*-.55,B_-sb*(w+.3)+up*-.55,A-sa*(w+.3)+up*-.55],[(0,1,2,3)],'stone'); p.ex+=r[1]
            prev=cur
        L=(p1-p0).length; rot=t0.lerp(t1,.5).to_track_quat('X','Z').to_matrix().to_4x4()
        for sd in(-1,1): c_=(p0+p1)/2+(s0+s1)/2*sd*(w+.15); p.box(c_+up*-.10,(L+.05,.42,1.1),'stone',.04,rot); p.box(c_+up*.50,(L+.08,.58,.16),'cream',.03,rot)
    for i in piers:
        q,t,s=fr(i); z=min(g(q),g(q+s*2),g(q-s*2))-2.5; rot=t.to_track_quat('X','Z').to_matrix().to_4x4()
        h=-7.4-z
        if h>0.5: 
            k=3
            p.box(q+up*(z+h/2),(2.5,2*w+.5,h),'stone',.05,rot); p.box(q+up*(-7.4),(2.75,2*w+.8,.4),'cream',.05,rot); p.box(q+up*(z+1.8),(3.5,2*w+1.5,3.6),'stone',.1,rot)
        [p.box(q+s*sd*(w+.35)+up*-3.5,(.9,.5,7.6),'stone',.05,rot) for sd in(-1,1)]
    json.dump([float(v) for v in org],open(O+'../world/bridge.json','w'))
    finish([p],O+'bridge.glb',samples=16,dist=4)
if __name__=='__main__':
    F=dict(station=station,watertower=watertower,coalstage=coalstage,sawmill=sawmill,mine=mine,portal=portal,small=small,bridge=bridge); [F.__setitem__(f'house{i}',(lambda i:lambda:house(i))(i)) for i in range(4)]
    for k,f in F.items():
        if len(sys.argv)<2 or k in sys.argv[1:]: f()

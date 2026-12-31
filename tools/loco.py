from kit import *
import sys
reset(); pi=math.pi
KIND=[a[5:] for a in sys.argv if a.startswith('kind=')]; KIND=KIND[0] if KIND else 'loco'
AX={'loco':[2.45,.9,-.65,-2.2],'ten':[1.35,-.65,-2.65],'deca':[1.95,.65,-.65,-1.95,-3.25]}[KIND]; MI=AX.index(-.65); R={'loco':.70,'ten':.92,'deca':.60}[KIND]; CR=.33; RY=.77; BZ=2.62
def wheelset(name,x,r,spokes,main=False,crank=True):
    p=Part(name,(x,0,r))
    p.cyl((x,-.72,r),(x,.72,r),.085,'steel',12)
    for sd in(-1,1):
        y=sd*.755; q=0 if sd>0 else pi/2     # quartered
        # tyre with flange (inner side) : bright tread
        prof=[(-.07,r-.075),(-.07,r+.028),(-.045,r+.028),(-.035,r),(.07,r-.004),(.07,r-.075),(-.07,r-.075)]
        p.lathe([(a,b) for a,b in prof],(x,y,r),(0,sd,0),'steel',40)
        p.lathe([(-.045,r-.075),(.045,r-.075),(.045,r-.125),(-.045,r-.125),(-.045,r-.075)],(x,y,r),(0,sd,0),'red',40)
        hub=.15 if crank else .1; p.lathe([(-.07,.05),(-.07,hub),(.085,hub),(.1,hub-.02),(.1,0)],(x,y,r),(0,sd,0),'red',20)
        for i in range(spokes):
            a=2*pi*(i+.5)/spokes; c,s_=math.cos(a),math.sin(a); r1=r-.1
            for (w0,w1) in [(.034,.024)]:
                u=V((-s_,0,c)); d=V((c,0,s_)); C=V((x,y,r)); f=[]
                P=[C+d*(hub-.02)+u*w0,C+d*(hub-.02)-u*w0,C+d*r1-u*w1,C+d*r1+u*w1]
                p.poly([a_+V((0,-.03,0)) for a_ in P],(0,.06,0),'red')
        if crank:
            a=q; c,s_=math.cos(a),math.sin(a)
            # crank boss and pin
            p.lathe([(-.03,.13),(.09,.13),(.1,.11),(.1,0)],(x+c*CR,y,r+s_*CR),(0,sd,0),'red',16)
            p.cyl((x+c*CR,y,r+s_*CR),(x+c*CR,y+sd*(.47 if main else .27),r+s_*CR),.062,'steel',12)
            # counterweight crescent
            wd=.62 if main else .42; seg=10; pts=[]
            for i in range(seg+1): t=a+pi-wd+2*wd*i/seg; pts.append((x+math.cos(t)*(r-.1),y-.05,r+math.sin(t)*(r-.1)))
            ch=(r-.1)*math.cos(wd)+(.03)
            for i in range(seg,-1,-1): t=a+pi-wd+2*wd*i/seg; rr=ch*.98; pts.append((x+math.cos(t)*rr*.98,y-.05,r+math.sin(t)*rr*.98))
            p.poly(pts,(0,.1,0),'red')
            if main: # return crank
                p.box((x+c*CR*.45,y+sd*.475,r+s_*CR*.45),(.42 if abs(c)>.5 else .1,.05,.1 if abs(c)>.5 else .42),'steel',.015)
    return p
parts=[wheelset(f'drv{i}',x,R,{'loco':14,'ten':17,'deca':12}[KIND],main=(i==MI)) for i,x in enumerate(AX)]+([wheelset('pilotw',2.98,.38,10,crank=False),wheelset('pilotw2',4.94,.38,10,crank=False)] if KIND=='ten' else [wheelset('pilotw',4.35,.42 if KIND=='loco' else .38,10,crank=False)])
# rods (origin at main driver centre height; placed at rest with crank angle 0 => +X)
for sd,nm in((1,'L'),(-1,'R')):
    y=sd*(.755+.20); p=Part('side'+nm,(-.65,0,R)); x0,x1=AX[-1],AX[0]
    p.box(((x0+x1)/2,y,R),(x1-x0,.05,.115),'steel',.012); p.box(((x0+x1)/2,y+sd*.027,R),(x1-x0-.4,.006,.05),'red')
    for x in AX: p.lathe([(-.045,.0),(-.045,.12),(.045,.12),(.055,.1),(.055,0)],(x,y,R),(0,sd,0),'steel',18); p.cyl((x,y,R+.11),(x,y,R+.18),.03,'brass',8)
    parts.append(p)
    y=sd*(.755+.34); p=Part('main'+nm,(-.65,y,R)); Lr=2.95
    p.poly([(-.65,y-.028,R-.085),(-.65+Lr,y-.028,R-.055),(-.65+Lr,y-.028,R+.055),(-.65,y-.028,R+.085)],(0,.056,0),'steel')
    p.lathe([(-.05,0),(-.05,.15),(.05,.15),(.06,.13),(.06,0)],(-.65,y,R),(0,sd,0),'steel',18); p.lathe([(-.05,0),(-.05,.1),(.05,.1),(.05,0)],(-.65+Lr,y,R),(0,sd,0),'steel',14)
    p.cyl((-.65,y,R+.14),(-.65,y,R+.22),.035,'brass',8); parts.append(p)
    # crosshead + piston rod, origin at gudgeon pin
    p=Part('cross'+nm,(-.65+Lr,y,R)); X=-.65+Lr
    p.box((X,y,R),(.36,.13,.30),'steel',.02); p.box((X,y,R+.19),(.42,.17,.05),'brass',.01); p.box((X,y,R-.19),(.42,.17,.05),'brass',.01)
    p.cyl((X+.1,y,R),(X+1.75,y,R),.042,'steel',12); p.cyl((X,y+sd*.06,R),(X,y+sd*.12,R),.06,'steel',12); parts.append(p)
    # eccentric rod: from return crank to link
    p=Part('ecc'+nm,(-.65,y+sd*.14,R)); p.box((-.65+.75,y+sd*.14,R),(1.5,.035,.07),'steel',.01); p.cyl((-.65,y+sd*.11,R),(-.65,y+sd*.17,R),.07,'steel',14); p.cyl((-.65+1.5,y+sd*.11,R),(-.65+1.5,y+sd*.17,R),.055,'steel',12); parts.append(p)
b=Part('body')
# frame
for sd in(-1,1):
    b.poly([(5.2,sd*.6-.045,1.12),(-4.9,sd*.6-.045,1.12),(-4.9,sd*.6-.045,.78),(-2.9,sd*.6-.045,.62),(4.9,sd*.6-.045,.62),(5.2,sd*.6-.045,.85)],(0,.09,0),'black')
    for x in AX: # springs, hangers, brake shoes
        for k in range(4): b.box((x,sd*.6,1.18+k*.022),(.95-.18*k,.09,.02),'iron')
        b.box((x-.47,sd*.6,1.05),(.04,.05,.3),'iron'); b.box((x+.47,sd*.6,1.05),(.04,.05,.3),'iron')
        b.poly([(x+.74,sd*.755-.05,.50),(x+.86,sd*.755-.05,.5),(x+.80,sd*.755-.05,1.0),(x+.70,sd*.755-.05,.98)],(0,.1,0),'iron')
b.box((4.35 if KIND!='ten' else 3.96,0,.95 if KIND!='ten' else .5),(1.0 if KIND!='ten' else 2.2,1.1,.12),'black',.02); b.cyl((4.35 if KIND!='ten' else 3.96,0,.95 if KIND!='ten' else .5),(4.35 if KIND!='ten' else 3.96,0,1.5),.14,'black',12)
# boiler barrel (lagged, painted) with bands
RB=.88
b.lathe([(-2.55,.99),(-1.0,.99),(-.35,.92),(3.05,RB)],(0,0,BZ),(1,0,0),'paint',40)
for x,r in((-2.5,1.0),(-1.75,1.0),(-1.0,1.0),(-.3,.925),(.62,.91),(1.5,.90),(2.35,.893),(3.03,.89)): b.lathe([(-.03,r-.01),(-.03,r+.008),(.03,r+.008),(.03,r-.01)],(x,0,BZ),(1,0,0),'brass',40)
# firebox lower part
b.poly([(-2.55,-.60,BZ-.2),(-2.55,-.60,1.15),(-2.55,.60,1.15),(-2.55,.60,BZ-.2)],(1.55,0,0),'black'); b.box((-1.78,0,1.12),(1.65,1.3,.1),'black',.02)
for sd in(-1,1): b.rivets([(-2.45+i*.2,sd*.605,z) for i in range(8) for z in(1.3,1.5,1.7,1.9)],(0,sd,0),'black',.02)
# smokebox
b.lathe([(3.05,.0),(3.05,.93),(4.62,.93),(4.68,.90),(4.68,0)],(0,0,BZ),(1,0,0),'black',40)
for x in(3.1,4.56): b.rivets([(x,math.cos(a)*.93,BZ+math.sin(a)*.93) for a in[2*pi*i/36 for i in range(36)]],(1,0,0),'black',.02)
for x in(3.1,4.56):
    for i in range(36): a=2*pi*i/36; b.rivets([(x,math.cos(a)*.93,BZ+math.sin(a)*.93)],(0,math.cos(a),math.sin(a)),'black',.022)
b.lathe([(4.68,.90),(4.70,.80),(4.70,.74),(4.76,.66),(4.83,.4),(4.86,.0)],(0,0,BZ),(1,0,0),'black',36)
for i in range(16): a=2*pi*i/16; b.box((4.71,math.cos(a)*.78,BZ+math.sin(a)*.78),(.06,.07,.07),'iron',.01,M.Rotation(a,4,'X'))
b.cyl((4.84,0,BZ),(4.95,0,BZ),.05,'steel',12); b.box((4.94,0,BZ),(.03,.05,.4),'steel',.01,M.Rotation(.6,4,'X')); b.box((4.97,0,BZ),(.03,.05,.4),'steel',.01,M.Rotation(-.8,4,'X'))
for z in(-.3,.3): b.box((4.79,.35,BZ+z),(.03,.75,.06),'iron',.01)
b.cyl((4.72,-.42,BZ-.46),(4.80,-.42,BZ-.46),.17,'brass',24) ; b.cyl((4.79,-.42,BZ-.46),(4.805,-.42,BZ-.46),.14,'black',24)
# smokebox saddle & cylinders
b.poly([(3.45,-.55,1.05),(3.45,-.42,1.45),(3.45,-.62,1.95),(3.45,.62,1.95),(3.45,.42,1.45),(3.45,.55,1.05)],(1.05,0,0),'black')
for sd in(-1,1):
    y=sd*1.095; b.lathe([(3.42,0),(3.42,.30),(3.45,.37),(3.52,.37),(3.52,.34),(4.42,.34),(4.42,.37),(4.49,.37),(4.52,.3),(4.52,0)],(0,y,R),(1,0,0),'paint',28)
    b.lathe([(4.52,.3),(4.55,.27),(4.57,0)],(0,y,R),(1,0,0),'steel',24); b.cyl((4.55,y,R),(4.62,y,R),.05,'steel',10)
    b.lathe([(3.35,0),(3.35,.17),(3.5,.21),(4.44,.21),(4.6,.17),(4.6,0)],(0,y-sd*.05,R+.56),(1,0,0),'black',20); b.box((3.97,y-sd*.08,R+.32),(.78,.36,.35),'black',.04)
    b.box((3.97,sd*.7,R+.35),(.95,.5,.62),'black',.03)
    for i in range(10): a=2*pi*i/10; b.box((4.50,y+math.cos(a)*.3,R+math.sin(a)*.3),(.06,.05,.05),'iron')
    # steam pipe into smokebox
    b.tube([(3.95,sd*1.0,R+.7),(3.95,sd*1.05,1.95),(3.95,sd*.8,2.45)],.11,'black',12,.3)
    # slide bars, yoke, link bracket
    for z in(.215,-.215): b.box((2.72,y,R+z+(.03 if z>0 else -.03)),(1.5,.13,.05),'steel',.008)
    b.box((1.98,sd*.92,R+.1),(.08,.5,.95),'black',.02); b.box((.85,sd*1.12,R+.66),(.5,.06,.62),'black',.02); b.box((1.35,sd*.95,1.25),(1.35,.08,.12),'black',.02)
    b.box((2.35,sd*(1.095+.14),R+.56),(2.3,.035,.06),'steel',.008) # radius rod / valve spindle
    # running board
    b.box((.75,sd*1.18,1.92),(6.5,.62,.045),'black',.01); b.box((.75,sd*1.485,1.89),(6.5,.03,.11),'brass',.006)
    b.poly([(4.0,sd*1.18-.31,1.92),(4.0,sd*1.18+.31,1.92),(4.98,sd*1.18+.31,1.28),(4.98,sd*1.18-.31,1.28)],(0,0,.045),'black')
    for x in(-2,-.6,1,2.6): b.poly([(x-.02,sd*.85,1.9),(x-.02,sd*1.4,1.9),(x-.02,sd*.85,1.55)],(.04,0,0),'black')
    if KIND=='ten':
        for x in AX: b.poly([(x+math.cos(t)*(R+.09),sd*.90-.02,max(1.93,R+math.sin(t)*(R+.09))) for t in[pi*i/16 for i in range(17)]],(0,.04,0),'paint')
    # handrail
    b.tube([(-2.5,sd*1.03,BZ+.45),(4.5,sd*1.0,BZ+.45)],.02,'brass',8)
    for x in(-2.2,-.9,.4,1.7,3.2,4.4): b.cyl((x,sd*.80,BZ+.45),(x,sd*1.03,BZ+.45),.018,'brass',6); b.lathe([(-.03,0),(0,.035),(.03,0)],(x,sd*1.02,BZ+.45),(1,0,0),'brass',8)
    # pipework
    b.tube([(-2.4,sd*.95,1.75),(1.2,sd*.95,1.75),(1.5,sd*.93,2.2),(2.3,sd*.9,2.35)],.035,'brass',8,.2); b.tube([(-2.5,sd*1.0,BZ-.42),(2.9,sd*.87,BZ-.42),(3.3,sd*.95,BZ-.7)],.022,'steel',6,.1)
# air pump (left), reservoirs (right)
b.lathe([(0,0),(0,.17),(.05,.19),(.1,.16),(.42,.16),(.45,.2),(.5,.2),(.53,.16),(.85,.16),(.9,.19),(.95,.17),(.97,0)],(.2,1.22,1.98),(0,0,1),'black',18); b.tube([(.2,1.22,2.95),(.2,1.1,3.2),(-.3,.95,3.0)],.03,'brass',8,.1)
for k in range(5): b.lathe([(-.008,.16),(-.008,.185),(.008,.185),(.008,.16)],(.2,1.22,2.13+k*.05),(0,0,1),'iron',18)
b.lathe([(0,0),(.03,.16),(.08,.2),(1.92,.2),(1.97,.16),(2,0)],(-1.4,-1.2,1.68),(1,0,0),'black',18)
# chimney
if KIND=='deca': b.lathe([(-.12,.50),(-.02,.38),(.08,.30),(.28,.31),(.62,.56),(.80,.60),(.98,.50),(1.10,.34),(1.12,.30),(1.08,.24),(.4,.2)],(3.92,0,BZ+.88),(0,0,1),'black',28)      # spark catcher
elif KIND=='ten': b.lathe([(-.12,.44),(-.02,.33),(.08,.23),(.70,.205),(1.02,.215),(1.10,.215),(1.10,.17),(.4,.16)],(3.92,0,BZ+.88),(0,0,1),'black',28); b.lathe([(.90,.21),(.96,.29),(1.04,.315),(1.12,.29),(1.12,.2)],(3.92,0,BZ+.88),(0,0,1),'brass',28)
else: b.lathe([(-.12,.46),(-.02,.36),(.08,.26),(.55,.24),(.95,.27),(1.02,.33),(1.10,.34),(1.12,.30),(1.10,.24),(.4,.2)],(3.92,0,BZ+.88),(0,0,1),'black',28); b.lathe([(1.0,.325),(1.03,.35),(1.08,.35),(1.105,.335)],(3.92,0,BZ+.88),(0,0,1),'brass',28)
# sand dome, steam dome
def dome(x,r,h,m):
    b.lathe([(-.14,r*1.42),(-.03,r*1.12),(.08,r)]+[(h*.55,r)]+[(h*.55+h*.45*math.sin(t),r*math.cos(t)) for t in[pi/2*i/8 for i in range(1,9)]],(x,0,BZ+.86),(0,0,1),m,28)
dome(2.55,.31 if KIND!='deca' else .40,.62 if KIND!='deca' else .70,'paint' if KIND!='deca' else 'black'); dome(.85,.36 if KIND!='ten' else .33,.78 if KIND!='ten' else .86,{'loco':'brass','ten':'paint','deca':'black'}[KIND])
if KIND=='ten': b.lathe([(.30,.335),(.33,.345),(.36,.335)],(.85,0,BZ+.86),(0,0,1),'brass',28)
b.lathe([(-.02,.325),(0,.335),(.03,.325)],(2.55,0,BZ+.95),(0,0,1),'brass',28)
for sd in(-1,1): b.tube([(2.55,sd*.3,BZ+1.0),(2.5,sd*.75,BZ+.62),(2.0,sd*.98,BZ-.1),(1.75,sd*.8,1.7),(1.70,sd*.76,.3)],.028,'black',6,.2)
b.cyl((2.55,0,BZ+1.45),(2.55,0,BZ+1.52),.13,'black',14)
# bell yoke + safety valves + whistle + generator
for sd in(-1,1): b.tube([(1.72,sd*.2,BZ+.86),(1.72,sd*.2,BZ+1.2),(1.72,sd*.17,BZ+1.35)],.028,'black',8)
b.cyl((1.72,-.22,BZ+1.34),(1.72,.22,BZ+1.34),.025,'steel',8)
for y in(-.13,.13): b.lathe([(0,.06),(.12,.06),(.14,.085),(.2,.085),(.22,.05),(.3,.045),(.31,0)],(-.55,y,BZ+.92),(0,0,1),'brass',12)
b.lathe([(0,.03),(.12,.03),(.13,.055),(.16,.055),(.17,.045),(.2,.05),(.42,.05),(.45,.03),(.5,.012),(.5,0)],(-1.05,0,BZ+.98),(0,0,1),'brass',14)
b.lathe([(-.2,0),(-.2,.11),(-.05,.13),(.05,.17),(.12,.13),(.25,.1),(.25,0)],(-1.7,.0,BZ+1.12),(1,0,0),'black',16); b.box((-1.7,0,BZ+.99),(.3,.2,.1),'black',.02)
# headlamp on bracket above smokebox door
b.box((4.62,0,BZ+.94),(.45,.5,.05),'black',.01)
b.lathe([(-.22,0),(-.22,.17),(-.1,.23),(.18,.235),(.2,.25),(.24,.25),(.24,.22)],(4.62,0,BZ+1.22),(1,0,0),'black',24); b.lathe([(.24,.25),(.26,.25),(.26,.215),(.23,.215)],(4.62,0,BZ+1.22),(1,0,0),'brass',24); b.lathe([(.0,0),(.05,.1),(.2,.215)],(4.62,0,BZ+1.22),(1,0,0),'steel',20); b.lathe([(-.05,0),(0,.05),(.05,0)],(4.70,0,BZ+1.22),(1,0,0),'lamp',10); b.box((4.60,0,BZ+1.5),(.16,.14,.1),'black',.02)
for sd in(-1,1): b.lathe([(-.09,0),(-.09,.06),(.09,.06),(.09,0)],(5.12,sd*1.12,1.375),(0,0,1),'black',12); b.lathe([(.09,.05),(.13,.03),(.14,0)],(5.12,sd*1.12,1.375),(0,0,1),'black',12); b.lathe([(-.05,.062),(.05,.062)],(5.12,sd*1.12,1.375),(0,0,1),'lamp',12)
# front deck, buffer beam, pilot
b.box((4.95,0,1.25),(.75,2.5,.07),'black',.01); b.box((5.33,0,1.02),(.14,2.75,.42),'red',.02); b.rivets([(5.405,y,z) for y in[-1.2+.2*i for i in range(13)] for z in(.88,1.16)],(1,0,0),'black',.02)
n=15
for i in range(n):
    t=-1+2*i/(n-1); y0=t*1.25; y1=t*.95; tip=5.45+.72*(1-abs(t)**1.25); b.poly([(5.40,y0-.025,.8),(5.40,y0+.025,.8),(tip,y1+.03,.16),(tip,y1-.03,.16)],(-.05,0,-.03),'black')
pts=[(5.45+.72*(1-abs(t)**1.25),t*.95,.13) for t in[-1+2*i/16 for i in range(17)]]; b.tube(pts,.045,'black',6); b.box((5.45,0,.80),(.12,2.55,.09),'black',.02)
b.box((5.62,0,.92),(.55,.2,.24),'iron',.04); b.box((5.90,.05,.92),(.16,.26,.3),'iron',.05)
for sd in(-1,1): b.tube([(5.2,sd*1.15,1.28),(5.2,sd*1.15,1.9),(4.72,sd*.75,BZ+.25)],.022,'steel',8,.15); b.tube([(5.45,sd*1.2,.75),(5.45,sd*1.38,.7),(5.45,sd*1.38,1.15),(5.40,sd*1.2,1.2)],.018,'steel',6,.05)
b.rivets([],(1,0,0),'black')
# cab shell: floor, sides with windows, roof
FX,BX=-2.62,-4.85; W=1.52; ZF=1.62; ZT=3.62
b.box(((FX+BX)/2,0,ZF-.05),(FX-BX+.1,2*W,.1),'wood',.01)
for sd in(-1,1):
    y=sd*W; t=.05
    b.box(((FX+BX)/2,y,2.10),(FX-BX,t,1.10),'paint',.01)                     # lower side
    b.box((FX-.10,y,3.13),(.2,t,.98),'paint',.01); b.box((-3.66,y,3.13),(.10,t,.98),'paint',.01); b.box((BX+.10,y,3.13),(.2,t,.98),'paint',.01)
    b.box(((FX+BX)/2,y,3.66),(FX-BX,t,.14),'paint',.01)
    b.box((-3.72,y-sd*.03,2.67),(2.0,.14,.05),'wood',.015)                    # arm rest
    b.box((-3.72,y+sd*.03,1.62),(2.24,.02,.03),'brass'); b.box((-3.72,y+sd*.03,2.60),(2.24,.02,.03),'brass')
    b.rivets([(BX+.06+i*.18,y+sd*.026,1.72) for i in range(13)],(0,sd,0),'paint',.014)
    for x in(BX-.02,): b.tube([(x,y+sd*.06,1.75),(x,y+sd*.06,3.3)],.018,'brass',8)
    for k in range(3): b.box((BX+.15,sd*1.42,.55+k*.38),(.34,.3,.035),'iron',.008)
    b.box((BX+.15,sd*1.55,1.05),(.34,.03,1.05),'iron',.008)
# cab front wall around boiler with two look-out windows
for sd in(-1,1):
    b.box((FX,sd*1.02,1.95),(.04,1.0,.68),'paint',.005); b.box((FX,sd*.9,3.62),(.04,1.25,.26),'paint',.005); b.box((FX+.01,sd*.80,3.35),(.03,.24,.5),'paint',.003)
for sd in(-1,1):
    b.box((FX,sd*1.26,2.15),(.05,.52,1.05),'paint',.01); b.box((FX,sd*1.45,3.12),(.05,.12,.9),'paint',.01); b.box((FX,sd*.86,3.3),(.05,.10,.55),'paint',.01)
    b.poly([(FX-.025,sd*1.0,2.67),(FX-.025,sd*1.0,2.3),(FX-.025,sd*.70,3.28),(FX-.025,sd*.91,3.05),(FX-.025,sd*.99,2.67)],(.05,0,0),'paint')
    b.quad([(FX,sd*.91,2.68),(FX,sd*1.39,2.68),(FX,sd*1.39,3.56),(FX,sd*.91,3.56)],'pane')
b.poly([(FX-.025,-.91,3.0),(FX-.025,-.75,3.25),(FX-.025,-.4,3.5),(FX-.025,0,3.6),(FX-.025,.4,3.5),(FX-.025,.75,3.25),(FX-.025,.91,3.0),(FX-.025,.91,3.75),(FX-.025,-.91,3.75)],(.05,0,0),'paint')
b.box((FX,0,3.66),(.05,2*W,.2),'paint',.01)
def roofprof(o,z0): return [(y,z0+.50*(1-(y/(W+.18))**2)) for y in[-(W+.18)+2*(W+.18)*i/12 for i in range(13)]]
top=[(BX-.45,y,z) for y,z in roofprof(0,3.72)]; bot=[(BX-.45,y,z-.05) for y,z in roofprof(0,3.72)][::-1]; b.poly(top+bot,(FX-BX+.75,0,0),'black')
b.box((-3.9,0,4.24),(.7,.9,.06),'black',.02); b.box((-3.9,0,4.20),(.55,.75,.08),'black')
for x in(-2.9,-3.9,-4.8):
    q=roofprof(0,3.70); b.tube([(x,y,z-.05) for y,z in q],.03,'wood',6)
fw=[(FX-.025,y,z-.04) for y,z in roofprof(0,3.72) if abs(y)<W]; b.poly([(FX-.025,-W+.02,3.72)]+fw+[(FX-.025,W-.02,3.72)],(.05,0,0),'paint')
# backhead (cab interior)
BH=-2.78
b.lathe([(-2.55,.99),(BH+.04,.97),(BH,.90),(BH-.005,0)],(0,0,BZ),(1,0,0),'black',40)
b.box((BH+.09,0,1.98),(.2,1.42,.75),'black',.03); b.rivets([(BH-.01,math.cos(a)*.84,BZ+math.sin(a)*.84) for a in[pi*i/18 for i in range(19)]],(-1,0,0),'black',.022)
b.lathe([(0,.27),(-.035,.27),(-.035,.215),(0,.215)],(BH-.005,0,2.12),(1,0,0),'iron',24)
b.lathe([(0,.2),(-.004,.2),(-.004,0)],(BH-.008,0,2.12),(1,0,0),'glow',20)
# gauges: pressure, steam chest, brake
G=[('press',0,3.18,.17),('chest',-.38,3.06,.115),('brk',.38,3.06,.115)]
for nm,y,z,r in G:
    x=BH-.10; b.lathe([(.03,0),(.03,r),(-.03,r),(-.045,r+.012),(-.055,r),(-.05,r*.9)],(x,y,z),(1,0,0),'brass',28)
    q=r*.92; o={'press':0,'chest':1,'brk':2}[nm]/3; X=x-.034
    # facing -X (viewer looks forward): left on screen is +Y
    b.quad([(X,y+q,z-q),(X,y-q,z-q),(X,y-q,z+q),(X,y+q,z+q)],'dial',((o,0),(o+1/3,0),(o+1/3,1),(o,1)))
    b.tube([(x+.03,y,z),(BH-.02,y,z)],.02,'brass',8)
    p=Part('ndl_'+nm,(X-.006,y,z)); p.poly([(X-.006,y-.008,z-r*.2),(X-.006,y+.008,z-r*.2),(X-.006,y+.003,z+r*.74),(X-.006,y-.003,z+r*.74)],(-.004,0,0),'red' if nm!='press' else 'dark'); p.cyl((X,y,z),(X-.014,y,z),.014,'dark',10); parts.append(p)
# water glass
gx,gy=BH-.09,.62
b.cyl((gx,gy,2.52),(gx,gy,2.58),.03,'brass',10); b.cyl((gx,gy,2.92),(gx,gy,2.98),.03,'brass',10); b.tube([(BH,gy,2.55),(gx,gy,2.55)],.02,'brass',8); b.tube([(BH,gy,2.95),(gx,gy,2.95)],.02,'brass',8); b.box((gx+.035,gy,2.75),(.01,.09,.36),'white')
b.tube([(gx-.03,gy-.04,2.58),(gx-.03,gy-.04,2.92)],.006,'brass',5); b.tube([(gx-.03,gy+.04,2.58),(gx-.03,gy+.04,2.92)],.006,'brass',5)
p=Part('wfill',(gx,gy,2.58)); p.cyl((gx,gy,2.58),(gx,gy,2.92),.014,'pane',8); parts.append(p)
# pipes, manifold and valves on the backhead
b.cyl((BH-.12,-.55,3.42),(BH-.12,.55,3.42),.05,'brass',12); b.tube([(BH-.12,0,3.42),(BH-.06,0,3.6),(FX,0,3.62)],.035,'brass',8,.08)
for i,y in enumerate((-.5,-.3,.3,.5)):
    b.cyl((BH-.12,y,3.42),(BH-.12,y,3.30),.02,'brass',8); p=Part('valve%d'%i,(BH-.21,y,3.42)); p.lathe([(-.010,.052),(-.010,.070),(.010,.070),(.010,.052)],(BH-.21,y,3.42),(1,0,0),'red',20); p.cyl((BH-.226,y,3.42),(BH-.196,y,3.42),.018,'brass',10); [p.box((BH-.21,y+math.cos(a)*.036,3.42+math.sin(a)*.036),(.010,.045 if abs(math.cos(a))>.5 else .012,.012 if abs(math.cos(a))>.5 else .045),'red') for a in (0,math.pi/2,math.pi,3*math.pi/2)]; parts.append(p); b.cyl((BH-.12,y,3.42),(BH-.21,y,3.42),.01,'steel',6)
b.tube([(BH-.12,-.5,3.3),(BH-.12,-.72,2.9),(BH-.08,-.75,1.75)],.022,'brass',8,.1); b.tube([(BH-.12,.5,3.3),(BH-.12,.80,2.9),(BH-.08,.82,1.75)],.022,'brass',8,.1); b.tube([(BH-.12,-.3,3.3),(BH-.1,-.45,2.6),(BH-.05,-.55,1.75)],.016,'steel',8,.1)
for sd in(-1,1): # injectors
    b.lathe([(0,.03),(.05,.06),(.2,.06),(.25,.035),(.4,.05),(.45,.03)],(BH-.1,sd*.80,2.1),(0,0,1),'brass',12)
# seats
for sd in(-1,1): b.box((-4.15,sd*1.22,2.14),(.5,.42,.08),'canvas',.03); b.cyl((-4.15,sd*1.22,ZF),(-4.15,sd*1.22,2.1),.05,'iron',10); b.box((-4.42,sd*1.22,2.42),(.06,.4,.45),'canvas',.02)
b.box((-4.93,0,ZF+.02),(.45,1.5,.03),'iron',.005)
b.box((-5.0,0,.95),(.4,.25,.25),'iron',.03)
parts.append(b)
# moving cab controls (driver stands on the right = -Y side)
p=Part('regulator',(BH-.14,0,3.30)); p.cyl((BH-.02,0,3.30),(BH-.16,0,3.30),.035,'steel',12) if False else None
p=Part('regulator',(BH-.13,-.12,2.86)); p.cyl((BH,-.12,2.86),(BH-.15,-.12,2.86),.04,'steel',12); p.box((BH-.14,-.12-.27,2.86),(.022,.56,.045),'steel',.008); p.cyl((BH-.14,-.60,2.86),(BH-.32,-.60,2.86),.022,'red',10); p.lathe([(0,.022),(.02,.03),(.04,0)],(BH-.32,-.60,2.86),(-1,0,0),'brass',10); parts.append(p)
p=Part('reverser',(-3.35,-1.18,1.75)); p.box((-3.35,-1.18,2.15),(.05,.03,.85),'steel',.008); p.cyl((-3.35,-1.18,2.52),(-3.35,-1.18,2.72),.022,'brass',10); p.box((-3.31,-1.18,2.42),(.02,.02,.3),'steel'); parts.append(p)
q=Part('quadrant'); q.poly([(-3.35+.62*math.sin(a),-1.225,1.75+.62*math.cos(a)) for a in[-.75+1.5*i/10 for i in range(11)]]+[(-3.35+.55*math.sin(a),-1.225,1.75+.55*math.cos(a)) for a in[.75-1.5*i/10 for i in range(11)]],(0,.02,0),'brass'); q.box((-3.35,-1.215,1.95),(.06,.02,.7),'iron'); parts.append(q)
p=Part('brake',(-3.05,-.98,2.55)); p.cyl((-3.05,-.98,2.45),(-3.05,-.98,2.57),.05,'brass',12); p.box((-3.17,-.98,2.58),(.30,.03,.03),'brass',.008); p.cyl((-3.31,-.98,2.58),(-3.31,-.98,2.68),.018,'wood',8); parts.append(p)
b2=Part('brkstand'); b2.cyl((-3.05,-.98,ZF),(-3.05,-.98,2.45),.035,'iron',10); b2.lathe([(0,.09),(.08,.09),(.1,.06),(.18,.06)],(-3.05,-.98,2.28),(0,0,1),'brass',14); parts.append(b2)
p=Part('door',(BH-.03,.24,2.12)); p.lathe([(0,0),(0,.235),(-.03,.235),(-.045,.2),(-.045,0)],(BH-.035,0,2.12),(1,0,0),'iron',24); p.box((BH-.07,.2,2.12),(.03,.16,.07),'iron',.01); [p.lathe([(0,.021),(-.002,.021),(-.002,0)],(BH-.0805,math.cos(a)*.115,2.12+math.sin(a)*.115),(1,0,0),'glow',12) for a in [math.pi*(i/3+1/6) for i in range(6)]]; p.lathe([(0,.246),(-.002,.246),(-.002,.236),(0,.236)],(BH-.037,0,2.12),(1,0,0),'glow',28); p.cyl((BH-.08,-.17,2.12),(BH-.2,-.17,2.12),.013,'steel',8); parts.append(p)
p=Part('bell',(1.72,0,BZ+1.34)); p.lathe([(.02,0),(.02,.05),(-.03,.09),(-.12,.115),(-.22,.135),(-.28,.175),(-.29,.18),(-.29,.15),(-.2,.11)],(1.72,0,BZ+1.31),(0,0,1),'brass',22); p.lathe([(-.3,0),(-.28,.025),(-.24,0)],(1.72,0,BZ+1.31),(0,0,1),'iron',8); parts.append(p)
obs=finish(parts,'/root/firebox/models/%s.glb'%KIND,skip=('wfill',))
if 'show' in sys.argv:
    preview('/tmp/l1.png',(9.5,-7.5,3.2),(.6,0,1.9),lens=42); preview('/tmp/l2.png',(-4.75,-.55,3.05),(-2.7,-.05,2.65),lens=17)

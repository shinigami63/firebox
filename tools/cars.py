from kit import *
import sys,random
random.seed(4); O='/root/firebox/models/'
def truck(p,x,passenger=False):
    wb=.88; r=.42
    for dx in(-wb,wb):
        p.cyl((x+dx,-.72,r),(x+dx,.72,r),.07,'iron',10)
        for sd in(-1,1): p.lathe([(-.07,0),(-.07,r+.027),(-.045,r+.027),(-.035,r),(.06,r-.004),(.06,r-.07),(.0,r-.09),(.02,.13),(.08,.1),(.08,0)],(x+dx,sd*.755,r),(0,sd,0),'steel',24)
    for sd in(-1,1):
        y=sd*.98; p.poly([(x-wb-.2,y-.05,.5),(x-wb-.2,y-.05,.34),(x-wb+.2,y-.05,.34),(x-.3,y-.05,.2),(x+.3,y-.05,.2),(x+wb-.2,y-.05,.34),(x+wb+.2,y-.05,.34),(x+wb+.2,y-.05,.5),(x+.4,y-.05,.72),(x-.4,y-.05,.72)],(0,.1,0),'iron')
        for dx in(-wb,wb): p.box((x+dx,sd*1.02,.43),(.26,.16,.26),'black',.03); p.cyl((x+dx,sd*1.08,.43),(x+dx,sd*1.125,.43),.06,'steel',10)
        for k in(-.16,0,.16): p.lathe([(i*.05,.075 if i%2 else .055) for i in range(8)],(x+k,sd*1.035,.26),(0,0,1),'dark',8)
    p.box((x,0,.6),(.36,1.95,.22),'iron',.03)
def frame(p,L,z=1.02):
    p.box((0,0,z),(L,.34,.28),'iron',.02)
    for sd in(-1,1): p.box((0,sd*1.32,z+.03),(L,.1,.22),'iron',.01)
    for i in range(7): p.box((-L/2+.05+i*(L-.1)/6,0,z),(.09,2.6,.16),'iron',.005)
    for sd in(-1,1):
        X=sd*L/2; p.box((X,0,z),(.12,2.75,.3),'iron',.015); p.box((X+sd*.22,0,.92),(.36,.18,.2),'iron',.03); p.box((X+sd*.42,.045,.92),(.15,.24,.28),'iron',.05); p.tube([(X+sd*.1,-.35,.95),(X+sd*.28,-.38,.7),(X+sd*.45,-.3,.5)],.025,'dark',6,.1)
        for y in(-1.2,1.2): p.tube([(X+sd*.07,y-.12,.9),(X+sd*.1,y-.12,.62),(X+sd*.1,y+.12,.62),(X+sd*.07,y+.12,.9)],.014,'steel',5)
    p.lathe([(-.45,0),(-.45,.2),(.45,.2),(.45,0)],(.9,.6,.72),(1,0,0),'black',14); p.tube([(-L/2,.25,.8),(L/2,.25,.8)],.02,'dark',5)
def ladder(p,x,y,z0,z1,nx,ny):
    for z in[z0+i*.36 for i in range(int((z1-z0)/.36)+1)]:
        t=V((ny,nx,0))*.2; c=V((x,y,z)); n=V((nx,ny,0)); p.tube([c+t,c+t+n*.08,c-t+n*.08,c-t],.012,'steel',5)
def tender():
    reset(); p=Part('body'); L=7.0; frame(p,L,1.05); truck(p,-2.15); truck(p,2.15); D=1.24
    p.box((0,0,D),(L+.1,2.9,.07),'black',.01)
    # tank with rounded rear corners
    r=.35; W=1.38; X0,X1=-3.35,3.2; pts=[(X1,-W),(X1,W)]+[(X0+r-r*math.sin(a),W-r+r*math.cos(a)) for a in[pi_*i/6 for i in range(7)]]+[(X0+r-r*math.cos(a),-W+r-r*math.sin(a)) for a in[pi_*i/6 for i in range(7)]]
    p.poly([(x,y,D+.03) for x,y in pts],(0,0,1.42),'paint')
    for z in(D+.12,D+1.36):
        P=[(X0-.01+r-(r)*math.cos(a),-W-.01+r-r*math.sin(a),z) for a in[pi_*i/6 for i in range(6,-1,-1)]]
        ring=[(X1,-W-.012,z)]+[(X0-.012+r-r*math.sin(a),-W-.012+r-r*math.cos(a),z) for a in[pi_*i/6 for i in range(7)]]; ring+= [(x,-y,z) for x,y,z in ring[::-1]]; p.tube(ring,.016,'brass',6)
    for sd in(-1,1):
        p.rivets([(X0+.4+i*.3,sd*(W+.002),z) for i in range(21) for z in(D+.22,D+1.26)],(0,sd,0),'paint',.016); p.box((0.2,sd*(W+.004),D+.74),(3.4,.012,.62),'cream',.003); p.box((.2,sd*(W+.008),D+.74),(3.32,.012,.54),'paint',.003)
        # flared coal boards
        p.poly([(-.9,sd*W,D+1.44),(X1,sd*W,D+1.44),(X1,sd*(W+.14),D+1.95),(-.9,sd*(W+.14),D+1.95)],(0,-sd*.04,0),'paint'); p.tube([(-.9,sd*(W+.13),D+1.95),(X1,sd*(W+.13),D+1.95)],.022,'brass',6)
    p.poly([(-.9,-W,D+1.44),(-.9,W,D+1.44),(-.95,W+.14,D+1.95),(-.95,-W-.14,D+1.95)],(.05,0,0),'paint')
    p.box((X1-.05,0,D+.55),(.1,2.7,1.1),'paint',.01)
    for sd in(-1,1): p.box((X1-.02,sd*1.05,D+1.45),(.16,.6,1.0),'paint',.02); p.tube([(X1+.12,sd*1.42,D+.1),(X1+.12,sd*1.42,D+1.7)],.02,'brass',8)
    p.lathe([(0,.36),(.12,.36),(.14,.32),(.15,0)],(-2.3,0,D+1.45),(0,0,1),'black',20); p.box((-2.3,.4,D+1.55),(.1,.12,.05),'iron')
    p.box((X0+.05,0,D+1.6),(.26,.3,.32),'black',.02); p.lathe([(-.15,0),(-.15,.13),(.1,.17),(.13,.17),(.13,0)],(X0+.05,0,D+1.88),(-1,0,0),'black',16); p.lathe([(.131,.14),(.134,0)],(X0+.05,0,D+1.88),(-1,0,0),'lamp',12)
    ladder(p,X0-.02,-.9,1.4,2.7,-1,0); 
    c=Part('coal',(1.15,0,D+1.3))   # the coal: a rough heap of lumps, lower towards the front where it is dug away
    def lump(q,g,m='slack'):
        R_=M.Rotation(random.uniform(0,6.3),3,'Z')@M.Rotation(random.uniform(0,3),3,'X'); v=[V(q)+R_@V(o)*g*random.uniform(.72,1.28) for o in((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,.85),(0,0,-.85),(.62,.62,.5),(-.62,.6,-.5))]
        c._add(v,[(0,2,6),(0,6,4),(2,4,6),(2,1,4),(1,3,4),(3,0,4),(2,0,5),(1,2,7),(2,5,7),(7,5,1),(3,1,5),(0,3,5)],m)
    X0_,X1_=-.85,X1-.08; top=lambda x,y: (.30+.98*math.sin(pi_*2*(.10+.80*(x-X0_)/(X1_-X0_)))**.55*max(0,1-(abs(y)/(W+.25))**2.6))*.72+.10
    nx,ny=26,18; v=[];f=[]
    for i in range(nx+1):
        for j in range(ny+1): x=X0_+(X1_-X0_)*i/nx; y=-W+.03+(2*W-.06)*j/ny; v.append((x,y,D+1.47+max(.02,top(x,y)+random.uniform(-.075,.075))))
    for i in range(nx):
        for j in range(ny): a=i*(ny+1)+j; f.append((a,a+ny+1,a+ny+2)); f.append((a,a+ny+2,a+1))
    ring=[i*(ny+1) for i in range(nx+1)]+[nx*(ny+1)+j for j in range(1,ny+1)]+[i*(ny+1)+ny for i in range(nx-1,-1,-1)]+[j for j in range(ny-1,0,-1)]; b0=len(v); v+=[(v[q][0],v[q][1],v[q][2]-.55) for q in ring]      # closed at the sides, so no daylight under it
    for q in range(len(ring)): r_=(q+1)%len(ring); f.append((ring[q],b0+q,b0+r_)); f.append((ring[q],b0+r_,ring[r_]))
    c._add(v,f,'slack')
    for k in range(60 if FAR else 430):
        x=random.uniform(X0_+.05,X1_-.05); y=random.uniform(-W+.1,W-.1); lump((x,y,D+1.47+top(x,y)+.02),random.uniform(.045,.125))
    # front: a boarded coal gate, the pile behind it, a shovelling plate and what has rolled out on it
    for k in range(5): p.box((X1-.02,0,D+1.02+k*.105),(.05,1.30,.10),'wood',.008)
    for k in range(4): p.box((X1-.03,0,D+1.50+k*.125),(.05,2*W-.1,.118),'wood',.008)      # boards that keep the heap back
    for y_ in(-.95,-.32,.32,.95): p.box((X1+.005,y_,D+1.72),(.05,.07,.56),'iron',.006)
    p.box((X1+.24,0,D+.60),(.62,1.28,.03),'iron',.004); [p.box((X1+.24,s_*.64,D+.66),(.62,.03,.14),'iron') for s_ in(-1,1)]; p.box((X1-.03,0,D+.80),(.06,1.24,.36),'dark')
    c0=c; c=p      # these stay where they are when the heap sinks
    for k in range(70): u=random.random()**1.4; lump((X1+.02+u*.46,random.uniform(-.56,.56),D+.64+(1-u)*.24*random.random()),random.uniform(.03,.085))
    for k in range(34): lump((X1-.02+random.uniform(0,.08),random.uniform(-.58,.58),D+.70+random.random()*.22),random.uniform(.05,.10))
    c=c0
    done_=finish([p,c],O+'tender.glb',samples=32); return
pi_=math.pi/2
def boxcar():
    reset(); p=Part('body'); L=10.6; H=2.45; z=1.2; frame(p,L); truck(p,-3.6); truck(p,3.6); W=1.42
    p.box((0,0,z),(L,2.84,.08),'wood'); 
    n=44
    for sd in(-1,1):
        for i in range(n):
            x=-L/2+.12+(L-.24)*(i+.5)/n
            if abs(x)<1.0: continue
            p.box((x,sd*W,z+H/2),((L-.24)/n-.012,.05,H),'red',.006)
        p.box((0,sd*(W+.055),z+H/2-.02),(2.2,.05,H-.1),'red',.01)
        for q in(-.95,0,.95): p.box((q,sd*(W+.09),z+H/2),(.1,.03,H-.12),'red',.008)
        for q in(.25,H/2,H-.25): p.box((0,sd*(W+.09),z+q),(2.1,.03,.1),'red',.008)
        p.box((.6,sd*(W+.09),z+H+.02),(3.6,.06,.07),'iron'); p.box((.6,sd*(W+.09),z+.02),(3.6,.06,.06),'iron'); p.box((-1.0,sd*(W+.13),z+1.1),(.06,.05,.3),'iron',.01)
        for q in(-L/2+.08,L/2-.08): p.box((q,sd*W,z+H/2),(.16,.1,H+.05),'red',.01)
        p.box((0,sd*W,z+H),(L,.09,.12),'red',.01)
        for a,b in((-L/2+.1,-1.2),(1.2,L/2-.1)): 
            d=V((b-a,0,H-.2)); p.box(((a+b)/2,sd*(W+.035),z+H/2),(d.length,.02,.09),'iron',.0,M.Rotation(-math.atan2(H-.2,b-a)*(1 if a<0 else -1),4,'Y'))
        ladder(p,sd*(L/2-.45),sd*W,z+.3,z+H,0,sd)
        X=sd*L/2; m=14
        for i in range(m): p.box((X-sd*.03,-W+.05+(2*W-.1)*(i+.5)/m,z+H/2+.1),(.05,(2*W-.1)/m-.012,H+.3),'red',.006)
        p.cyl((X+sd*.12,.6,1.3),(X+sd*.12,.6,z+H+.75),.018,'iron',6); p.lathe([(-.012,.17),(-.012,.2),(.012,.2),(.012,.17)],(X+sd*.12,.6,z+H+.75),(0,0,1),'iron',16); p.box((X+sd*.12,.6,z+H+.75),(.34,.02,.015),'iron')
    rp=[(-W-.08,z+H+.04),(0,z+H+.5),(W+.08,z+H+.04),(W+.08,z+H-.02),(-W-.08,z+H-.02)]; p.poly([(-L/2-.08,y,q) for y,q in rp],(L+.16,0,0),'black')
    for dy in(-.2,0,.2): p.box((0,dy,z+H+.56),(L+.1,.17,.03),'plank',.004)
    p.quad([(1.6,-W-.06,z+1.3),(4.6,-W-.06,z+1.3),(4.6,-W-.06,z+2.0),(1.6,-W-.06,z+2.0)],'sign'); p.quad([(-1.6,W+.06,z+1.3),(-4.6,W+.06,z+1.3),(-4.6,W+.06,z+2.0),(-1.6,W+.06,z+2.0)],'sign')
    finish([p],O+'boxcar.glb',samples=32)
def flatm(): flat(True)
def flat(mach=False):
    reset(); p=Part('body'); L=11.0; frame(p,L); truck(p,-3.8); truck(p,3.8); z=1.2
    for i in range(40): p.box((-L/2+L*(i+.5)/40,0,z),(L/40-.012,2.8,.07),'plank',.005)
    for i in range(5):
        x=-L/2+.7+i*(L-1.4)/4
        for sd in(-1,1): p.box((x,sd*1.38,z+.65),(.1,.1,1.45),'plank',.01); p.box((x,sd*1.43,z-.08),(.18,.05,.22),'iron',.01)
    if not mach:
        ld=Part('load')
        rows=[(6,0),(5,1),(6,2),(4,3)]; 
        for n,k in rows:
            for j in range(n):
                r=random.uniform(.19,.235); y=(j-(n-1)/2)*.455+random.uniform(-.01,.01); zz=z+.06+.23+k*.39; a=random.uniform(-.15,.15); ld.lathe([(0,0),(0,r*.93),(.02,r),(9.6,r*.92),(9.62,r*.86),(9.62,0)],(-4.8+a,y,zz),(1,random.uniform(-.004,.004),0),'wood',12)
                for e in(-4.8+a-.004,-4.8+a+9.624): ld.lathe([(0,0),(0,r*.84)],(e,y,zz),(1,0,0),'cream',12)
        for x in(-2.6,2.6): ld.tube([(x,-1.36,z+.1),(x,-1.36,z+1.25),(x,-.95,z+1.78),(x,.95,z+1.78),(x,1.36,z+1.25),(x,1.36,z+.1)],.02,'iron',6)
        finish([p,ld],O+'flat.glb',samples=32); return
    # machinery: crates, a boiler shell and a tarpaulined press, chained down
    m=Part('load')
    def crate(x,y,sx,sy,sz):
        m.box((x,y,z+.06+sz/2),(sx-.06,sy-.06,sz-.04),'plank',.01)
        for a in(-1,1):
            for b in(-1,1): m.box((x+a*(sx/2-.05),y+b*(sy/2-.05),z+.06+sz/2),(.1,.1,sz),'wood',.008)
            for h in(.06,sz-.06): m.box((x,y+a*(sy/2-.02),z+.06+h),(sx,.05,.1),'wood',.006); m.box((x+a*(sx/2-.02),y,z+.06+h),(.05,sy,.1),'wood',.006)
            d=math.hypot(sx-.2,sz-.2); m.box((x,y+a*(sy/2-.015),z+.06+sz/2),(d,.04,.09),'wood',.004,M.Rotation(-math.atan2(sz-.2,sx-.2),4,'Y'))
    crate(-4.0,0,2.3,2.1,1.5); crate(-4.3,.2,1.3,1.4,.9) if False else None; crate(4.1,-.45,1.7,1.4,1.2); crate(4.3,.75,1.1,.8,.8)
    m.lathe([(-1.5,0),(-1.5,.62),(-1.42,.68),(1.42,.68),(1.5,.62),(1.5,0)],(-.9,0,z+.92),(1,0,0),'iron',28); [m.lathe([(-.03,.69),(-.03,.71),(.03,.71),(.03,.69)],(-.9+q,0,z+.92),(1,0,0),'black',28) for q in(-1.1,0,1.1)]; [m.box((-.9+q,0,z+.17),(.25,1.5,.3),'wood',.02) for q in(-1.0,1.0)]
    m.lathe([(0,.16),(.35,.16),(.37,.22),(.42,.22)],(-.4,0,z+1.58),(0,0,1),'iron',16)
    m.poly([(1.35,-.75,z+.06),(1.35,.75,z+.06),(1.45,.7,z+1.15),(1.5,.35,z+1.55),(1.5,-.3,z+1.6),(1.45,-.7,z+1.1)],(1.35,0,0),'canvas'); [m.tube([(1.6+q,-.82,z+.05),(1.62+q,-.72,z+1.14),(1.6+q,-.3,z+1.63),(1.6+q,.36,z+1.58),(1.6+q,.73,z+1.16),(1.6+q,.8,z+.05)],.018,'cream',6) for q in(0,.75)]
    for x in(-4.6,-3.4,-1.9,.1,3.8): m.tube([(x,-1.36,z+.05),(x,-.75,z+1.3 if abs(x)<2 else z+1.45),(x,.75,z+1.3 if abs(x)<2 else z+1.45),(x,1.36,z+.05)],.014,'dark',5)
    finish([p,m],O+'flatm.glb',samples=32)
def hopper():
    reset(); p=Part('body'); L=9.4; frame(p,L); truck(p,-3.2); truck(p,3.2); W=1.45; zt=3.25
    # sloped steel hopper
    for sd in(-1,1):
        p.poly([(-L/2+.1,sd*W-.03,1.35),(L/2-.1,sd*W-.03,1.35),(L/2-.1,sd*W-.03,zt),(-L/2+.1,sd*W-.03,zt)],(0,.06,0),'black'); p.box((0,sd*(W+.03),zt),(L-.1,.16,.12),'black',.02); p.box((0,sd*(W+.03),1.35),(L-.1,.12,.12),'black',.02)
        for i in range(9): p.box((-L/2+.25+i*(L-.5)/8,sd*(W+.06),(zt+1.35)/2),(.12,.12,zt-1.35),'black',.02); p.rivets([(-L/2+.25+i*(L-.5)/8,sd*(W+.12),1.6+k*.3) for k in range(6)],(0,sd,0),'black',.018)
        X=sd*(L/2-.1); p.poly([(X,-W,zt),(X,W,zt),(X-sd*1.6,W,1.35),(X-sd*1.6,-W,1.35)],(sd*.05,0,0),'black'); p.box((X,0,zt),(.12,2*W+.1,.12),'black',.02)
        for y in(-W+.05,-.5,.5,W-.05): p.box((X,y,2.2),(.1,.1,2.0),'black',.01)
        p.poly([(sd*.2,-1.0,1.4),(sd*2.6,-1.0,1.4),(sd*1.9,-1.0,.62),(sd*.9,-1.0,.62)],(0,2.0,0),'black'); ladder(p,sd*(L/2-.5),sd*(W+.06),1.5,3.2,0,sd)
    p.quad([(-2.0,-W-.045,1.95),(2.0,-W-.045,1.95),(2.0,-W-.045,2.65),(-2.0,-W-.045,2.65)],'white') if False else None
    ld=Part('load'); nx,ny=30,10; v=[];f=[]
    for i in range(nx+1):
        for j in range(ny+1):
            u=i/nx;w=j/ny; h=.55*abs(math.sin(u*math.pi*3))**.5*math.sin(math.pi*(.1+.8*w))+random.uniform(-.04,.05); v.append((-L/2+.2+u*(L-.4),-W+.05+w*(2*W-.1),zt-.35+h))
    for i in range(nx):
        for j in range(ny): a=i*(ny+1)+j; f.append((a,a+ny+1,a+ny+2,a+1))
    ld._add(v,f,'coal')
    for k in range(120): u,w=random.random(),random.random(); s=random.uniform(.06,.16); h=.55*abs(math.sin(u*math.pi*3))**.5*math.sin(math.pi*(.1+.8*w)); ld.box((-L/2+.3+u*(L-.6),-W+.15+w*(2*W-.3),zt-.33+h),(s,s,s*.8),'coal',0,M.Rotation(random.uniform(0,3),4,V((random.random(),random.random(),.3)).normalized()))
    finish([p,ld],O+'hopper.glb',samples=32)
def coach():
    reset(); p=Part('body'); L=16; frame(p,L); truck(p,-5.6); truck(p,5.6); W=1.42; z=1.2; H=2.35; E=L/2-1.0
    p.box((0,0,z),(L,2.8,.1),'wood')
    n=12
    for sd in(-1,1):
        p.box((0,sd*W,z+.5),(2*E,.06,1.0),'paint',.01); p.box((0,sd*W,z+H-.2),(2*E,.06,.42),'paint',.01); p.box((0,sd*(W+.02),z+1.02),(2*E,.08,.05),'brass',.01); p.box((0,sd*(W+.02),z+H-.44),(2*E,.05,.04),'brass'); p.box((0,sd*(W+.02),z+.1),(2*E,.05,.05),'brass')
        for i in range(n+1): p.box((-E+2*E*i/n,sd*W,z+1.47),(.28,.065,.95),'paint',.01)
        for i in range(n):
            x=-E+2*E*(i+.5)/n; w=2*E/n-.26; p.quad([(x-w/2,sd*(W-.01),z+1.0),(x+w/2,sd*(W-.01),z+1.0),(x+w/2,sd*(W-.01),z+1.95),(x-w/2,sd*(W-.01),z+1.95)],'glass'); p.box((x,sd*(W+.0),z+1.52),(w,.03,.03),'wood')
        for i in range(48): p.box((-E+2*E*(i+.5)/48,sd*(W+.033),z+.55),(.012,.012,.8),'black')
        X=sd*E; p.box((X,0,z+H/2),(.08,2*W,H),'paint',.01); p.box((X+sd*.045,0,z+1.02),(.02,.72,2.0),'wood',.01); p.box((X+sd*.06,0,z+1.45),(.02,.5,.75),'glass')
        for y in(-1.3,1.3): p.tube([(sd*(L/2-.05),y,z),(sd*(L/2-.05),y,z+1.0)],.02,'brass',6); p.box((sd*(L/2-.25),y*1.02,.75),(.45,.25,.03),'iron'); p.box((sd*(L/2-.25),y*1.02,.42),(.45,.25,.03),'iron'); p.box((sd*(L/2-.03),y*1.02,.85),(.02,.25,.9),'iron')
        for y0,y1 in((-1.3,-.4),(.4,1.3)): p.tube([(sd*(L/2-.05),y0,z+1.0),(sd*(L/2-.05),y1,z+1.0)],.02,'brass',6); [p.cyl((sd*(L/2-.05),y0+(y1-y0)*k/5,z),(sd*(L/2-.05),y0+(y1-y0)*k/5,z+1.0),.01,'black',5) for k in range(6)]
    # clerestory roof
    P=[(y,z+H+.36*(1-(y/(W+.12))**2)) for y in[-(W+.12)+2*(W+.12)*i/14 for i in range(15)]]; p.poly([(-L/2-.05,y,q) for y,q in P]+[(-L/2-.05,W+.12,z+H-.05),(-L/2-.05,-W-.12,z+H-.05)],(L+.1,0,0),'black')
    p.box((0,0,z+H+.45),(L-2.4,1.3,.32),'paint',.02); p.poly([(-L/2+1.0,y,z+H+.6+.16*(1-(y/.8)**2)) for y in[-.8+1.6*i/8 for i in range(9)]]+[(-L/2+1.0,.8,z+H+.57),(-L/2+1.0,-.8,z+H+.57)],(L-2.0,0,0),'black')
    for sd in(-1,1):
        for i in range(14): x=-6+12*i/13; p.quad([(x-.3,sd*.66,z+H+.36),(x+.3,sd*.66,z+H+.36),(x+.3,sd*.66,z+H+.56),(x-.3,sd*.66,z+H+.56)],'glass')
    for i in range(8):
        x=-6+12*i/7
        for sd in(-1,1): p.box((x,sd*.9,z+.5),(.5,.8,.12),'red',.03); p.box((x-.25,sd*.9,z+.85),(.1,.8,.75),'red',.03)
    finish([p],O+'coach.glb',samples=24)
ONLY=[a for a in sys.argv[1:] if a in globals()]
for f in(tender,boxcar,flat,flatm,hopper,coach):
    if not ONLY or f.__name__ in ONLY: f()
if ONLY: preview('/tmp/c1.png',(7,-9,4.2),(0,0,1.6),lens=30); sys.exit()
if len(sys.argv)>1:
    reset()
    x=0
    for n,L in(('loco',11),('tender',8),('boxcar',11.5),('flat',12),('hopper',10.4),('coach',17)):
        bpy.ops.import_scene.gltf(filepath=O+n+'.glb'); 
        for o in bpy.context.selected_objects:
            if o.parent is None: o.location.x+=x-(0 if n=='loco' else 0)
        nx={'loco':-9.35,'tender':-9.9,'boxcar':-11.8,'flat':-11.2,'hopper':-13.7}.get(n,0); x+=nx
    for m in bpy.data.materials: pass
    preview('/tmp/c1.png',(-8,-13,4.2),(-14,0,1.9),lens=30); preview('/tmp/c2.png',(-34,-15,4),(-44,0,1.9),lens=32)

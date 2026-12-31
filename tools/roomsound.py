# Small sounds of rooms, made from scratch: glasses, a chair, stove and clock, the shop bell, a horse blowing through its nose.
import numpy as np, soundfile as sf
from scipy.signal import butter,sosfilt
SR=44100; R=np.random.default_rng(12); O='/root/firebox/audio/'
bp=lambda x,a,b:sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
import sys; ONLY=sys.argv[1:]      # names of the sounds to write, or nothing for all of them
def out(n,a,g=.8):
    if ONLY and n not in ONLY: return
    a=a/np.abs(a).max()*g; f=min(len(a)//8,400); a[-f:]*=np.linspace(1,0,f); sf.write(O+n+'.ogg',a.astype('f4'),SR); print(n,round(len(a)/SR,2))
def room(a,t=.25,g=.18):
    b=np.zeros(len(a)+int(t*SR)); b[:len(a)]=a
    for k in range(9): d=int(R.uniform(.012,t)*SR); b[d:d+len(a)]+=a*g*np.exp(-d/SR*9)*R.choice([-1,1])
    return b
def ring(fs,T,dec,click=.5):
    t=np.arange(int(T*SR))/SR; a=sum(np.sin(2*np.pi*f*t+R.uniform(0,6))*g*np.exp(-t*dec*(1+i*.35)) for i,(f,g) in enumerate(fs)); return a+bp(R.normal(size=len(t)),1800,9000)*np.exp(-t*420)*click
# two glasses touching, a glass set down on wood, a bottle to the rim of a glass
a=np.zeros(int(.8*SR)); r1=ring([(2380,1),(4120,.55),(6650,.3),(3010,.4)],.7,13); r2=ring([(2690,1),(4710,.5),(7300,.25)],.6,16); a[:len(r1)]+=r1; i=int(.009*SR); a[i:i+len(r2)]+=r2*.8; out('glass0',room(a),.7)
t=np.arange(int(.35*SR))/SR; a=bp(R.normal(size=len(t)),150,900)*np.exp(-t*55)*3+np.sin(2*np.pi*215*t)*np.exp(-t*42)+ring([(3150,.25),(5200,.12)],.35,30,.15); out('glass1',room(a),.7)
a=np.zeros(int(1.5*SR)); r1=ring([(1920,1),(3480,.5),(5900,.3)],.5,18); a[:len(r1)]+=r1*.7
for k in range(26): i=int((.22+k*.036+R.uniform(0,.012))*SR); f=R.uniform(480,760)+k*13; tt=np.arange(int(.05*SR))/SR; a[i:i+len(tt)]+=np.sin(2*np.pi*(f*tt+900*tt**2))*np.exp(-tt*75)*.35
out('glass2',room(a),.65)
# chair legs on boards
t=np.arange(int(.5*SR))/SR; ph=np.cumsum(68+22*np.sin(t*9)+R.normal(0,6,len(t)))/SR; a=bp((np.diff(np.floor(ph),prepend=0)>0).astype(float)*R.uniform(.5,1,len(t)),180,1600)*np.sin(np.pi*t/.5)**.6; out('chair0',room(a),.6)
# stove and wall clock, 24 s, no seam
n=24*SR; a=bp(R.normal(size=n),60,240)*.05*(1+.5*np.sin(np.arange(n)/SR*2*np.pi/6))
for _ in range(210):
    i=R.integers(0,n-4000); m=int(R.uniform(.002,.02)*SR); a[i:i+m]+=bp(R.normal(size=m+200),700,6500)[200:200+m]*np.exp(-np.arange(m)/m*5)*R.uniform(.05,.6)**1.6
for k in range(24*2):
    i=int(k*.5*SR)+300; m=int(.03*SR); tt=np.arange(m)/SR; f=2300 if k%2 else 1850; a[i:i+m]+=(np.sin(2*np.pi*f*tt)*.10+bp(R.normal(size=m),1500,6000)*.12)*np.exp(-tt*230)
out('room_loop',a,.5)
# bell on a spring over the shop door
a=np.zeros(int(1.7*SR))
for k,(s,g) in enumerate(((0,1),(.13,.7),(.27,.8),(.43,.4),(.62,.25))): r=ring([(2093*1.01,1),(2093*2.76,.5),(2093*5.4,.18),(2110,.6)],1.0,5.5,.2); i=int(s*SR); a[i:i+len(r)]+=r[:len(a)-i]*g
out('shopbell',room(a),.7)
# a horse blows
t=np.arange(int(.95*SR))/SR; fl=.5+.5*np.sign(np.sin(2*np.pi*(27-9*t)*t))*np.minimum(1,t*9); a=(bp(R.normal(size=len(t)),220,1300)+.35*bp(R.normal(size=len(t)),1500,4200))*(.25+.75*fl)*np.minimum(1,t*30)*np.exp(-t*3.6); out('snort',room(a),.75)
# ---- the hotel. its own random numbers, so what is above stays as it was
R=np.random.default_rng(31)
# a house door: the latch lifts, dry hinges give a short creak
a=np.zeros(int(1.15*SR))
def knock(T,f,dec,lo,hi,g): t=np.arange(int(T*SR))/SR; return (np.sin(2*np.pi*f*t)*np.exp(-t*dec)+bp(R.normal(size=len(t)),lo,hi)*np.exp(-t*dec*1.7)*1.6)*g
def put(a,b,s): i=int(s*SR); m=min(len(b),len(a)-i); a[i:i+m]+=b[:m]
put(a,knock(.08,1250,95,1500,6500,.55),0); put(a,knock(.10,620,70,700,3800,.5),.055)
t=np.arange(int(.62*SR))/SR; f=118+70*np.sin(np.pi*t/.62)+R.normal(0,1,len(t)).cumsum()*.012; ph=np.cumsum(f)/SR; sl=(np.diff(np.floor(ph),prepend=0)>0).astype(float)*R.uniform(.35,1,len(t)); cr=bp(sl,520,900)*2.2+bp(sl,1300,1900)*1.6+bp(sl,2500,3200)*.7; put(a,cr*np.sin(np.pi*t/.62)**.8*1.1,.16); out('hinge0',room(a),.55)
# and falls shut: wood on wood, the pane rattles, the latch drops
a=np.zeros(int(.7*SR)); put(a,knock(.35,96,24,90,700,1.0),0); put(a,knock(.12,310,45,300,1800,.4),.004); [put(a,knock(.03,2700+300*k,150,2500,8000,.12/(k+1)),.03+.028*k) for k in range(4)]; put(a,knock(.07,1500,110,1500,7000,.40),.085); out('hinge1',room(a,.3,.22),.75)
# the bell on the desk, struck once
a=ring([(2640,1),(2652,.55),(5480,.42),(8900,.20),(1320,.10)],2.0,3.1,.5); a[int(.004*SR):]*=1; out('deskbell',room(a),.7)
# knife and fork on a plate, a cup back on its saucer, a spoon going round
a=np.zeros(int(.9*SR)); [put(a,ring([(3350+R.uniform(-150,150),1),(5120,.5),(7650,.3),(2210,.35)],.28,34,.5)*g,s) for s,g in((0,.8),(.10,.45),(.31,1.0),(.47,.5),(.52,.35))]; t=np.arange(int(.16*SR))/SR; put(a,bp(R.normal(size=len(t)),2600,6800)*np.sin(np.pi*t/.16)*.10,.18); out('cutlery0',room(a),.5)
a=np.zeros(int(.6*SR)); put(a,ring([(2480,1),(4210,.6),(6900,.25)],.35,24,.5),0); put(a,ring([(2560,1),(4350,.5)],.25,38,.3)*.5,.07); put(a,ring([(2430,1),(4100,.4)],.2,48,.3)*.25,.115); out('cutlery1',room(a),.5)
a=np.zeros(int(1.5*SR)); [put(a,ring([(4300+R.uniform(-90,90),1),(6900,.5),(2900,.3)],.16,46,.2)*R.uniform(.35,.9),.02+k*.145+R.uniform(0,.02)) for k in range(8)]; put(a,ring([(3700,1),(6100,.4)],.3,26,.4),1.24); out('cutlery2',room(a),.42)
# a fire of logs, 14 s, no seam: a low breath, a hiss, and the crackle
n=14*SR; m=SR; w=R.normal(size=n+m); a=bp(w,45,170)*.16+bp(w,900,4200)*.012; a=a[:n+m]; a[:m]=a[:m]*np.linspace(0,1,m)+a[n:n+m]*np.linspace(1,0,m); a=a[:n]*(1+.25*np.sin(2*np.pi*3*np.arange(n)/n)+.15*np.sin(2*np.pi*8*np.arange(n)/n))
for _ in range(120):
    i=R.integers(0,n-3000); q=int(R.uniform(.0015,.012)*SR); a[i:i+q]+=bp(R.normal(size=q+200),900,8000)[200:]*np.exp(-np.arange(q)/q*6)*R.uniform(.05,.8)**2.4*1.3
out('fire_loop',a,.55)

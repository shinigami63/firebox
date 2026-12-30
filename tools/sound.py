import numpy as np, subprocess, soundfile as sf
from scipy.signal import butter,sosfiltfilt,find_peaks
SR=44100
def load(n,mono=True):
    r=subprocess.run(['ffmpeg','-v','error','-i',f'raw/{n}.mp3','-f','f32le','-ac','1' if mono else '2','-ar',str(SR),'-'],capture_output=True).stdout
    a=np.frombuffer(r,np.float32).copy(); return a if mono else a.reshape(-1,2)
def filt(a,lo=None,hi=None,o=2):
    if lo: a=sosfiltfilt(butter(o,lo,'high',fs=SR,output='sos'),a,axis=0)
    if hi: a=sosfiltfilt(butter(o,hi,'low',fs=SR,output='sos'),a,axis=0)
    return a
def norm(a,p=.89): return a/np.max(np.abs(a))*p
def rms(a,db): return a*(10**(db/20)/np.sqrt(np.mean(a**2)))
def fade(a,i=.004,o=.05):
    a=a.copy(); i=int(i*SR);o=int(o*SR); w=np.ones(len(a)); w[:i]=np.linspace(0,1,i); w[-o:]=np.linspace(1,0,o)**1.5
    return a*(w if a.ndim==1 else w[:,None])
def loop(a,x=.6):
    n=int(x*SR); t=np.linspace(0,np.pi/2,n); s,c=np.sin(t),np.cos(t)
    if a.ndim==2: s,c=s[:,None],c[:,None]
    b=a[n:].copy(); b[-n:]=a[-n:]*c+a[:n]*s; return b
def soft(a,p=.9): return np.tanh(a/p)*p
def save(n,a): sf.write(f'out/{n}.wav',a.astype(np.float32),SR); print(n,round(len(a)/SR,2),'peak',round(float(np.abs(a).max()),2))
def onsets(a,gap,h=2.2):
    e=np.abs(filt(a,150,5000)); w=int(.012*SR); e=np.convolve(e,np.ones(w)/w,'same'); d=np.maximum(0,np.diff(e[::64],prepend=0)); 
    pk,_=find_peaks(d,distance=int(gap*SR/64),height=np.mean(d)*h*2); return pk*64
# chuffs
picks=[]
for src,(t0,t1) in {'chuffB':(7,29),'chuffD':(0,15.5),'chuffC':(68,82)}.items():
    a=load(src)[int(t0*SR):int(t1*SR)]; o=onsets(a,.22); print(src,len(o),'median gap',np.median(np.diff(o))/SR)
    for i in range(len(o)-1):
        g=(o[i+1]-o[i])/SR
        s=a[max(0,o[i]-int(.02*SR)):o[i+1]-int(.02*SR)]
        if .26<g<1.2:
            k=s[:int(.3*SR)]; tail=s[-int(.05*SR):]
            sc=np.sqrt(np.mean(k**2))/(np.sqrt(np.mean(tail**2))+1e-4); picks.append((sc,src,o[i]/SR+t0,g,s))
for src,n in (('chuffB',5),('chuffD',4),('chuffC',3)):
    best=sorted([p for p in picks if p[1]==src],key=lambda p:-p[0])[:n]
    for i,p in enumerate(best): print('  ',p[1],round(p[2],2),'gap',round(p[3],2),'contrast',round(p[0],2))
c1=load('chuff1'); sel=[]
for src,n in (('chuffB',5),('chuffD',3)):
    sel+=[p[4] for p in sorted([p for p in picks if p[1]==src],key=lambda p:-p[0])[:n]]
for i,s in enumerate(sel):
    s=s[:int(.62*SR)]; s=filt(s,45,None); L=len(s)
    t=np.arange(L)/SR
    # layer the clean studio-close chuff body underneath the real exhaust for weight
    b=np.zeros(L); m=min(L,len(c1)); b[:m]=c1[:m]
    thump=np.sin(2*np.pi*(62-22*t/.2)*t)*np.exp(-t/.07)*.35
    y=rms(s,-17)+rms(b+1e-9,-21)+thump*.5
    save(f'chuff{i}',norm(soft(fade(y,.004,.18)),.9))
# whistle
w=filt(load('whistleA'),180,9000); w=w/np.abs(w).max()
e=np.convolve(np.abs(w),np.ones(2000)/2000,'same'); print('whistle env',[round(float(e[int(k*SR)]),2) for k in np.arange(0,3.2,.2)])
save('whistle_start',norm(fade(w[int(.05*SR):int(1.0*SR)],.01,.02),.8)); save('whistle_loop',norm(loop(w[int(.9*SR):int(2.3*SR)],.35),.8)); save('whistle_end',norm(fade(w[int(2.2*SR):],.01,.5),.6))
save('whistle_full',norm(w,.85))
# steam
sv=filt(load('safety',False),120); save('safety_loop',rms(loop(sv[int(1.7*SR):int(5.3*SR)]),-17))
h=filt(load('hissA',False),200); save('hiss_loop',rms(loop(h[int(9.5*SR):int(13.5*SR)]),-19)); save('hiss_short',norm(fade(h[int(6.6*SR):int(9*SR)],.05,1.2),.6))
bo=load('boiler',False); save('boiler_loop',rms(loop(filt(bo[int(1*SR):int(14*SR)],40),1.5),-20))
# rolling and clacks
r=load('roll',False); save('roll_loop',rms(loop(filt(r[int(26*SR):int(35*SR)],35),1.2),-19))
rm=load('roll'); o=onsets(rm[int(13*SR):int(26*SR)],.12); cl=[]
for q in o:
    s=rm[int(13*SR)+q-400:int(13*SR)+q+int(.16*SR)]; cl.append((np.abs(s[:4000]).max()/(np.sqrt(np.mean(s[-2000:]**2))+1e-4),s))
for i,(q,s) in enumerate(sorted(cl,key=lambda z:-z[0])[:4]):
    s=filt(s,70); t=np.arange(len(s))/SR
    y=rms(s*np.exp(-t/.06),-20)+.35*np.sin(2*np.pi*88*t)*np.exp(-t/.035); save(f'clack{i}',norm(fade(y,.002,.05),.8))
# brake squeal: resonant metal on metal built from filtered recorded rumble
n=int(5*SR); rng=np.random.default_rng(3); t=np.arange(n)/SR; y=np.zeros(n)
for f,g in ((2150,1),(2710,.6),(3380,.45),(4320,.3),(1180,.25)):
    mod=1+.004*np.interp(t,np.linspace(0,5,60),rng.normal(0,1,60)); amp=np.interp(t,np.linspace(0,5,90),np.clip(rng.normal(.6,.3,90),.05,1))
    nb=filt(rng.normal(0,1,n),None,40); nb/=np.abs(nb).max()
    y+=g*amp*np.sin(2*np.pi*np.cumsum(f*mod)/SR+2.2*nb)
rub=filt(np.resize(rm[int(26*SR):int(31*SR)],n),300,3500); y=rms(y,-24)+rms(rub,-22); save('brake_loop',loop(y,.5))
# shovel / firebox
fu=load('furnace'); o=onsets(fu,1.0,3); print('furnace onsets',[round(x/SR,2) for x in o])
sh=load('shovel'); o=onsets(sh,.8,3); print('shovel onsets',[round(x/SR,2) for x in o])
# ambience stereo loops
save('birds_loop',rms(loop(filt(load('birds',False)[60*SR:92*SR],180),2.5),-27)); save('river_loop',rms(loop(load('river',False)[4*SR:20*SR],2),-22))
save('wind_loop',rms(loop(filt(load('wind',False)[30*SR:54*SR],50),3),-23)); save('crickets_loop',rms(loop(filt(load('crickets',False)[40*SR:60*SR],300),2),-29))
ca=load('cash'); o=onsets(ca,.8,3); print('cash onsets',[round(x/SR,2) for x in o])
# bell (partials of a bronze locomotive bell)
t=np.arange(int(2.2*SR))/SR; b=sum(g*np.sin(2*np.pi*620*r*t+p)*np.exp(-t/d) for r,g,d,p in ((.5,.3,1.6,0),(1,.8,1.1,1),(1.19,.5,.9,2),(1.5,.35,.7,.4),(2,.6,.6,.2),(2.52,.3,.4,1),(3.01,.25,.3,2),(4.17,.2,.18,.7),(5.4,.15,.1,.1)))
b+=.25*rng.normal(0,1,len(t))*np.exp(-t/.004); save('bell',norm(fade(b,.001,.4),.7))
save('shovel0',norm(fade(filt(sh[int(.95*SR):int(1.75*SR)],90),.01,.15),.8)); save('shovel1',norm(fade(filt(sh[int(5.8*SR):int(6.75*SR)],90),.01,.15),.8)); save('shovel2',norm(fade(filt(sh[int(12.38*SR):int(13.15*SR)],90),.01,.15),.8))
save('door',norm(fade(filt(fu[int(1.05*SR):int(1.95*SR)],70),.005,.3),.8)); save('coin',norm(fade(filt(ca[int(1.5*SR):int(3.6*SR)],150),.005,.4),.7))

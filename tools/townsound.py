# Town sounds made from scratch: a honky-tonk piano tune, murmur of voices, anvil, saw, rooster, church bell.
import numpy as np, soundfile as sf, subprocess, json, io, random
SR=44100; R=np.random.default_rng(7); O='/root/firebox/audio/'
def out(n,a,q=4):
    a=a/np.abs(a).max()*.8; sf.write('/tmp/snd/%s.wav'%n,a.astype('f4'),SR); subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/snd/%s.wav'%n,'-c:a','libvorbis','-q:a',str(q),O+n+'.ogg'],check=True); print(n,round(len(a)/SR,1))
def note(m,d,v):
    f=440*2**((m-69)/12); t=np.arange(int(SR*min(d+.9,2.4)))/SR; a=np.zeros(len(t))
    for det in(-.0035,.0038):
        for k in range(1,9):
            fk=f*k*(1+det)*np.sqrt(1+.00035*k*k)
            if fk>9000: break
            a+=np.sin(2*np.pi*fk*t+R.uniform(0,6))*(1/k**1.25)*np.exp(-t*(1.6+k*.75+f/500))
    a+=R.normal(0,1,len(t))*np.exp(-t*90)*.10; rel=np.ones(len(t)); i=int(SR*d); 
    if i<len(t): rel[i:]=np.exp(-np.arange(len(t)-i)/SR*14)
    return a*rel*v
def piano():
    bpm=176; b=60/bpm; bars=[('C',[60,64,67]),('C',[60,64,67]),('A7',[57,61,64,67]),('A7',[57,61,64,67]),('D7',[62,66,69,72]),('G7',[55,59,62,65]),('C',[60,64,67]),('G7',[55,59,62,65]),('C',[60,64,67]),('C7',[60,64,67,70]),('F',[65,69,72]),('Fm',[65,68,72]),('C',[60,64,67]),('A7',[57,61,64,67]),('D7',[62,66,69,72]),('C',[60,64,67])]
    L=np.zeros(int(SR*b*4*32)+SR*3); rnd=random.Random(12); pats=[[0,.5,1.5,2,2.5,3.5],[0,.5,1,1.5,2.5,3],[.5,1,1.5,2.5,3,3.5],[0,1,1.5,2,3],[0,.5,1.5,2,3]]; last=76; mot=[]
    def put(t,a): i=max(0,int(t*SR)); L[i:i+len(a)]+=a[:max(0,len(L)-i)]
    for bar in range(32):
        ch=bars[bar%16][1]; root=ch[0]-24 if ch[0]-24>=33 else ch[0]-12; t0=bar*4*b
        for q in(0,2): put(t0+q*b,note(root if q==0 else root+7-(12 if root>44 else 0),b*.8,.55)); put(t0+q*b,note((root if q==0 else root+7-(12 if root>44 else 0))+12,b*.7,.25))
        for q in(1,3): [put(t0+q*b,note(m,b*.35,.26)) for m in ch[:3]]
        p=pats[(bar//2)%len(pats)] if bar%4!=3 else [0,1,2]
        if bar%8<4 or not mot: ks=[]
        for j,x in enumerate(p):
            sc=[m+12*o for m in ch for o in(0,1,2)]+[last+1,last-1] if j%2 else [m+12*o for m in ch for o in(1,2)]
            c=[m for m in sc if 69<=m<=90]; m=min(c,key=lambda m:abs(m-last-rnd.choice([-5,-3,-2,2,3,4,5]))); last=m; v=.62 if x in(0,2) else .5; put(t0+x*b+rnd.uniform(-.006,.008),note(m,b*.45,v))
            if rnd.random()<.35: put(t0+x*b,note(m-12 if rnd.random()<.6 else m-4,b*.4,.28))
    n=int(SR*b*4*32); tail=L[n:].copy(); L=L[:n]; L[:len(tail)]+=tail; d=int(.031*SR); L+=np.roll(L,d)*.18+np.roll(L,int(.047*SR))*.12; out('piano_loop',L,3)
def murmur():
    n=SR*24; A=np.zeros(n+SR*8); vs=['am_michael','am_fenrir','am_puck','bm_lewis','bf_emma','af_kore','am_onyx','bm_daniel']
    for v in vs:
        ix=json.load(open('/root/firebox/voice/pk_%s.json'%v)); b=open('/root/firebox/voice/pk_%s.bin'%v,'rb').read(); ks=list(ix)
        for lay in range(3):
            t=R.uniform(0,3)
            while t<24:
                k=ks[R.integers(len(ks))]; r=subprocess.run(['ffmpeg','-v','error','-i','-','-f','f32le','-ac','1','-ar',str(SR),'-'],input=b[ix[k][0]:ix[k][0]+ix[k][1]],capture_output=True).stdout; a=np.frombuffer(r,'f4')
                i=int(t*SR); m=min(len(a),len(A)-i); A[i:i+m]+=a[:m]*R.uniform(.25,1); t+=len(a)/SR+R.uniform(.2,4)
    from scipy.signal import butter,sosfilt
    A=sosfilt(butter(2,[180,1700],'band',fs=SR,output='sos'),A); w=np.zeros(len(A)); 
    for d,g in((.021,.5),(.037,.4),(.061,.3),(.09,.22)): w+=np.roll(A,int(d*SR))*g
    A=A*.5+w; x=SR*2; B=A[:n].copy(); e=A[n:n+x]*np.linspace(1,0,x); B[:x]=B[:x]*np.linspace(0,1,x)+e; out('murmur_loop',B,2)
def small():
    t=np.arange(int(SR*1.6))/SR; a=sum(np.sin(2*np.pi*f*t)*g*np.exp(-t*d) for f,g,d in((2150,.9,4),(3420,.6,6),(5300,.5,9),(7100,.3,13),(1180,.35,7)))+R.normal(0,1,len(t))*np.exp(-t*160)*.6; out('anvil',a)
    t=np.arange(int(SR*5.5))/SR; f=392; a=sum(np.sin(2*np.pi*f*r*t+R.uniform(0,6))*g*np.exp(-t*d) for r,g,d in((.5,.6,.45),(1,.9,.7),(1.19,.55,.9),(1.5,.4,1.2),(2,.6,1.4),(2.52,.25,2),(3.01,.2,2.6),(4.1,.12,4))); a*=np.minimum(1,t*400); out('church_bell',a)
    def cry(dur,f0,f1,f2,g):
        t=np.arange(int(SR*dur))/SR; u=t/dur; f=np.where(u<.25,f0+(f1-f0)*u*4,np.where(u<.7,f1,f1+(f2-f1)*(u-.7)/.3)); ph=2*np.pi*np.cumsum(f*(1+.012*np.sin(2*np.pi*27*t)))/SR; a=sum(np.sin(k*ph)*(1/k**.8)*(1.6 if 900<f1*k<2600 else .8) for k in range(1,10)); return a*np.sin(np.pi*np.clip(u,0,1))**.45*g
    a=np.concatenate([cry(.16,480,620,560,.7),np.zeros(int(.05*SR)),cry(.20,560,760,680,.8),np.zeros(int(.04*SR)),cry(.26,620,900,820,1),np.zeros(int(.02*SR)),cry(1.05,760,930,430,1)]); w=np.zeros(len(a)+SR); w[:len(a)]=a
    for d,g in((.09,.25),(.21,.16),(.37,.1)): w[int(d*SR):int(d*SR)+len(a)]+=a*g
    out('rooster',w)
    a=np.zeros(int(SR*1.15)); 
    for j,(s,d,g) in enumerate(((0,.42,1),(.52,.40,.8))):
        m=int(d*SR); n=R.normal(0,1,m); tt=np.arange(m)/SR; teeth=(np.sin(2*np.pi*(120 if j==0 else 105)*tt)>0)*.8+.3; from scipy.signal import butter,sosfilt; n=sosfilt(butter(2,[700,5200],'band',fs=SR,output='sos'),n)*teeth*np.sin(np.pi*tt/d)**.5*g; i=int(s*SR); a[i:i+m]+=n
    out('saw',a)
piano(); murmur(); small()

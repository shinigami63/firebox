# The saloon piano: old tunes everybody knew (all long out of copyright: Stephen Foster, folk songs) and two rags of our own, arranged here and played on a sampled piano (FluidR3 GM, MIT licence).
import struct,subprocess,random,sys,numpy as np,soundfile as sf
O='/root/firebox/audio/'; SF='/usr/share/sounds/sf2/FluidR3_GM.sf2'; N={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def P(s):       # C5 F#4 Bb3
    k=N[s[0]]; i=1
    if s[1] in '#b': k+=1 if s[1]=='#' else -1; i=2
    return k+12*(int(s[i:])+1)
def mel(t):     # "C5:1 D5:.5 -:1"
    o=[]; x=0
    for q in t.split():
        if q=='|': continue
        n,d=q.split(':'); d=float(d)
        if n!='-': o.append((x,P(n),d))
        x+=d
    return o,x
def ch(c):
    r=N[c[0]]; q=c[1:]
    if q[:1]=='#': r+=1; q=q[1:]
    return r,{'':[0,4,7],'7':[0,4,7,10],'m':[0,3,7]}[q]
class Song:
    def __init__(s,bpm,seed=1): s.ev=[]; s.b=60/bpm; s.r=random.Random(seed)
    def n(s,t,p,d,v): t+=s.r.gauss(0,.006)+.012; s.ev.append((max(0,t),p,max(.05,d),int(max(12,min(120,v+s.r.gauss(0,4))))))
    def tune(s,m,t0,v=84,dress=0,octave=False,swing=0,legato=.95):
        for x,p,d in m:
            X=x+(swing if abs(x%1-.5)<.01 else 0); t=t0+X*s.b; s.n(t,p,d*s.b*legato,v+(6 if x%2==0 else 0))
            if octave: s.n(t,p-12,d*s.b*.9,v-22)
            if dress and s.r.random()<dress and d>=1: g=s.r.choice([-1,1,2]); s.n(t-.07,p+(-1 if g<0 else 2),.06,v-24)
            if dress and d>=2: [s.n(t+(d-1+k*.5)*s.b,p-[3,5][k]-12*(k%2==0)+12*(k%2==0),s.b*.4,v-26) for k in range(2)]
    def stride(s,cs,t0,v=62):
        for i,c in enumerate(cs):
            r,q=ch(c); lo=36+r-(12 if r>7 else 0); lo+=12 if lo<33 else 0
            for k in range(4):
                t=t0+(i*4+k)*s.b
                if k%2==0: p=lo if k==0 else lo+7-(12 if lo>40 else 0); s.n(t,p,s.b*.8,v+6); s.n(t,p+12,s.b*.7,v-14)
                else: [s.n(t,48+(r+z)%12+(12 if (r+z)%12<5 else 0),s.b*.35,v-8) for z in q[:3]]
    def waltz(s,cs,t0,v=54):
        for i,c in enumerate(cs):
            r,q=ch(c); lo=36+r-(12 if r>7 else 0); s.n(t0+i*3*s.b,lo,s.b*2.6,v+4)
            for k in(1,2): [s.n(t0+(i*3+k)*s.b,48+(r+z)%12+(12 if (r+z)%12<4 else 0),s.b*.7,v-10) for z in q[:3]]
    def arp(s,cs,t0,v=50):
        for i,c in enumerate(cs):
            r,q=ch(c); lo=36+r-(12 if r>7 else 0); seq=[lo,lo+12+q[1]-0,lo+12+q[2],lo+24,lo+12+q[2],lo+12+q[1],lo+12+q[2],lo+12+q[1]]
            for k,p in enumerate(seq): s.n(t0+(i*4+k*.5)*s.b,p,s.b*(1.8 if k==0 else .6),v+(8 if k==0 else -6))
    def save(s,name,prog,gain=.9,q=3,tail=2.5):
        T=480; tr=[]; tick=lambda t:int(t*2*T)     # 120 bpm file, times are in seconds
        for t,p,d,v in s.ev: tr.append((tick(t),1,p,v)); tr.append((tick(t+d),0,p,0))
        tr.sort(); b=bytearray(b'\x00\xff\x51\x03'+(500000).to_bytes(3,'big')+bytes([0,0xC0,prog])); last=0
        def vl(n):
            o=[n&127]; n>>=7
            while n: o.append(128|n&127); n>>=7
            return bytes(reversed(o))
        for t,on,p,v in tr: b+=vl(t-last)+bytes([0x90 if on else 0x80,p,v]); last=t
        b+=b'\x00\xff\x2f\x00'; open('/tmp/mus/%s.mid'%name,'wb').write(b'MThd'+struct.pack('>IHHH',6,0,1,T)+b'MTrk'+struct.pack('>I',len(b))+bytes(b))
        subprocess.run(['fluidsynth','-ni','-g','.7','-r','44100','-R','0','-C','0','-F','/tmp/mus/%s.wav'%name,SF,'/tmp/mus/%s.mid'%name],check=True,capture_output=True)
        a,r=sf.read('/tmp/mus/%s.wav'%name); a=a.mean(1); end=int((max(t+d for t,p,d,v in s.ev)+tail)*r); a=a[:end]
        for d_,g in((.019,.16),(.031,.13),(.053,.09),(.083,.06),(.127,.04)): a[int(d_*r):]+=a[:-int(d_*r)]*g      # the room
        a[-int(.6*r):]*=np.linspace(1,0,int(.6*r)); a=a/np.abs(a).max()*.8*gain; sf.write('/tmp/mus/%s.wav'%name,a.astype('f4'),r); subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/mus/%s.wav'%name,'-c:a','libvorbis','-q:a',str(q),O+name+'.ogg'],check=True); print(name,round(len(a)/r,1),'s')
def susanna():
    A='E5:1 G5:1 G5:1.5 A5:.5 | G5:1 E5:1 C5:1.5 D5:.5 | E5:1 E5:1 D5:1 C5:1 | D5:3 C5:.5 D5:.5 | E5:1 G5:1 G5:1.5 A5:.5 | G5:1 E5:1 C5:1.5 D5:.5 | E5:1 E5:1 D5:1 D5:1 | C5:3 '
    B='F5:2 F5:2 | A5:1 A5:2 A5:1 | G5:1 G5:1 E5:1 C5:1 | D5:3 C5:.5 D5:.5 | E5:1 G5:1 G5:1.5 A5:.5 | G5:1 E5:1 C5:1.5 D5:.5 | E5:1 E5:1 D5:1 D5:1 | C5:4'
    s=Song(208,3); ca=['C','C','C','G7','C','C','G7','C']; cb=['F','F','C','G7','C','C','G7','C']; t=1*s.b*4
    [s.n(k*s.b*2,p,s.b*1.6,72) for k,p in((0,55),(0,59),(0,65),(1,55),(1,59),(1,67))]
    for rep in range(3):
        for part,c in((A+'C5:.5 D5:.5',ca),(A+'-:1',ca),(B,cb)): m,_=mel(part); s.tune(m,t,86,.35 if rep else .15,octave=rep==1,swing=.10); s.stride(c,t); t+=32*s.b
    [s.n(t,p,s.b*3,84) for p in(36,48,55,60,64,72)]; s.save('tune_susanna',3)
def camptown():
    A='G5:1 G5:1 E5:1 G5:1 | A5:1 G5:1 E5:2 | E5:1 D5:3 | E5:1 D5:3 | G5:1 G5:1 E5:1 G5:1 | A5:1 G5:1 E5:2 | D5:1.5 E5:.5 D5:2 | C5:4'
    B='C5:1.5 C5:.5 E5:1 G5:1 | C6:4 | A5:1.5 A5:.5 C6:1 A5:1 | G5:4 | G5:1 G5:1 E5:1 G5:1 | A5:1 G5:1 E5:2 | D5:1.5 E5:.5 D5:2 | C5:4'
    s=Song(216,5); ca=['C','C','G7','G7','C','C','G7','C']; cb=['C','C','F','C','C','C','G7','C']; t=s.b*4; [s.n(k*s.b,p,s.b*.6,76) for k,p in enumerate((67,69,71,67))]
    for rep in range(3):
        for part,c in((A,ca),(A,ca),(B,cb)): m,_=mel(part); s.tune(m,t,86,.4 if rep else .1,octave=rep==2,swing=.08); s.stride(c,t); t+=32*s.b
    [s.n(t,p,s.b*3,84) for p in(36,48,55,60,64,72)]; s.save('tune_camptown',3)
def valley():
    M='B4:1 B4:.5 A4:.5 G4:1 A4:.5 G4:.5 | E4:1 G4:2 D4:.5 G4:.5 | B4:1 G4:.5 B4:.5 D5:1 C5:.5 B4:.5 | A4:3 D5:.5 C5:.5 | B4:1 B4:.5 A4:.5 G4:1 A4:.5 B4:.5 | D5:1 C5:2 E4:.5 E4:.5 | D4:1 F#4:.5 G4:.5 A4:1 B4:.5 A4:.5 | G4:3 D4:.5 G4:.5'
    s=Song(84,7); c=['G','G','G','D7','G','C','D7','G']; t=s.b*4; s.arp(['G'],0,46); s.n(3*s.b,62,s.b*.45,62); s.n(3.5*s.b,67,s.b*.45,64)
    for rep in range(3): m,_=mel(M if rep<2 else M.replace(' D4:.5 G4:.5','') if False else M); m=[(x,p+12 if rep==1 else p,d) for x,p,d in m]; m=m if rep<2 else m[:-2]; s.tune(m,t,70 if rep!=1 else 64,.12); s.arp(c,t); t+=32*s.b
    [s.n(t+k*.09,p,s.b*4,56) for k,p in enumerate((43,50,55,59,62,67,74))]; s.save('tune_valley',0,.8)
def rangeh():
    V='D4:1 G4:1 A4:1 | B4:2 G4:.5 F#4:.5 | E4:1 C5:1 C5:1 | C5:2 B4:.5 C5:.5 | D5:1 G4:1 G4:1 | G4:1 F#4:1 G4:1 | A4:3 | -:2 D4:1 | D4:1 G4:1 A4:1 | B4:2 G4:.5 F#4:.5 | E4:1 C5:1 C5:1 | C5:2 C5:.5 C5:.5 | B4:1 A4:1 G4:1 | F#4:1 G4:1 A4:1 | G4:3 | -:3'
    C='D5:3 | C5:1.5 B4:.5 A4:1 | B4:3 | -:2 D4:.5 D4:.5 | G4:1 G4:1 G4:1 | G4:1 F#4:1 G4:1 | A4:3 | -:2 D4:1 | D4:1 G4:1 A4:1 | B4:2 G4:.5 F#4:.5 | E4:1 C5:1 C5:1 | C5:2 C5:.5 C5:.5 | B4:1 A4:1 G4:1 | F#4:1 G4:1 A4:1 | G4:3 | -:3'
    cv=['G','G','C','C','G','A7','D7','D7','G','G','C','Cm','G','D7','G','G']; cc=['G','D7','G','G','G','A7','D7','D7','G','G','C','Cm','G','D7','G','G']; s=Song(126,9); t=s.b*6; s.waltz(['G','D7'],0,46); s.n(5*s.b,62,s.b*.9,62)
    for part,c in((V,cv),(C,cc),(V,cv),(C,cc)): m,_=mel(part); s.tune(m,t,70,.10); s.waltz(c,t); t+=48*s.b
    [s.n(t+k*.08,p,s.b*4,54) for k,p in enumerate((43,50,55,59,62,67))]; s.save('tune_range',1,.8)
def rag(name,seed,bpm,key,prog):
    s=Song(bpm,seed); rnd=random.Random(seed*7+1); form=['C','A7','D7','G7','C','A7','D7','G7','C','C7','F','Fm' if False else 'F','C','A7','D7','C']; form2=['F','F','C','C','G7','G7','C','C7','F','F','C','A7','D7','G7','C','C']
    pats=[[(.5,.5),(1,.5),(1.5,1),(2.5,.5),(3,1)],[(0,.5),(.5,1),(1.5,.5),(2,.5),(2.5,1),(3.5,.5)],[(0,.5),(.5,.5),(1,1),(2,.5),(2.5,.5),(3,1)],[(.5,.5),(1,1),(2,.5),(2.5,1),(3.5,.5)]]; t=0
    def strain(fm,hi):
        out=[]; last=76+hi; cell=[pats[rnd.randrange(4)] for _ in range(2)]
        for i,c in enumerate(fm):
            r,q=ch(c); tones=[p for p in range(67+hi//2,89+hi//2) if (p-r)%12 in q]; pt=cell[i%2] if i%4!=3 else [(0,.5),(.5,.5),(1,2)]; dirn=rnd.choice((-1,1))
            for j,(x,d) in enumerate(pt):
                c_=[p for p in tones if 0<abs(p-last)<=7] or tones; p=min(c_,key=lambda p:abs(p-last-dirn*3)+rnd.random()*2.5)
                if j%2 and rnd.random()<.35: p=last+dirn
                out.append((i*4+x,p,d)); last=p; dirn=-dirn if last>86 or last<69 or rnd.random()<.25 else dirn
        return out
    a=strain(form,0); b=strain(form2,2); 
    for m,c,o in((a,form,0),(a,form,1),(b,form2,0),(b,form2,1),(a,form,1)): s.tune([(x,p+key,d) for x,p,d in m],t,84,0,octave=bool(o),legato=.85); s.stride(c,t) if key==0 else s.stride(c,t); t+=64*s.b
    [s.n(t,p,s.b*2,88) for p in(36,48,60,64,67,72)]; s.save(name,prog)
if __name__=='__main__': susanna(); camptown(); valley(); rangeh(); rag('tune_rag1',11,184,0,3); rag('tune_rag2',23,200,0,3)

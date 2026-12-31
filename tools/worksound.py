# Sounds of work, made from scratch: the mill turning over, the blade in the log. Both run in a ring without a seam.
import numpy as np, soundfile as sf, os
SR=44100; R=np.random.default_rng(21); O=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/audio/'
def noise(n,a,b):        # band of noise that joins up with its own beginning
    f=np.fft.rfftfreq(n,1/SR); g=np.exp(-np.maximum(0,(a-f)/(a*.35))**2)*np.exp(-np.maximum(0,(f-b)/(b*.35))**2); x=np.fft.irfft(np.fft.rfft(R.normal(size=n))*g,n); return x/x.std()
def out(n,a,g): a=a/np.abs(a).max()*g; sf.write(O+n+'.ogg',a.astype('f4'),SR); print(n,round(len(a)/SR,2))
n=SR*8; t=np.arange(n)/SR
# the mill turning: engine puffing twice a turn, belt slapping, the blade humming in the air
a=noise(n,60,170)*.10+noise(n,900,2600)*.035*(1+.5*np.sin(2*np.pi*4.25*t))
for k in range(12): a+=np.sin(2*np.pi*96*(k+1)*t+R.uniform(0,6))*.05/(k+1)**1.2*(1+.25*np.sin(2*np.pi*1.5*t+k))
for k in range(24):
    i=int(k*n/24); m=int(.24*SR); e=np.arange(m)/SR; p=noise(m,110,900)*np.exp(-e*17)*np.minimum(1,e*160)*(.55 if k%2 else .42); a[np.arange(i,i+m)%n]+=p
for k in range(16):
    i=int((k+.3)*n/16); m=int(.05*SR); e=np.arange(m)/SR; a[np.arange(i,i+m)%n]+=noise(m,500,3000)*np.exp(-e*95)*.16
out('mill_loop',a,.6)
# the blade in the wood: teeth at a steady rate, singing steel, a voice that sinks when the grain is hard
w=1+.012*np.sin(2*np.pi*.25*t)+.007*np.sin(2*np.pi*.875*t+1); ph=2*np.pi*np.cumsum(w)/SR; ph*=round(ph[-1]/(2*np.pi))/(ph[-1]/(2*np.pi))
b=np.zeros(n)
for k in range(1,14): b+=np.sin(round(312)*k*ph+R.uniform(0,6))*(1/k**.75)*(1.5 if 3<=k<=6 else .8)
b*=.20*(1+.22*noise(n,3,14)); b+=noise(n,1200,6500)*(.42+.30*np.sign(np.sin(312*ph))*.6)+noise(n,250,800)*.22; b+=np.sin(2*np.pi*2470*t+3*np.sin(2*np.pi*.5*t))*.10*(1+noise(n,2,8)*.3)
out('sawcut_loop',b*(1+.10*np.sin(2*np.pi*.375*t)),.6)

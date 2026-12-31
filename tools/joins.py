# After country.py: make the lines run into the home valley without a kink, and ease any bend tighter than 350 m.
import numpy as np, json
W='/root/firebox/world/'; rd=lambda n:np.fromfile(W+n+'.bin',dtype='f4').reshape(-1,3).astype(float)
def curv(P):
    k=10; a=P[k:-k]-P[:-2*k]; b=P[2*k:]-P[k:-k]; c=np.zeros(len(P)); c[k:-k]=np.abs(np.arctan2(a[:,0]*b[:,2]-a[:,2]*b[:,0],a[:,0]*b[:,0]+a[:,2]*b[:,2]))/20; return c
def resample(P):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[:,[0,2]],axis=0),axis=1))]; n=int(round(d[-1]/2)); u=np.linspace(0,d[-1],n+1); return np.stack([np.interp(u,d,P[:,i]) for i in range(3)],1),d
def gs(P,sig):
    r=int(sig*3); g=np.exp(-.5*(np.arange(-r,r+1)/sig)**2); g/=g.sum(); a=2*P[0]-P[r:0:-1]; b=2*P[-1]-P[-2:-r-2:-1]; Q=np.vstack([a,P,b]); return np.stack([np.convolve(Q[:,i],g,'valid') for i in range(3)],1)
def ease(P,lim,fix):
    for r in range(300):
        c=curv(P); i=int(c[fix[0]:fix[1]].argmax())+fix[0]
        if c[i]<lim: break
        a=max(0,i-420); b=min(len(P),i+421); w=np.exp(-.5*((np.arange(a,b)-i)/110.)**2); e=np.minimum(np.arange(a,b)-0,len(P)-1-np.arange(a,b)); w*=np.clip((e-4)/30.,0,1)
        P[a:b]=P[a:b]+(gs(P[a:b],22)-P[a:b])*w[:,None]
    return P
def hermite(A,ta,B,tb,n):
    L=np.linalg.norm(B-A); t=np.linspace(0,1,n)[:,None]; return (2*t**3-3*t**2+1)*A+(t**3-2*t**2+t)*L*ta+(-2*t**3+3*t**2)*B+(t**3-t**2)*L*tb
u=lambda v:v/np.linalg.norm(v)
H=rd('track'); S,N,E=rd('line_south'),rd('line_north'),rd('line_east'); J=json.load(open(W+'land.json')); X=[0,2]
k=230; S[-k:,X]=hermite(S[-k,X],u(S[-k+3,X]-S[-k-3,X]),H[0,X]-u(H[4,X]-H[0,X])*2,u(H[4,X]-H[0,X]),k)
# out of Highcrag: one steady right-hand curve with easy entry and exit, then lean back onto the surveyed line
ta=H[-1,X]-H[-5,X]; h0=np.arctan2(ta[1],ta[0]); iB=1150; tb=u(N[iB+3,X]-N[iB-3,X]); h1=np.arctan2(tb[1],tb[0]); tot=(h1-h0+np.pi)%(2*np.pi)-np.pi; R=310.; ea=45; na=int(abs(tot)*R/2-ea*.5)
kr=np.r_[np.linspace(0,1,ea),np.ones(max(1,na-ea//2)),np.linspace(1,0,ea)]; kr*=tot/(kr.sum()); hd=h0+np.cumsum(kr); C=H[-1,X]+u(ta)*2+np.r_[[[0,0]],np.cumsum(np.stack([np.cos(hd),np.sin(hd)],1)*2,0)]
nb=iB-0; tl=hermite(C[-1],tb,N[iB,X],tb,max(20,int(np.linalg.norm(N[iB,X]-C[-1])/2))); C=np.vstack([C,tl[1:-1]]); yo=np.interp(np.linspace(0,iB,len(C)),np.arange(len(N)),N[:,1]); N=np.vstack([np.stack([C[:,0],yo,C[:,1]],1),N[iB:]]); sh=(len(C)-iB)*2.
for q in J['lines']['north']: q['s']+=sh
print('north start radius',1/np.abs(kr/2).max(),'shift',sh)
for n,P,fix in(('south',S,(3,len(S)-4)),('north',N,(3,len(N)-4)),('east',E,(3,len(E)-4))):
    P=ease(P,.0034,fix); y=P[:,1].copy(); 
    for _ in range(300): y[1:-1]=y[1:-1]*.5+(y[:-2]+y[2:])*.25
    P[:,1]=y; Q,d=resample(P)
    for q in J['lines'][n]: q['s']=round(float(d[min(len(d)-1,int(q['s']/2))]),1)
    Q.astype('f4').tofile(W+'line_'+n+'.bin'); c=curv(Q); g=np.abs(np.diff(Q[:,1]))/2; print(n,len(Q),'tightest radius',round(1/c.max()),'steepest %.2f%%'%(np.convolve(g,np.ones(20)/20,'valid').max()*100))
json.dump(J,open(W+'land.json','w'))

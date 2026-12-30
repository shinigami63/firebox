from wear import *
def macro(sex,old,wt='averageweight',mu='averagemuscle',**k):
    m={}
    for a,q in(('old',old),('young',1-old)):
        if q>0: m['macrodetails/caucasian-%s-%s'%(sex,a)]=q; m['macrodetails/universal-%s-%s-%s-%s'%(sex,a,mu,wt)]=q
    for a in('corner-puller',): m['expression/units/caucasian/mouth-'+a]=.22
    m.update({a.replace('__','/').replace('_','-'):b for a,b in k.items()}); return m
def amos():
    s=Person('amos',macro('male',.85,nose__nose_volume_incr=.5,head__head_rectangular=.4,chin__chin_width_incr=.3),iris='#6d8794'); s.skin('#c4977c',cheek=.55,stubble=.35,hair='#b9b5ae',age=1.0,keep_arm=True,brow=1.2); w=W(s)
    w.shoes('#2a1c14'); w.trousers('#3a332b','stripe','#544a3e'); w.top(c='#4a3f35',v=.20,vw=.058,lapel=.0,shirtarms=True,shirt='#ddd5c4',kind='tweed',c2='#6b5b49',buttons=(5,'#1b1714',.007),tor=.016,arm_r=(.060,.056),sleeve=.60,pockets=False,cuff=None); return s,w
def finish_amos(s,w): w.collar('#e4ddd0'); w.tie('#2b2622'); w.hair('#a9a5a0',.012); w.moustache('#c4c0b8',.036,.0095); w.hat('flat','#4b4238','#77674f'); w.chain()
def master():
    s=Person('master',macro('male',.45,'maxweight',head__head_oval=.4,nose__nose_hump_incr=.4),iris='#5a4630'); s.skin('#d0a083',cheek=.7,stubble=.3,hair='#3a2c22',age=.6); w=W(s)
    w.shoes('#141112'); w.trousers('#1c2236'); w.top(c='#1c2540',v=.15,vw=.055,lapel=.05,hem=s.J['leg2.L'][2]+.17,flare=.02,double=True,buttons=(4,'#c79a3e',.0105)); w.collar(); w.tie('#15161c'); w.hair('#3a2c22',.009); w.moustache('#3a2a1e',.040,.0095,.004); w.hat('cap'); return s,w
def banker():
    s=Person('banker',macro('male',.7,'averageweight',head__head_oval=.6,nose__nose_scale_vert_incr=.5,chin__chin_prominent_incr=.3),iris='#4c5a4a'); s.skin('#d6ac93',cheek=.35,stubble=.15,hair='#5a5048',age=.9); w=W(s)
    w.shoes('#0f0d0d'); w.trousers('#35353a','stripe','#58585c'); w.top(c='#17171a',v=.25,vw=.055,lapel=.05,vest='#55525a',vestz=None,hem=s.J['leg1.L'][2]-.10,buttons=(2,'#0c0c0d',.009)); w.collar(h=.040); w.tie('#3c1f3a'); w.hair('#6a625a',.009,front=.30,side=.040,bald=.6); w.moustache('#6a625a',.026,.007,.004); w.specs(); return s,w
def mech():
    s=Person('mech',macro('male',.2,'averageweight','maxmuscle',head__head_square=.5,nose__nose_point_width_incr=.6,chin__chin_width_incr=.4),iris='#5c4a2c'); s.skin('#b98464',cheek=.6,stubble=.95,hair='#2a1d14',age=.4,keep_arm=True); w=W(s)
    w.shoes('#2b2018',boot=True); w.trousers('#33475c'); w.top(c='#a89a80',v=.05,vw=.022,shirt='#b98464',lapel=.0,kind='check',tor=.016,arm_r=(.064,.060),sleeve=.60,buttons=(4,'#e0d8c4',.0055),pockets=False); return s,w
def bib(s,w):
    # bib and braces painted and raised on the shirt
    o=w.o; p=get(o); n=nor(o); C=np.empty(len(p)*4); o.data.color_attributes['c'].data.foreach_get('color',C); C=C.reshape(-1,4); z=p[:,2]; ax=np.abs(p[:,0]); zt=w.zn-.17; b=((z<zt)&(ax<.115)&(n[:,1]<.1))|((z<s.J['spine1'][2]+.07)&(ax<.21)); br=(np.abs(ax-.088-.02*np.clip((z-zt)/.15,0,1)*0)<.019)&(z>zt-.06)&(ax<.17); q=w.fabric(p,'#33475c'); k=(b|br); C[k]=q[k]; e=(np.abs(z-zt)<.004)&(ax<.115)&(n[:,1]<.1); C[e,:3]*=.5; g=np.clip(nz(p,(14,14,14),5)-.05,0,1)*1.6*k; C[:,:3]*=(1-np.clip(g,0,.6))[:,None]; o.data.color_attributes['c'].data.foreach_set('color',C.ravel()); put(o,p+n*(k*.004)[:,None])
    for q in(-1,1): 
        l,nn=ray(o,q*.088,zt-.02); P,Q=ellipse(l+nn*.003,(.011,.004,.013),14,8); s.detail(mk('bk',P,Q),np.r_[lin('#b98f45'),.3],'top')
    w.hair('#2a1d14',.011); w.moustache('#2a1d14',.030,.0075,.010); w.hat('flat','#2c2b2a','#4a4640')
def clerk():
    s=Person('clerk',macro('female',.12,head__head_oval=.5),iris='#4a6b52'); s.skin('#dcae95',cheek=.6,hair='#4a2c1a',age=.0,brow=.75,lips=.8); w=W(s)
    w.shoes('#1a1412'); w.top(c='#ece5d6',v=0,puff=.030,arm_r=(.050,.036),sleeve=.98,buttons=(6,'#c9bfa6',.0048),pockets=False,tor=.010,cuff='#ded5c2',seed=5); o=s.cloth(arms=False,skirt=.055,flare=.16,tor=.017,ztop=s.J['spine1'][2]+.065); p=get(o); n=nor(o); a=np.arctan2(p[:,0],-p[:,1]); k=smooth(s.J['hips'][2]+.02,.25,p[:,2]); put(o,p+n*(k*.014*np.sin(a*13+nz(p,(4,4,1),3)*2.5))[:,None]); p=get(o); C=w.fabric(p,'#2c3340'); C[np.abs(p[:,2]-.11)<.007,:3]*=.5; k=p[:,2]>s.J['spine1'][2]+.028; C[k]=np.r_[lin('#1c120e'),.4]; b=(np.hypot(p[:,0],p[:,2]-s.J['spine1'][2]-.045)<.016)&(p[:,1]<0); C[b]=np.r_[lin('#c79a3e'),.3]; s.add(o,C,1500,'skirt','skirt'); w.collar('#ece5d6',.045); w.tie('#5a2030',bow=True); w.hair('#4a2c1a',.020,front=.070,back=-.052,side=.012,temple=.016,wave=.10); w.bun('#4a2c1a'); return s,w
def lady():
    s=Person('lady',macro('female',.5,head__head_round=.3),iris='#5b7a8c'); s.skin('#d9ab92',cheek=.7,hair='#7a5a38',age=.4,brow=.7,lips=.8); w=W(s)
    w.shoes('#1a1412'); w.top(c='#5a2a34',v=.12,vw=.036,lapel=.035,shirt='#e6ddcc',puff=.026,arm_r=(.052,.040),hem=s.J['hips'][2]-.06,flare=.10,buttons=(4,'#caa04a',.007),pockets=False,tor=.014); o=s.cloth(arms=False,skirt=.055,flare=.18,tor=.006,ztop=s.J['spine1'][2]+.03); p=get(o); n=nor(o); a=np.arctan2(p[:,0],-p[:,1]); k=smooth(s.J['hips'][2]+.02,.25,p[:,2]); put(o,p+n*(k*.015*np.sin(a*12+nz(p,(4,4,1),3)*2.5))[:,None]); s.add(o,w.fabric(get(o),'#4d2630'),1500,'skirt','skirt'); w.collar('#e6ddcc',.042); w.hair('#7a5a38',.020,front=.066,back=-.052,side=.010,temple=.014,wave=.10); w.hat('lady','#3c1c24','#c79a6a',tilt=-.06); return s,w
def gent():
    s=Person('gent',macro('male',.3,head__head_triangular=.3,nose__nose_greek_incr=.4),iris='#5a4630'); s.skin('#cf9f84',cheek=.5,stubble=.4,hair='#4a3520',age=.3); w=W(s)
    w.shoes('#20140e'); w.trousers('#4a4238','check'); w.top(c='#51483c',v=.17,vw=.055,lapel=.045,kind='tweed',c2='#7a6b55',hem=s.J['leg1.L'][2]-.05,buttons=(3,'#1d1812',.009)); w.collar(); w.tie('#28402f'); w.hair('#4a3520',.010); w.hat('bowler','#1b1816','#0c0b0b'); return s,w
def make(n):
    s,w=globals()[n]()
    if n=='amos': finish_amos(s,w)
    if n=='mech': bib(s,w)
    return s,w

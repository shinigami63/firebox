from make2 import *
EYE=lambda c:PK+'sys/eyes/materials/%s_eye.png'%c
SK=lambda age,eth,sex:'%s_%s_%s'%(age,eth,sex)
def face(s,eye='brown',brow='eyebrow001',bc='#2a1d14',lash='eyelashes02'):
    s.browc=bc; s.soft=brow=='eyebrow007'; brow='eyebrow001' if s.soft else brow
    s.wear('low-poly',imgp=EYE(eye),dens=.9,rough=.10,tag='eyes',bump=0); s.wear(brow,bc,dens=.6,rough=.62,tag='brow',push=.006); s.wear(lash,'#0c0806',dens=.5,rough=.7,tag='lash')
def skirt(s,c,push=.05,name='toigo_long_full_skirt',**k): s.wear(name,c,dens=.30,rough=.86,push=push,plain=lambda c:cloth_tex(c,'wool',1024,1024),bump=.35,mod=lambda V:skmod(s,V),**k)
def skmod(s,V): V=V.copy(); y0=V[:,1].max(); foot=s.A[:13380,1].min(); y1=V[:,1].min(); V[:,1]=y0-(y0-V[:,1])*((y0-foot-.25)/(y0-y1)); return V
def puff(s,a=.10,up=.05):      # fuller hair, swept up the way it was worn
    c=np.array([0,s.J['eye.L'][1]+.15,s.J['eye.L'][2]-.95])
    def f(V): q=V-c; n=q/np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6); k=smooth(-.2,.6,q[:,1])[:,None]; return V+n*k*a+np.array([0,up,0])*k
    return f
def belt(s,y,c='#1c120e',h=.42,push=.09):
    b=s.A[:13380]; m=b[(np.abs(b[:,1]-y)<.12)&(np.abs(b[:,0])<2.2)]; rx=np.abs(m[:,0]).max()+push; z0,z1=m[:,2].min()-push,m[:,2].max()+push; V,T,F=lathe([(1.0,-h/2),(1.012,-h/2+.03),(1.012,h/2-.03),(1.0,h/2)],36); V[:,0]*=rx; V[:,2]=(z0+z1)/2+V[:,2]*(z1-z0)/2; V[:,1]+=y; W=np.zeros((len(V),len(BN))); W[:,BI['spine1']]=1; s.raw(V,F,F,T,W,None,flat(c,64,32,.04),.3,.40,'cloth')
def hair(s,n,c,**k): k={**dict(dens=.5,rough=.46,contrast=.75,hi=2.6),**k}; s.wear(n,c,tag='hair',**k)
SUIT={'s3':'toigo_male_suit_3','tie':'toigo_male_suit_tie_and_jacket','db':'toigo_male_double-breasted_suit','el':'male_elegantsuit01','bow':'toigo_suit_with_jacket_and_bowtie'}
def suit(s,k,c,boots='#17100c',sat=.12,shoe='shoes04',sh='#e9e4d8'): s.wear(SUIT[k],c,white=sh,dens=.34,rough=.86,contrast=.8,sat=sat); s.wear(shoe,boots,dens=.3,rough=.38)
def overalls(s,c='#2f4257',sh='#b9ab8f',boots='#2b2018'): s.k['arms']='full'; s.wear('male_worksuit01',c,color2=sh,dens=.34,rough=.88,contrast=.8); s.wear('shoes01',boots,dens=.3,rough=.6)
def sweater(s,c,p,boots='#2a1c12'): s.wear('toigo_wool_pants',p,dens=.30,rough=.88); s.wear('toigo_fisherman_sweater',c,dens=.34,rough=.9,push=.02); s.wear('shoes01',boots,dens=.3,rough=.6)
def shirt(s,c,p,boots='#2a1c12',n='male_casualsuit01'): s.wear(n,p,dens=.34,rough=.88,contrast=.8); s.wear('shoes01',boots,dens=.3,rough=.6)
def blouse(s,c,sk,b='#1c120e'): s.wear('female_elegantsuit01',c,dens=.34,rough=.80,contrast=.30,keep=lambda V:V[:,1]>s.J['spine2'][1]-.35,bump=.6); skirt(s,sk); belt(s,s.J['spine2'][1]-.25,b); s.wear('shoes03','#1a1412',dens=.3,rough=.4,delete=False)
def jacket(s,c,sk=None): s.wear('toigo_female_suit',c,white='#e9e0cf',dens=.34,rough=.84,contrast=.8,sat=.1,push=.03,keep=lambda V:V[:,1]>s.J['hips'][1]-1.6); skirt(s,sk or c,push=.0); s.wear('shoes03','#1a1412',dens=.3,rough=.4,delete=False)
def cap(s,c):
    e=s.J['eye.L']; ctr=np.array([0,e[1]+.2,e[2]-.95])
    for p in s.parts:
        if p['tag']=='hair': V=p['V']; k=smooth(e[1]+.45,e[1]+.75,V[:,1])[:,None]; p['V']=V*(1-k)+(ctr+(V-ctr)*.80)*k
    s.wear('jujube_newsboy_cap',c,dens=.4,rough=.88,tag='hat',push=.02)
C={}
def person(n,sex,age,eth,skin,mu=.5,wt=.5,eye='brown',brow='eyebrow001',bc='#2a1d14',arms=False,smile=.2,tone=None,sz=2048,**k):
    def deco(f):
        def go(): q=globals(); s=Q2(n,macro(sex,age,eth,mu,wt,**{'expression__units__caucasian__mouth_corner_puller':smile},**k),skin,tone=tone); f(s); face(s,eye,brow,bc); s.body(arms=s.k.get('arms',arms)); s.sz=sz; return s
        C[n]=go; return f
    return deco
CA='caucasian'; AF='african'; AS='asian'
@person('amos','male',.85,CA,'old_caucasian_male',mu=.5,wt=.5,eye='blue',brow='eyebrow010',bc='#b9b5ae',nose__nose_volume_incr=.5,head__head_rectangular=.4)
def _(s): suit(s,'tie','#4a3f35'); hair(s,'short02','#a9a5a0'); s.fur(beard(-.75),'#c4c0b8',.12,layers=7); s.hat('felt','#4b4238','#2a231c')
@person('master','male',.45,CA,'middleage_caucasian_male',mu=.5,wt=.85,eye='brown',bc='#3a2c22',head__head_oval=.4,nose__nose_hump_incr=.4)
def _(s): suit(s,'db','#1c2540',sat=0); hair(s,'short04','#3a2c22'); s.fur(moustache(.40),'#3a2a1e',.10); s.hat('kepi','#1c2540','#0c0c10')
@person('banker','male',.7,CA,'old_caucasian_male',mu=.4,wt=.55,eye='grey',brow='eyebrow009',bc='#5a5048',head__head_oval=.6,chin__chin_prominent_incr=.3)
def _(s): suit(s,'el','#17171a',sat=.2); hair(s,'short02','#6a625a'); s.fur(moustache(.30),'#6a625a',.07)
@person('mech','male',.25,CA,'young_caucasian_male2',mu=.9,wt=.55,eye='brownlight',brow='eyebrow010',bc='#241810',arms='full',head__head_square=.6,chin__chin_width_incr=.4)
def _(s): overalls(s); hair(s,'short04','#2a1d14'); s.fur(beard(-.75),'#33231a',.07,layers=5); cap(s,'#3a3632')
@person('clerk','female',.15,CA,'young_caucasian_female',mu=.45,wt=.42,eye='green',brow='eyebrow007',bc='#4a2c1a',smile=.35,head__head_oval=.5)
def _(s): blouse(s,'#e9e2d2','#2b3140'); hair(s,'rehmanpolanski_hair_bun_brown','#5a3520',dens=.55,hi=1.9,mod=puff(s,.16,.06))
@person('lady','female',.5,CA,'middleage_caucasian_female',mu=.45,wt=.55,eye='blue',brow='eyebrow007',bc='#5a4028',smile=.3,head__head_round=.3)
def _(s): jacket(s,'#5a2a34','#4d2630'); hair(s,'rehmanpolanski_hair_bun_brown','#7a5a38',dens=.55,hi=1.9,mod=puff(s,.10,.0)); s.hat('lady','#3c1c24','#c79a6a',up=.72)
@person('gent','male',.3,CA,'young_caucasian_male',mu=.55,wt=.5,eye='brown',brow='eyebrow009',bc='#3a2818',nose__nose_greek_incr=.4)
def _(s): suit(s,'s3','#4a4238'); hair(s,'short02','#4a3520'); s.fur(moustache(),'#4a3520',.075); s.hat('bowler')
@person('eli','male',.75,CA,'old_caucasian_male',mu=.65,wt=.5,eye='bluegreen',brow='eyebrow010',bc='#8a7f70',tone=(1.0,.88,.80),nose__nose_hump_incr=.5)
def _(s): overalls(s,'#4a4a42','#8f7f66'); hair(s,'short02','#8a8174'); s.fur(moustache(.42),'#9a9082',.12); s.hat('felt','#6b5a40','#2a1f14')
@person('rose','female',.08,CA,'young_caucasian_female2',mu=.5,wt=.48,eye='brownlight',brow='eyebrow007',bc='#5b3d22',smile=.4)
def _(s): blouse(s,'#c9d3d8','#5b4632','#2a1c12'); hair(s,'braid01','#6b4526',contrast=.5,hi=1.8,mod=puff(s,.05,.0))
@person('nora','female',.12,CA,'young_caucasian_female',mu=.45,wt=.40,eye='green',brow='eyebrow007',bc='#6b3018',smile=.3,nose__nose_point_up=.4)
def _(s): blouse(s,'#8c97a0','#2f3a34','#191512'); hair(s,'elvs_reverse_french_braid_bun','#6e3018',contrast=.4,hi=1.6,mod=puff(s,.05,.02))
@person('matteo','male',.2,CA,'young_caucasian_male',mu=.75,wt=.48,eye='brown',brow='eyebrow010',bc='#17100b',tone=(.92,.80,.70),nose__nose_hump_incr=.5)
def _(s): sweater(s,'#6b3a2c','#3a352e'); hair(s,'short01','#15100d'); s.fur(moustache(.36),'#17110d',.08); cap(s,'#4a4438')
@person('elias','male',.35,CA,'middleage_caucasian_male',mu=.5,wt=.5,eye='brown',brow='eyebrow010',bc='#120c09',tone=(.88,.76,.66),nose__nose_hump_incr=.6,nose__nose_point_down=.3,smile=.3)
def _(s): suit(s,'s3','#5b4a34',sh='#ded6c4'); hair(s,'short04','#14100d'); s.fur(moustache(.42),'#14100d',.11); s.hat('kepi' if False else 'bowler','#3a2a20','#1a120d')
@person('samuel','male',.4,AF,'middleage_african_male',mu=.65,wt=.55,eye='brown',brow='eyebrow001',bc='#0f0b09',smile=.3)
def _(s): suit(s,'bow','#23262e',sat=0); hair(s,'afro01','#100d0c',contrast=.6); s.fur(moustache(.30),'#0f0c0b',.05); s.hat('kepi','#20242e','#c79a3e')
@person('stan','male',.4,CA,'middleage_caucasian_male',mu=.85,wt=.6,eye='ice',brow='eyebrow009',bc='#7a6040',head__head_square=.7,chin__chin_width_incr=.4)
def _(s): sweater(s,'#4d5648','#3b3a38'); hair(s,'short02','#8a6f4a'); s.fur(beard(-.75),'#8a6a44',.09); cap(s,'#2c2b2a')
@person('josef','male',.6,CA,'old_caucasian_male',mu=.35,wt=.45,eye='brown',brow='eyebrow010',bc='#4a4038')
def _(s): suit(s,'el','#22201f',sat=.1); hair(s,'short04','#4c433b'); s.fur(beard(-.85),'#5a5048',.16,layers=8); s.hat('bowler','#141212')
@person('lin','female',.2,AS,'young_asian_female',mu=.45,wt=.42,eye='brown',brow='eyebrow007',bc='#120d0b',smile=.3)
def _(s): blouse(s,'#7c8f9c','#23262e','#15110f'); hair(s,'rehmanpolanski_hair_bun_brown','#14100f',dens=.55,hi=1.8,mod=puff(s,.03,.0))
@person('grace','female',.45,AF,'middleage_african_female',mu=.5,wt=.6,eye='brown',brow='eyebrow007',bc='#0f0b09',smile=.35)
def _(s): blouse(s,'#c9b48c','#5a2f2a','#20130e'); hair(s,'rehmanpolanski_hair_bun_brown','#120e0d',dens=.55,hi=1.8,mod=puff(s,.03,.0)); s.hat('boater','#c9ad72','#4a1f1c',up=.72)
@person('silas','male',.5,CA,'middleage_caucasian_male',mu=.6,wt=.5,eye='grey',brow='eyebrow009',bc='#1c1714',nose__nose_point_width_decr=.4,chin__chin_prominent_incr=.4,smile=.1)
def _(s): suit(s,'tie','#26282b',sat=.1); hair(s,'short04','#1d1816'); s.fur(beard(-.6,must=True),'#1d1816',.07,layers=5); s.hat('top','#121112')
@person('doc','male',.55,CA,'middleage_caucasian_male',mu=.45,wt=.6,eye='blue',brow='eyebrow009',bc='#6e6050',smile=.3,head__head_round=.5)
def _(s): suit(s,'bow','#3c3f45',sat=.1); hair(s,'short02','#7a6d5e'); s.fur(moustache(.44),'#7d7060',.12)
@person('widow','female',.8,CA,'old_caucasian_female',mu=.4,wt=.5,eye='grey',brow='eyebrow007',bc='#8a847c',smile=.15)
def _(s): jacket(s,'#1c1b1e','#1a191c'); hair(s,'rehmanpolanski_hair_bun_brown','#a39d95',dens=.55,hi=1.8,mod=puff(s,.03,.0)); s.hat('lady','#141316','#2a2830',up=.72)
@person('tom','male',.05,CA,'young_caucasian_male2',mu=.55,wt=.4,eye='bluegreen',brow='eyebrow001',bc='#8a6236',smile=.35)
def _(s): overalls(s,'#4a4438','#a3958a'); hair(s,'short01','#8a6236'); cap(s,'#574b3a')
@person('hero','male',.15,CA,'young_caucasian_male',mu=.6,wt=.48,eye='brownlight',brow='eyebrow009',bc='#2c1f16',arms='full',smile=.15)
def _(s): overalls(s,'#3a3f45','#9a8f7c'); hair(s,'short02','#33241a')
@person('boy','male',-.92,CA,'young_caucasian_male2',mu=.45,wt=.45,eye='blue',brow='eyebrow001',bc='#9a7444',smile=.4)
def _(s): overalls(s,'#46505a','#b7a98f'); hair(s,'short02','#9a7444')
@person('girl','female',-.92,CA,'young_caucasian_female2',mu=.45,wt=.45,eye='brownlight',brow='eyebrow007',bc='#5a3a20',smile=.4)
def _(s): blouse(s,'#e3dccb','#7a4a42','#3a201a'); hair(s,'braid01','#5e3d22',contrast=.5,hi=1.8)
if __name__=='__main__':
    for n in (sys.argv[1:] or list(C)): finish(C[n]())

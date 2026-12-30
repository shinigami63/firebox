import numpy as np,json
from PIL import Image
from scipy.ndimage import distance_transform_edt
O='/root/firebox/tex/'; W,H=4096,2048; at=Image.new('RGBA',(W,H),(40,55,25,0)); info={}
def cell(n,i,size):
    im=Image.open(f'/root/build/trees/{n}_{i}.png').convert('RGBA'); a=np.asarray(im).astype(float)/255; m=a[...,3]>.25; ix=distance_transform_edt(~m,return_distances=False,return_indices=True); rgb=np.clip(a[...,:3][ix[0],ix[1]]*(1.35 if n[0]=='f' else 1.2),0,1)
    return Image.fromarray((np.dstack([rgb,a[...,3]])*255).astype(np.uint8)).resize(size,3)
x=0
for n in('firA','firB','firC'):
    for i in(0,1): at.paste(cell(n,i,(512,1024)),(x,0)); info[f'{n}{i}']=[x/W,0,512/W,.5]; x+=512
for j,(n,i) in enumerate([('leafA',0),('leafA',1),('leafB',0),('leafB',1)]): at.paste(cell(n,i,(1024,1024)),(j*1024,1024)); info[f'{n}{i}']=[j*1024/W,.5,1024/W,.5]
at.save(O+'trees.png'); json.dump(info,open('/root/firebox/world/trees.json','w')); at.resize((1600,800)).save('/tmp/at.png')

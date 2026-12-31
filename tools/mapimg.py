# The country drawn as an old printed map: relief, forests, desert, rivers, sea.
import numpy as np, json
from PIL import Image, ImageDraw, ImageFilter
W='/root/firebox/world/'; J=json.load(open(W+'land.json')); w,h,m,cx,cy=int(J['w']),int(J['h']),J['m'],J['cx'],J['cy']; H=np.fromfile(W+'land_h.bin','f4').reshape(h,w); from scipy.ndimage import gaussian_filter as G
s1=int(2048/m); x0,y0=int(cx),int(cy); mk=np.zeros((h,w)); mk[y0-s1-14:y0+s1+14,x0-s1-14:x0+s1+14]=1; mk=G(mk,5)
Lo=G(H,9); H=H*(1-mk)+Lo*mk
K=np.asarray(Image.open(W+'land_k.png').convert('RGBA')).astype(float)/255
gy,gx=np.gradient(H/m); sh=np.clip(.86-(gx*1.0+gy*1.0)*1.6,.45,1.25)
paper=np.array([.86,.79,.63]); col=np.ones((h,w,3))*paper; f=K[:,:,0:1]; d=K[:,:,1:2]; mt=np.clip((H[...,None]-420)/700,0,1); sn=np.clip((H[...,None]-1050)/300,0,1)
if K.shape[:2]!=(h,w): f=np.asarray(Image.fromarray((f[:,:,0]*255).astype('u1')).resize((w,h)))[...,None]/255; d=np.asarray(Image.fromarray((d[:,:,0]*255).astype('u1')).resize((w,h)))[...,None]/255
col=col*(1-f*.55)+np.array([.55,.62,.40])*f*.55; col=col*(1-d*.6)+np.array([.86,.66,.42])*d*.6; col=col*(1-mt*.55)+np.array([.62,.55,.47])*mt*.55; col=col*(1-sn*.7)+np.array([.95,.94,.9])*sn*.7; col*=sh[...,None]
sea=H<0; dep=np.clip(-H/60,0,1)[...,None]; col=np.where(sea[...,None],np.array([.56,.66,.66])*(1-dep*.25),col); im=Image.fromarray((np.clip(col,0,1)*255).astype('u1')); D=ImageDraw.Draw(im)
R=np.fromfile(W+'land_r.bin','f4').reshape(-1,4)
for r in J['rivers']: q=R[int(r[0]):int(r[0]+r[1])]; D.line([(x/m+cx,z/m+cy) for x,_,z,_ in q],fill=(96,124,130),width=max(1,int(q[:,3].mean()/22)))
im=im.filter(ImageFilter.GaussianBlur(.6)); im.save('/root/firebox/ui/country.jpg',quality=88); print(im.size, H.max())

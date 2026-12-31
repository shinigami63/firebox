# Speaks the lines of voice/people2.txt (or people.txt with a 4th argument 'all') in one voice and packs them: voice/pk2_<voice>.bin (ogg files one after the other) + .json (id -> [start, length]).
import sys,subprocess,json,io,os,numpy as np,soundfile as sf
from kokoro_onnx import Kokoro
v=sys.argv[1]; model,voices=sys.argv[2:4]; k=Kokoro(model,voices); ALL=len(sys.argv)>4; L=[l.rstrip('\n').split('|',1) for l in open('voice/people.txt' if ALL else 'voice/people2.txt') if '|' in l and l[0]!='#']
MEN=['am_michael','am_fenrir','am_puck','am_onyx','am_eric','bm_george','bm_fable','bm_lewis','bm_daniel']; WOMEN=['af_heart','af_bella','af_sarah','af_kore','af_nova','bf_emma','bf_isabella']; seen={}
def mine(n):       # six voices for every line, dealt out so that each voice gets the same share of every topic
    t=n.rstrip('0123456789'); j=seen.setdefault(t,{}).setdefault(n,len(seen[t])); G=MEN if v in MEN else WOMEN; h=sum(map(ord,t)); return any(G[(j*3+q+h)%len(G)]==v for q in range(3))
kid=v.startswith('kid'); src={'kid_boy':'af_bella','kid_girl':'af_heart'}.get(v,v); lang='en-gb' if src[0]=='b' else 'en-us'; spd={'bm_fable':.95,'am_onyx':.96}.get(src,1.0); out=b''; ix={}
os.makedirs('out',exist_ok=True)
for n,t in L:
    c=n.startswith(('ch_','own_','child_'))
    if c!=kid or not (kid or ALL or mine(n)): continue
    a,r=k.create(t.replace('...',','),voice=src,speed=spd*(.80 if kid else 1.0),lang=lang); i=np.where(np.abs(a)>.01)[0]; a=a[max(0,i[0]-300):i[-1]+1500]; b=io.BytesIO(); sf.write(b,a,r,format='WAV')
    f='highpass=f=70,acompressor=threshold=-20dB:ratio=2.5:attack=8:release=120,loudnorm=I=-18:TP=-2:LRA=9'
    if kid: f='asetrate=%d,aresample=24000,'%int(24000*1.22)+f
    o=subprocess.run(['ffmpeg','-v','error','-i','-','-af',f+',aresample=24000','-ac','1','-c:a','libvorbis','-q:a','2','-f','ogg','-'],input=b.getvalue(),capture_output=True,check=True).stdout
    ix[n]=[len(out),len(o)]; out+=o
open('out/%s_%s.bin'%('pk' if ALL else 'pk2',v),'wb').write(out); json.dump(ix,open('out/%s_%s.json'%('pk' if ALL else 'pk2',v),'w')); print(v,len(ix),'lines',len(out)//1024,'kB')

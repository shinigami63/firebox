# Speaks every line of voice/people.txt in one voice and packs it: voice/pk_<voice>.bin (ogg files one after the other) + .json (id -> [start, length]).
import sys,subprocess,json,io,os,numpy as np,soundfile as sf
from kokoro_onnx import Kokoro
v=sys.argv[1]; model,voices=sys.argv[2:4]; k=Kokoro(model,voices); L=[l.rstrip('\n').split('|',1) for l in open('voice/people.txt') if '|' in l and l[0]!='#']
kid=v.startswith('kid'); src={'kid_boy':'af_bella','kid_girl':'af_heart'}.get(v,v); lang='en-gb' if src[0]=='b' else 'en-us'; spd={'bm_fable':.95,'am_onyx':.96}.get(src,1.0); out=b''; ix={}
os.makedirs('out',exist_ok=True)
for n,t in L:
    c=n.startswith(('ch_','own_'))
    if c!=kid: continue
    a,r=k.create(t.replace('...',','),voice=src,speed=spd*(.80 if kid else 1.0),lang=lang); i=np.where(np.abs(a)>.01)[0]; a=a[max(0,i[0]-300):i[-1]+1500]; b=io.BytesIO(); sf.write(b,a,r,format='WAV')
    f='highpass=f=70,acompressor=threshold=-20dB:ratio=2.5:attack=8:release=120,loudnorm=I=-18:TP=-2:LRA=9'
    if kid: f='asetrate=%d,aresample=24000,'%int(24000*1.22)+f
    o=subprocess.run(['ffmpeg','-v','error','-i','-','-af',f+',aresample=24000','-ac','1','-c:a','libvorbis','-q:a','2','-f','ogg','-'],input=b.getvalue(),capture_output=True,check=True).stdout
    ix[n]=[len(out),len(o)]; out+=o
open('out/pk_%s.bin'%v,'wb').write(out); json.dump(ix,open('out/pk_%s.json'%v,'w')); print(v,len(ix),'lines',len(out)//1024,'kB')

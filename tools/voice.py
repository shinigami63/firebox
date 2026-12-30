import sys,os,json,subprocess,numpy as np,soundfile as sf
sys.path.insert(0,'/root/tts'); from say import k
O='/root/firebox/voice/'; L=json.load(open(O+'lines.json')); d={}
import os.path
VO={'c':('bf_emma','en-gb',1.0),'m':('bm_lewis','en-gb',.96),'b':('bm_fable','en-gb',.95),'k':('am_michael','en-us',1.0)}
for n,t in L.items():
    if len(sys.argv)>1 and os.path.exists(O+n+'.ogg'): continue
    ex=n in('water_crit','slip','fast','derail','v_hot2','v_strain','v_curve','v_rollback','v_choked'); parts=[p for p in t.replace('! ','!|').replace('? ','?|').replace('. ','.|').split('|') if p]; out=[]
    for p in parts:
        w=VO.get(n.split('_')[0] if n.split('_')[0] in VO else '',('bm_george','en-gb',.94)); a,r=k.create(p,voice=w[0],speed=(1.08 if ex else w[2]),lang=w[1]); i=np.where(np.abs(a)>.01)[0]; a=a[max(0,i[0]-600):i[-1]+1400]; out+= [a,np.zeros(int(r*(.10 if ex else .24)),np.float32)]
    a=np.concatenate(out); sf.write('/tmp/v.wav',a,r); subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/v.wav','-af',('highpass=f=110,' if n[0:2]=='c_' else 'highpass=f=70,equalizer=f=170:t=q:w=1:g=2.5,')+'equalizer=f=5200:t=q:w=1.5:g=-1.5,acompressor=threshold=-20dB:ratio=2.5:attack=8:release=120,aecho=0.9:0.5:18|31:0.10|0.06,loudnorm=I=-16:TP=-1.5','-ar','24000','-c:a','libvorbis','-q:a','4',O+n+'.ogg'],check=True); d[n]=round(len(a)/r,2)
print(len(d),'lines',sum(d.values()),'s')

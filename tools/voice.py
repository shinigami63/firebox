import sys,os,json,subprocess,numpy as np,soundfile as sf
sys.path.insert(0,'/root/tts'); from say import k
O='/root/firebox/voice/'; L=json.load(open(O+'lines.json')); d={}
for n,t in L.items():
    ex=n in('water_crit','slip','fast','derail'); parts=[p for p in t.replace('! ','!|').replace('? ','?|').replace('. ','.|').split('|') if p]; out=[]
    for p in parts:
        a,r=k.create(p,voice='bm_george',speed=(1.08 if ex else .94),lang='en-gb'); i=np.where(np.abs(a)>.01)[0]; a=a[max(0,i[0]-600):i[-1]+1400]; out+= [a,np.zeros(int(r*(.10 if ex else .24)),np.float32)]
    a=np.concatenate(out); sf.write('/tmp/v.wav',a,r); subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/v.wav','-af','highpass=f=70,equalizer=f=170:t=q:w=1:g=2.5,equalizer=f=5200:t=q:w=1.5:g=-1.5,acompressor=threshold=-20dB:ratio=2.5:attack=8:release=120,aecho=0.9:0.5:18|31:0.10|0.06,loudnorm=I=-16:TP=-1.5','-ar','24000','-c:a','libvorbis','-q:a','4',O+n+'.ogg'],check=True); d[n]=round(len(a)/r,2)
print(len(d),'lines',sum(d.values()),'s')

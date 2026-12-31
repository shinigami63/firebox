# Is everything the game reads really inside the phone version? Run after every build: python3 tools/packed.py build/firebox.apk
import sys,re,glob,zipfile,os
z=set(n[7:] for n in zipfile.ZipFile(sys.argv[1]).namelist() if n.startswith('assets/')); bad=[]
src=[f for f in glob.glob('game/*.gd')+glob.glob('*.gd') if not os.path.basename(f).startswith(('test_','plan_','film'))]
def there(p): return any(q in z for q in (p,p+'.import',p+'.remap'))
for f in src+glob.glob('shaders/*')+glob.glob('game/*.tscn'):
    if f.endswith(('.uid','.import')): continue
    for m in re.findall(r'"res://([^"]+)"',open(f,errors='ignore').read()):
        if m.startswith('test_') or m.endswith('.tscn') and 'test' in m: continue
        if '%' in m: files=[p for p in glob.glob(re.sub(r'%[0-9]*[sd]','*',m)) if not p.endswith(('.import','.uid'))]
        elif os.path.isfile(m): files=[m]
        else: continue
        for p in files:
            if not there(p): bad.append((p,f))
# whole folders the game picks from by name
for pat in ('voice/*','people/*.glb','people/*.png','people/*.json','ui/*.jpg','audio/*.ogg','world/*','props/*.glb'):
    for p in glob.glob(pat):
        if p.endswith(('.import','.uid')) or os.path.isdir(p): continue
        if not there(p): bad.append((p,'folder'))
bad=[b for b in bad if b[0]!='models/factory.glb']      # not used yet
for b in sorted(set(bad)): print('MISSING',*b)
print('packed: %d missing'%len(set(bad))); sys.exit(1 if bad else 0)

# Is everything the game reads really inside the phone version? Run after every build: python3 tools/packed.py build/firebox.apk
# Also takes a pack made with --export-pack (zip). To play the packed game with a test, see tools/packtest.sh
import sys,re,glob,zipfile,os
Z=zipfile.ZipFile(sys.argv[1]); apk=any(n.startswith('assets/') for n in Z.namelist()); pre='assets/' if apk else ''; z=set(n[len(pre):] for n in Z.namelist() if n.startswith(pre)); bad=[]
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
# a file that is only a pointer (.import, .remap): what it points to must be there too, in the kind a phone can read
for n in sorted(z):
    if not n.endswith(('.import','.remap')): continue
    t=Z.read(pre+n).decode(errors='ignore'); ways=re.findall(r'^path(?:\.(\w+))?="res://([^"]+)"',t,re.M)
    if not ways: continue
    ok=[w for w in ways if w[1] in z and w[0]!='s3tc']
    if not ok: bad.append((n,'points to '+ways[0][1]))
# class names (Folk, Horse) are looked up in this list
if '.godot/global_script_class_cache.cfg' not in z: bad.append(('.godot/global_script_class_cache.cfg','class names'))
# scenes and shaders name other files by path as well
for f in glob.glob('*.tscn')+glob.glob('game/*.tscn')+glob.glob('*.tres')+glob.glob('shaders/*.gdshader*'):
    if os.path.basename(f).startswith(('test_','plan_','film')) or f.endswith(('.uid','.import')): continue
    for m in re.findall(r'"res://([^"%]+)"',open(f,errors='ignore').read()):
        if not there(m): bad.append((m,f))
bad=[b for b in bad if b[0]!='models/factory.glb']      # drawn but not built anywhere yet, left out on purpose
for b in sorted(set(bad)): print('MISSING',*b)
print('packed: %d missing'%len(set(bad))); sys.exit(1 if bad else 0)

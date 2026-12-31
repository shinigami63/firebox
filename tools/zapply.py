import struct,zlib,json,sys,hashlib
p=open('patch.bin' if len(sys.argv)<4 else sys.argv[2],'rb').read(); n=struct.unpack('<I',p[:4])[0]; ops=json.loads(zlib.decompress(p[4:4+n])); lit=zlib.decompress(p[4+n:]); a=open(sys.argv[1],'rb'); o=open(sys.argv[3],'wb'); h=hashlib.sha256()
for k,x,l in ops:
    if k=='l': d=lit[x:x+l]; o.write(d); h.update(d)
    else:
        a.seek(x)
        while l: d=a.read(min(l,1<<22)); o.write(d); h.update(d); l-=len(d)
print(h.hexdigest()[:16])

import zipfile,struct,sys,zlib,json,hashlib
def ents(p):
    z=zipfile.ZipFile(p); f=open(p,'rb'); o={}
    for i in z.infolist():
        f.seek(i.header_offset+26); a,b=struct.unpack('<HH',f.read(4)); o[i.filename]=(i.header_offset+30+a+b,i.compress_size,i.CRC,i.compress_type)
    return o
A=ents(sys.argv[1]); B=ents(sys.argv[2]); by={}
for n,(o,s,c,t) in A.items(): by[(s,c,t)]=o
f=open(sys.argv[2],'rb'); import os; N=os.path.getsize(sys.argv[2]); ops=[]; lit=b''; pos=0
for n,(o,s,c,t) in sorted(B.items(),key=lambda q:q[1][0]):
    if s>2000 and (s,c,t) in by:
        f.seek(pos); d=f.read(o-pos); ops.append(['l',len(lit),len(d)]); lit+=d; ops.append(['c',by[(s,c,t)],s]); pos=o+s
f.seek(pos); d=f.read(); ops.append(['l',len(lit),len(d)]); lit+=d
z=zlib.compress(lit,6); h=json.dumps(ops).encode(); h=zlib.compress(h); open('patch.bin','wb').write(struct.pack('<I',len(h))+h+z); print(len(ops),'ops literal',len(lit),'patch',os.path.getsize('patch.bin'))

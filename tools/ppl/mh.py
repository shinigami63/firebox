# MakeHuman base (CC0): shapes, groups, skeleton joints, weights. Numpy only.
import numpy as np, json, os, re, glob
R='/root/ppl/makehuman/makehuman/data/'
def load_obj():
    V=[];VT=[];F=[];FT=[];G=[];g=''
    for l in open(R+'3dobjs/base.obj'):
        t=l.split()
        if not t: continue
        if t[0]=='v': V.append([float(x) for x in t[1:4]])
        elif t[0]=='vt': VT.append([float(x) for x in t[1:3]])
        elif t[0]=='g': g=t[1]
        elif t[0]=='f':
            q=[p.split('/') for p in t[1:]]; F.append([int(p[0])-1 for p in q]); FT.append([int(p[1])-1 for p in q]); G.append(g)
    return np.array(V),np.array(VT),F,FT,np.array(G)
_c={}
def target(name):
    if name not in _c:
        i=[];d=[]
        for l in open(R+'targets/'+name+'.target'):
            t=l.split()
            if len(t)==4 and t[0][0]!='#': i.append(int(t[0])); d.append([float(x) for x in t[1:]])
        _c[name]=(np.array(i,int),np.array(d).reshape(-1,3))
    return _c[name]
def shape(V,mods):
    V=V.copy()
    for n,w in mods.items():
        i,d=target(n); np.add.at(V,i,d*w)
    return V
def delta(n):
    o=np.zeros((19158,3)); i,d=target(n); o[i]+=d; return o
def conv(V): V=np.asarray(V); return np.stack([V[...,0],-V[...,2],V[...,1]],-1)*.1
BASE=load_obj()
RIG=json.load(open(R+'rigs/default.mhskel')); WT=json.load(open(R+'rigs/default_weights.mhw'))['weights']
def joint(V,k): return V[RIG['joints'][k]].mean(0)

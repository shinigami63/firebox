import bpy,bmesh,math
from mathutils import Vector as V, Matrix as M
MATS=['paint','black','steel','brass','red','wood','glass','glow','coal','dark','dial','white','brick','roof','stone','plank','iron','leaf','cream','lamp','canvas','sign','pane','uber','fresh','bark','dust','blade','soot','slack','waste']
SEP=('dial','sign','pane','uber')
import os
SUB=.9      # long faces are cut into pieces of about this length, so that the baked shade has points to sit on
FAR=os.environ.get('FAR')=='1'      # a light version of a building, for when it stands further away
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for m in MATS:
        k=bpy.data.materials.new(m); k.use_nodes=True
class Part:
    def __init__(s,name,origin=(0,0,0),parent=None): s.n=name; s.o=V(origin); s.bm=bmesh.new(); s.used=[]; s.parent=parent; s.ex=[]; s.uv=s.bm.loops.layers.uv.new('UVMap')
    def mi(s,m):
        if m not in s.used: s.used.append(m)
        return s.used.index(m)
    def _add(s,verts,faces,mat,uvs=None):
        i=s.mi(mat); vs=[s.bm.verts.new(V(v)-s.o) for v in verts]; out=[]
        for fi,f in enumerate(faces):
            try: q=s.bm.faces.new([vs[a] for a in f])
            except ValueError: continue
            q.material_index=i; q.smooth=True; out.append(q)
            if uvs:
                for l,a in zip(q.loops,f): l[s.uv].uv=uvs[a]
        return vs,out
    def box(s,c,d,mat,bev=.0,rot=None):
        if FAR:
            bev=0
            if sorted(d)[1]<.085: return [],[]
        x,y,z=[a/2 for a in d]; b=min(bev,x*.9,y*.9,z*.9); R=rot.to_3x3() if rot else M.Identity(3); C=V(c)
        if b<=0:
            v=[(i*x,j*y,k*z) for i in(-1,1) for j in(-1,1) for k in(-1,1)]; f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
            return s._add([C+R@V(p) for p in v],f,mat)
        v=[];ix={}
        for i in(-1,1):
            for j in(-1,1):
                for k in(-1,1):
                    for a in range(3):
                        p=[i*(x-b),j*(y-b),k*(z-b)]; p[a]=(i*x,j*y,k*z)[a]; ix[(i,j,k,a)]=len(v); v.append(C+R@V(p))
        f=[]
        for a in range(3):
            u,w=[(1,2),(2,0),(0,1)][a]
            for q in(-1,1):
                def K(p,r):
                    t=[0,0,0]; t[a]=q;t[u]=p;t[w]=r; return ix[(*t,a)]
                L=[K(-1,-1),K(1,-1),K(1,1),K(-1,1)]; f.append(L if q>0 else L[::-1])
        for a in range(3):
            u,w=[(1,2),(2,0),(0,1)][a]
            for p in(-1,1):
                for r in(-1,1):
                    def E_(e,ax):
                        t=[0,0,0]; t[a]=e;t[u]=p;t[w]=r; return ix[(*t,ax)]
                    L=[E_(-1,u),E_(1,u),E_(1,w),E_(-1,w)]; f.append(L if p*r<0 else L[::-1])
        for i in(-1,1):
            for j in(-1,1):
                for k in(-1,1):
                    L=[ix[(i,j,k,0)],ix[(i,j,k,1)],ix[(i,j,k,2)]]; f.append(L if i*j*k>0 else L[::-1])
        return s._add(v,f,mat)
    def lathe(s,prof,c,axis,mat,seg=24,a0=0,a1=2*math.pi,uvcap=False):
        """prof: [(dist along axis, radius)]"""
        if FAR: seg=min(seg,7) if a1-a0>4 else min(seg,4)
        ax=V(axis).normalized(); up=V((0,0,1)) if abs(ax.z)<.9 else V((1,0,0)); e1=ax.cross(up).normalized(); e2=ax.cross(e1); C=V(c); v=[];f=[]
        full=abs(a1-a0-2*math.pi)<1e-6; n=seg if full else seg+1
        for h,r in prof:
            for i in range(n):
                a=a0+(a1-a0)*i/seg; v.append(C+ax*h+(e1*math.cos(a)+e2*math.sin(a))*max(r,1e-4))
        for j in range(len(prof)-1):
            for i in range(seg):
                k=(i+1)%n; f.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
        r=s._add(v,[q[::-1] for q in f],mat); return r
    def cyl(s,a,b,r,mat,seg=16,r2=None,bev=0):
        if FAR and r<.035: return [],[]
        a,b=V(a),V(b); L=(b-a).length; r2=r if r2 is None else r2
        p=[(0,0),(0,r-bev),(bev,r),(L-bev,r2),(L,r2-bev),(L,0)] if bev else [(0,0),(0,r),(1e-5,r),(L-1e-5,r2),(L,r2),(L,0)]
        return s.lathe(p,a,b-a,mat,seg)
    def tube(s,pts,r,mat,seg=8,fil=0):
        if FAR:
            if r<.035: return [],[]
            seg=4; fil=0
        P=[V(p) for p in pts]
        if fil:
            Q=[P[0]]
            for i in range(1,len(P)-1):
                a,b,c=P[i-1],P[i],P[i+1]; f=min(fil,(a-b).length*.45,(c-b).length*.45); p,q=b+(a-b).normalized()*f,b+(c-b).normalized()*f
                Q+=[p.lerp(b,t).lerp(b.lerp(q,t),t) for t in(0,.25,.5,.75,1)]
            P=Q+[P[-1]]
        v=[];f=[]; prev=None
        for i,p in enumerate(P):
            d=((P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized())
            if prev is None: u=d.cross(V((0,0,1)) if abs(d.z)<.9 else V((1,0,0))).normalized()
            else: u=(prev-d*prev.dot(d)).normalized()
            prev=u; w=d.cross(u)
            for k in range(seg): a=2*math.pi*k/seg; v.append(p+(u*math.cos(a)+w*math.sin(a))*r)
        for i in range(len(P)-1):
            for k in range(seg): q=(k+1)%seg; f.append((i*seg+k,i*seg+q,(i+1)*seg+q,(i+1)*seg+k))
        f.append(tuple(range(seg))[::-1]); f.append(tuple(range((len(P)-1)*seg,len(P)*seg))); return s._add(v,f,mat)
    def poly(s,pts,ext,mat):
        """extrude planar polygon pts by vector ext"""
        e=V(ext); n=len(pts); P=[V(p) for p in pts]; nor=sum(((P[i]-P[0]).cross(P[(i+1)%n]-P[0]) for i in range(1,n-1)),V())
        if nor.dot(e)>0: P=P[::-1]
        v=P+[p+e for p in P]; f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n)for i in range(n)]
        return s._add(v,f,mat)
    def quad(s,p,mat,uv=((0,0),(1,0),(1,1),(0,1))): r=s._add(p,[(0,1,2,3)],mat,uv); s.ex+=r[1]; return r
    def rivets(s,pts,nor,mat,r=.018):
        if FAR: return
        n=V(nor).normalized(); u=n.cross(V((0,0,1)) if abs(n.z)<.9 else V((1,0,0))).normalized(); w=n.cross(u)
        for p in pts:
            p=V(p); s._add([p+u*r,p+w*r,p-u*r,p-w*r,p+n*r*.8],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],mat)
    def done(s,sharp=38):
        ex=set(s.ex); bmesh.ops.recalc_face_normals(s.bm,faces=[f for f in s.bm.faces if f not in ex])
        for ax in range(3):
            fs=[f for f in s.bm.faces if len(f.verts)==4 and f.calc_area()>.45]
            es=set(e for f in fs for e in f.edges if e.calc_length()>SUB*1.22 and abs((e.verts[0].co-e.verts[1].co).normalized()[ax])>.7)
            by={}
            for e in es: by.setdefault(min(7,max(1,round(e.calc_length()/SUB)-1)),[]).append(e)
            for c,L in by.items(): bmesh.ops.subdivide_edges(s.bm,edges=[e for e in L if e.is_valid],cuts=c,use_grid_fill=True)
        for e in s.bm.edges:
            if len(e.link_faces)==2:
                if e.link_faces[0].material_index!=e.link_faces[1].material_index or e.calc_face_angle(0)>math.radians(sharp): e.smooth=False
        me=bpy.data.meshes.new(s.n); s.bm.to_mesh(me); ob=bpy.data.objects.new(s.n,me); ob.location=s.o
        for m in s.used: me.materials.append(bpy.data.materials[m])
        bpy.context.scene.collection.objects.link(ob); return ob
def finish(parts,path,ao=True,dist=1.2,samples=48,skip=()):
    if FAR: path=path.replace('.glb','_far.glb'); parts=[p for p in parts if p.n not in('inside','load','coal') and not p.n.startswith('swing')]
    obs=[p.done() for p in parts]; sc=bpy.context.scene
    if ao:
        sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=samples
        w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=dist
        for o in obs:
            c=o.data.color_attributes.new('Color','BYTE_COLOR','CORNER'); o.data.color_attributes.active_color=c
        for o in obs:
            if o.name in skip or not o.data.polygons:
                for d in o.data.color_attributes['Color'].data: d.color=(1,1,1,1)
                continue
            bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
            bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
    for o in obs:
        if ao:
            for d in o.data.color_attributes['Color'].data: v=.34+.66*min(1,d.color[0]*1.05); d.color=(v,v,v,1)
    for o in obs:   # encode: R=AO, G=material id ; collapse to a single draw surface
        me=o.data; c=me.color_attributes['Color'] if ao else me.color_attributes.new('Color','FLOAT_COLOR','CORNER')
        vals=[d.color[0] for d in c.data] if ao else [1]*len(me.loops); me.color_attributes.remove(c); c=me.color_attributes.new('Color','FLOAT_COLOR','CORNER'); me.color_attributes.active_color=c
        names=[m.name for m in me.materials]
        for p in me.polygons:
            n=names[p.material_index]; g=(MATS.index(n)+.5)/32
            for l in p.loop_indices: c.data[l].color=(vals[l],g,0,1)
        keep=[n for n in names if n in SEP]; new=(['uber'] if len(keep)<len(names) else [])+keep; idx=[new.index(names[p.material_index]) if names[p.material_index] in keep else 0 for p in me.polygons]
        me.materials.clear(); [me.materials.append(bpy.data.materials[n]) for n in new]; me.polygons.foreach_set('material_index',idx); me.update()
    for o in obs: 
        for mod in list(o.modifiers): o.modifiers.remove(mod)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_yup=True,export_apply=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_materials='EXPORT',export_animations=False,export_cameras=False,export_lights=False)
    print(path.split('/')[-1],'objects',len(obs),'tris',sum(len(p.vertices)-2 for o in obs for p in o.data.polygons))
    return obs
def preview(path,loc,tgt,res=(1100,620),lens=40,col=None):
    sc=bpy.context.scene; C={'paint':(.03,.09,.05),'black':(.02,.02,.022),'steel':(.45,.45,.46),'brass':(.75,.5,.16),'red':(.45,.04,.02),'wood':(.25,.12,.05),'glass':(.3,.4,.45),'glow':(1,.35,.05),'coal':(.012,.012,.012),'dark':(.05,.05,.05),'dial':(.9,.88,.8),'white':(.8,.8,.76),'brick':(.35,.12,.07),'roof':(.12,.12,.13),'stone':(.35,.33,.3),'plank':(.3,.2,.12),'iron':(.12,.1,.09),'cream':(.75,.68,.5),'lamp':(1,.8,.4),'leaf':(.1,.2,.05),'canvas':(.5,.45,.35),'fresh':(.6,.38,.17),'bark':(.13,.09,.06),'dust':(.62,.42,.2),'blade':(.3,.3,.3),'soot':(.03,.03,.03),'slack':(.02,.02,.02),'waste':(.3,.27,.22)}
    for m in bpy.data.materials:
        b=m.node_tree.nodes.get('Principled BSDF')
        if not b: continue
        c=C.get(m.name.split('.')[0],(.5,.5,.5)); 
        nt=m.node_tree; at=nt.nodes.new('ShaderNodeVertexColor'); at.layer_name='Color'; mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[6].default_value=(*c,1); nt.links.new(at.outputs[0],mx.inputs[7]); nt.links.new(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.28 if m.name.split('.')[0] in('paint','brass','steel') else .6; b.inputs['Metallic'].default_value=1. if m.name.split('.')[0] in('steel','brass') else 0
        if m.name.split('.')[0] in('glow','lamp'): b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=3
    sc.render.engine='CYCLES'; sc.cycles.samples=40; sc.render.resolution_x,sc.render.resolution_y=res; sc.view_settings.view_transform='AgX'
    w=sc.world or bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.62,.72,.85,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
    if 'sun' not in bpy.data.objects:
        l=bpy.data.lights.new('sun','SUN'); l.energy=4; l.angle=.02; o=bpy.data.objects.new('sun',l); o.rotation_euler=(.8,.2,.5); sc.collection.objects.link(o)
    cam=bpy.data.cameras.new('c'); cam.lens=lens; cam.clip_start=.05; o=bpy.data.objects.new('c',cam); sc.collection.objects.link(o); o.location=loc; o.rotation_euler=(V(tgt)-V(loc)).to_track_quat('-Z','Y').to_euler(); sc.camera=o
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)

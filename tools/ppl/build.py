import sys; sys.path.insert(0,'/root/build/ppl'); from cast import *; import anim, json
O='/root/firebox/people/'; os.makedirs(O,exist_ok=True); SZ=1024
def weights(s,o,bone,tag):
    p=get(o); W=np.zeros((len(p),len(BN))); J=s.J; hz=J['hips'][2]
    def skirt(P,full):
        k=smooth(hz-.02,J['leg2.L'][2],P[:,2])*full; l=smooth(-.09,.09,P[:,0]); w=np.zeros((len(P),len(BN))); kn=smooth(J['leg2.L'][2]+.10,J['leg2.L'][2]-.25,P[:,2])*.55; w[:,BI['hips']]=1-k; w[:,BI['leg1.L']]=k*l*(1-kn); w[:,BI['leg1.R']]=k*(1-l)*(1-kn); w[:,BI['leg2.L']]=k*l*kn; w[:,BI['leg2.R']]=k*(1-l)*kn; return w
    if bone in BI: W[:,BI[bone]]=1
    elif bone=='lip': W[:,BI['head']]=1
    elif bone=='neckc': k=smooth(J['neck'][2]-.02,J['neck'][2]+.05,p[:,2]); W[:,BI['neck']]=k*.8; W[:,BI['chest']]=1-k*.8
    else:
        kn=3 if bone=='skin' else 10
        for i,q in enumerate(p):
            for _,j,d in s.kd.find_n(Vector(q),kn): W[i]+=W0[j]/(d+.004)
        if tag in('top','skirt'):
            sk=skirt(p,.72 if tag=='skirt' else .85); arm=sum(W[:,BI[b]] for b in BN if b[:3] in('arm','han','cla'))/np.maximum(W.sum(1),1e-9); k=(smooth(hz+.03,hz-.05,p[:,2])*(arm<.05))[:,None]; W=W/W.sum(1,keepdims=True)*(1-k)+sk*k
        if bone=='skin' and tag=='headm': pass
    W/=W.sum(1,keepdims=True); 
    for i in range(len(p)): t=np.argsort(W[i])[:-4]; W[i][t]=0
    W/=W.sum(1,keepdims=True); return W
def shapes(s,o,tag):
    p=get(o); n=nor(o); D={k:np.zeros((len(p),3)) for k in s.shapes}
    if tag in('headm','moustache'):
        kd=KDTree(13380); [kd.insert(Vector(q),i) for i,q in enumerate(s.V[:13380])]; kd.balance()
        for i,q in enumerate(p):
            c=[(j,d) for _,j,d in kd.find_n(Vector(q),12) if tag=='moustache' or s.N[j]@n[i]>.25][:3] or [(j,d) for _,j,d in kd.find_n(Vector(q),1)]; w=np.array([1/(d+1e-5) for _,d in c]); w/=w.sum()
            for k in D: D[k][i]=(s.shapes[k][[j for j,_ in c]]*w[:,None]).sum(0)
        if tag=='moustache': 
            for k in D: D[k]*=.7
    return D
def emit(o,ch):
    m=bpy.data.materials.new('e'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); a=t.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; e=t.nodes.new('ShaderNodeEmission'); u=t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(a.outputs[ch],e.inputs[0]); t.links.new(e.outputs[0],u.inputs[0]); return m
def person(n):
    s,w=make(n); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.use_denoising=False; sc.render.bake.margin=6
    # ---- light mesh: one texture sheet, faces get most of it
    los=[]; data=[]
    top=[(o,get(o)[:,2].min()) for o,_,t in s.lo if t=='top']
    for o,bone,tag in s.lo:
        if tag=='trousers' and top:      # nothing hidden under the coat, so nothing can poke through it
            b=bmesh.new(); b.from_mesh(o.data); z=top[0][1]+.015; bmesh.ops.delete(b,geom=[f for f in b.faces if min(v.co.z for v in f.verts)>z],context='FACES'); b.to_mesh(o.data); b.free()
        if o.data.color_attributes: [o.data.color_attributes.remove(a) for a in list(o.data.color_attributes)]
        b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.triangulate(b,faces=b.faces); b.to_mesh(o.data); b.free(); o.data.materials.clear(); m=bpy.data.materials.new(tag); o.data.materials.append(m); data.append((o.name,weights(s,o,bone,tag),shapes(s,o,tag),tag)); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons)); act(o); 
        for u in list(o.data.uv_layers): o.data.uv_layers.remove(u)
        o.data.uv_layers.new(name='uv'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(72 if tag!='headm' else 80),island_margin=.0); bpy.ops.object.mode_set(mode='OBJECT'); los.append(o)
    cnt=[len(o.data.vertices) for o in los]; tags=[t for *_,t in data]; W=np.concatenate([d[1] for d in data]); SH={k:np.concatenate([d[2][k] for d in data]) for k in s.shapes}
    L=join(los); L.name='person'; act(L); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    mats=[m.name.split('.')[0] for m in L.data.materials]; K={'headm':2.7,'eyes':2.6,'moustache':1.9,'hair':1.1,'hat':1.3,'hands':1.15,'collar':1.3,'tie':1.3,'specs':1.0,'top':1.05,'trousers':.65,'skirt':.65,'shoes':.75,'teeth':.6}; uv=L.data.uv_layers['uv'].data; a=np.empty(len(uv)*2); uv.foreach_get('uv',a); a=a.reshape(-1,2); mi=np.empty(len(L.data.polygons),int); L.data.polygons.foreach_get('material_index',mi); k=np.repeat([K.get(mats[i],1) for i in mi],3); a*=k[:,None]; uv.foreach_set('uv',a.ravel())
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin=.0035,scale=True); bpy.ops.object.mode_set(mode='OBJECT')
    a_=L.data.attributes.new('vid','INT','POINT'); a_.data.foreach_set('value',np.arange(len(L.data.vertices)))
    act(L); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='MATERIAL'); bpy.ops.object.mode_set(mode='OBJECT'); P=[o for o in bpy.context.selected_objects if o.type=='MESH']; parts=[]
    for o in P: parts.append((o.data.materials[o.data.polygons[0].material_index].name.split('.')[0],o))
    for o in s.hi: o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
    img={}
    for ps in('color','rough','normal','ao'):
        I=bpy.data.images.new(ps,SZ,SZ,float_buffer=True); I.colorspace_settings.name='Non-Color'; img[ps]=I
        for o in P: o.hide_render=True
        for o in P:
            for m in o.data.materials: 
                if m: m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=I; m.node_tree.nodes.active=t
        for tag,o in parts:
            H=[h for h in s.hi if s.tag.get(h.name)==tag]
            for h in s.hi: h.hide_render=ps in('color','rough') and h not in H
            for h in H: h.data.materials.clear(); h.data.materials.append(emit(h,0 if ps!='rough' else 1))
            sc.cycles.samples={'ao':20,'normal':2}.get(ps,3); o.hide_render=False; bpy.ops.object.select_all(action='DESELECT'); [h.select_set(True) for h in H]; o.select_set(True); bpy.context.view_layer.objects.active=o
            ext={'headm':.004,'eyes':.002,'moustache':.004,'collar':.004,'specs':.002,'tie':.006,'hands':.004,'top':.016,'skirt':.014}.get(tag,.010)
            bpy.ops.object.bake(type={'color':'EMIT','rough':'EMIT','normal':'NORMAL','ao':'AO'}[ps],use_selected_to_active=True,cage_extrusion=ext,max_ray_distance=ext*2.4,use_clear=False,margin=6); o.hide_render=True
    def px(k): a=np.empty(SZ*SZ*4,np.float32); img[k].pixels.foreach_get(a); return a.reshape(SZ,SZ,4)[::-1]
    c=np.clip(px('color')[...,:3],0,1); ao=np.clip(px('ao')[...,:1],0,1); c=c*(1-.72*(1-ao)); c=np.where(c<.0031308,c*12.92,1.055*np.clip(c,1e-6,1)**(1/2.4)-.055); r=np.clip(px('rough')[...,:1],.05,1); from PIL import Image
    Image.fromarray((np.concatenate([c,r],-1)*255+.5).astype(np.uint8)).save(O+n+'.png'); Image.fromarray((np.clip(px('normal')[...,:3],0,1)*255+.5).astype(np.uint8)).save(O+n+'_n.png')
    # ---- back together, with bones, face shapes and clips
    L=join(P); vid=np.empty(len(L.data.vertices),int); L.data.attributes['vid'].data.foreach_get('value',vid); L.data.attributes.remove(L.data.attributes['vid']); L.data.materials.clear(); L.data.materials.append(bpy.data.materials.new('person')); L.data.polygons.foreach_set('material_index',[0]*len(L.data.polygons))
    for h in s.hi: bpy.data.objects.remove(h)
    W=W[vid]; base=get(L); L.shape_key_add(name='Basis')
    for k in SH: q=L.shape_key_add(name=k); q.data.foreach_set('co',(base+SH[k][vid]).ravel())
    ar=bpy.data.armatures.new('rig'); A=bpy.data.objects.new('rig',ar); bpy.context.collection.objects.link(A); act(A); bpy.ops.object.mode_set(mode='EDIT')
    for b,p in BONES: e=ar.edit_bones.new(b); e.head=Vector(s.J[b]); e.tail=e.head+Vector((0,.06,0)); e.roll=0; e.parent=ar.edit_bones[p] if p else None
    bpy.ops.object.mode_set(mode='OBJECT')
    for i,b in enumerate(BN):
        g=L.vertex_groups.new(name=b); 
        for v in np.nonzero(W[:,i]>.004)[0]: g.add([int(v)],float(W[v,i]),'REPLACE')
    L.parent=A; m=L.modifiers.new('a','ARMATURE'); m.object=A
    rest={b:s.J[b].tolist() for b in s.J}; json.dump({'eye':s.J['eye.L'][2],'height':s.H,'tris':len(L.data.polygons)},open(O+n+'.json','w')); print(n,'tris',len(L.data.polygons),'verts',len(L.data.vertices))
    bpy.ops.export_scene.gltf(filepath=O+n+'.glb',export_format='GLB',export_yup=True,export_animations=False,export_morph=True,export_morph_normal=False,export_skins=True,export_materials='PLACEHOLDER',export_tangents=False,use_selection=False,export_normals=True)
CL={'walk':('007/07_01',{'walk':True}),'idle':('040/40_10',{'calm':.55,'win':(9,0)}),'idle2':('040/40_11',{'calm':.6,'win':(9,0)}),'talk':('018/18_08',{'calm':.85,'win':(9,1)}),'talk2':('019/19_08',{'calm':.85,'win':(9,1)})}
def clips():
    s=Person('master',macro('male',.45,'maxweight')); ar=bpy.data.armatures.new('rig'); A=bpy.data.objects.new('rig',ar); bpy.context.collection.objects.link(A); act(A); bpy.ops.object.mode_set(mode='EDIT')
    for b,p in BONES: e=ar.edit_bones.new(b); e.head=Vector(s.J[b]); e.tail=e.head+Vector((0,.06,0)); e.roll=0; e.parent=ar.edit_bones[p] if p else None
    bpy.ops.object.mode_set(mode='OBJECT'); A.animation_data_create()
    for k,(f,a) in CL.items():
        Q,off,fps=anim.clip(f,s.J,**a); act_=bpy.data.actions.new(k); act_.use_fake_user=True; A.animation_data.action=act_; bpy.context.scene.render.fps=20
        for b in BN:
            pb=A.pose.bones[b]; pb.rotation_mode='QUATERNION'
            for i,q in enumerate(Q[b]): pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=i)
            if b=='hips':
                for i,v in enumerate(off): pb.location=Vector(v); pb.keyframe_insert('location',frame=i)
        print(k,round(len(off)/fps,2),'s')
    bpy.ops.export_scene.gltf(filepath=O+'clips.glb',export_format='GLB',export_yup=True,export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=False,export_optimize_animation_size=True)
if __name__=='__main__':
    for n in sys.argv[1:]: clips() if n=='clips' else person(n)

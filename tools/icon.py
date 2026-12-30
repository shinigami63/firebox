import sys; sys.argv=['x']
from kit import *
reset(); bpy.ops.import_scene.gltf(filepath='/root/firebox/models/loco.glb')
import numpy as np
P={0:(.05,.20,.10,.25,0),1:(.02,.02,.022,.35,0),2:(.55,.55,.57,.25,1),3:(.9,.58,.18,.2,1),4:(.5,.05,.025,.4,0),5:(.3,.15,.08,.7,0),6:(.1,.12,.13,.1,0),16:(.06,.055,.05,.6,.3),18:(.7,.62,.45,.5,0),19:(1,.8,.45,.4,0)}
for o in [o for o in bpy.data.objects if o.type=='MESH']:
    me=o.data; ca=me.color_attributes[0]; ids=[]; mats={}
    base=len(me.materials)
    for p in me.polygons:
        if me.materials[p.material_index].name.startswith('uber'): i=int(ca.data[p.loop_start].color[1]*32)
        else: continue
        if i not in mats:
            m=bpy.data.materials.get(f'i{i}') or bpy.data.materials.new(f'i{i}'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; c=P.get(i,(.05,.05,.05,.6,0)); b.inputs['Base Color'].default_value=(*c[:3],1); b.inputs['Roughness'].default_value=c[3]; b.inputs['Metallic'].default_value=c[4]
            if i==19: b.inputs['Emission Color'].default_value=(1,.75,.35,1); b.inputs['Emission Strength'].default_value=40
            me.materials.append(m); mats[i]=len(me.materials)-1
        p.material_index=mats[i]
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=96; sc.render.resolution_x=sc.render.resolution_y=864; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.render.film_transparent=True
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,.55,.32,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
def L(t,e,loc,tgt,col,sz):
    l=bpy.data.lights.new('l',t); l.energy=e; l.color=col; 
    if t=='AREA': l.size=sz
    o=bpy.data.objects.new('l',l); o.location=loc; o.rotation_euler=(V(tgt)-V(loc)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
L('AREA',2600,(9,7,7),(3,0,2.5),(1,.6,.3),4); L('AREA',1500,(12,-6,3),(4,0,2.3),(1,.92,.8),5); L('AREA',1800,(-2,-5,9),(2,0,3),(1,.45,.2),4)
cam=bpy.data.cameras.new('c'); cam.lens=50; o=bpy.data.objects.new('c',cam); sc.collection.objects.link(o); o.location=(15.5,-5.0,2.0); o.rotation_euler=(V((4.3,0,2.45))-V(o.location)).to_track_quat('-Z','Y').to_euler(); sc.camera=o; sc.render.filepath='/tmp/icon_fg.png'; bpy.ops.render.render(write_still=True)

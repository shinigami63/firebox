# render photo-scanned trees to impostor cards (albedo*AO, alpha)
import bpy,sys,math
from mathutils import Vector
def setup():
    sc=bpy.context.scene
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=24; sc.cycles.use_denoising=False
    sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.cycles.max_bounces=2; sc.cycles.transparent_max_bounces=24
    w=bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.25
    for l in [o for o in bpy.data.objects if o.type=='LIGHT']: bpy.data.objects.remove(l)
    return sc
def shot(blend,name,out,res,angles):
    bpy.ops.wm.open_mainfile(filepath=blend); sc=setup()
    ob=bpy.data.objects[name]
    for o in list(bpy.data.objects):
        if o is not ob: bpy.data.objects.remove(o)
    for c in list(ob.users_collection): c.objects.unlink(ob)
    sc.collection.objects.link(ob); ob.hide_render=False; ob.location=(0,0,0)
    bpy.context.view_layer.update()
    bb=[ob.matrix_world@Vector(c) for c in ob.bound_box]
    zs=[b.z for b in bb]; h=max(zs)-min(zs); cx=0; r=max(max(abs(b.x),abs(b.y)) for b in bb)
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
    cam.type='ORTHO'; S=max(h,2*r)*1.02; asp=(2*r)/h
    W=res//2 if asp<0.55 else res; H=res
    sc.render.resolution_x=W; sc.render.resolution_y=H; cam.ortho_scale=h*1.02 if H>=W else h*1.02
    cam.sensor_fit='VERTICAL'; cam.clip_end=1000
    for i,a in enumerate(angles):
        co.location=(math.sin(a)*100,-math.cos(a)*100,min(zs)+h/2); co.rotation_euler=(math.pi/2,0,a)
        sc.render.filepath=f'{out}_{i}.png'; bpy.ops.render.render(write_still=True)
    print('DONE',name,'h',round(h,2),'r',round(r,2),W,H)
P='/root/ph/model/'
if __name__=='__main__':
    A=[0,math.pi/2]
    shot(P+'fir_tree_01/fir_tree_01.blend','fir_tree_01_a_LOD1','trees/firA',1024,A)
    shot(P+'fir_tree_01/fir_tree_01.blend','fir_tree_01_b_LOD1','trees/firB',1024,A)
    shot(P+'fir_tree_01/fir_tree_01.blend','fir_tree_01_c_LOD1','trees/firC',1024,A)
    shot(P+'tree_small_02/tree_small_02.blend','tree_small_02_LOD1','trees/leafA',1024,A)
    shot(P+'island_tree_02/island_tree_02.blend','island_tree_02_LOD1','trees/leafB',1024,A)

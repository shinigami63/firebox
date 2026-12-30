import sys; sys.path.insert(0,'/root/build/ppl'); from cast import *
def view(s,out):
    for l in s.lo: l[0].hide_render=True
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.view_settings.view_transform='Standard'; m=bpy.data.materials.new('v'); m.use_nodes=True; a=m.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='c'; b=m.node_tree.nodes['Principled BSDF']; m.node_tree.links.new(a.outputs[0],b.inputs['Base Color']); m.node_tree.links.new(a.outputs[1],b.inputs['Roughness'])
    for o in s.hi: o.data.materials.clear(); o.data.materials.append(m); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.7,.78,.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
    l=bpy.data.lights.new('s','SUN'); l.energy=2.6; l.angle=.1; lo=bpy.data.objects.new('s',l); lo.rotation_euler=(.8,.3,.5); bpy.context.collection.objects.link(lo)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam); sc.camera=cam; cam.data.lens=60; e=s.J['eye.L'][2]
    for i,(pos,tg,rx,ry) in enumerate([((.9,-4.0,1.2),(0,0,.90),400,760),((.28,-1.05,e+.03),(0,-.03,e-.045),560,760),((-.9,-.55,e+.05),(0,-.03,e-.045),500,760)]):
        cam.location=pos; cam.rotation_euler=(Vector(tg)-Vector(pos)).to_track_quat('-Z','Y').to_euler(); sc.render.resolution_x=rx; sc.render.resolution_y=ry; sc.render.filepath='/tmp/pp%d.png'%i; bpy.ops.render.render(write_still=True)
    os.system('convert /tmp/pp0.png /tmp/pp1.png /tmp/pp2.png +append -quality 90 '+out)
if __name__=='__main__':
    for n in sys.argv[1:]: s,w=make(n); view(s,'/tmp/L_%s.jpg'%n); print(n,sum(len(l[0].data.polygons) for l in s.lo))

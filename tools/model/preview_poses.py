import os,bpy,sys,json,math,struct,numpy as np
a=sys.argv[sys.argv.index('--')+1:]; sys.path.insert(0,a[0])
from glblib import Glb
g=Glb(a[1]); data=json.load(open(a[2])); out=a[3]; views=a[4].split(','); cols=int(a[5]); W0,H0=int(a[6]),int(a[7]); caps=len(a)>8 and 'c' in a[8]
pr=g.j['meshes'][0]['primitives'][0]; at=pr['attributes']
P=g.acc(at['POSITION']).astype(float); UV=g.acc(at['TEXCOORD_0']); J=g.acc(at['JOINTS_0']); W=g.acc(at['WEIGHTS_0']); F=g.acc(pr['indices']).reshape(-1,3)
open(os.path.join(a[3],'color.png'),'wb').write(g.img(0))
names=[g.j['nodes'][k]['name'] for k in g.j['skins'][0]['joints']]; rest=np.array([data['Rest'][n] for n in names])
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
me=bpy.data.meshes.new('m'); me.from_pydata(P.tolist(),[],F.tolist()); me.polygons.foreach_set('use_smooth',[True]*len(F))
uv=me.uv_layers.new(); li=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li); u=UV[li].copy(); u[:,1]=1-u[:,1]; uv.data.foreach_set('uv',u.ravel())
mat=bpy.data.materials.new('s'); mat.use_nodes=True; nt=mat.node_tree; n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(os.path.join(a[3],'color.png')); nt.nodes.active=n; me.materials.append(mat)
# eixos: Roblox (x,y,z) -> Blender (x,-z,y)
def cv(p): return np.stack([p[:,0],-p[:,2],p[:,1]],1)
ob=bpy.data.objects.new('m',me); sc.collection.objects.link(ob)
def solid(nm,c): 
  m=bpy.data.materials.new(nm); m.diffuse_color=c; return m
def add(o,m): o.data.materials.append(m); return o
bpy.ops.mesh.primitive_uv_sphere_add(radius=.19); eye=add(bpy.context.object,solid('e',(1,.1,.05,1)))
bpy.ops.mesh.primitive_plane_add(size=60); add(bpy.context.object,solid('g',(.25,.27,.3,1)))
gray=solid('d',(.4,.45,.5,1))
for x,z,sx,sz in((-3.2,4,.2,4),(3.2,4,.2,4),(0,8.2,3.4,.2)):
  bpy.ops.mesh.primitive_cube_add(size=2,location=(x,-3.5,z)); o=add(bpy.context.object,gray); o.scale=(sx,.1,sz)
bpy.ops.mesh.primitive_cube_add(size=1,location=(-4.2,-3,2.5)); o=add(bpy.context.object,solid('h',(.2,.5,.8,1))); o.scale=(1.6,.8,5)
sc.render.engine='BLENDER_WORKBENCH'; sh=sc.display.shading; sh.light='STUDIO'; sh.color_type='TEXTURE'; sh.show_cavity=True; sh.show_shadows=True
sc.render.resolution_x=W0; sc.render.resolution_y=H0; sc.display.render_aa='FXAA'
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=10
V={'f':0,'q':.65,'s':-math.pi/2,'b':math.pi-.6}
sc.world=bpy.data.worlds.new('w'); sc.world.color=(.12,.13,.15); sh.background_type='WORLD'
tiles=[]; capo=[]
for smp in data['Samples']:
  M=np.array([smp['Bones'][n] for n in names]); T=M[:,:3]; R=M[:,3:].reshape(-1,3,3)
  X=np.zeros_like(P)
  for k in range(4):
    j=J[:,k]; X+=W[:,k:k+1]*(np.einsum('nij,nj->ni',R[j],P-rest[j])+T[j])
  me.vertices.foreach_set('co',cv(X).ravel()); me.update()
  e=np.array([smp['Eye'][:3]]); eye.location=cv(e)[0]
  print('%-18s olho y=%.2f z=%.2f | topo %.2f | chao %.2f | frente %.2f tras %.2f | lado %.2f'%(smp['Label'],e[0,1],e[0,2],X[:,1].max(),X[:,1].min(),X[:,2].min(),X[:,2].max(),abs(X[:,0]).max()))
  for o in capo: bpy.data.objects.remove(o)
  capo=[]
  C=np.array(smp['Capsules']); d2=np.full(len(X),9.)
  for c in C:
    A,B,r=c[:3],c[3:6],c[6]; ab=B-A; t=np.clip(((X-A)@ab)/max(ab@ab,1e-9),0,1); d2=np.minimum(d2,np.linalg.norm(X-(A+t[:,None]*ab),axis=1)-r)
    if caps:
      for q in np.linspace(0,1,6 if ab@ab>1e-6 else 1):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r,segments=12,ring_count=8,location=cv((A+ab*q)[None])[0]); o=bpy.context.object; o.display_type='WIRE'; add(o,solid('k',(0,1,.3,.35))); capo.append(o)
  if caps: print('   fora da area de acerto: %.1f%% dos vertices, maximo %.2f'%(100*(d2>0).mean(),d2.max()))
  for v in views:
    an=V[v]; cam.location=(math.sin(an)*30+.0,-(-math.cos(an))*-30-(-0),4.1); cam.location=(math.sin(an)*30, math.cos(an)*30,4.1); cam.rotation_euler=(math.pi/2,0,math.pi-an)
    sc.render.filepath=out+'/t.png'; bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(out+'/t.png',check_existing=False); px=np.empty(W0*H0*4,np.float32); im.pixels.foreach_get(px); tiles.append(px.reshape(H0,W0,4)); bpy.data.images.remove(im)
rows=-(-len(tiles)//cols); sheet=np.zeros((rows*H0,cols*W0,4),np.float32); sheet[...,3]=1
for i,t in enumerate(tiles): r,c=divmod(i,cols); y=(rows-1-r)*H0; sheet[y:y+H0,c*W0:(c+1)*W0]=t
im=bpy.data.images.new('s',cols*W0,rows*H0); im.pixels.foreach_set(sheet.ravel()); im.filepath_raw=out+'/sheet.png'; im.file_format='PNG'; im.save()

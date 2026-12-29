"""Prepara o modelo do Observador para o Roblox: esqueleto enxuto, ossos sem rotação e escala em studs.

Uso, na raiz do projeto: python tools/model/build_observer.py ORIGINAL.glb tools/model PASTA_DE_SAIDA
O original é o "Lesser Cyclops Variant Rig" (ver CREDITOS.md). Imprime as juntas para ObserverPose.
"""
import sys; sys.path.insert(0,sys.argv[2])
from glblib import *
import re,os
src,_,out=sys.argv[1:4]; S=8.6/77.7725
g=Glb(src); a=g.j['meshes'][0]['primitives'][0]; at=a['attributes']
P=g.acc(at['POSITION'])*S; N=g.acc(at['NORMAL']); T=g.acc(at['TANGENT']); UV=g.acc(at['TEXCOORD_0']); J=g.acc(at['JOINTS_0']).astype(int); W=g.acc(at['WEIGHTS_0']).astype(float); IX=g.acc(a['indices']).ravel()
sk=g.j['skins'][0]; I=g.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
names=[re.sub(r'_\d+$','',g.j['nodes'][k]['name']) for k in sk['joints']]; pos={n:np.linalg.inv(m)[:3,3]*S for n,m in zip(names,I)}
def side(n,s): return n+'.'+s
bones=[('Pelvis',None,'Pelvis')]; par='Pelvis'
for n in ['Spine1','Spine2','Spine3','Spine4','Chest','Neck1','Neck2','Neck3','Neck4','Head','jaw']:
  bones.append((n.capitalize(),par,n)); par=n.capitalize()
F=[('Index','IndexFinger'),('Middle','MFinger'),('Ring','RingFinger'),('Pinky','Pinky')]
for s,L in (('L','Left'),('R','Right')):
  par='Chest'
  for n in ['Shoulder','UpperArm','Elbow','ForeArm','Hand']: bones.append((L+n,par,side(n,s))); par=L+n
  for new,o in F: bones+= [(L+new+'1',L+'Hand',side(o+'1',s)),(L+new+'2',L+new+'1',side(o+'2',s))]
  bones+=[(L+'Thumb1',L+'Hand',side('Thumb2',s)),(L+'Thumb2',L+'Thumb1',side('Thumb3',s))]
  par='Pelvis'
  for n in ['Thigh','Knee','Shin','Foot','Toes']: bones.append((L+n,par,side(n,s))); par=L+n
merge={}
for s,L in (('L','Left'),('R','Right')):
  merge[side('Pelvis',s)]='Pelvis'; merge[side('Thumb1',s)]=L+'Hand'
  for new,o in F:
    merge[side('PinkyBase' if o=='Pinky' else o+'Base',s)]=L+'Hand'; merge[side(o+'3',s)]=L+new+'2'
idx={b[0]:i for i,b in enumerate(bones)}; m={b[2]:b[0] for b in bones}; m.update(merge)
nb=len(bones); D=np.zeros((len(P),nb))
for c in range(4):
  for v in range(len(P)):
    if W[v,c]>0: D[v,idx[m[names[J[v,c]]]]]+=W[v,c]
o=np.argsort(-D,1)[:,:4]; w=np.take_along_axis(D,o,1); w/=w.sum(1,keepdims=True); o[w==0]=0
B={b[0]:pos[b[2]] for b in bones}
buf=b''; views=[]; accs=[]
def add(x,ct,t,target=None,mm=False):
  global buf
  buf+=b'\0'*(-len(buf)%4); r=x.tobytes(); views.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(r),**({'target':target} if target else {})}); buf+=r
  d={'bufferView':len(views)-1,'componentType':ct,'count':len(x),'type':t}
  if mm: d['min']=x.min(0).tolist(); d['max']=x.max(0).tolist()
  accs.append(d); return len(accs)-1
f=np.float32
A={'POSITION':add(P.astype(f),5126,'VEC3',34962,True),'NORMAL':add(N.astype(f),5126,'VEC3',34962),'TANGENT':add(T.astype(f),5126,'VEC4',34962),'TEXCOORD_0':add(UV.astype(f),5126,'VEC2',34962),'JOINTS_0':add(o.astype(np.uint8),5121,'VEC4',34962),'WEIGHTS_0':add(w.astype(f),5126,'VEC4',34962)}
ii=add(IX.astype(np.uint16),5123,'SCALAR',34963)
ib=np.tile(np.eye(4,dtype=f),(nb,1,1))
for i,b in enumerate(bones): ib[i,:3,3]=-B[b[0]]
ibm=add(ib.transpose(0,2,1).reshape(nb,16).astype(f),5126,'MAT4')
nodes=[]
for n,p,_ in bones:
  t=B[n]-(B[p] if p else 0); nodes.append({'name':n,'translation':[float(x) for x in t],'children':[2+i for i,q in enumerate(bones) if q[1]==n]})
for x in nodes:
  if not x['children']: del x['children']
nodes=[{'name':'Root','children':[2]},{'name':'ObserverBody','mesh':0,'skin':0}]+nodes
os.makedirs(out,exist_ok=True); imgs=[]
import subprocess
TEX=[p for p in ('color.png','metalrough.png','normal.png')]
for i,nm in enumerate(TEX):
  pth=os.path.join(out,nm)
  small=os.path.join(out,'small_'+nm); open(pth,'wb').write(g.img(i)); d=open(small if os.path.exists(small) else pth,'rb').read()
  buf+=b'\0'*(-len(buf)%4); views.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(d)}); buf+=d; imgs.append({'name':nm[:-4],'mimeType':'image/png','bufferView':len(views)-1})
buf+=b'\0'*(-len(buf)%4)
j={'asset':{'version':'2.0','generator':'experiment404','extras':g.j['asset']['extras']},'scene':0,'scenes':[{'nodes':[0,1]}],'nodes':nodes,'meshes':[{'name':'ObserverBody','primitives':[{'attributes':A,'indices':ii,'material':0}]}],'skins':[{'joints':list(range(2,2+nb)),'inverseBindMatrices':ibm,'skeleton':0}],'accessors':accs,'bufferViews':views,'buffers':[{'byteLength':len(buf)}],'images':imgs,'samplers':[{}],'textures':[{'source':i,'sampler':0} for i in range(3)],'materials':[{'name':'ObserverSkin','pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'metallicRoughnessTexture':{'index':1}},'normalTexture':{'index':2}}]}
js=json.dumps(j).encode(); js+=b' '*(-len(js)%4)
open(os.path.join(out,'Observer.glb'),'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(buf))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print(nb,'ossos',len(P),'vertices',len(IX)//3,'tri; perda max de peso',float((1-np.take_along_axis(D,o,1).sum(1)).max()))
for b in bones: print('\t{ "%s", %s, Vector3.new(%.3f, %.3f, %.3f) },'%(b[0],'"%s"'%b[1] if b[1] else 'nil',*(B[b[0]]+0)))
print(P.min(0),P.max(0))

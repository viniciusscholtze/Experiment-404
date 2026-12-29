import json,struct,numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
  def __init__(s,p):
    d=open(p,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; s.j=json.loads(d[20:20+n]); s.b=d[20+n+8:]
  def acc(s,i):
    a=s.j['accessors'][i]; bv=s.j['bufferViews'][a['bufferView']]; t=np.dtype(CT[a['componentType']]); c=NC[a['type']]
    o=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride') or t.itemsize*c
    r=np.lib.stride_tricks.as_strided(np.frombuffer(s.b,np.uint8,offset=o)[:],(a['count'],t.itemsize*c),(st,1)) if a['count'] else None
    return np.frombuffer(r.copy().tobytes(),t).reshape(a['count'],c)
  def img(s,i):
    bv=s.j['bufferViews'][s.j['images'][i]['bufferView']]; o=bv.get('byteOffset',0); return s.b[o:o+bv['byteLength']]

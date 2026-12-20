# Reparent the Biped clavicles from Neck to Spine2 (keeping world transforms),
# so head turns do not drag the arms. Usage: rb_reparent.py in.glb out.glb
import json,struct,sys
import numpy as np
def q2m(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def m2q(m):
    t=np.trace(m)
    if t>0:
        s=np.sqrt(t+1)*2; w=s/4; x=(m[2,1]-m[1,2])/s; y=(m[0,2]-m[2,0])/s; z=(m[1,0]-m[0,1])/s
    elif m[0,0]>m[1,1] and m[0,0]>m[2,2]:
        s=np.sqrt(1+m[0,0]-m[1,1]-m[2,2])*2; w=(m[2,1]-m[1,2])/s; x=s/4; y=(m[0,1]+m[1,0])/s; z=(m[0,2]+m[2,0])/s
    elif m[1,1]>m[2,2]:
        s=np.sqrt(1+m[1,1]-m[0,0]-m[2,2])*2; w=(m[0,2]-m[2,0])/s; x=(m[0,1]+m[1,0])/s; y=s/4; z=(m[1,2]+m[2,1])/s
    else:
        s=np.sqrt(1+m[2,2]-m[0,0]-m[1,1])*2; w=(m[1,0]-m[0,1])/s; x=(m[0,2]+m[2,0])/s; y=(m[1,2]+m[2,1])/s; z=s/4
    return [float(x),float(y),float(z),float(w)]
def local(n):
    M=np.eye(4)
    if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
    S=np.diag(n.get('scale',[1,1,1]))
    M[:3,:3]=q2m(n.get('rotation',[0,0,0,1]))@S
    M[:3,3]=n.get('translation',[0,0,0])
    return M
src,dst=sys.argv[1],sys.argv[2]
b=open(src,'rb').read()
jl=struct.unpack('<I',b[12:16])[0]
j=json.loads(b[20:20+jl]); rest=b[20+jl:]
N=j['nodes']; par={}
for i,n in enumerate(N):
    for c in n.get('children',[]): par[c]=i
def world(i):
    M=local(N[i])
    while i in par: i=par[i]; M=local(N[i])@M
    return M
idx={n.get('name'):i for i,n in enumerate(N)}
sp2=idx['Bip01 Spine2']; neck=idx['Bip01 Neck']
for side in 'LR':
    c=idx[f'Bip01 {side} Clavicle']
    if par[c]!=neck: continue
    W=world(c); P=world(sp2)
    L=np.linalg.inv(P)@W
    sc=np.linalg.norm(L[:3,:3],axis=0)
    N[c].pop('matrix',None)
    N[c]['translation']=[float(v) for v in L[:3,3]]
    N[c]['rotation']=m2q(L[:3,:3]/sc)
    N[c]['scale']=[float(v) for v in sc]
    if np.allclose(sc,1,atol=1e-4): N[c].pop('scale')
    N[neck]['children'].remove(c); N[sp2].setdefault('children',[]).append(c)
js=json.dumps(j,separators=(',',':')).encode()
js+=b' '*((4-len(js)%4)%4)
out=b'glTF'+struct.pack('<II',2,12+8+len(js)+len(rest))+struct.pack('<I',len(js))+b'JSON'+js+rest
open(dst,'wb').write(out)
print('ok',dst)

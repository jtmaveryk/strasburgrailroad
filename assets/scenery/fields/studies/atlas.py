import numpy as np, math,random,zlib,struct,os
from math import sin,cos,pi
from random import uniform as U
random.seed(43); np.random.seed(43)
os.chdir(os.path.dirname(os.path.abspath(__file__)))
def png(file,pixels):
 def pack(x):return struct.pack('>I',x)
 def chunk(s,b):return pack(len(b))+s+b+pack(zlib.crc32(s+b)&0xffffffff)
 h,w,c=pixels.shape
 raw=b''.join(b'\0'+row.tobytes() for row in np.clip(pixels,0,255).astype('uint8')[::-1])
 with open(file+'.png','wb') as f:f.write(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',pack(w)+pack(h)+bytes([8,{4:6,3:2,1:0}[c],0,0,0]))+chunk(b'IDAT',zlib.compress(raw,4))+chunk(b'IEND',b''))
def init(w,h,base=None):
 global W,H,A
 W,H=w,h
 A=np.zeros((H,W,7),dtype=np.float32)
 A[:,:,4]=.85
 if base:A[:,:,:4]=[*base,255]
def blade(p,q,r,width,color,shape=0,rough=.69,n=10):
 # tapered quadratic ribbon with a folded central vein
 x,y=p; dx=2*(q[0]-x); dy=2*(q[1]-y); ax=r[0]-x-dx;ay=r[1]-y-dy
 for j in range(n):
  t=(j+.5)/n
  vx=dx+2*ax*t; vy=dy+2*ay*t; ll=math.hypot(vx,vy)+.0001
  u,v=vx/ll,vy/ll;cx=x+dx*t+ax*t*t;cy=y+dy*t+ay*t*t
  size=width*([(.4+.95*sin(pi*t)**.68)*(1-t)**.72*(.77+.23*cos(t*9+dx)),1-.4*t,sin(pi*t)**.55,1-.84*t][shape])
  rx=abs(v)*size+abs(vx)/n*.56+1;ry=abs(u)*size+abs(vy)/n*.56+1
  x0,x1=int(cx-rx),int(cx+rx)+1;y0,y1=max(0,int(cy-ry)),min(H,int(cy+ry)+1)
  if y0>=y1:continue
  i=np.arange(x0,x1);k=np.arange(y0,y1)[:,None];X=i-cx;Y=k-cy
  across=(Y*u-X*v)/max(.55,size)
  mask=(abs(across)<=1)&(abs(X*u+Y*v)<=ll/n*.55+.55)
  iy,ix=np.nonzero(mask);s=across[iy,ix]
  if not len(s):continue
  if shape==0:
   f=(.76+.34*sin(pi*t*.83))*(1+.075*s+.03*np.sin(s*31)+.17*(abs(s)<.095)-.10*(abs(s)>.86))
   g=.43*np.tanh(s*10)+.17*s+.12*np.cos(31*s)
  else:
   f=(1-.21*s*s+.09*s)*(.89+.16*t);g=.67*s
  m=(iy+y0,(ix+x0)%W)
  A[m[0],m[1],:3]=f[:,None]*color
  A[m[0],m[1],3:]=np.column_stack((np.full(len(g),255),np.full(len(g),rough),-v*g,u*g))
def line(x,y,dx,dy,w,c,sh=1):
 blade((x,y),(x+dx*.5,y+dy*.5),(x+dx,y+dy),w,c,sh,.79,2 if sh==1 else 5)
def save(name):
 rgb=A[:,:,:3]; alpha=A[:,:,3:4]
 Y,X=np.mgrid[:H,:W]; noise=np.random.normal(0,3,(H,W))
 val=1+.036*np.cos(2*pi*(X*3/W+Y*2/H))+.053*np.sin(2*pi*(X*5/W-Y*3/H))+.067*np.sin(2*pi*(X/W-Y/H))
 rgb[:]=rgb*val[:,:,None]+noise[:,:,None]
 if 'Edge' in name:
  rgb[:]*=(.53+.55*np.minimum(1.,Y/H*1.32))[:,:,None]
  filled=A[:,:,3]>0
  for j in range(10):
   for axis,step in ((0,1),(1,1),(0,-1),(1,-1)):
    take=np.roll(filled,step,axis)&~filled
    rgb[take]=np.roll(rgb,step,axis)[take]
    filled|=take
  rgb[~filled]=(63,79,31) if 'Corn' in name else (155,113,54)
 else:
  dist=abs(X-W/2)
  if 'Wheat' in name:rgb[:]*=(1-.30*np.exp(-((dist-44)/9)**2))[:,:,None]
  else:rgb[:]*=(.92+.11*np.cos(2*pi*X/128))[:,:,None]
 for key in 'ABC':
  if 'Corn' in name:
   col={'A':rgb*[.85,.94,.96],'B':rgb*[.91,.89,.94],'C':np.stack([rgb[:,:,1]*1.25,rgb[:,:,1]*.993,rgb[:,:,2]*1.08],axis=2)}[key]
  else:
   col={'A':rgb*[.65,.88,.74],'B':rgb*[.93,.973,1.03],'C':rgb*[1.06,1.099,1.30]}[key]
  png(key+'_'+name+'_Color',np.dstack((col,alpha)) if 'Edge' in name else col)
 normal=A[:,:,5:]+np.random.normal(0,.024,(H,W,2))
 png(name+'_Normal',127.5+127.5*np.dstack((normal,np.sqrt(np.maximum(.01,1-(normal**2).sum(2))))))
 png(name+'_Roughness',(A[:,:,4:5]*255+noise[:,:,None]*1.2))
 print('finished',name,flush=True)
init(2048,512)
for j in range(16):
 x=j*128+U(-26,26);h=U(370,457);lean=U(-38,38);f=U(.85,1.09)
 line(x,-5,lean,h+5,5,[115,134,49])
 for k in range(12):
  t=.1+k*.071;u=x+t*lean;v=h*t
  sg=(-1)**(k+j);length=U(48,159)*(1.15-.64*t)
  c=np.array(random.choice([(91,123,37),(80,117,41),(112,137,42),(61,103,42),(101,133,54)]))*f*(.76+t*.34)
  if k<3 and random.random()<.5:c=np.array([149,125,58])
  blade((u,v),(u+sg*length*U(.09,.94),v+U(37,130)),(u+sg*length,v+U(-129,39)+130*t**4),U(7,15),c,n=25)
  if k==6:
   line(u,v,sg*18,54,11,[118,137,46],2)
   line(u+sg*17,v+51,sg*8,11,4,[160,94,38],3)
 x+=lean
 for k in range(-4,5):
  line(x,h-18,U(3,7)*k,(1-abs(k)*.14)*U(44,71),U(1.2,2.5),[204,164,85],3)
save("CornEdge")
init(2048,512)
for j in range(398):
 x=U(0,W);y=U(264,428)+16*sin(x*.034);lx=U(-62,97);f=U(.72,1.11)
 line(x,-5,lx,y+6,U(1.5,3.5),np.array([188,141,59])*f)
 for k in range(2):
  t=U(.18,.76);u=x+t*lx;v=y*t;d=U(-74,85)
  blade((u,v),(u+d*.51,v+U(60,130)),(u+d,v+U(28,99)),U(2.5,6),np.array([176,130,50])*f,n=5)
 a=lx/205+U(-.22,.22); u=x+lx;v=y
 line(u,v,52*a,52,4,[171,110,45])
 for k in range(9):
  b=5*k;sg=(-1)**k
  line(u+b*a,v+b,sg*5+10*a,11,U(2.5,4.6),np.array([224,175,86])*f,2)
  if k>3:line(u+b*a,v+b,sg*9+26*a,26,.85,[228,185,92])
save("WheatEdge")
# Tile seamless crowns along both axes by duplicating strokes in the vertical gutter
init(1024,1440,[40,58,20])
def repeat(x,y,d,e,i,j,w,c,s=0):
 for k in [y+208]+([y+208-1024] if y>820 else [y+208+1024] if y<204 else []):
  blade((x,k),(x+d,k+e),(x+i,k+j),w,c,s,.65 if s==0 else .84,8 if s==0 else 3)
for layer in range(3):
 for x in range(0,1024,128):
  for y in range(0,1024,54):
   u=x+U(-26,26);v=y+U(-21,21)
   for l in range(6):
    a=U(0,pi*2);r=U(57,122)*(1-.14*layer)
    repeat(u,v,r*.65*cos(a+.37),r*.65*sin(a+.37),r*cos(a),r*sin(a),U(6,13),np.array([91,125,43])*U(.63,1.29)*(.68+layer*.2))
A=A[208:1232];H=1024;save('CornCrown')
init(1024,1440,[118,83,35])
for k in range(15400):
 x=U(0,W);y=U(0,1024);a=.6+.5*sin(x*.023+y*.015)+U(-.88,.88);d=sin(a);e=cos(a);r=U(12,43)
 repeat(x,y,d*r/2,e*r/2,d*r,e*r,U(1.2,4.5),np.array([203,155,74])*U(.63,1.21),2)
A=A[208:1232];H=1024;save('WheatCrown')

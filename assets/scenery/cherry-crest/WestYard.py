# Cherry Crest Adventure Farm / west barnyard. Plan coordinates are studs parallel to rail and uphill.
import bpy, json, os, random, math
from math import *
from mathutils import Vector, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(834)
parts={}; sites={}; batch=0
def define(n):
 global stack
 stack=parts.setdefault(n,[])
def lot(n):
 global batch
 batch=n;sites[n]=[]
def put(label,key,x,y,a=0,h=0):
 sites[batch].append([label,key,x,y,a,h])
def B(x,y,z,w,d,h,k='oak',a=0,b=0,r=0,kind='B',tag=''):
 stack.append([kind,k,x,y,z,w,d,h,a,b,r,tag])
def O(x,y,z,w,d,h,k,a=0):
 B(x,y,z,w,d,h,k,a,0,0,'O')
def C(x,y,z,w,d,k,a=0,b=-90):
 B(x,y,z,w,d,d,k,a,b,0,'C')
def L(u,v,w,k='oak',d=0):
 stack.append(['L',k,*u,*v,w,d])
def board(x,y,z,w,h,s,a=0,col='red'):
 B(x,y,z,w,.19,h,col,a,0,0,'S',s)
def pad(x,y,w,d,k='Ground',a=0):
 stack.append(['P',k,x,y,w,d,a])
def chain(path,kind='F'):
 for (x,y),(u,v) in zip(path,path[1:]):stack.append([kind,'s',x,y,u,v])
def frame(w,d,h,x=0,y=0,n=2):
 for i in range(n+1):
  u=x-w/2+w*i/n
  for k in [-1,1]:
   v=y+k*d/2
   B(u,v,h/2-.35,.46,.46,h+.7,'oak')
   B(u,v,.35,.49,.49,.58,'iron')
   for j in [-1,1]:
    if (i>0 and j<0) or (i<n and j>0): L((u,v,h-2.2),(u+j*2,v,h-.2),.31,'wood')
 for k in [-1,1]:B(x,y+k*d/2,h-.23,w+.48,.48,.53,'wood')
def roof(w,d,h,rise,x=0,y=0,roof='tin',rim='cream',n=9,closed=False):
 l=hypot(d/2,rise);ang=degrees(atan2(rise,d/2))
 for s in [-1,1]:
  v=y+s*d/4
  B(x,v,h+rise/2,w,l+.07,.23,roof,0,0,-s*ang)
  B(x,y+s*d/2,h-.12,w,.18,.39,rim)
  for i in range(n+1):
   u=x+(i/n-.5)*(w-.22)
   B(u,v,h+rise/2+.13,.066,l,.09,'seam' if roof=='tin' else roof,0,0,-s*ang)
  for j in [-1,1]:
   u=x+j*w/2
   B(u,v,h+rise/2-.05,.18,l+.19,.35,rim,0,0,-s*ang)
   if closed: B(u-j*.74,v,h+rise/2-.03,.17,d/2,rise,closed,0 if s>0 else 180,0,0,'W')
 B(x,y,h+rise+.13,w+.27,.37,.18,roof)
def hut(w,d,h,sign,wood='cedar',top='tin',window=True):
 B(0,0,.01,w+.55,d+.55,1.15,'stone')
 B(0,0,h/2+.25,w,d,h-.5,wood)
 for s in [-1,1]:
  for j in [-1,1]: B(j*w/2,s*d/2,h/2,.37,.37,h,'wood')
  B(0,s*d/2,h-.35,w,.35,.5,'wood')
  for i in range(1,int(d)):
   B(s*w/2,-d/2+i,h/2+.2,.1,.14,h-.44,wood)
 for i in range(1,int(w)):
  B(-w/2+i,-d/2,h/2+.2,.14,.12,h-.47,wood)
 roof(w+1.52,d+2.3,h,3.8,roof=top,rim='trim',n=int(w*.65),closed=wood)
 if window:
  for s in [-1,1]:
   xx=s*w*.29; yy=-d/2-.11
   B(xx,yy,5.6,w*.27,.12,3.7,'glass')
   for j in [-1,1]:
    B(xx+j*w*.136,yy-.1,5.6,.17,.18,3.95,'trim')
    B(xx,yy-.1,5.6+j*1.84,w*.27,.2,.19,'trim')
   B(xx,yy-.1,5.6,.085,.12,3.65,'trim')
   B(xx,yy-.45,3.74,w*.31,1.28,.2,'wood')
  door(0,-d/2-.12,3.6)
 if sign: board(0,-d/2-1.26,h-.28,min(w-1,len(sign)*1.08+1),2.03,sign)
def door(x,y,w=4):
 B(x,y,4,w,.24,7.35,'bark')
 for j in [-1,1]:
  B(x+j*w*.5,y-.13,4,.25,.21,7.62,'trim')
  L((x-j*w*.47,y-.14,.55),(x+j*w*.47,y-.14,7.35),.16,'wood')
 B(x,y-.14,7.68,w+.5,.24,.32,'trim')
def steps(x,y,h,w,steps=3):
 for i in range(steps):
  z=h*(i+1)/steps
  B(x,y-(steps-i)*1.05+.53,z/2-.12,w,1.08,z+.24,'wood')
  B(x,y-(steps-i)*1.05+.53,z,w+.24,1.14,.13,'oak')
def pin(x,y,z,k='oak'):
 B(x,y,z/2-.25,.42,.42,z+.5,k)
def postSign(t,w=17,k='red'):
 for j in [-1,1]:pin(j*w*.43,0,10.45)
 B(0,0,10.46,w+2.5,.52,.59,'wood')
 for j in [-1,1]:C(j*w*.39,0,9.83,1.1,.1,'iron')
 board(0,0,8.4,w*.84,2.52,t,0,k)
def radial(x,y,r,i,n):
 a=2*pi*i/n
 return x+cos(a)*r,y+sin(a)*r
def ring(x,y,z,r,k,th=.13,N=14,axis=0):
 def p(i):
  a=2*pi*i/N
  return (x+r*cos(a),y+r*sin(a),z) if axis==0 else ((x,y+r*cos(a),z+r*sin(a)) if axis==1 else (x+r*cos(a),y,z+r*sin(a)))
 for i in range(N):L(p(i),p(i+1),th,k)
def wheels(x,y,z,r,k='cream',axis=0):
 C(x,y,z,.73 if r<1.5 else 1.12,r*2,'rubber',axis,0)
 C(x,y,z,.80 if r<1.5 else 1.18,r*1.26,k,axis,0)
 C(x,y,z,.9 if r<1.5 else 1.26,r*.55,'iron',axis,0)

def seat(x,y,a=0):stack.append(['T','s',x,y,a,0])
def gate(t,w):
 postSign(t,w)
def path(points,w=11,k='Ground'):
 for (x,y),(u,v) in zip(points,points[1:]):
  pad((x+u)/2,(y+v)/2,hypot(x-u,y-v)+w*.55,w,k,degrees(atan2(v-y,u-x)))

def surface(k,rows,c=False):stack.append(['Q',k,rows,c])
def bent(x,y,z,w,d,h,k,slope=0):
 # ridged canvas bands
 for i,j in enumerate([-1,1]):
  B(x,y+j*d/4,z+h/2,w,hypot(d/2,h),.14,k,0,0,-j*degrees(atan2(h,d/2)))
def tire(x,y,z,r,w,k='rubber',axis=0):
 def pt(t,s,r0):
  a=t*tau/22
  return (x+s,y+r0*cos(a),z+r0*sin(a)) if axis==0 else (x+r0*cos(a),y+s,z+r0*sin(a))
 surface(k,[[pt(t,w*s,r*j) for t in range(22)] for s,j in [(-.45,.57),(-.5,.78),(-.42,.92),(-.28,1),(.28,1),(.42,.92),(.5,.78),(.45,.57)]],True)
def blocker(x,y,z,w,d,h,a=0):
 B(x,y,z,w,d,h,'earth',a,0,0,'H')

# Inner loop with its timber pit shed on the west straight
lot(1)
define('loop')
# Tangent continuous, two rail contours with breaks at loading platform
def track(t):
 if t<1:return (-95+t*190,-24,0)
 if t<2:return (95+24*sin((t-1)*pi),-24*cos((t-1)*pi),(t-1)*180)
 if t<3:return (95-190*(t-2),24,180)
 return (-95-24*sin((t-3)*pi),24*cos((t-3)*pi),180+180*(t-3))
for q in range(4):
 n=12 if q%2==0 else 7
 for i in range(n):
  x,y,a=track(q+(i+.5)/n)
  pad(x,y,(190 if q%2==0 else 26*pi)/n+5,19,'Sand',a)
 for s in [-1,1]:
  for i in range(n):
   def edge(t):
    x,y,a=track(t)
    return x-s*8*sin(radians(a)),y+s*8*cos(radians(a))
   if q==2 and s==-1 and 8<=i<=10:continue
   chain([edge(q+i/n),edge(q+(i+1)/n)])
pad(-55,43,54,26)
pad(-56,69,14,47)
pad(-51,99,14,28,'Ground',-15)
put('Country Road Carts','loop',-115,224,39)
define('station')
frame(39,19,10,n=3)
roof(42,22,10,4,roof='tin',rim='wood',closed='cedar',n=23)
for i in [-19.5,-6.5,6.5,19.5]:
 for y in [-9,9]:
  L((i,y,9.6),(i,0,13.7),.29,'wood',.31)
 B(i,0,9.57,.35,19,.38,'wood')
B(0,9.4,1.45,26,.35,2.89,'cedar')
B(0,9.4,3,26,.9,.19,'honey')
board(0,11.26,9.25,23,2.45,'Country Road Carts',180)
board(0,-11.26,9.25,23,2.45,'Country Road Carts')
for j in [-1,1]:
 for a in [-1,1]:B(j*18.9,0,2+a, .3,18,.33,'wood')
chain([(-14,10),(-14,17),(12,17)])
chain([(1,10),(1,13),(-9,13)])
pad(0,13,45,22)
def localpt(x,y,ox=-115,oy=224,rot=39):
 a=radians(rot);return ox+x*cos(a)-y*sin(a),oy+y*cos(a)+x*sin(a)
put('Country Road Carts','station',*localpt(-55,34),39)
for j,k in enumerate(['red','navy']):
 define('surrey'+str(j))
 for y in [-2.63,2.63]:
  C(0,y,1.24,5.7,.26,'iron',0,0)
  for s in [-1,1]:
   x=2.55*s
   tire(x,y,1.2,1.2,.69)
   C(x,y,1.2,.77,1.41,'steel',0,0)
   C(x,y,1.2,.88,.55,'iron',0,0)
   for t in range(5):
    u,z=radial(y,1.2,.46,t,5)
    C(x,u,z,.79,.15,'rubber',0,0)
 B(0,0,1.47,4.7,6.38,.35,k)
 for y in [-.9,1.82]:
  B(0,y,2.35,4.29,1.52,.36,'orange')
  B(0,y+.68,3.08,4.32,.26,1.56,'orange',0,0,-8)
  for s in [-1,1]:
   B(s*1.53,y,1.95,.23,1.31,.85,'iron')
   if y>0:continue
   L((s*2,-2.61,1.6),(s*2,-2.61,5.75),.13,'iron')
   L((s*2,2.61,1.6),(s*2,2.61,5.75),.13,'iron')
  if y<0:
   L((-1,-2.75,1.64),(-1,-2.24,3.42),.17,'iron')
   ring(-1,-2.24,3.42,.65,'rubber',.105,10)
 for i in range(7):
  def stripe(u):
   x=-2.77+.79*(i+u);z=6.27-.062*x*x
   return [(x,-3.42,z),(x,3.42,z),(x,3.42,z-.4-.21*sin(u*pi)),(x,3.3,z-.4-.21*sin(u*pi)),(x,3.3,z-.11),(x,-3.3,z-.11),(x,-3.3,z-.4-.21*sin(u*pi)),(x,-3.42,z-.4-.21*sin(u*pi))]
  surface(k if i%2==0 else 'cream',[stripe(u) for u in [0,.15,.5,.85,1]])
 for s in [-1,1]:
  B(2*s,0,5.73,.19,5.7,.18,'iron')
  B(2*s,0,2.31,.15,5.86,.21,k)
  C(1.54*s,-3.19,1.51,.21,.56,'cream',90,0)
  B(s*1.02,-1.82,1.85,.59,.51,.14,'rubber')
 B(0,-3.31,1.21,5.3,.24,.24,'iron')
 blocker(0,0,1.5,5,6,3)
for i,t in enumerate([.04,.35,.79,1.32,2.23,2.77,2.85,3.61]):
 x,y,a=track(t)
 put('Country Road Carts','surrey'+str(i%2),*localpt(x,y),90+a+39)
define('sign')
postSign('Pedal Cart Rides',21)
put('Country Road Carts','sign',*localpt(-94,41),219)

lot(2)
# Canopied jumping pads, banded vinyl, timber knee walls, steel lattice arches.
define('jump')
pad(0,0,164,84,'Sand')
pad(0,-44,36,20,'Ground')
chain([(-11,-39),(-79,-39),(-79,39),(79,39),(79,-39),(11,-39)])
for x in [-78,-27,27,78]:
 for s in [-1,1]:
  B(x,s*37.8,8.6,.68,.68,18.8,'post')
  B(x,s*37.8,1.4,1.12,1.12,3.35,'stone')
  L((x,s*37.8,11),(x,s*30,19),.43,'steel')
  B(x,s*37.8,17.5,1.32,1.32,.7,'iron')
for s in [-1,1]:
 for z in [16.3,18]:B(0,s*37.8,z,158,.25,.24,'steel')
 for i in range(52):
  L((-78+i*3,s*37.8,16.3 if i%2 else 18),(-75+i*3,s*37.8,18 if i%2 else 16.3),.14,'steel')
for i in range(13):
 x=-78+i*13
 for s in [-1,1]:
  for z in [17.9,16.6]:L((x,s*38,z),(x,0,z+10.2),.21,'steel')
  for j in range(10):L((x,s*3.8*j,26.8-1.02*j+(j%2)*1.3),(x,s*3.8*(j+1),25.78-1.02*j+(1-j%2)*1.3),.128,'seam')
for s in [-1,1]:
 for j in range(4):B(0,s*(j+.5)*9.5,28.18-2.55*(j+.5),158,.13,.16,'steel')
 B(0,19*s,23.32,158,39.55,.14,'net',0,0,-15*s)
for x in [-52,0,52]:
 for s in [-1,1]:
  B(x+s*22,0,.48,.55,65,1.3,'pine')
  B(x,s*32,.48,44,.55,1.3,'pine')
 for j,colr in enumerate(['red','yellow','green','blue','orange','green','yellow','red']):
  def sl(t):
   u=(j+t)/4-1
   f=math.sqrt(max(0.001,1-u**8))
   g=math.sqrt(max(0.001,1-u**4))
   return [(x+f*20.9*copysign(abs(cos(a*pi/16))**.7,cos(a*pi/16)),u*30.5,.45+g*4.1*sin(a*pi/16)**.8) for a in range(17)]+[(x-f*20.9,u*30.5,-.28),(x+f*20.9,u*30.5,-.28)]
  surface(colr,[sl(t) for t in [0,.17,.5,.83,1]])
 for i in range(-3,4):
  blocker(x,i*8,1.92-(abs(i)/3)**4,34,8,4.2)
board(0,-38.40,15.9,26,3.78,'Barnyard Jump')
for s in [-1,1]:
 pin(s*12,-37.83,17.46)
 for j in range(3):seat(s*(24+j*20),-44)
put('Barnyard Jump','jump',-297,585,1)
define('wash')
hut(48,22,11,'',wood='cedar',top='iron',window=False)
for s in [-1,1]:
 door(s*14,-11.2)
 board(s*14,-11.47,8.97,9,1.9,'Women' if s<0 else 'Men',0,'navy')
 for j in [-1,1]:
  B(s*6,-11.22,6+j*1.16,4,.17,.19,'trim')
 B(s*6,-11.15,6,3.9,.12,2.19,'glass')
for j in range(4):
 x=-23+j*15.33
 pin(x,-18,8.87)
 L((x,-18,6.57),(x,-14,9.5),.26,'wood')
B(0,-14.83,9.77,49,9,.26,'iron',0,0,12)
B(0,-18,8.73,47,.4,.5,'wood')
B(0,-15,.15,49,9.9,.68,'stone')
board(0,-18.31,8.91,12,2.2,'Restrooms',0,'navy')
pad(0,-3,55,42)
put('West restrooms','wash',-425,561,90)
define('hayhut')
hut(29,22,10,'Bale Tunnel',wood='red',top='tin',window=False)
for i in [-1,0,1]:
 B(i*8,-11.15,3.22,5.8,.35,6.35,'coal')
 for j in [-1,1]:B(i*8+j*3.05,-11.39,3.23,.31,.3,6.53,'trim')
 B(i*8,-11.39,6.5,6.44,.31,.35,'trim')
for s in [-1,1]:
 for j in range(4):
  B(s*17.4,-8+j*5,1.53,5,4.88,3.21,'straw')
  B(s*17.4,-8+j*5,4.66,4.88,4.9,3.05,'hay')
pad(0,-5,45,38)
put('Straw Bale Tunnel','hayhut',-170,573)
define('stack')
for j in range(5):
 n=9-j*2
 for a in range(n):
  for b in range(n):
   if j<4 and 0<a<n-1 and 0<b<n-1:continue
   x=(a-(n-1)/2)*5.25;y=(b-(n-1)/2)*5.25
   B(x,y,j*2.9+1.32,5.19,5.2,2.93,random.choice(['straw','hay','b28137']),random.uniform(-1,1))
   if b in [0,n-1]:
    for s in [-1,1]:B(x+s*1.42,y,j*2.9+1.35,.055,5.23,2.94,'pine')
pad(0,0,54,54)
put('Straw Bale Tower','stack',-111,570)
define('swings')
for s in [-1,1]:
 for j in [-1,1]:L((s*19,j*6.12,-.9),(s*19,0,14.9),.62,'wood')
 B(s*19,0,9,.3,5.1,.42,'wood')
B(0,0,14.5,40,.64,.68,'oak')
for i in range(4):
 x=i*9.25-13.875;k=['yellow','green','red','orange'][i]
 for s in [-1,1]:
  L((x+s*1.8,0,14.2),(x+s*1.65,0,3.1),.085,'steel')
  for j in range(9):
   a=j*pi/9;b=(j+1)*pi/9
   L((x+s*1.65,2.35*cos(a),3.1+4*sin(a)),(x+s*1.65,2.35*cos(b),3.1+4*sin(b)),.16,k)
 B(x,0,3.15,3.66,4.9,.32,'rubber')
 for s in [-1,1]:B(x,s*2.25,4,3.5,.24,1.73,k)
pad(0,0,46,29,'Sand')
put('Tandem Swings','swings',-46,575,3)

lot(3)
define("bales")
pad(0,0,50,53)
# Four roll tunnels with formed corrugations and wooden guides
for x in [-16.2,-5.4,5.4,16.2]:
 for s in [-1,1]:
  B(x+s*4.33,0,.6,.43,45,1.43,'pine')
  B(x+s*4.33,0,1.27,.47,45,.1,'steel')
 for s in [-1,1]:B(x,s*22,.61,8.33,.37,1.48,'wood')
 for i in range(2):
  y=(-6 if x<0 else 4)+(i-.5)*7.8
  def barrel(r,q):
   return [(x+r*cos(j*tau/22),y+q,3.83+r*sin(j*tau/22)) for j in range(22)]
  rows=[barrel(3.85 if j%2 else 3.75,j*.27-3.51) for j in range(27)]
  surface('iron' if i else 'seam',rows+[barrel(3.48,3.51),barrel(3.48,-3.51)],True)
  for s in [-1,1]:surface('rubber',[barrel(3.81,s*3.58),barrel(3.82,s*3.38),barrel(3.46,s*3.38),barrel(3.46,s*3.58)],True)
for x in [-21,0,21]:pin(x,-22,12)
B(0,-22,11.85,43,.52,.51,'wood')
board(0,-22.4,11,20,2.5,'Round Bale Racers')
put("Round Bale Racers","bales",-228,151,-23)
define("loft")
frame(31,17,9.8,n=3)
roof(34,21,9.8,3.8,roof='iron',rim='wood',closed='cedar',n=17)
for i in range(39):B(-15.2+i*.8,8.38,4.94,.78,.31,9.85,random.choice(['oak','wood','cedar']))
for s in [-1,1]:
 for j in range(20):B(s*15.45,8-j*.84,4.9,.32,.819,9.8,'wood' if j%3 else 'cedar')
B(0,0,.13,31.6,17.5,.49,'stone')
board(0,-10.54,9.5,21,2.57,'West Party Barn')
chain([(-6,-29),(-21,-29),(-21,10),(21,10),(21,-29),(6,-29)])
for i in [-1,1]:
 for j in range(3):seat(i*8,4-j*11,-55)
pad(0,-10,44,43)
blocker(0,8,5,31,.38,10)
for j in [-1,1]:blocker(15.45*j,0,5,.34,17,10)
put("West Party Barn","loft",10,223,25)
define('tractor')
# Curved cast cowling, rear lugs, differential, grille slats, low step and linkage
for s in [-1,1]:
 x=3.37*s
 tire(x,3.7,3.07,3.08,1.48)
 C(x,3.7,3.07,1.53,3.82,'rust',0,0)
 C(x,3.7,3.07,1.68,3.23,'scarlet',0,0)
 C(x,3.7,3.07,1.86,1.26,'iron',0,0)
 for i in range(8):
  u,v=radial(3.7,3.07,.91,i,8)
  C(x,u,v,1.86,.16,'steel',0,0)
 for i in range(18):
  a=tau*i/18
  B(x,3.7+3.06*cos(a),3.07+3.06*sin(a),1.57,.20,.38,'rubber',0,15*s,degrees(a))
 tire(2.36*s,-4.45,1.67,1.66,.86)
 C(2.36*s,-4.45,1.67,.99,2.11,'red',0,0)
 C(2.36*s,-4.45,1.67,1.11,1.38,'rust',0,0)
 B(s*2.27,3.4,5.1,.22,4,3.67,'red')
 B(s*2.79,3.51,6.89,1.22,3.82,.16,'red')
 B(1.85*s,1.7,2.1,1.27,2.62,.23,'iron')
 B(1.32*s,-2.6,4.85,.18,6.04,.31,'cream')
 C(s*1.63,-.28,5.27,.56,.91,'iron',90,0)
 C(s*1.63,-.58,5.27,.12,.72,'cream',90,0)
 for i in range(4):C(1.15*s,-1.5-i*.47,3.66,1.66,.39,'rust')
for y,z,w in [(3.7,3.07,7.37),(-4.45,1.67,5.23)]:C(0,y,z,w,.42,'iron',0,0)
B(0,-.6,2.53,2.13,10.3,1.68,'red')
surface('scarlet',[[(x,y,z) for x,z in [(-1.39,4.3),(-1.39,5.31),(-1.16,5.74),(-.77,5.93),(.77,5.93),(1.16,5.74),(1.39,5.31),(1.39,4.3)]] for y in [-5.83,.4]])
B(0,-5.61,3.54,2.78,.45,2.8,'red')
B(0,-5.92,4.06,2.4,.18,2.84,'coal')
for j in range(13):B(0,-6.057,2.76+.216*j,2.35,.14,.086,'scarlet')
B(0,-6.08,2.15,3.1,.62,.46,'iron')
C(-.76,-2,7.26,3.85,.27,'iron')
C(-.76,-2,7.39,1.98,.51,'steel')
C(.71,-3.67,6.07,.39,.59,'rust')
L((0,.22,4.4),(0,1.53,6.58),.24,'iron')
ring(0,1.53,6.58,1.23,'rubber',.15,14)
for i in range(3):L((0,1.53,6.58),(*radial(0,1.53,1.23,i,3),6.58),.11,'iron')
C(0,3.59,3.8,2.34,.48,'iron')
O(0,3.52,5.05,3,2.46,.68,'bark')
B(0,4.61,5.83,2.72,.39,1.65,'bark',0,0,-9)
blocker(0,0,2.6,4.3,11,5)
pad(0,0,12,16)
for i in range(5):put("Tractor Display","tractor",88.2+i*13.4,260+7.5*i,29)
define("museum")
chain([(-37,-10),(-37,11),(37,11),(37,-10)])
for j in [-1,1]:chain([(j*37,-10),(j*21,-10)])
for i in [-1,1]:pin(i*9,-10,10)
board(0,-10.36,9.19,20,2.72,"Tractor Display")
put("Tractor Display","museum",115,275,29)
define('shaker')
for s in [-1,1]:
 for j in [-1,1]:
  L((s*10.7,j*8,-.73),(s*10,0,22),.76,'steel')
  B(s*10.66,j*7.98,0,1.45,1.47,1.37,'stone')
 B(s*10.51,0,6.4,.39,11.5,.4,'iron')
 for x in [-6,6]:L((x,0,21.48),(x,s*3,3.33),.13,'iron')
B(0,0,21.85,23,.77,.72,'steel')
for i in range(19):
 a=i*pi/18
 B(0,3.11*cos(a),4.35-2.37*sin(a),13.1,.49,.32,'yellow',0,0,90+degrees(a))
for s in [-1,1]:
 for i in range(13):
  a=i*pi/13;b=(i+1)*pi/13
  L((s*6,3.13*cos(a),4.35-2.5*sin(a)),(s*6,3.13*cos(b),4.35-2.5*sin(b)),.29,'iron')
pad(0,0,28,34,'Sand')
chain([(-14,-9),(-14,15),(14,15),(14,-9)])
board(0,0,21.12,14,2.53,"Giant Swing")
put('Giant Swing','shaker',199,313,44)
define('piano')
frame(30,9,9,n=2)
roof(32,12,9,3.05,n=16,closed='cedar')
B(0,4,4.42,30,.32,8.8,'cedar')
for j in range(16):
 x=.76*j+.93
 B(x,2.81,3.57,.706,2.5,4.1,'cream')
 if j%7 not in [2,6]:B(x+.39,1.38,4.12,.41,.35,2.91,'black')
 C(x,3.56,6.7,.15,.52,['red','blue','yellow'][j%3],90,0)
for j in range(4):
 for i in range(3):
  x=-12.4+i*4.33;z=1.35+1.92*j
  C(x,3.41,z,.5,1.79,'red',90,0)
  C(x,3.08,z,.2,1.36,'black',90,0)
  B(x,2.1,z-.76,2.25,2.19,.16,'wood')
board(7.3,-6.16,8.65,14.2,2.14,'Farm Sounds Piano')
board(-7.5,-6.16,8.65,13.74,2.14,'Wall Ball')
pad(0,-4,36,20)
blocker(0,3.1,4,30,1.3,8)
put("Wall Ball and Farm Sounds Piano","piano",-144,51,180)

lot(4)
def gallery(n,t):
 w=11*n;frame(w,13,10.6,n=n)
 roof(w+2,15.4,10.6,3,roof='tin',rim='wood',n=n*6,closed='cedar')
 for j in range(n):
  u=w*(j+.5)/n-w/2
  B(u,6.5,1.7,10.9,.62,3.47,'cedar')
  B(u,6.5,3.45,11,2.48,.28,'oak')
  for i in range(1,9):B(u+11*(i/9-.5),6.15,1.66,.13,.15,3.28,'wood')
 for s in [-1,1]:
  for z in [1.2,3.1]:B(s*w/2,0,z,.21,13,.3,'wood')
 board(0,-7.81,10,min(w-1,25),2.66,t)
 pad(0,-2,w+6,25)
 blocker(0,6.5,1.81,w,1.45,3.72)
define('apple')
gallery(6,"Apple Blasters")
for i in range(6):
 x=(i-2.5)*11
 C(x,6.5,3.96,.79,2.35,'steel')
 B(x,6.52,5.33,2.05,2.86,2.5,'cream')
 B(x,4.96,5.32,1.75,.35,2.07,'pine')
 for s in [-1,1]:B(x+s*.86,4.52,5.15,.18,.51,1.23,'rubber')
 C(x,9.33,5.86,4,.87,'white',90,0)
 C(x,11.31,5.86,.34,1.04,'steel',90,0)
 C(x,11.51,5.86,.067,.74,'coal',90,0)
 C(x,6.73,7.07,1.25,.92,'tin',90,-65)
 for s in [-1,1]:pin(x+s*2,43,7.4)
 for j,k in enumerate(['scarlet','cream','red']):C(x,43-.18*j,5,.28,5.9-j*2.11,k,90,0)
 L((x,43,7),(x+.55,43,8.61),.31,'bark')
 O(x-.74,43,8.34,2.35,.34,1.11,'green')
chain([(-33,8),(-33,48),(33,48),(33,8)])
put('Apple Blasters','apple',-421,32,64)
define('gallery')
gallery(4,'Paintball Range')
for i in range(8):
 x=(i-3.5)*5.25
 C(x,6,4,.87,.25,'steel')
 B(x,5.78,4.73,.42,1.64,.42,'iron')
 C(x,7.27,4.74,2,.26,'iron',90,0)
 C(x,5.99,5.07,.7,.18,'iron')
 O(x,5.7,5.62,.92,1.62,.78,'tin')
 L((x,5,4.62),(x,4.6,3.88),.32,'rubber')
put('Paintball Range','gallery',-384,112,65)
define('rangefront')
hut(20,15,10,'Battle Zone',top='seam')
blocker(0,0,5,20,15,10)
pad(0,-4,28,24)
put('Battle Zone','rangefront',-348,183,64)
define('range')
def screen(points,h):
 for (x,y),(a,b) in zip(points,points[1:]):
  d=hypot(a-x,b-y);ang=degrees(atan2(b-y,a-x))
  B((a+x)/2,(b+y)/2,h/2,d,.105,h,'net',ang)
  for z in [1,h]:L((x,y,z),(a,b,z),.16,'iron')
  for j in range(ceil(d/14)+1):
   r=j/ceil(d/14)
   B(x+(a-x)*r,y+(b-y)*r,h*.5,.34,.31,h+1.88,'post')
def target(x,y,k):
 for s in [-1,1]: B(x+1.97*s,y,2.91,.28,.28,6.67,'post')
 B(x,y,5,5.74,.42,5.26,'pine')
 for j,c in enumerate([k,'cream',k,'cream','red']):C(x,y-.23-.048*j,5.05,.063,4.99-j*1.07,c,90,0)
screen([(-32,-25),(-32,27),(32,27),(32,-25)],14)
for i in range(5):target(-24+i*12,23,'red' if i%2 else 'blue')
for j in range(4):target(-18+j*12,5,'green')
pad(0,1,65,52,'Ground')
put('Paintball Range','range',-428,132,65)
define('battle')
screen([(-49,-29),(-49,29),(49,29),(49,-29),(6,-29)],11)
screen([(-49,-29),(-6,-29)],11)
for i in range(15):
 x=(i//3-2)*18+random.uniform(-3,3);y=(i%3-1)*17+random.uniform(-2,2)
 if i%4==0:
  B(x,y,1.53,7,3.9,3.34,'straw')
  B(x,y,4.7,6.84,3.85,3.08,'hay')
 elif i%4 in [1,2]:
  C(x,y,2.49,5.25,3.49,'red')
  for z in [1,3.94]:C(x,y,z,.5,3.58,'yellow')
 else:tire(x,y,3.49,3.59,2.52,'rubber',1)
pad(0,0,98,60)
put('Battle Zone','battle',-411,221,3)
define('ride')
for j in [-1,1]:
 B(j*5.25,0,3.89,.28,22,3.27,'green')
 for i in range(6):B(j*5.25,-10+i*4,6.8,.17,.18,7.72,'red')
 for y in [-7.7,7.7]:
  tire(j*4.68,y,1.55,1.55,1)
  C(j*4.68,y,1.55,1.11,1.84,'red',0,0)
 B(j*3.42,0,3.73,2.85,20,.31,'wood')
B(0,0,3.08,10.6,22,.42,'wood')
for i in range(12):
 def canopy(t):return [(x,-11.43+1.9*(i+t),10.1-.038*x*x+d) for d,xx in [(0,range(-6,7)),(-.12,range(6,-7,-1))] for x in xx]
 surface('green' if i%2==0 else 'cream',[canopy(0),canopy(1)])
blocker(0,0,2.53,10,21,5)
pad(0,0,16,27)
put('Farm Tour Wagon Drop Off','ride',-389,-16,62)
define('rideSign')
postSign('Farm Tour Wagon',17)
put('Farm Tour Wagon Drop Off','rideSign',-366,7,64)

# Replacement course, traced from the overhead photograph, in track-aligned coordinates
lot(1)
title="Country Road Carts"
def course(x,y):return x,y
define('countryLane')
# Road-relative plan fitted to the two paths on either side of the course.
knots=[(-204,224),(-190,226),(-151,230),(-113,246),(-58,287),(-11,314),(17,323),(40,315),(46,295),(28,277),(-21,254),(-64,222),(-108,201),(-161,190),(-199,190),(-217,201),(-218,215)]
def spline(t):
 i=floor(t);u=t-i
 def point(a,b,c,d):return b+.5*u*(c-a+u*(2*a-5*b+4*c-d+u*(-a+3*b-3*c+d)))
 return tuple(point(*v) for v in zip(*[knots[j%len(knots)] for j in range(i-1,i+3)]))
def edge(t,s=0):
 x,y=spline(t);u,v=spline(t+.001);a=atan2(v-y,u-x)
 return (x+s*sin(a),y-s*cos(a),degrees(a))
def samples(a,b,s,pitch=15):
 pts=[edge(a+(b-a)*i/650,s) for i in range(651)]
 arc=[0]
 for p,q in zip(pts,pts[1:]):arc.append(arc[-1]+hypot(p[0]-q[0],p[1]-q[1]))
 n=max(1,round(arc[-1]/pitch))
 import bisect
 return [pts[min(650,bisect.bisect_left(arc,i*arc[-1]/n))][:2] for i in range(n+1)]
chain(samples(0,17,7.05,14.7))
chain(samples(2.03,18.0,-7.05,15.5))
path(samples(0,17,0,4.25),16.85,'Sand')
# station entry and return
path([(-177,243),(-180,262),(-188,281),(-197,297)],11)
pad(-172,245,44,17,'Ground',6)
put(title,'countryLane',*course(0,0),0)
define('loadBay')
frame(33,21,10.1,n=3)
roof(36,24,10.1,3.46,roof='tin',rim='wood',n=24)
for x in [-16.5,-5.5,5.5,16.5]:
 B(x,0,9.78,.33,21.35,.42,'wood')
 for s in [-1,1]:
  L((x,10.5*s,9.93),(x,0,13.36),.33,'oak',.31)
  L((x,6*s,9.82),(x,0,13.34),.23,'wood',.21)
 B(x,0,11.51,.26,.29,3.4,'wood')
for s in [-1,1]:
 for z in [1.3,2.66]:B(11*s,10.5,z,11,.31,.41,'oak')
 B(0,11.98*s,9.69,34,.26,.66,'wood')
 board(0,12.21*s,9.06,21.5,2.14,title,90+90*s,'8b3223')
for j in [-1,1]:
 for i in range(14): B(11*j+(i-6.5)*.767,10.51,1.61,.735,.16,3.26,['wood','cedar','oak'][i%3])
 B(11*j,10.51,3.28,11,1.3,.26,'wood')
 blocker(11*j,10.52,1.57,10.9,.6,3.3)
chain([(-16.5,10.55),(-16.5,28),(-1,28)])
chain([(5.5,10.55),(5.5,20.5),(-9,20.5)])
pad(-4,19,28,21)
pad(0,1,34,22,'Sand')
put(title,'loadBay',-171,233.6,6)
# Tubular four-passenger pedal cars. Front faces -Y
define('familyKart')
def tubePath(pts,w,k='black'):
 for p,q in zip(pts,pts[1:]):L(p,q,w,k)
for y in [-2.63,2.54]:
 C(0,y,1.07,4.9,.22,'iron',0,0)
 for s in [-1,1]:
  x=2.32*s
  tire(x,y,1.065,1.07,.63,'191a1c')
  C(x,y,1.065,.65,1.25,'252527',0,0)
  C(x+s*.328,y,1.065,.07,1.09,'5e6261',0,0)
  C(x+s*.37,y,1.065,.11,.47,'black',0,0)
  C(x+s*.44,y,1.065,.07,.25,'steel',0,0)
  for t in range(6):
   u,z=radial(y,1.065,.39,t,6)
   C(x+s*.37,u,z,.05,.2,'black',0,0)
  for t in range(26):
   u,z=radial(y,1.065,1.055,t,26)
   B(x,u,z,.41,.045,.08,'242424',0,0,t*360/26)
  # mudguard with rolled edge
  def arc(i):
   a=radians(i)
   return [(x+s*b,y+cos(a)*r,1.065+sin(a)*r) for r,b in [(1.23,-.39),(1.23,.41),(1.1,.41),(1.1,.36),(1.18,.36),(1.18,-.39)]]
  surface('303336',[arc(i) for i in range(20,166,10)])
  for j in [-1,1]:L((s*1.86,y,1.1),(s*1.96,y+j*.78,1.99),.1,'iron')
for s in [-1,1]:
 x=1.83*s
 tubePath([(x,2.9,1.03),(x,-3.19,1.03),(x,-3.53,1.35),(x,-3.53,1.93)],.185)
 tubePath([(x,2.85,1.1),(x,2.85,3.95),(x,2.65,4.14),(.74*s,2.65,4.14)],.13)
 tubePath([(x,-2.87,1.05),(x,-2.87,5.56),(x,-2.67,5.8),(x,2.72,5.8),(x,2.9,5.55),(x,2.9,1.03)],.125)
 for y in [2.9,-2.87]:
  C(x,y,1.42,.57,.2,'steel')
  C(x,y,5.56,.23,.17,'iron')
 tubePath([(x,-2.87,2.65),(x,-1.51,2.65),(x,-1.28,2.39),(x,-1.28,1.02)],.117)
 L((x,-2.86,1.43),(x,-1.24,1.43),.155,'red')
 B(s*1.91,.7,.87,.46,1.93,.14,'iron')
 for i in range(8):B(s*1.92,i*.22-.1,.956,.41,.056,.03,'black')
 # individual molded buckets, adult seats mounted higher
 for y,z,w in [(-1.65,1.65,.746),(1.91,2.13,.825)]:
  x=.935*s
  def shell(t):
   u=abs(t)**2.8
   h=1.72-.51*u
   return [(x+w*t,y+a,z+b) for a,b in [(-.81,.16+.14*u),(-.7,.22+.14*u),(-.33,.11+.21*u),(.2,.1+.21*u),(.41-.18*u,.26+.25*u),(.58-.22*u,h-.24),(.62-.22*u,h),(.73-.22*u,h),(.74-.22*u,h-.25),(.54-.1*u,.15),(.35,-.07),(-.34,-.035+.16*u),(-.78,.04+.14*u)]]
  surface('ce5c21' if y<0 else 'b9481a',[shell(i/7) for i in range(-7,8)])
  for j in [-1,1]:
   L((x+.42*j,y-.21,1),(x+.42*j,y+.28,z+.04),.145,'iron')
   L((x+.42*j,y+.28,z+.04),(x+.42*j,y+.56,1),.145,'iron')
  B(x,y,z-.08,1.21,.89,.15,'black')
 x=.94*s
 for j in [-1,1]:
  u=x+.46*j
  L((u,.66,1.45),(u,.66+.43*j,1.45+.36*j),.12,'steel')
  B(u+.14*j,.66+.43*j,1.45+.36*j,.49,.33,.136,'black',0,0,16)
  B(u+.14*j,.49+.43*j,1.45+.36*j,.29,.04,.07,'yellow')
 C(x,.66,1.45,.97,.145,'steel',0,0)
 B(x,1.44,1.29,.29,2.26,.53,'coal',0,0,-12)
 C(x,.66,1.46,.29,.67,'coal',0,0)
 C(x,.66,1.46,.35,.42,'iron',0,0)
for y in [-3.53,-1.47,1.77,2.86]:
 C(0,y,1.04 if y!=-3.53 else 1.35,3.77,.18,'black',0,0)
B(0,-2.57,1.19,3.57,1.76,.13,'iron')
for i in range(7):B(0,-3.28+.22*i,1.28,3.49,.071,.05,'coal')
L((-1.85,-3.53,1.92),(1.85,-3.53,1.92),.16,'black')
L((-1.84,-2.87,2.66),(1.84,-2.87,2.66),.135,'black')
L((-1.82,2.65,4.14),(1.82,2.65,4.14),.135,'black')
for y in [-2.72,0,2.72]:L((-1.89,y,5.8),(1.89,y,5.8),.136,'iron')
# angled three spoke steering wheel behind the passengers
u=.901
L((u,-.93,1.07),(u,.33,3.54),.159,'black')
L((u,-.86,1.13),(u,.1,3.1),.243,'iron')
def spoke(i):return (u+.64*cos(tau*i/24),.33+.45*sin(tau*i/24),3.54-.45*sin(tau*i/24))
for i in range(24):
 L(spoke(i),spoke(i+1),.114,'black')
 if i%8==0:L((u,.33,3.54),spoke(i),.118,'iron')
O(u,.33,3.54,.29,.3,.29,'black')
blocker(0,-.1,1.56,5,6.9,2.98)
for j in range(2):
 define('sunTop'+str(j))
 def arch(t):
  return [(x,y,5.81+.41*(1-(x/2.35)**2)+d) for d,xx in [(0,range(-10,11)),(-.083,range(10,-11,-1))] for x,y in [(i*.235,-3.3+t*6.6) for i in xx]]
 for i,k in enumerate((['b03c21','cf6b22','d29827','44714f','325269'] if not j else ['264964','36656c','44714f','bd8722','ac3820'])):
  surface(k,[arch(i/5),arch((i+1)/5)])
  for s in [-1,1]:B(2.33*s,-2.64+1.32*i,5.68,.055,1.32,.27,k)
 for y in [-3.27,3.27]:
  tubePath([(x,y,z-.07) for x,_,z in arch(.5)[:21]],.075,'iron')
for i,t in enumerate([1.2,1.5,1.8,4.8,8.78,11.57,14.77]):
 x,y,a=edge(t)
 for name in ['familyKart','sunTop'+str(i%2)]:put(title,name,*course(x,y),a+90)

lot(5)
define('pastures')
chain([(-83,-68),(39,-68),(83,-26),(83,68),(-83,68),(-83,-68)])
chain([(-18,-68),(-18,68)])
chain([(39,-68),(39,68)])
chain([(-83,40),(-18,40)])
path([(-69,-75),(41,-75),(90,-29),(90,52)],10)
pad(72,49,17,23)
put('Highland pastures','pastures',-389,346)
define('byre')
frame(22,12,8.7,n=2)
roof(24,14.3,8.7,2.75,roof='seam',rim='wood',n=13,closed='wood')
for i in range(26):B(-10.55+i*.844,5.96,4.22,.829,.38,8.72,['wood','cedar','905039'][i%3])
for s in [-1,1]:
 for i in range(14):B(11*s,-5.55+i*.84,4.25,.27,.82,8.65,['wood','cedar'][i%2])
 blocker(11*s,0,4.25,.32,12,8.5)
blocker(0,6,4.26,22,.31,8.5)
for j in range(3):
 B(0,-5.97,1.05+j*1.04,22,.21,.34,'pine')
B(0,-6.7,1.58,18,2,.26,'wood')
for s in [-1,1]:B(0,-6.76+s*.91,1.95,18,.18,.78,'cedar')
for i in range(14):O(-8.36+i*1.28,-6.71,2.06,1.64,1.77,.83,'straw' if i%3 else 'hay')
pad(0,-4,31,24)
for x,y,a in [(-443,301,180),(-381,300,180),(-328,373,90)]:put('Highland pastures','byre',x,y,a)
def bovine(k,light):
 O(0,.17,3.1,3.35,5.49,3.05,k)
 O(0,-1.74,3.39,3.09,2.43,3.04,k)
 for s in [-1,1]:
  for y in [-1.48,1.84]:
   x=s*1
   O(x,y,2.16,1.24,1.45,2.64,k)
   C(x,y,1,1.78,.68,k)
   C(x,y,.23,.49,.76,'coal')
  O(s*1.14,-2.85,4.18,1.04,.54,.53,k,19*s)
  tubePath([(s*.66,-2.58,4.23),(s*1.26,-2.64,4.35),(s*1.69,-2.51,4.62)],.25,'trim')
  L((s*1.69,-2.51,4.62),(s*1.88,-2.4,4.99),.143,'post')
 O(0,-2.86,3.73,2.18,1.94,2.54,k)
 O(0,-3.79,3.15,1.51,1.12,1.13,light)
 O(0,-4.22,3.13,1.23,.42,.7,'493934')
 for j in [-1,1]:
  O(j*.31,-4.4,3.15,.2,.119,.16,'black')
  O(j*.71,-3.6,3.98,.235,.16,.24,'black')
 for i in range(9):
  x=(i-4)*.21
  O(x,-3.6+.33*x*x,4.51-.22*x*x,.47,.53,.9+.24*cos(i*4),light if i%3==0 else k)
 rng=random.Random(39)
 for i in range(34):
  a=tau*i/34; x=1.55*cos(a);y=.18+2.47*sin(a)
  h=rng.uniform(.86,1.45)
  surface(k if i%4 else light,[[(x+cos(t*tau/5)*r,y+sin(t*tau/5)*r,z) for t in range(5)] for z,r in [(3.56,.1),(2.91,.21),(2.84-h,.019)]])
 tubePath([(0,2.57,3.6),(.31,3.06,2.48),(.28,3.22,1.1)],.16,k)
 O(.28,3.22,1,.45,.41,.91,light)
for i,pal in enumerate([('854828','af7144'),('bea178','d3b98f')]):
 define('highland'+str(i));bovine(*pal)
for i,(x,y,a) in enumerate([(-455,327,24),(-423,348,-52),(-431,369,167),(-373,358,115),(-369,346,80),(-353,324,31),(-318,338,87),(-319,358,43)]):put('Highland pastures','highland'+str(i%2),x,y,a)
define('water')
C(0,0,1,2.22,5.4,'seam')
for z in [.31,1.15,2.07]:C(0,0,z,.14,5.55,'tin')
C(0,0,2.125,.044,5.26,'344d55')
pad(0,0,10,10)
for x,y in [(-411,323),(-333,365),(-381,370)]:put('Highland pastures','water',x,y)
define('crow')
frame(28,16,10,n=2)
for i in range(31):
 B((i-15)*.91,7.95,4.92,.89,.29,10.33,['wood','cedar','oak'][i%3])
for j in [-1,1]:
 for i in range(19):
  y=-7.78+i*.856;h=10.13-.132*y
  B(j*14,y,h*.5-.11,.3,.839,h+.4,'wood' if i%4 else 'cedar')
 L((j*14,-8,11.57),(j*14,8,9.43),.4,'oak',.31)
 blocker(14*j,0,4,.34,16,8)
B(0,0,10.69,30,20,.32,'tin',0,0,-7.6)
for i in range(19):B(-14.7+i*1.63,0,10.89,.081,20,.11,'seam',0,0,-7.6)
B(0,-9.84,11.75,30,.33,.69,'wood')
board(0,-10.09,11.47,17,1.89,'CONK THE CROW',0,'9c342c')
B(0,7.58,5.44,27.36,.22,8.57,'bcb69e')
for j in range(4):
 y=-5+j*3.33; z=2.49+j*.88
 B(0,y,z*.5,27.4,.42,z,'45622d' if j%2 else '596f37')
 for i in range(17):
  x=(i-8)*1.57
  B(x,y-.26,z-.49,.16,.08,.94,'straw',0,18*(-1)**i)
  L((x,y-.28,z-.91),(x+.39,y-.28,z-.37),.145,'sage')
 for i in range(5):
  x=(i-2)*5.37+(-1)**j
  O(x,y,z+.54,1.78,.48,1.07,'black')
  O(x+.56,y,z+1.06,.85,.52,.82,'coal')
  B(x+.98,y,z+1.02,.64,.26,.22,'yellow')
  O(x+.68,y-.242,z+1.17,.14,.12,.14,'cream')
  B(x-.81,y,z+.62,.98,.34,.38,'coal',0,19)
  for s in [-1,1]:C(x+.24*s,y,z+.14,.37,.088,'black')
B(0,-8,1.61,28,.68,3.35,'wood')
B(0,-8,3.31,29,1.81,.23,'oak')
blocker(0,0,2,28,16,4)
chain([(-14,-8),(-14,-20),(14,-20),(14,-8)])
pad(0,-8,36,37)
put('Conk the Crow','crow',-223,388,30)
define('bin')
for s in [-1,1]:
 for j in [-1,1]:
  B(s*3.26,j*3.26,5.58,.36,.36,11.65,'steel')
  L((s*3.26,j*3.26,8.7),(s*2.21,j*2.21,10.5),.25,'iron')
def drum(r,z,n=32):return [(r*cos(i*tau/n),r*sin(i*tau/n),z) for i in range(n)]
surface('tin',[drum(.63,6.58),drum(4.46,9.45),drum(4.46,15.24),drum(.81,18.14)])
for i in range(13):C(0,0,9.52+.47*i,.13,9.09,'seam')
C(0,0,18.19,.28,1.93,'iron')
C(0,0,6.44,.83,1.47,'iron')
B(0,0,3.37,8.16,8.16,.65,'seam')
for j in range(8):
 x,y=radial(0,0,3,j,8)
 C(x,y,3.79,.44,1.96,'white');C(x,y,4.015,.055,1.76,'aqua')
 a=tau*j/8
 for s in [-1,1]:
  xx=x+s*.36*cos(a);yy=y+s*.36*sin(a)
  L((xx,yy,3.82),(xx+.36*cos(a),yy+.42*sin(a),5.52),.076,'red' if j%2 else 'green')
blocker(0,0,1.94,8,8,3.88)
pad(0,0,17,17)
for x,y in [(-179,371),(-147,296)]:put("Bubble Bins","bin",x,y,28)
define('ropeWorks')
frame(19,12,8.8,n=2);roof(21,14,8.8,3,roof='iron',rim='wood',closed='cedar')
B(0,0,3.2,17,3,.35,'oak')
for x in [-7,7]:
 for s in [-1,1]:pin(x,s*1.03,3.22)
 B(x,0,4.4,.55,1.2,2.5,'wood')
 C(x,0,5,1.19,1.67,'iron',0,0)
 ring(x,0,5,.93,'steel',.106,14,1)
for i in range(3):
 pts=[(-7+14*j/36,.22*cos(i*tau/3+j*.6),5+.22*sin(i*tau/3+j*.6)) for j in range(37)]
 tubePath(pts,.15,['straw','cream','cedar'][i])
board(0,-7.24,8.61,19,2.11,'Twisted Tail Rope Maker')
pad(0,0,24,19)
put('Twisted Tail Rope Maker','ropeWorks',-273,308,37)

lot(6)
def scenept(x,y,a=0):return localpt(x,y,213,555,-9)
def play(key,x,y,a=0):put("Lil' Farmers Playland",key,*scenept(x,y),a-9)
define('lawn')
chain([(-8,-31),(-63,-31),(-63,31),(63,31),(63,-31),(8,-31)])
pad(0,0,125,62)
pad(0,-42,14,26)
for j in [-1,1]:
 for i in range(2):seat(j*(25+19*i),-24,-9)
board(0,-31,10.38,20,2.45,"Lil' Farmers Playland")
for s in [-1,1]:pin(s*8,-30.78,11.41)
B(0,-30.8,11.76,23,.66,.64,'oak')
play('lawn',0,0)
def slide(x,y,h,k):
 def cross(t):
  z=.49+(h-.49)*(.5+.5*cos(t*pi))+.24*sin(t*pi*4)
  return [(x+u,y-t*(h*1.79),z+dz) for u,dz in [(-2.15,.05),(-2.08,.96),(-1.91,1.13),(-1.69,1.01),(-1.58,.35),(-1.33,.05),(0,0),(1.33,.05),(1.58,.35),(1.69,1.01),(1.91,1.13),(2.08,.96),(2.15,.05),(1.73,-.24),(-1.73,-.24)]]
 surface(k,[cross(i/28) for i in range(29)])
 for t in [.35,.68,.95]:
  p=cross(t)[6];C(x,p[1],p[2]*.5-.16,p[2]+.1,.73,'iron')
 for i in range(8):
  a=cross(i/8)[6];b=cross((i+1)/8)[6]
  B(x,(a[1]+b[1])/2,(a[2]+b[2])/2-.19,3.8,hypot(a[1]-b[1],a[2]-b[2]),.39,'wood',0,0,degrees(atan2(a[2]-b[2],a[1]-b[1])),'H')
define('combine')
for s in [-1,1]:
 for y,r in [(-3,3.38),(4.86,2.22)]:
  tire(4*s,y,r,r,1.85)
  C(4*s,y,r,2,r*1.18,'yellow',0,0)
  C(4*s,y,r,2.18,r*.54,'green',0,0)
  for i in range(6):
   u,z=radial(y,r,r*.2,i,6);C(s*5.12,u,z,.13,.165,'steel',0,0)
  for i in range(24):
   u,z=radial(y,r,r,i,24);B(s*4,u,z,1.34,.21,.33,'coal',0,0,15*i)
 B(3.47*s,2,7.92,.24,9.81,3.08,'346839')
 B(3.62*s,2,7.65,.13,9.81,.32,'yellow')
 for j in range(8):B(3.638*s,4.7+.24*j,8.47,.08,.116,.74,'bottle')
 for j in [-1,1]:B(3.19*s,-4.02+2.45*j,9.97,.32,.32,5.64,'green')
 for z in [7.4,9.03,11.62]:B(3.2*s,-4,z,.25,5.03,.26,'green')
 L((s*3.2,-6.46,9.13),(s*2,-6.46,9.13),.19,'yellow')
B(0,.17,4.86,6.2,12.34,4.99,'green')
B(0,-4,7.26,7,5.4,.44,'honey')
B(0,-4,12.55,7.9,6.23,.47,'green')
for j in [-1,1]:C(j*2.42,-7.14,12.49,.27,.51,'cream',90,0)
B(0,2,9.63,7.66,9.96,.41,'green')
B(0,2.54,10.57,6.6,6,1.69,'bottle')
C(1.61,1.32,12,3.33,.48,'iron')
L((-3,3,8.81),(-12,7,12.61),1,'green')
L((-12,7,12.61),(-12,7,11.05),1.16,'coal')
for s in [-1,1]:L((s*1.71,6,7.41),(s*1.71,11,0),.35,'wood',.32)
for i in range(8):B(0,10.7-i*.591,.48+i*.88,3.6,.83,.26,'oak')
B(0,1.92,7.27,3.77,10,.44,'oak')
slide(0,-6.44,7.41,'25313a')
blocker(0,0,3.7,6.7,13,7.4)
play('combine',-9,11,-15)
define('truckSlide')
B(0,0,.11,8,19,.4,'trim')
for s in [-1,1]:
 for y in [-5.8,-1.9,6.04]:
  tire(s*3.54,y,1.84,1.85,.81)
  C(s*3.54,y,1.84,.93,2.77,'white',0,0);C(s*3.54,y,1.84,1.17,.84,'tin',0,0)
 B(s*3.37,4.25,5.63,.4,3.6,5.2,'blue')
 B(s*3.59,4.25,6.87,.09,2.66,2.17,'glass')
 C(3.9*s,2.57,6.04,7,.38,'white')
 B(s*3.43,-2.87,9,.37,13,5.31,'a5abaa',0,0,24)
 for i in range(5):
  v=(i-2)*2.97
  B(s*3.67,-2.87+v*.914,9+v*.407,.18,.18,5.49,'white',0,0,24)
 for j in [-1,1]:B(s*3.68,-2.87-.407*j*2.59,9+.914*j*2.59,.19,13,.19,'white',0,0,24)
 L((s*3,2.1,2.49),(s*3,-7.1,6),.31,'seam')
 for y in [-6,1]:pin(3*s,y,6.17,'seam')
B(0,6.79,3.56,6.91,5.9,3.6,'blue')
B(0,4,8.33,7.18,4.91,.49,'blue')
B(0,6.11,6.71,6.65,.25,2.71,'glass')
B(0,9.87,3.45,4.61,.29,2.88,'iron')
for i in range(8):B(0,10.06,2.3+i*.32,4.36,.11,.1,'tin')
B(0,10.12,1.45,7.81,.61,.57,'white')
for j in [-1,1]:C(2.91*j,9.98,3.68,.44,1.02,'cream',90,0)
B(0,-3.6,5.82,7,11,.48,'trim')
B(0,-3.72,8.1,6.66,11,.32,'white',0,0,24)
for j in [-1,1]:L((1.16*j+4.48,-7.87,6.1),(1.16*j+4.48,-11.14,0),.24,'trim',.26)
for i in range(7):B(4.48,-10.78+i*.46,.58+i*.84,2.53,.58,.24,'oak')
B(3.9,-7.82,5.81,3.61,2.26,.47,'trim')
slide(0,-8.43,6.02,'225898')
blocker(0,0,2.96,7,18,5.9)
play('truckSlide',19,10,52)
define('cornShed')
frame(28,22,10,n=2);roof(31,25,10,4.35,n=16,rim='wood',closed='cedar')
for j in range(11):
 B(0,11, .48+j*.88,28,.35,.856,'oak' if j%3 else 'cedar')
 for s in [-1,1]:
  B(14*s,0,.48+j*.88,.34,22,.854,'wood' if j%3 else 'cedar')
  if j<4:B(9.1*s,-11,.48+j*.88,10,.4,.866,'oak')
for x in [-4,4]:pin(x,-11,4)
B(0,0,.35,27.7,21.8,1.16,'c38e29')
for i in range(148):
 x=random.uniform(-13,13);y=random.uniform(-10,10);B(x,y,.95,.21,.41,.11,random.choice(['yellow','hay','straw']),random.randrange(180))
for i in range(5):
 x=-10+i*5.1;y=random.uniform(-8,6)
 B(x,y,1.31,1.31,2.21,.53,'green')
 B(x,y-.67,1.79,1.26,.78,.64,'green')
 B(x,y+.52,1.86,1.41,1.43,.57,'yellow')
 for j in [-1,1]:
  for b in [-.68,.68]:C(x+.66*j,y+b,1.26,.34,.69,'rubber',0,0)
board(0,-12.67,9.51,15,2.5,'Corn Barn')
blocker(0,0,.29,28,22,1.2)
blocker(0,11,5,28,.37,10)
for j in [-1,1]:blocker(14*j,0,5,.41,22,10)
play('cornShed',-44,12)
define('ducks')
for i in range(4):
 x=3.14*(i-1.5)
 B(x,0,2.4,3.14,16,.4,'wood')
 B(x,0,2.67,2.81,16,.28,'528487')
 for s in [-1,1]:
  B(x+1.45*s,0,2.89,.21,16,.85,'oak')
  pin(x,7.3*s,2.61)
 C(x,-7.43,3.35,1.65,.64,'red')
 C(x,-7.43,2.94,.31,1,'scarlet')
 tubePath([(x,-7.4,3.79),(x,-6.41,3.79),(x,-6.32,3.44)],.32,'red')
 tubePath([(x,-7.41,4.08),(x,-7.79,4.66),(x,-9,4.66),(x,-9.46,4.12)],.198,'scarlet')
 y=sin(i*4)*4
 O(x,y,3.03,1.04,1.44,.75,'yellow')
 O(x,y+.42,3.49,.76,.78,.78,'yellow')
 O(x,y+.82,3.45,.52,.58,.19,'orange')
 for s in [-1,1]:O(x+s*.32,y+.55,3.61,.125,.127,.15,'black')
blocker(0,0,1.52,13,16,3.1)
play('ducks',-46,-12,90)
play('swings',46,4,90)
define('spun')
surface('a03528',[drum(r,z,28) for r,z in [(.85,.01),(1.43,.23),(1.12,.56),(.85,1.32),(2.24,2.44),(2.39,3.1),(2.34,3.27),(2.12,3.29),(1.84,2.67),(.53,1.66)]])
blocker(0,0,1.22,2.5,2.5,2.5)
pad(0,0,8,8)
for i in range(5):put('Spin Chairs','spun',113+12*cos(i*tau/5),410+10*sin(i*tau/5))
for i,k in enumerate(['red','cream']):
 define('toss'+str(i))
 for j in [-1,1]:B(j*1.53,0,.55,.16,6.83,.36,k,0,0,10)
 for j in [-1,1]:B(j*1.41,2.9,.5,.21,.31,1.2,k)
 B(0,0,.64,3.2,6.85,.33,k,0,0,10)
 C(0,1.93,1.155,.035,.91,'black',0,-100)
 for j in range(2):B(.63*(-1)**j,-.5-j*1.26,.82-.22*j,.68,.61,.18,'orange' if i else 'blue',j*32,0,10)
 blocker(0,0,.32,3.2,6.8,.63)
 pad(0,0,6,9)
 for j in [-1,0,1]:put('Corn Hole','toss'+str(i),*localpt((i-.5)*37,10*j,180,408,-12),-102+180*i)

lot(7)
def race(key,x,y,a=0):put('Country Pig Races',key,*localpt(x,y,399,415,-9),a-9)
define('raceBarn')
# end gable with boarded front, continuous side verandas and ventilated dormers
B(0,0,5.16,19.1,21.7,10.46,'walnut')
for j in [-1,1]:
 for i in range(-11,12):
  x=i*.834;h=10.57+(9.57-abs(x))*.86
  B(x,j*10.95,h*.5-.18,.821,.24,h+.21,random.choice(['86502f','78452a','905c37','834926']))
 for i in range(26):
  B(j*9.54,(i-12.5)*.834,5.08,.26,.823,10.32,random.choice(['oak','wood','cedar']))
 for y in [-10.83,-3.62,3.62,10.83]:
  pin(j*17.39,y,7.85,'wood')
  L((j*17.39,y,5.75),(j*15.36,y,8.26),.44,'oak',.29)
  L((j*17.39,y,7.35),(j*9.38,y,10.48),.39,'wood',.33)
 B(j*17.38,0,7.41,.51,22.6,.55,'oak')
 B(j*13.73,0,9.07,9.25,23.79,.25,'tin',0,j*20)
 B(j*18.03,0,7.43,.23,23.91,.51,'wood')
 B(j*5.07,0,14.76,13.82,23.79,.28,'tin',0,j*41)
 for i in range(19):
  y=(i-9)*1.29
  B(j*13.73,y,9.25,9.29,.083,.14,'seam',0,j*20)
  B(j*5.07,y,14.94,13.88,.083,.14,'seam',0,j*41)
 for b in [-1,1]:
  B(j*5.07,b*11.91,14.62,13.89,.2,.49,'wood',0,j*41)
  B(j*13.73,b*11.91,8.97,9.25,.21,.51,'wood',0,j*20)
 for y in [-5.39,5.39]:
  # cheek cut back along the roof pitch
  surface('cedar',[[(x*j,y-2.11,z),(x*j,y+2.11,z),(x*j,y+2.11,15.73),(x*j,y,17.4),(x*j,y-2.11,15.73)] for x,z in [(4,15.48),(8.7,11.36)]])
  for b in [-1,1]:
   B(j*6.25,y+b*1.17,16.59,6.04,3.02,.27,'seam',0,0,-b*39)
  B(j*8.75,y,13.7,.24,2.83,3.22,'glass')
  for b in [-1,1]:
   B(j*8.94,y+b*1.49,13.7,.22,.17,3.53,'wood')
   B(j*8.94,y,13.7+b*1.65,.22,3.13,.19,'wood')
 B(j*9.72,0,5.09,.32,3.9,7.98,'wood')
 for s in [-1,1]:B(j*9.81,s*6,5.5,.26,3.5,3.29,'glass')
B(0,0,19.29,.47,24,.25,'seam')
B(0,0,.04,36,23,.6,'stone')
for x in [-3.03,3.03]:
 B(x,-11.17,6.1,3.56,.17,3.73,'glass')
 for j in [-1,1]:
  B(x+j*1.88,-11.31,6.1,.22,.23,4.18,'oak')
  B(x,-11.31,6.1+j*1.97,4,.23,.21,'oak')
for s in [-1,1]:
 board(0,s*11.25,11.74,15.61,3.29,"Country Pig Races",90+90*s,'733522')
 board(0,s*11.25,14.09,7.96,1.44,"Cherry Crest",90+90*s,'733522')
blocker(0,0,6,19,22,12)
pad(0,0,40,26)
race('raceBarn',0,-12)
define('pickup')
for s in [-1,1]:
 for y in [-5.24,5.24]:
  tire(s*3.23,y,1.66,1.65,1.02)
  for j,r in enumerate([1.98,1.64,1.02]):C(s*3.24,y,1.66,1.08+.1*j,r,['tin','iron','steel'][j],0,0)
  surface('934335',[[(s*u,y+r*cos(t),1.66+r*sin(t)) for r,u in [(2.12,2.62),(2.2,3.45),(2.09,3.91),(1.85,3.95),(1.86,2.62)]] for t in [i*pi/16 for i in range(17)]])
 B(3.12*s,4.88,3.55,.33,7.55,2.47,'632f25')
 B(3.12*s,4.88,4.83,.51,7.8,.14,'iron')
 B(3.33*s,-1.19,1.83,1.11,5.81,.29,'iron')
 B(3.01*s,-1.45,3.42,.23,4.43,2.66,'913e2d')
 B(3.17*s,-.16,4.32,.15,.76,.125,'seam')
 for j in [-1,1]:L((3*s,-1.42+j*2.13,4.55),(2.61*s,-1.42+j*1.69,7.19),.29,'rust')
 C(s*2.25,-7.91,3.5,.45,1.01,'tin',90,0)
 C(s*2.25,-8.16,3.5,.12,.81,'cream',90,0)
B(0,0,1.68,5.94,16.18,.57,'iron')
B(0,4.95,2.38,6.29,7.11,.53,'wood')
B(0,8.59,3.56,6.4,.33,2.5,'rust')
def rounded(z,w,d,y):
 return [(w*copysign(abs(cos(i*tau/24))**.31,cos(i*tau/24)),y+d*copysign(abs(sin(i*tau/24))**.31,sin(i*tau/24)),z) for i in range(24)]
surface('883829',[rounded(z,w,d,-1.36) for z,w,d in [(1.91,2.69,2.21),(2.38,3.06,2.53),(4.72,3.07,2.54),(4.91,2.92,2.37)]])
surface('glass',[rounded(4.89,2.95,2.28,-1.4),rounded(7.15,2.62,1.86,-1.4)])
surface('rust',[rounded(7.04,2.82,2.05,-1.4),rounded(7.29,2.74,2.01,-1.4),rounded(7.55,2.17,1.67,-1.4)])
surface('984331',[rounded(1.88,2.62,2.74,-5.43),rounded(4.16,2.61,2.76,-5.43),rounded(4.66,2.08,2.46,-5.43)])
B(0,-8.27,3.07,3.46,.24,1.95,'coal')
for i in range(7):B(0,-8.41,2.28+.25*i,3.46,.17,.1,'steel')
B(0,-8.49,1.68,7.49,.53,.43,'steel')
blocker(0,0,2.82,6,16,5.7)
race('pickup',3,-28,-91)
define('pigRun')
for r in [6,13]:
 pts=[]
 for j in range(9):
  a=-pi/2+j*pi/8
  pts.append((19+r*cos(a),14+r*sin(a)))
 for j in range(9):
  a=pi/2+j*pi/8
  pts.append((-19+r*cos(a),14+r*sin(a)))
 for i,((x,y),(u,v)) in enumerate(zip(pts,pts[1:]+pts[:1])):
  n=ceil(hypot(u-x,v-y)/6.6)
  for j in range(n):
   q=j/n;pin(x+q*(u-x),y+q*(v-y),2.63,'wood')
  for h in [.49,1.42,2.24]:L((x,y,h),(u,v,h),.29,'oak',.18)
  B((x+u)/2,(y+v)/2,1.27,hypot(u-x,v-y),.05,2.38,'net',degrees(atan2(v-y,u-x)))
pad(0,14,71,31)
for i in range(4):
 for s in [-1,1]:B(-9+i*6+s*2.39,4,1.33,.23,4.7,2.95,'scarlet')
 B(-9+i*6,4,2.88,5,4.7,.32,'white')
for j in [-1,1]:
 pin(34*j,16,13)
 pin(25*j,28,13)
 for i in range(13):
  f=i/12;x=j*(34-9*f);y=16+12*f;z=12.92-3.26*f*(1-f)
  if i:
   L(prev,(x,y,z),.07,'black')
   surface(['red','cream','blue','yellow'][i%4],[[(x-.36,y-.33,z),(x+.36,y+.33,z),(x,y,z-1.24)],[(x-.34,y-.35,z),(x+.38,y+.31,z),(x+.02,y-.02,z-1.24)]])
  prev=(x,y,z)
chain([(-42,-16),(-42,0),(-42,26),(-32,33)])
chain([(42,-16),(42,0),(42,26),(32,33)])
race('pigRun',0,0)
define('stands')
for j in range(6):
 y=j*3.32;z=1.61+1.78*j
 for i in [-1,0,1]:B(0,y+.53*i,z,21,.51,.25,'oak' if i else 'cedar')
 for x in [-9.19,-3.11,3.11,9.19]:
  B(x,y,(z-1.9)*.5,.44,.54,z+1.86,'wood')
  B(x,y,z-.39,.45,2.13,.49,'pine')
 B(0,y-1.31,z-1.14,21,.99,.22,'wood')
 blocker(0,y-.1,z-.33,21,2.84,.6)
for x in [-9.19,9.19]:
 B(x,17,6,.4,.42,12,'wood')
B(0,17,11.55,21,.22,.39,'cedar')
pad(0,8,22,21)
for i in [-1,0,1]:race('stands',i*24,32-abs(i)*2,-i*10)

lot(8)
def leaf(x,y,z,a,l,k):
 def p(u,v,h):return (x+l*(u*cos(a)-v*sin(a)),y+l*(v*cos(a)+u*sin(a)),z+h*l)
 surface(k,[[p(u,-w,h),p(u,0,h+.038),p(u,w,h),p(u,0,h-.021)] for u,w,h in [(0,.01,0),(.46,.134,.32),(1,.01,.11)]])
def fieldRow(key,cx,cy,dx,dy,num,n,label):
 for j in range(n):
  for i in range(num):
   x=cx+(i-(num-1)*.5)*dx
   y=cy+(j-(n-1)*.5)*dy
   put(label,key,x,y+random.uniform(-.5,.5),random.uniform(-2,2))
define('patch')
for i in range(6):
 x=(i-2.5)*3.8;y=random.uniform(-1,1);h=random.uniform(1,1.99)
 k=random.choice(['b95320','b36926','c66a1c','a05221','c7b07a'])
 surface(k,[[(x+h*r*cos(j*tau/20)*(1+.097*(-1)**j),y+h*r*sin(j*tau/20)*(1+.097*(-1)**j),h*z) for j in range(20)] for r,z in [(.35,-.049),(.61,.18),(.68,.49),(.56,.83),(.29,.96),(.08,.85)]])
 L((x,y,h*.81),(x+.19,y-.1,h*1.22),.22,'olive')
 for j in range(6):leaf(x,y,0,j*tau/6+i,random.uniform(1.5,2.11),'olive' if j%2 else 'sage')
pad(0,0,23,4.5)
fieldRow('patch',-391,482,23,5,7,6,"Pick Your Own Pumpkins")
define('sunflowers')
for i in range(10):
 x=(i-4.5)*2.22;y=random.uniform(-.63,.63);z=random.uniform(4.1,7.69)
 L((x,y,-.32),(x,y,z),.146,'olive')
 for j in range(5):leaf(x,y,.19*z+j*.13*z,i+j*1.95,1.1+j*.06,'sage' if j%2 else 'leaves')
 C(x,y,z,.15,1.54,'d59827' if i%3 else 'c87b1b',90,0)
 C(x,y,z,.22,.91,'59391d',90,0)
 for j in range(10):
  u,v=radial(x,z,.71,j,10)
  B(u,y,v,.41,.075,.36,'d59827' if i%3 else 'c87b1b',0,-36*j)
pad(0,0,22.2,3)
fieldRow('sunflowers',-393,445,22.2,3.45,7,8,"Sunflower Patch")
define('maize')
for i in range(10):
 x=(i-4.5)*2.33;y=random.uniform(-.52,.52);z=random.uniform(6.09,8.97)
 L((x,y,-.38),(x,y,z),.181,'olive')
 for j in range(7):leaf(x,y,.14*z+j*.11*z,i+2.4*j,2.25-j*.08,'586532' if j%3 else '75833b')
 for j in [-1,0,1]:L((x,y,z-.44),(x+.44*j,y,z+.72),.078,'hay')
pad(0,0,23.3,3.34)
fieldRow('maize',-224,468,23.3,3.62,6,14,'Pick Your Own Popcorn')
define('fieldPaths')
path([(-72,0),(74,0)],9);path([(74,-41),(74,52)],10)
put('Sunflower Patch','fieldPaths',-390,463)
define('gateFarm')
postSign('Barnyard',19)
put('Barnyard Entrance','gateFarm',-357,63,64)
define('tether')
C(0,0,7.71,16.31,.28,'steel')
C(0,0,15.7,.58,.47,'iron')
L((0,0,15.68),(1.86,1,4.51),.081,'rope')
O(1.86,1,4.24,1.36,1.36,1.36,'yellow')
pad(0,0,14,14)
for j in range(2):put('Tether Ball','tether',299+j*17,304+j*12)
define('poly')
for i,k in enumerate(['red','blue','yellow','green']):
 def pt(r,t,z):return(r*cos(t+i*pi/2),r*sin(t+i*pi/2),z)
 surface(k,[[pt(r,t,z) for r,t in [(.05,.012),(5.31,0),(5.31,pi/8),(5.31,pi/4),(5.31,3*pi/8),(5.31,pi/2),(.05,1.56)]] for z in [3.04,3.31]])
 L(pt(3.78,.79,-.45),pt(3.78,.79,3.13),.38,'wood',.38)
 L(pt(0,0,3.86),pt(5.32,0,3.86),1.13,'white',.12)
 for j in range(4):L(pt(5.1,j*pi/8,2.84),pt(5.1,(j+1)*pi/8,2.84),.52,'oak',.21)
blocker(0,0,2.88,9.6,9.6,1)
pad(0,0,13,13)
put('Poly Pong','poly',338,307,19)
define('stage')
for i in range(27):B(0,-10.4+i*.8,2.05,39,.79,.29,'oak' if i%4 else 'wood')
B(0,0,.79,38.7,21.18,2.24,'walnut')
for x in [-18.8,18.8]:
 for j in range(8):B(x,j*1.3-1,8.1,.41,1.24,12,'cedar')
 for y in [-10,10]:pin(x,y,14.21)
 for j in range(2):
  B(x*.87,-8,4.22+j*3.99,3.44,2.5,3.91,'coal')
  C(x*.87,-9.34,4.22+j*3.99,.25,2.71,'black',90,0)
  C(x*.87,-9.47,4.22+j*3.99,.17,1.04,'iron',90,0)
for i in range(38):B(i-18.5,10.1,7.97,.974,.36,11.8,'cedar' if i%3 else 'wood')
roof(40,23,14.31,3.6,roof='iron',rim='wood',n=22,closed='wood')
B(0,-10.25,13.83,38,.5,.81,'wood')
board(0,9.72,10.44,22,3.01,'Sunflower Stage',0,'754329')
steps(0,-10.68,2.19,10)
blocker(0,0,1,39,21,2.3)
pad(0,0,44,31)
put('Sunflower Stage','stage',95,558,-4)
define('foodCart')
for s in [-1,1]:
 tire(s*4.1,0,1.35,1.35,.81)
 C(s*4.14,0,1.35,.97,1.57,'cream',0,0)
 B(s*3.97,0,5.82,.29,17,8.91,'rust')
for j in [-1,1]:
 for s in [-1,1]:pin(s*3.74,7.81*j,2,'iron')
 B(0,8.42*j,5.82,8,.21,8.91,'red')
for i in range(8):B(4.17,0,2.2+.88*i,.14,16.84,.17,'red')
B(4.26,0,6.97,.22,11,4.2,'glass')
B(5.07,0,4.79,2.2,12,.23,'steel')
B(5.55,0,9.01,3.25,12,.22,'yellow',0,13)
B(0,0,10.41,8.69,17.49,.48,'white')
board(4.28,0,10.33,14,2.34,'Grilled Cheese',90)
blocker(0,0,5,8.3,17,10)
pad(2,0,16,21)
put('Grilled Cheese Wagon','foodCart',17,552,-84)
define('tables')
for x in [-19,0,19]:
 for y in [-7,7]:seat(x,y,-4);pad(x,y,17,8)
put('Stage picnic area','tables',105,455,-4)

# Photo corrections
parts['hayhut']=[]
define('hayhut')
def bale(x,y,z,w=5,d=5,h=3):
 B(x,y,z,w-.06,d-.06,h-.04,['b28955','b58e48','a9763b','be9856'][int(x+y*3+z*3)%4])
 for j in [-1,1]:
  B(x+w*.24*j,y,z,.049,d,h,'867044')
for i in [-1,1]:
 for j in range(6):
  for k in range(3):
   bale(i*6,-12.5+j*5,1.44+2.92*k,5.46,5,2.93)
   if k<2:bale(i*11.5,-12.5+j*5,1.44+2.92*k,5.46,5,2.93)
  bale(i*16.97,-12.5+j*5,1.44,5.46,5,2.93)
 for j in range(2):
  B(6.27*i,(-15.37 if j==0 else 15.37),3.84,6,.53,7.74,'red')
  for k in range(7):B(i*(3.51+.86*k),-15.7 if not j else 15.7,3.8,.11,.18,7.7,'rust')
  B(i*3.18,-15.73 if not j else 15.73,3.59,.33,.26,7.39,'cream')
 blocker(i*6,0,3.9,5.47,29.9,7.9)
 blocker(i*12,0,2.94,5.18,29.9,6)
 blocker(i*17,0,1.47,5,29.9,3)
for j in range(6):bale(0,-12.5+j*5,8.28,7.4,5,2.46)
def gambrel(x,y,w,d,z,h,k):
 path0=[(-w*.5,0),(-w*.326,h*.71),(0,h),(w*.326,h*.71),(w*.5,0)]
 surface(k,[[(x+p,y+v,z+t) for p,t in path0] for v in [-d/2,d/2]])
 for (u,a),(v,b) in zip(path0,path0[1:]):
  ang=-degrees(atan2(b-a,v-u))
  B(x+(u+v)*.5,y,z+(a+b)*.5,hypot(b-a,v-u)+.16,d+.61,.22,'seam',0,ang)
  for j in [-1,1]:L((x+u,y+j*(d/2+.27),z+a),(x+v,y+j*(d/2+.27),z+b),.32,'trim',.33)
gambrel(0,0,19.3,31.75,7.59,5.34,'red')
for s in [-1,1]:
 B(0,15.6*s,7.52,8,.44,1.08,'red')
 B(0,15.89*s,7.11,6.64,.29,.27,'cream')
 board(0,16.04*s,9.39,12.89,2.72,'Straw Bale Tunnel',90+s*90,'8b3223')
pad(0,0,43,39)
path([(0,-16),(0,-50)],10)
# row of shed fronts as in the Maryland Kid Adventures gallery
define('apple')
stack[:]=[p for p in stack if p[0]!='S']
for i,x in enumerate([-22,0,22]):
 gambrel(x,-5.81,21.79,6.52,10.68,5.35,'wood')
 for j in [-1,1]:
  pin(x+j*10.79,-8.82,10.86,'wood')
  L((x+j*10.79,-8.82,8.1),(x+j*8.19,-8.82,10.53),.38,'oak',.31)
 board(x,-9.23,12.68,14.73,2.86,['APPLE','Cherry Crest','BLASTERS'][i],0,'932e24')
 for s in [-1,1]:
  u=x+5.5*s
  C(u,8.83,4.71,3.52,.96,'tin',90,0)
  for t in [-1,1]:L((u+.85*t,4.56,5.69),(u+.85*t,4.56,4.6),.18,'iron')
chain([(-33,-8),(-33,-16),(-13,-16)])
chain([(33,-8),(33,-16),(13,-16)])
pad(0,-16,70,17)
# dark green canopy, plank sides, tandem rear wheels
parts['ride']=[]
define('ride')
for s in [-1,1]:
 for j in range(4):B(5.36*s,0,3.32+j*.85,.22,25,.78,'943528' if j%2 else '832b23')
 for j in range(7):
  y=(j-3)*4.08
  B(s*5.33,y,6.23,.15,.21,6.99,'rust')
  B(s*5.51,y,4.53,.13,.26,3.53,'iron')
  L((s*5.33,y,9.69),(0,y,11.06),.125,'iron')
 B(s*5.33,0,9.65,.22,25,.27,'iron')
 for y in [-8.48,6.13,9.26]:
  tire(s*4.56,y,1.53,1.53,1.09)
  C(s*4.56,y,1.53,1.18,1.83,'yellow',0,0)
  C(s*4.56,y,1.53,1.32,.74,'coal',0,0)
 B(3.78*s,0,3.78,2.51,24.6,.34,'oak')
 for y in [-10,-4,4,10]:B(3.78*s,y,3.28,.39,.53,1.19,'iron')
 B(3.91*s,0,2.47,.47,24.4,.6,'iron')
B(0,0,2.91,11,25,.35,'wood')
for i in range(7):
 def cover(t):
  return [(x,-12.75+(i+t)*25.5/7,11.16-.05*x*x+z) for z,q in [(0,range(-12,13)),(-.112,range(12,-13,-1))] for x in [.472*k for k in q]]
 surface('284532' if i%2 else '304f3c',[cover(0),cover(1)])
for s in [-1,1]:L((s*3,-12.4,2.58),(0,-16.5,1.6),.33,'iron',.26)
for j in range(3):B(0,15.35-j, .83+j*.89,5,1.14,.22,'iron')
for s in [-1,1]:L((2.24*s,12.1,2.84),(2.24*s,15.56,.72),.32,'iron',.23)
blocker(0,0,2.53,10,24,5)
pad(0,0,16,33)
# dormer & gable closure, jambs, sills and painted timber trim
define('raceBarn')
for s in [-1,1]:
 surface('wood',[[(u,v*s,zz) for u,zz in [(-9.58,9.96),(-9.58,10.87),(0,19.15),(9.58,10.87),(9.58,9.96)]] for v in [10.65,10.949]])
 for y in [-6,6]:
  for j in [-1,1]:
   B(s*9.88,y+j*1.8,5.5,.39,.23,3.79,'oak')
   B(s*9.88,y,5.5+j*1.76,.39,3.65,.23,'oak')
  B(s*9.93,y,5.5,.18,3.59,.13,'walnut')
 B(s*9.96,0,4.37,.18,3.86,7.56,'cedar')
 for j in [-1,1]:L((s*10.07,-1.82,4.43+j*3.67),(s*10.07,1.82,4.43-j*3.67),.22,'oak',.19)
pad(0,-15,24,9)
for row in stack:
 if row[0]=='S':
  row[3]=copysign(11.17,row[3])
  row[4],row[5],row[7]=((11.26,12.43,2.76) if row[-1]=='Country Pig Races' else (13.37,7.12,1.39))

def clean(x):
 if isinstance(x,list):return [clean(a) for a in x]
 return round(x,4) if type(x)==float else x
# Assemble, UV-map and triangulate full Blender mesh library. Reuse mesh datablocks for repeated objects.
from mathutils import Euler
import bmesh
V=Vector
colors={"oak":"93673f","wood":"724729","bark":"513222","cedar":"905838","walnut":"5b3923","honey":"b58049","trim":"c1ac87","straw":"b78944","hay":"c29347","rope":"544233","fresh":"9a7146","pine":"847658","post":"645036","tin":"7b8387","seam":"727d81","iron":"35393c","steel":"778186","red":"952e27","scarlet":"b83929","rust":"79392a","navy":"244664","sky":"448398","green":"326048","olive":"566137","blue":"285590","yellow":"d7a539","orange":"ce702a","cream":"cdc4a9","glass":"1e2c32","black":"1b1c1c","coal":"252421","rubber":"252325","stone":"82796c","earth":"6d5034","sand":"b19873","grass":"425931","leaves":"40522b","sage":"546635","bottle":"29412e","white":"c5c4b9","pink":"b77061","aqua":"528c80","net":"202323"}
def col(k):return colors.get(k,k)
rgb=[]
mats={}
def shade(k):
 if k not in mats:
  h=col(k)
  m=bpy.data.materials.new(k)
  c=[(v/255)**2.2 for v in bytes.fromhex(h)]
  m.diffuse_color=(*c,1);m.roughness=.71
  mats[k]=m;rgb.append(h)
 return list(mats.keys()).index(k)
def add(vs,fs,k):
 b=len(vt);vt.extend(vs)
 for i,f in enumerate(fs):
  faces.append(tuple(b+j for j in f))
  idx.append(shade(k[i] if type(k)==list else k))
def mat(a,b,r):
 return Euler([radians(r),radians(b),radians(a)],'XYZ').to_matrix()
def loft(rings,k,closed=False):
 n=len(rings[0]);m=len(rings)
 fs=[(j*n+i,j*n+(i+1)%n,(j+1)%m*n+(i+1)%n,(j+1)%m*n+i) for j in range(m if closed else m-1) for i in range(n)]
 if not closed:fs+=[tuple(reversed(range(n))),tuple(range(n*(m-1),n*m))]
 add([p for ring in rings for p in ring],fs,k)
def section(p,rot,r,d,z,n):
 return [p+rot@V((z,r*cos(i*tau/n),d*sin(i*tau/n))) for i in range(n)]
def geo(p):
 kind,k,x,y,z,w,d,h,a,b,r,tag=p
 rot=mat(a,b,r)
 c=V((x,y,z))
 def xf(pt):return c+rot@V(pt)
 if kind=='O':
  n=12
  loft([section(c,rot,d*.5*cos(u),h*.5*cos(u),w*.5*sin(u),n) for u in [-1.55,-1.1,-.65,-.28,0,.28,.65,1.1,1.55]],k)
 elif kind=='C':
  n=20 if d>1.65 else (12 if d>.36 else 7)
  if d>1 and w>.21:
   t=min(w*.15,d*.065)
   loft([section(c,rot,d*.5-u,h*.5-u,xx,n) for xx,u in [(-w*.5,t),(-w*.5+t,0),(w*.5-t,0),(w*.5,t)]],k)
  else:loft([section(c,rot,d*.5,h*.5,v*w*.5,n) for v in [-1,1]],k)
 else:
  profile=[(-1,-1),(1,-1),(1,1),(-1,1)] if kind!='W' else [(-1,-1),(1,-1),(-1,1)]
  loft([[xf((w*.5*s,d*.5*i,h*.5*j)) for i,j in profile] for s in [-1,1]],k)
def tube(p1,p2,w,k,d):
 p,q=V(p1),V(p2)
 if (q-p).length<.0001:return
 rot=(q-p).to_track_quat('X','Z').to_matrix()
 if d:
  loft([[u+rot@V((0,i*d/2,j*w/2)) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for u in [p,q]],k)
 else:loft([section(u,rot,w/2,w/2,0,6 if w<.26 else 9) for u in [p,q]],k)
def meshOf(key,subset):
 global vt,faces,idx
 vt=[];faces=[];idx=[]
 for p in subset:
  if p[0]=='L':tube(p[2:5],p[5:8],p[8],p[1],p[9])
  elif p[0]=='Q':loft([[V(x) for x in row] for row in p[2]],p[1],p[3])
  else:geo(p)
 me=bpy.data.meshes.new(key)
 me.from_pydata(vt,[],faces)
 for m in mats.values():me.materials.append(m)
 for f,k in zip(me.polygons,idx):f.material_index=k
 me.update()
 bm=bmesh.new();bm.from_mesh(me)
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
 bm.to_mesh(me);bm.free()
 me.calc_loop_triangles()
 uv=me.uv_layers.new(name='Plank grain')
 for poly in me.polygons:
  axis=max(range(3),key=lambda i:abs(poly.normal[i]))
  for i in poly.loop_indices:
   p=me.vertices[me.loops[i].vertex_index].co
   uv.data[i].uv=(p[1 if axis==0 else 0]/9,p[1 if axis==2 else 2]/9)
 return me
def compress(me,key):
 sc=min(900,int(32600/max(abs(p) for v in me.vertices for p in v.co)))
 vs=''.join('%04x'%round(q*sc+32768) for v in me.vertices for q in (v.co.x,v.co.z,-v.co.y))
 fs=''.join('%04x%04x%04x%02x'%(*t.vertices,t.material_index) for t in me.loop_triangles if t.area>1.e-7)
 assert len(fs)//14<20000,key
 import hashlib
 digest=hashlib.sha1((vs+fs+str(sc)+str(rgb[:max(p.material_index for p in me.polygons)+1])).encode()).hexdigest()[:10]
 data=[rgb,vs,fs,sc,digest]
 with open('hillside/'+key+'.pack','w') as file:json.dump(data,file,separators=(',',':'))
 return [key,digest,len(fs)//14]
library={}
def gen(key):
 if key in library:return library[key]
 keep=[];pieces=[];tri=0;objs=[];meta=[]
 for p in parts[key]:
  if p[0] in ('F','T','S','P','H') or p[1]=='net':keep.append(p);continue
  pieces.append(p)
 if pieces:
  def bake(ps):
   me=meshOf(key+'_'+str(len(objs)),ps)
   if len(me.loop_triangles)>18000:
    bpy.data.meshes.remove(me)
    bake(ps[:len(ps)//2]);bake(ps[len(ps)//2:]);return
   name=key+'_'+str(len(objs));meta.append(compress(me,name));objs.append(me)
  bake(pieces)
 library[key]=keep,objs,meta
 return library[key]
bpy.context.scene.unit_settings.scale_length=.28
for name in ["oak", "iron", "wood", "tin", "seam", "cedar", "honey", "rubber", "steel", "red", "orange", "cream", "navy", "post", "stone", "pine", "yellow", "green", "blue", "trim", "bark", "glass", "coal", "straw", "hay", "b28137", "net", "rust", "scarlet", "black", "white", "191a1c", "252527", "5e6261", "242424", "303336", "ce5c21", "b9481a", "b03c21", "cf6b22", "d29827", "44714f", "325269", "264964", "36656c", "bd8722", "ac3820", "8b3223", "905039", "854828", "af7144", "493934", "bea178", "d3b98f", "344d55", "bcb69e", "596f37", "sage", "45622d", "aqua", "9c342c", "346839", "bottle", "25313a", "a5abaa", "225898", "c38e29", "528487", "a03528", "walnut", "78452a", "834926", "86502f", "905c37", "934335", "632f25", "913e2d", "883829", "984331", "733522", "a05221", "olive", "c7b07a", "b36926", "leaves", "c87b1b", "59391d", "d59827", "75833b", "586532", "rope", "754329"]:shade(name)
for i in [2,3,4,1]+[n for n in sites if n>4]:
 items=sites[i]
 keys=list(dict.fromkeys(t[1] for t in items))
 for key in keys:gen(key)
 records={k:clean(library[k][0]) for k in keys}
 manifest={k:library[k][2] for k in keys}
 data=dict(id=i,sites=clean(items),parts=records,meshes=manifest)
 path='hillside/Hill%d.json'%i
 json.dump(data,open(path,'w'),separators=(',',':'))
 print(path,os.path.getsize(path),len(items),sum(len(manifest[k]) for k in keys))
 coll=bpy.data.collections.new('West '+str(i));bpy.context.scene.collection.children.link(coll)
 for label,key,x,y,a,dz in items:
  for me in library[key][1]:
   obj=bpy.data.objects.new(label+' | '+key,me);coll.objects.link(obj);obj.location=(x,y,dz);obj.rotation_euler.z=radians(a)
  for rec in library[key][0]:
   if rec[0] in ('S','B'):
    me=meshOf(key+' sign',[rec])
    obj=bpy.data.objects.new(rec[-1] or 'Canvas',me);coll.objects.link(obj);obj.location=(x,y,dz);obj.rotation_euler.z=radians(a)
    if rec[0]=='S':
     f=bpy.data.curves.new('Paint','FONT');f.body=rec[-1];f.align_x='CENTER';f.align_y='CENTER';f.extrude=.02;f.materials.append(mats.get('cream',list(mats.values())[0]))
     txt=bpy.data.objects.new(f.body,f);coll.objects.link(txt);txt.parent=obj
     txt.location=V(rec[2:5])+mat(rec[8],0,0)@V((0,-.11,0))
     txt.rotation_euler=(pi/2,0,radians(rec[8]));txt.scale=(min(rec[5]*1.46/len(f.body),rec[7]),rec[7]*.9,.4)
json.dump(list(mats.keys()),open('hillside/palette.json','w'))
for scr in bpy.data.screens:
 for area in scr.areas:
  if area.type=='VIEW_3D':
   v=area.spaces.active;v.region_3d.view_distance=690;v.region_3d.view_location=(-100,300,0);v.shading.color_type='MATERIAL';v.clip_end=6000
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/CherryCrestWest.blend"))

"""Run from repo root with Python, numpy, scipy and soundfile. Output directory is argv[1]."""
from pathlib import Path
import sys
import soundfile as sf
import numpy as np
from scipy.signal import butter,sosfilt
R=48000
out=Path(sys.argv[1])
out.mkdir(exist_ok=True,parents=True)
rng=np.random.default_rng(14002)
u=rng.uniform
names='bus_stop main_and_roosevelt subway_entrance restaurant_exhaust shopping_arcade basement_restaurant pool_hall loading_court lirr_crossing q14_depart car_pass_01 car_pass_02'.split()
def norm(x):return x/np.sqrt(np.mean(x*x))
def t(d):return np.arange(round(R*d))/R
def noise(d,l,h):
 return norm(sosfilt(butter(2,[l,h],fs=R,btype='band',output='sos'),rng.normal(size=round(d*R))))
def sine(f,x):return np.sin(2*np.pi*f*x)
def put(at,a,p=0):
 i=round(at*R)%N
 b=a[:,None]*np.sqrt([1-p,1+p])
 k=min(N-i,len(b))
 y[i:i+k]+=b[:k]
 if k<len(b):y[:len(b)-k]+=b[k:]
def air(at,d,l,h,v,p=0,power=2):
 x=t(d);put(at,noise(d,l,h)*v*np.sin(np.pi*x/d)**power,p)
def strike(at,f,v,p,tail=.14):
 x=t(tail*7)
 a=sum(sine(f*k,x)*np.exp(-x*k/tail)/k for k in [1,1.56,2.74,4.3])
 put(at,v*(a+noise(len(x)/R,320,6300)*np.exp(-x/.005)*.65)*np.minimum(x/.001,1),p)
def motor(at,d,f,v,p=0):
 x=t(d); phase=np.cumsum(np.interp(x,np.linspace(0,d,len(f)),f)+.6*sine(3.3,x))/R
 put(at,v*np.sin(np.pi*x/d)**1.4*sum(sine(k,phase)/k**.8 for k in [1,2,3,4,6]),p)
def crowd(rate):
 for _ in range(int(D*rate)):
  p=u(-.85,.85);at=u(0,D);f=u(103,215);vol=u(.045,.15)
  for j in range(rng.integers(3,10)):
   d=u(.1,.32);x=t(d);ph=np.cumsum(f*u(.88,1.16)*(1+.045*sine(2,x)))/R
   a=sum(sine(k,ph)*np.exp(-((k*f-u(380,760))/330)**2) for k in range(1,8))
   put(at,vol*norm(a)*np.sin(np.pi*x/d)**1.6,p);at+=d*u(.8,1.4)
for z,(name,D) in enumerate(zip(names,[45,60,30,30,45,45,45,30,40,6,4.3,5])):
 N=round(D*R);y=np.zeros((N,2))
 if z<9:
  for p in [-.86,0,.86]:
   for j in range(6):
    air(j*D/6+u(-.5,.5),D/2,65,[390,540,230,850,690,530,420,360,250][z],.11,p)
    air(j*D/6,D/2,480,3400,.022,p)
 if z in [0,1]:
  for j in range(int(D/3)):
   a=u(0,D);p=u(-.85,.85);d=u(5,12)
   motor(a,d,[u(70,100),u(100,145),u(65,88)],u(.09,.25),p)
   air(a,d,240,1550,u(.09,.18),p)
  if z==0:
   motor(-9,31,[48,49,48,51,48,49],.24,-.46);air(14,1.45,1200,5200,.18,-.45,1)
  else:
   crowd(3)
   for a in [4,16,27,48]:
    for j in range(8):
     b=a+j*.49+u(-.03,.03);p=(j-4)/6
     strike(b,154,u(.21,.51),p,.032);air(b,.14,780,3100,.095,p)
 if z==2:
  air(4,20,37,113,.58);air(6,17,260,580,.13,.4)
  for a in [1,9,10.7,24.4]:
   for j in range(3):strike(a+j*.124,880-j*96,.49,-.33,.042)
 if z==3:
  for j in range(3):motor(j*10,20,[91,91.3,91],.19,.25)
  for a in [8,23.6]:
   strike(a,395,.55,-.3);strike(a+.19,617,.36,-.31)
 if z in [4,5,6]:
  crowd([2.7,3.9,1.5][z-4])
  if z==4:
   for j in range(11):air(11+j*.097,u(.04,.21),1700,7500,u(.08,.24),.53)
   for a in [5,25,36]:
    strike(a,1470,.47,-.6,.019);strike(a+.08,960,.3,-.6,.014)
   air(24,13,980,1550,.048,.6)
  if z==5:
   air(-8,29,1100,4100,.065,-.7)
   for a in [3,9.4,18,24,38,39]:
    p=u(-.68,.68);strike(a,225,.65,p,.055);strike(a+.04,u(1050,1720),.5,p,.24)
  if z==6:
   for a in [3,14,23,37]:
    p=u(-.75,.75);strike(a,770,1,p,.024);air(a,1.57,110,340,.135,p)
    strike(a+u(.34,1.55),1140,.81,-p,.032)
 if z==7:
  motor(2,21,[57,59,59,59,58],.38,-.34)
  for j in range(15):
   a=14+j*.32;p=(j-7)/10;strike(a,180,.4,p,.05);strike(a+.063,256,.51,p,.04)
   air(a,.33,320,1150,.1,p)
 if z==8:
  air(3,31,55,290,.69);air(3,29,415,1160,.29)
  motor(6,25,[339,335,319],.14)
  for j in range(16):
   a=6+j*1.39;v=np.sin(j*np.pi/16)
   for b in [a,a+.18]:
    strike(b,102,v,(j-8)/11,.19);strike(b,589,v*.35,.3,.41)
 if z==9:
  air(.03,.51,520,2900,.24)
  for a in [.44,.56]:strike(a,94,1.8,0,.079)
  air(.52,1.19,940,6500,.58,0,.75)
  motor(.05,5.86,[46,48,65,86,102,75,86,93,76,62],.88)
  air(1.04,4.9,105,810,.34)
 if z==10:
  a,r=sf.read('assets/music/pt06/vehicle.ogg',always_2d=True);assert r==R
  put(0,norm(a.mean(axis=1))*.31);motor(.12,4,[128,167,179,117,97],.72)
 if z==11:
  motor(.05,4.88,[67,78,87,66,55],.44);air(.04,4.9,85,1100,.74);air(.95,3,870,3300,.22)
 if z in [2,4,5,6,7]:
  for ms,g in [(19,.18),(37,.13),(73,.08),(117,.04)]:y+=g*np.roll(y[:,::-1],ms*48,axis=0)
 if z>=9:y=y.mean(axis=1)
 y-=y.mean(axis=0)
 # Short endpoint taper for independent Vorbis blocks.
 k=240 if z<9 else 960
 w=np.sin(np.linspace(0,np.pi/2,k))**2
 y[:k]*=w if y.ndim==1 else w[:,None];y[-k:]*=w[::-1] if y.ndim==1 else w[::-1,None]
 y=norm(y)*10**([-34,-33,-34,-37,-34,-35,-36,-35,-33,-25,-27,-26][z]/20)
 folder=Path('assets/audio')/('ambience' if z<9 else 'flushing/events')
 folder.mkdir(exist_ok=True,parents=True)
 sf.write(out/(name+'.flac'),y,R,subtype='PCM_24')
 file=folder/(name+'.ogg')
 sf.write(file,y,R,subtype='VORBIS')
 a,r=sf.read(file,always_2d=True);assert len(a)==N and r==R
 b=np.tile(a,(2,1));delta=np.abs(np.diff(b,axis=0))
 db=lambda v:20*np.log10(max(v,1e-12))
 print(name,D,'peak/DC/mono loss/seam step/max step dB',*[round(db(v),2) for v in (abs(b).max(),abs(b.mean(0)).max(),np.std(b.mean(1))/np.std(b),delta[N-1].max(),delta.max())],flush=True)
 assert abs(b).max()<.9 and delta[N-1].max()<.005

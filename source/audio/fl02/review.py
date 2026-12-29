"""Offline mock. Run from root with output folder and ffmpeg path."""
from pathlib import Path
import numpy as np,soundfile as sf,subprocess,sys,re
out=Path(sys.argv[1]);ff=sys.argv[2];r=48000
def read(f):
 a,s=sf.read(f,always_2d=True);assert s==r;return a
m=read('assets/music/v3/OGG/02-Cash-Only.ogg')[:r*48]*.57
y=np.zeros_like(m)
def put(name,a,b,p=0):
 x=read('assets/audio/'+('ambience/' if b else 'flushing/events/')+name+'.ogg')
 n=round((b-a)*r) if b else len(x)
 t=np.arange(n)/r
 w=10**(-3*(1-np.clip(np.minimum(t,t[-1]-t)/.8,0,1))) if b else np.ones(n)
 pan=p*np.linspace(-1,1,n) if not b else np.zeros(n)
 y[round(a*r):round(a*r)+n]+=x[:n]*w[:,None]*np.sqrt(np.stack([1-pan,1+pan],1))
put('bus_stop',0,10);put('q14_depart',1,None,.65);put('main_and_roosevelt',9,21);put('restaurant_exhaust',10,15);put('subway_entrance',12,19);put('car_pass_01',13,None,-.75);put('shopping_arcade',20,37);put('main_and_roosevelt',36,48);put('car_pass_02',39,None,.6)
for name,x in [('A-Score',m),('B-Mock',m+y),('C-Isolated',y)]:
 f=str(out/(name+'.wav'))
 x[-24000:]*=np.linspace(1,0,24000)[:,None]
 sf.write(f,x,r,subtype='FLOAT')
 def measure(path):
  log=subprocess.run([ff,'-i',path,'-af','ebur128','-f','null','-'],capture_output=True,text=True).stderr
  return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',log)[-1])
 gain=min((-22 if name[0]!='C' else -21)-measure(f),-2-20*np.log10(np.max(abs(x))))
 o=str(out/('FL02-'+name+'.mp3'))
 subprocess.run([ff,'-loglevel','error','-y','-i',f,'-af',f'volume={gain}dB','-b:a','224k',o],check=True)
 print(name,measure(o))

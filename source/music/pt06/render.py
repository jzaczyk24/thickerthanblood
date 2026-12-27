"""Legacy PT06 prototype only. Never overwrite approved Logic mixes. Run from repo root. Requires numpy scipy mido soundfile pyloudnorm."""
from pathlib import Path
import json
import os
import tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt
import mido
import pyloudnorm as loud
S=48000
src=Path(tempfile.mkdtemp(prefix='pt06-prototype-'))
game=src/'game'
proof=src/'listen'
proof.mkdir()
V3=Path('assets/music/v3')
print('Legacy prototype output', src)
meter=loud.Meter(S)
rng=np.random.default_rng(24031985)
manifest=[]
levels={}
def write(path,y,typ='PCM_24'):
    path.parent.mkdir(exist_ok=True,parents=True)
    sf.write(path,y,S,subtype=typ)
def filt(a,hz,kind='low'):
    return sosfilt(butter(2,hz,kind,fs=S,output='sos'),a)
def time(sec):
    return np.arange(round(S*sec))/S
def env(t,a,d,r):
    return (1-np.exp(-t/a))*np.exp(-t/d)*np.minimum(1,(t[-1]-t)/r)**2
def tone(inst,n,sec):
    f=440*2**((n-69)/12)
    t=time(sec+.16)
    p=2*np.pi*f*t
    if inst in ('felt','tines','upper'):
        soft=inst=='felt'
        u=np.sin(p+.68*np.exp(-t*11)*np.sin(p*3.002))+.27*np.sin(p*2.003)*np.exp(-t*3)
        u+=.14*np.sin(p*.998)+.11*np.sin(p*3.01)*np.exp(-t*5)
        u+=.043*filt(rng.normal(size=len(t)),2500)*np.exp(-t*44)
        return u*env(t,.008 if soft else .003,1.16 if soft else .74,.16)
    if inst=='bass':
        return np.tanh(1.4*(np.sin(p)+.33*np.sin(2*p)+.12*np.sin(p*3)))*env(t,.006,1.8,.15)
    if inst=='brass':
        t=time(sec+.074)
        y=np.zeros_like(t)
        for det in [.995,1.003,1.006]:
            a=2*np.pi*f*det*(t+.00026*np.exp(-65*t)+.00004*np.sin(t*33))
            y+=sum(np.sin(i*a+0.19*i)/i**.82 for i in range(1,13))
        return filt(y/3,3200)*env(t,.012,.53,.074)
    t=time(.50)
    noise=rng.normal(size=len(t))
    if n==36:
        return np.tanh(1.8*np.sin(2*np.pi*(51*t-1.8*np.exp(-t*46))))*env(t,.0007,.099,.07)
    if n==38:
        bark=filt(filt(noise,870,'high'),8700)
        return np.tanh(1.45*bark+.98*np.sin(2*np.pi*191*t)*np.exp(-17*t))*env(t,.0006,.077,.07)
    if n==37:
        return (.38*filt(noise,1800)+np.sin(2*np.pi*880*t)+.4*np.sin(2*np.pi*1442*t))*env(t,.0006,.015,.02)
    return filt(noise,7600,'high')*env(t,.0006,.028 if n==42 else .13,.06)
def score(key,bpm,bars,target,loop,events):
    beat=60/bpm
    N=round(S*beat*4*bars)
    stems={}
    mid=mido.MidiFile(ticks_per_beat=480)
    meta=mido.MidiTrack()
    mid.tracks.append(meta)
    meta.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(bpm)))
    meta.append(mido.MetaMessage('time_signature',numerator=4,denominator=4))
    meta.append(mido.MetaMessage('end_of_track',time=4*bars*480))
    for ix,part in enumerate(sorted(set(e[0] for e in events))):
        tr=mido.MidiTrack()
        tr.name=part
        mid.tracks.append(tr)
        ch=9 if part=='break' else ix
        tr.append(mido.Message('program_change',channel=ch,program={'felt':0,'upper':4,'tines':4,'bass':33,'brass':61,'break':0}[part]))
        track=[]
        y=np.zeros((N,2))
        for inst,at,n,d,v,pan in events:
            if inst!=part: continue
            a=round(at*480)
            track.extend([(a,n,max(1,min(127,round(v*110)))),(min(1920*bars,a+round(d*480)),n,0)])
            sig=tone(inst,n,d*beat)*v
            start=round(S*at*beat)
            if not loop: sig=sig[:N-start]
            pos=np.arange(start,start+len(sig))%N
            y[pos]+=sig[:,None]*np.sqrt([1-pan,1+pan])
        prev=0
        for tick,n,v in sorted(track):
            tr.append(mido.Message('note_on' if v else 'note_off',channel=ch,note=n,velocity=v,time=tick-prev))
            prev=tick
        if part not in ('bass','break'):
            dry=y.copy()
            for j,dt in enumerate([.022,.038,.063,.084,.111,.138,.166,.212,.249,.323,.481]):
                k=round(S*dt)
                if loop: y+=np.roll(dry[:,::-1],k,axis=0)*.109*.83**j
                else: y[k:]+=dry[:-k,::-1]*.109*.83**j
        if not loop: y[-2400:]*=np.linspace(1,0,2400)[:,None]
        stems[part]=y
    mid.save(src/(key+'.mid'))
    gain=min(.835/np.max(abs(sum(stems.values()))),10**((target-meter.integrated_loudness(sum(stems.values())))/20))
    for name,a in stems.items(): write(src/'stems'/key/(name+'.flac'),a*gain)
    y=sum(stems.values())*gain
    write(src/(key+'.wav'),y)
    write(game/(key+'.ogg'),y,'VORBIS')
    manifest.append(dict(id=18+len(manifest),title=key.replace('_',' ').title(),scene='PT06 audition',bpm=bpm,bars=bars,loop=loop,frames=N,rate=S,beats_per_bar=4,ogg=key+'.ogg'))
    return audit(key,y)
def audit(key,y):
    x,sr=sf.read(game/(key+'.ogg'))
    assert sr==S and x.shape==y.shape and abs(x).max()<1
    levels[key]=dict(frames=len(x),LUFS=round(meter.integrated_loudness(x),2),peak_db=round(20*np.log10(abs(x).max()),2),wrap_delta=round(abs(x[0]-x[-1]).max(),5))
    return x
def home(alt):
    ev=[]
    for tr in mido.MidiFile(V3/'MIDI/01-150th-Street.mid').tracks:
        at=0
        for m in tr:
            at+=m.time/480
            if m.type!='note_on' or m.velocity==0 or at>=32: continue
            pos=at%4
            if tr.name=='Electric Piano' and (pos<.09 or (2.2<pos<2.46 and not alt)):
                ev.append(('felt',at,m.note,2.5 if pos<.09 else .65,.22 if pos<.09 else .12,(m.note-59)/24))
            if tr.name=='Pulse Bass' and (pos<.1 or (pos>3.5 and not alt)):
                ev.append(('bass',at,m.note,2.2 if pos<.1 else .18,.31,0))
            if tr.name=='Vibes' and (at<8 or at>=16):
                ev.append(('upper',at,m.note,.64,.275,.12))
    for beat,n in [(8.03,67),(8.8,71),(9.61,74),(11.12,71),(12.1,67),(12.82,70),(13.36,76),(15.53,69),(26.56,69),(27.55,67),(29.02,64)]:
        ev.append(('upper',beat,n,.86,.225,-.14))
    if alt:
        for j in range(8):
            ev.extend([('break',4*j+1.03,37,.1,.106,-.3),('break',4*j+3.03,37,.1,.079,.28),('break',4*j+2.57,42,.1,.04,.18)])
    return score('kitchen_pulse' if alt else 'kitchen_keys',90,8,-24 if alt else -22,True,ev)
def results(bed):
    ev=[]
    bars=8 if bed else 4
    chords=[[55,58,62,63],[53,56,60,63],[55,58,62,65],[53,57,60,62]]
    for bar in range(bars):
        a=bar*4
        root=[36,32,39,34][bar%4]
        for off,d,v in ([(0,1.5,.26),(2.57,.48,.145)] if bed else [(0,.62,.33),(.78,.38,.2),(2.29,.52,.24)]):
            for i,n in enumerate(chords[bar%4]):
                ev.append(('tines',a+off+.011*i,n,d,v,(i-1.5)*.24))
        for off,d,n in ([(0,1.22,root),(2.55,.58,root+7)] if bed else [(0,.66,root),(.78,.42,root+12),(1.55,.62,root),(2.29,.4,root+7),(3.54,.26,root+12)]):
            ev.append(('bass',a+off,n,d,.46 if bed else .73,0))
        for j in range(8):
            ev.append(('break',a+j*.5+.045*(j%2),42,.11,(.074 if bed else .145)*(1-.38*(j%2)),(-1)**j*.24))
        for off in ([0,2.28] if bed else [0,.78,1.55,2.28]):
            ev.append(('break',a+off,36,.18,.45 if bed else .98,0))
        for off in [1.014,3.013]:
            ev.append(('break',a+off,37 if bed else 38,.2,.18 if bed else .78,-.08))
        if not bed: ev.append(('break',a+2.79,38,.14,.22,.09))
    if bed:
        for at,n in [(2.56,75),(3.07,72),(10.56,70),(11.07,67),(18.56,75),(19.07,72),(26.56,74),(27.55,70),(30.55,65)]:
            ev.append(('upper',at,n,.6,.16,.18))
    else:
        ev.append(('break',0,49,.3,.26,.08))
        for t,n,d in [(0,79,.62),(.78,75,.25),(1.55,77,.31),(2.29,79,.72),(4,80,.53),(4.78,79,.24),(5.55,75,.38),(6.28,72,.62),(8,82,.62),(8.78,79,.23),(9.54,75,.59),(10.29,77,.32),(11,79,.55),(12,77,.47),(12.79,74,.29),(13.55,70,.48)]:
            for i,k in enumerate([0,-12,-7 if n in (79,77,74) else -5]):
                ev.append(('brass',t+.007*i,n+k,d,[.32,.34,.19][i],[.2,-.23,-.04][i]))
        for t,n in [(14.02,41),(14.53,43),(14.79,46),(15.24,47)]:
            ev.append(('bass',t,n,.19,.5,0))
    return score('results_bed' if bed else 'ordinary_win',96,bars,-23 if bed else -16.8,bed,ev)
A=home(False)
B=home(True)
intro=results(False)
bed=results(True)
(game/'cues.json').write_text(json.dumps(manifest,indent=2)+'\n')
def fx(key,d,target):
    t=time(d)
    r=t/d
    white=rng.normal(size=len(t))
    pan=np.zeros_like(t)
    if key=='brake':
        y=filt(filt(white,2800,'high'),6800)*np.exp(-5*r)*np.minimum(1,r*22)+.017*np.sin(2*np.pi*(1490*t-111*t*t))*np.sin(np.pi*r)**8
    if key=='vehicle':
        y=(filt(white,820)*.64+.11*np.sin(2*np.pi*(89*t+7*np.log(np.cosh(3*t-6))*-1)))*np.sin(np.pi*r)**5
        pan=(2*r-1)*.88
    if key=='leaves':
        y=filt(white,3100,'high')*sum(np.exp(-((r-p)/.036)**2)*v for p,v in [(.15,.4),(.34,1),(.41,.65),(.63,.6),(.74,.38)])
    if key=='shop_bell':
        y=sum(np.sin(2*np.pi*f*t)*np.exp(-t*b)*v for f,b,v in [(1370,4,1),(2085,4,.42),(3290,8,.34),(1365,5,.7)])
        y+=np.roll(y,7000)*.32
    y*=np.minimum(1,t*500)*np.minimum(1,(d-t)*20)
    y=y[:,None]*np.sqrt(np.stack([1-pan,1+pan],axis=1))
    y*=10**(target/20)/abs(y).max()
    write(src/(key+'.wav'),y)
    write(game/(key+'.ogg'),y,'VORBIS')
    return audit(key,y)
sounds=[fx(*p) for p in [('brake',1.3,-18),('vehicle',4.3,-17),('leaves',1.2,-20),('shop_bell',1.4,-15)]]
def original(num):
    y=sf.read(next((V3/'OGG').glob(num+'*.ogg')))[0]
    levels[num]=dict(LUFS=round(meter.integrated_loudness(y),2))
    return y
battle=original('08')
street=original('01')
roof=original('06')
def mix(a,b,secs):
    n=round(secs*S)
    t=np.linspace(0,1,n)[:,None]
    return np.concatenate([a[:-n],a[-n:]*(1-t)+b[:n]*t,b[n:]])
def audition(name,x):
    x=x.copy()
    x[-S:]*=np.linspace(1,0,S)[:,None]
    write(Path(os.getenv('PT06_PREVIEW', str(Path(tempfile.gettempdir())/'pt06-review')))/(name+'.wav'),x,'PCM_16')
for name,phrase in [('normal',np.concatenate([intro,bed[:S*4]])),('immediate',intro[:round(.35*S)]),('hold',np.concatenate([intro,bed,bed,bed]))]:
    audition(name,mix(mix(battle[:S*5],phrase,.02),street[8*S:15*S],.12))
audition('escape',mix(battle[:S*5],street[8*S:15*S],.12))
y=street[:S*53].copy()*.76
for at,fxs in zip([2,16,31,48],sounds):
    y[at*S:at*S+len(fxs)]+=fxs
audition('avenue',y)
for lab,x in [('A',A),('B',B)]:
    audition(lab,x[:S*6])
levels['intro_to_bed_delta']=float(np.max(abs(intro[-1]-bed[0])))
(proof/'levels.json').write_text(json.dumps(levels,indent=2)+'\n')
print(levels)

"""Original synthesized DON'T DROP IT! sounds; no recordings or third-party samples."""
from pathlib import Path
import array,json,math,random,wave
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'art/audio';OUT.mkdir(parents=True,exist_ok=True)
RATE=24000
rng=random.Random(77191)
def tone(duration,freq,decay=7,amount=.5,bend=0):
 data=[];phase=0
 for i in range(round(duration*RATE)):
  t=i/RATE;phase+=math.tau*(freq+bend*math.exp(-t*24))/RATE
  env=min(1,t/.006)*math.exp(-decay*t)*min(1,max(0,duration-t)/.025)
  data.append(amount*env*(math.sin(phase)+.12*math.sin(phase*2.01)+.04*math.sin(phase*3.02)))
 return data

def mix(duration,notes):
 data=[0.0]*round(duration*RATE)
 for when,sound in notes:
  start=round(when*RATE)
  for i,v in enumerate(sound):
   if start+i<len(data):data[start+i]+=v
 return data

def rubber(power):
 duration=.16+power*.16;freq=330-power*110
 data=tone(duration,freq,16-power*7,.55+power*.12,130+power*160)
 for i in range(min(len(data),round(.03*RATE))):
  t=i/RATE;data[i]+=(rng.random()*2-1)*.12*math.exp(-t*130)
 return data

def shuffle(duration=.15):
 prev=0;data=[]
 for i in range(round(duration*RATE)):
  t=i/RATE;prev=prev*.68+(rng.random()*2-1)*.32
  data.append(prev*.5*math.sin(math.pi*t/duration)**2)
 return data
sounds={
 'Perfect':mix(.55,[(i*.075,tone(.3,880*2**(n/12),12,.25)) for i,n in enumerate([0,7,12])]),
 'Purchase':mix(.42,[(0,tone(.22,740,16,.25)),(.11,tone(.3,1110,13,.25))]),
 'HitBass':mix(.35,[(0,tone(.35,72,12,.5,55)),(0,shuffle(.22))]),
 'Dash':shuffle(.28),
 'HitSoft':rubber(.1),'HitMedium':rubber(.5),'HitStrong':rubber(1),
 'Bounce':tone(.16,390,22,.35,100),'Click':tone(.075,820,38,.32,80),
 'Charge':mix(.7,[(i*.1,tone(.18,440*2**(i/12),18,.13)) for i in range(6)]),
 'Danger':mix(.23,[(0,tone(.1,730,20,.24)),(.115,tone(.1,880,20,.21))]),
 'Countdown':tone(.18,660,17,.35),'Footstep':shuffle(),
 'Landing':mix(.23,[(0,shuffle(.17)),(0,tone(.22,145,23,.25,30))]),
 'Elimination':mix(.65,[(i*.14,tone(.27,440*2**(n/12),12,.25)) for i,n in enumerate([0,-3,-7,-12])]),
 'Victory':mix(1.7,[(i*.14,tone(.6,523.25*2**(n/12),6,.24)) for i,n in enumerate([0,4,7,12,7,12])]),
}
# 16-second loop with soft marimba-like tones, no borrowed melody or recording.
melody=[0,7,4,2,9,7,4,2,0,4,7,12,9,7,2,4]
notes=[]
for i,n in enumerate(melody):
 notes.append((i*.9,tone(.7,261.63*2**(n/12),7,.12)))
 if i%4==0:
  for harmonic in [0,7]:notes.append((i*.9,tone(1.8,130.81*2**(harmonic/12),2,.045)))
sounds['Music']=mix(16,notes)
manifest=[]
for name,data in sounds.items():
 peak=max(abs(v) for v in data) or 1;gain=min(1,.88/peak)
 samples=array.array('h',(round(max(-1,min(1,v*gain))*32767) for v in data))
 path=OUT/(name+'.wav')
 with wave.open(str(path),'wb') as out:out.setnchannels(1);out.setsampwidth(2);out.setframerate(RATE);out.writeframes(samples.tobytes())
 manifest.append({'key':name,'file':path.name,'duration':round(len(data)/RATE,4),'peak':round(peak*gain,4),'sample_rate':RATE,'asset_id':None,'status':'Original local WAV; upload to Roblox and set Assets.Audio[key] to verified ID'})
(OUT/'upload-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(json.dumps({'files':len(manifest),'total_seconds':sum(x['duration'] for x in manifest),'peak':max(x['peak'] for x in manifest)},indent=2))

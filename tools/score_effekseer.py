"""Author original scale-independent masks and 48-tick Effekseer emitters for the score sequences."""
from pathlib import Path
import xml.etree.ElementTree as ET
import math
import random
import shutil
import os
import tempfile
import threading
import subprocess
import base64
import io
import hashlib
import json
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from functools import partial

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from playwright.sync_api import sync_playwright

OUT = Path(__file__).resolve().parents[1] / "art/score"
SOURCE = OUT / "effekseer"
SHEETS = OUT / "flipbooks"
SOURCE.mkdir(exist_ok=True, parents=True)
SHEETS.mkdir(exist_ok=True)
N = 256
v = (np.arange(N, dtype=np.float32) + .5) / N * 2 - 1
X, Y = np.meshgrid(v, -v)
R, A = np.hypot(X,Y), np.arctan2(Y,X)
grid = np.random.default_rng(801).uniform(-1,1,(256,256)).astype(np.float32)

def ramp(x):
    t = np.clip(x,0,1)
    return t*t*(3-2*t)

def noise(x,y):
    i,j = np.floor(x).astype('i'),np.floor(y).astype('i')
    s,t = ramp(x-i),ramp(y-j)
    def lookup(x,y):
        return grid[y % 256,x % 256]
    return (1-t)*((1-s)*lookup(i,j)+s*lookup(i+1,j))+t*((1-s)*lookup(i,j+1)+s*lookup(i+1,j+1))

def turbulence(x,y):
    return .63*noise(x,y)+.28*noise(x*2.14,y*2.14)+.13*noise(x*4.7,y*4.7)+.061*noise(x*9.1,y*9.1)

def alpha(shape):
    a = Image.fromarray((255*np.clip(shape,0,1)+.5).astype(np.uint8))
    sprite = Image.new("RGBA",a.size,"white")
    sprite.putalpha(a)
    return sprite

def fire(t):
    # A rolling updraft bends and shears three upward jets.
    burst = .56 + .43*ramp(t*6) - .19*ramp((t-.65)*3)
    h = (Y+.75-.57*t**3)/(1.56*burst)
    twist = turbulence(3.3*X+54,3*Y-3*t)
    u = X+.15*np.sin(9*Y-12*t)*h+.2*twist
    n = turbulence(8.5*u,2.8*h-3.8*t)
    s = np.maximum(0,4*h*(1-h))
    f = .54*s**.53*(1-h)**1 + .21*n + .08*twist - abs(u)
    for direction in (-1,1):
        f = np.maximum(f, .175*s-.39*abs(h-.32)+.12*n-abs(X+.14*twist-direction*(.21+h*.48+.07*np.sin(13*h-9*t))))
    envelope = ramp(10*(.96-abs(X)))*ramp(12*(.96-abs(Y)))
    f -= .48*ramp((t-.45)*1.8)
    hot = (.46*ramp(.5+10*f)+.58*ramp((f-.092)*13)+.38*np.exp(-650*f*f))*envelope
    return hot*ramp((1.02-t)*3.7)

def smoke(t):
    # Counter-turning eddies carry the top edge outward while the tail rises.
    x,y=X,Y+.29-.43*t
    a=np.arctan2(y,x)
    radius=np.hypot(x,y)
    twist=1.62*t*(.4+2*radius) + .29*np.sin(5*a-6*t)
    u=radius*np.cos(a+twist)
    v=radius*np.sin(a+twist)
    s=turbulence(3.4*u,3.8*v-1.5*t)
    n=turbulence(8*u+2*s,8*v-1.2*t)
    density=.29+.39*(1-np.exp(-5*t))+.28*s+.16*n-radius
    rim=.22*np.exp(-95*(density-.07)**2)
    core=(.49+.28*s+.11*n+.11*y)*ramp(4.2*density)
    return (core+rim)*ramp((1.015-t)*1.65)*ramp((.96-R)*9)

def lightning(t):
    # A leader and forks illuminate successive stepped paths.
    j=int(t*15+.5)
    rng=random.Random(195+j//3)
    bolt=Image.new('L',(N*3,N*3))
    pen=ImageDraw.Draw(bolt)
    def fork(start,end,width,depth):
        points=[start,end]
        for step in range(5):
            line=[start]
            for (x,y),(u,v) in zip(points,points[1:]):
                off=rng.uniform(-.34,.34)
                line.extend([((x+u)/2+off*(v-y),(y+v)/2+off*(x-u)),(u,v)])
            points=line
        if depth:
            for index in (5,13,24):
                x,y=points[index]
                r=rng.uniform(.18,.42)*depth/2
                xx=x+r*(1 if x<0 else -1)*rng.uniform(-.5,1.1)
                yy=y-r*.8
                fork((x,y),(np.clip(xx,-.8,.8),max(-.85,yy)),width*.47,depth-1)
        path=[((x+.026*math.sin(10*y+3*j)+1)*1.5*N,(1-y)*1.5*N) for x,y in points]
        pen.line(path,255 if depth else 173,width=max(1,round(width)),joint='curve')
    fork((-.105,.86),(.1,-.83),8-(j%3)*1.5,2)
    def blur(r):
        return np.asarray(bolt.filter(ImageFilter.GaussianBlur(r)).resize((N,N),Image.Resampling.LANCZOS))/255
    return (blur(.55)+1.55*blur(6)+2.17*blur(18)+2*blur(35))*ramp(12*(.97-R))*(1-.18*(j%3))*ramp((1.02-t)*3.4)

def energy(t):
    # Spiral strips wind at two rates, forming sharp cutouts in the radiating ring.
    a=A-3.8*t+3*R
    n=turbulence(4*X+1.7*t,4*Y-1.2*t)
    r=.126+.62*(1-(1-t)**2.8)
    d=R-r+.032*np.sin(6*a)+.033*n
    f=.48*np.exp(-220*d*d)+.7*np.exp(-3000*d*d)
    for i in range(3):
        phase=a*3-i*2.1+4*n*.09
        streak=d+.088*np.sin(phase)+.05*i
        w=.021+.022*np.cos(phase)
        f+=np.exp(-np.square(streak/(.006+w)))*np.maximum(0,.53+.5*np.sin(phase+5*t))
    return f*ramp((.97-R)*12)*ramp((1.015-t)*2.45)

def make_masks():
    for fn in (fire,smoke,lightning,energy):
        sheet=Image.new('RGBA',(N*4,N*4),(255,255,255,0))
        for frame in range(16):
            sheet.paste(alpha(fn(frame/15)),(N*(frame%4),N*(frame//4)))
        sheet.save(SOURCE/(fn.__name__.title()+'Core.png'))
    alpha(.65*np.exp(-14*R*R)+np.exp(-170*R*R)).save(SOURCE/'Mote.png')
    alpha(np.exp(-7*R*R)).save(SOURCE/'Halo.png')
    alpha(np.exp(-23*X*X-7*Y*Y)+.26*np.exp(-6*R*R)).save(SOURCE/'Shard.png')

def key(n):
    # Effekseer stores both endpoints of a randomized scalar. Equal endpoints
    # make the offline recording reproducible even for particles with velocity.
    return dict(Center=n,Max=n,Min=n)

def vec(x,y,z=0):
    return dict(X=key(x),Y=key(y),Z=key(z))

def xml(parent,tag,params):
    node=ET.SubElement(parent,tag)
    if isinstance(params,dict):
        for name,value in params.items():
            xml(node,name,value)
    else:
        node.text=f'{params:.7f}' if isinstance(params,float) else str(params)
    return node

def author(effect):
    project=ET.Element('EffekseerProject')
    layers=xml(xml(project,'Root',dict(Name=effect)),'Children',{})
    rng=random.Random(39)
    def emit(name,texture,xy=(0,0),wh=(2,2),v=(0,0),dv=(0,0),dr=0,angle=0,opacity=255,
             fade=11,start=0,life=48,grow=(0,0)):
        mat=dict(ColorTexture=texture+'.png',AlphaBlend=2,ZWrite=False,ZTest=False,Wrap=1)
        if texture.endswith('Core'):
            params=dict(Size=dict(X=N,Y=N),FrameLength=dict(Value=3,Infinite=False),FrameCountX=4,FrameCountY=4)
            mat.update(UV=2,UVAnimation=dict(AnimationParams=params))
        if fade:
            mat.update(FadeInType=1,FadeIn=dict(Frame=3),FadeOutType=1,FadeOut=dict(Frame=fade))
        xml(layers,'Node',dict(
            CommonValues=dict(Life=key(life), GenerationTimeOffset=key(start)),
            LocationValues=dict(Type=1,PVA=dict(Location=vec(*xy),Velocity=vec(*v),Acceleration=vec(*dv))),
            RotationValues=dict(Type=1,PVA=dict(Rotation=vec(0,0,angle),Velocity=vec(0,0,dr))),
            ScalingValues=dict(Type=1,PVA=dict(Scale=vec(*wh,1),Velocity=vec(*grow))),
            RendererCommonValues=mat,
            DrawingValues=dict(Type=2,Sprite=dict(Billboard=3),ColorAll=dict(Fixed=dict(R=255,G=255,B=255,A=opacity))),
            IsRendered=True, Name=name,Children={}))
    emit('Lead | '+effect,effect+'Core',fade=0,opacity={'Fire':194,'Energy':224,'Smoke':226,'Lightning':255}[effect])
    if effect=='Fire':
        emit('Reflected light','Halo',(0,-.31),(1.8,1.22),v=(0,.008),opacity=65,fade=30)
        for i in [-1,1]:
            emit('Side tongue','FireCore',(i*.235,-.21),(.89,1.12),v=(0,.008),dr=-.31*i,
                 angle=-13*i,opacity=101,start=3 if i==1 else 1,life=42,fade=20)
    if effect=='Smoke':
        for i in range(5):
            a=i*math.tau/5
            x,y=math.cos(a),math.sin(a)
            emit('Curl %02d'%i,'SmokeCore',(.135*x,.09*y),(.87,.72),v=(x*.006,y*.005+.002),
                 angle=a*9,dr=(-1)**i*.64,opacity=56,grow=(.011,.011),life=44,fade=21,start=i)
    if effect=='Energy':
        emit('Countercurrent','EnergyCore',wh=(1.72,1.72),angle=62,dr=-8,opacity=97,fade=21)
        emit('Concentration','Halo',wh=(.8,.8),grow=(-.012,-.012),life=33,fade=28,opacity=195)
    if effect=='Lightning':
        emit('Return stroke','LightningCore',(-.03,0),(.67,1.82),v=(.0015,0),
             angle=16,dr=-.32,start=2,life=41,fade=19,opacity=98)
        for x,y in [(-.1,.79),(.1,-.78)]:
            emit('Ion trail','Halo',(x,y),(.94,.38),opacity=194,life=30,fade=25)
            emit('Contact','Shard',(x,y),(.16,1.04),angle=90,opacity=206,life=31,fade=23)
    if effect!='Smoke':
        for i in range(14):
            span=rng.uniform(.046,.144)
            angle=i*137.51
            a=math.radians(angle)
            if effect=='Fire':
                x,y=rng.uniform(-.47,.47),rng.uniform(-.57,-.19)
                vx,vy=x*.016,rng.uniform(.022,.037)
                ax,ay=-.00021*x,0
                angle=x*-34
            elif effect=='Energy':
                x,y=.16*math.cos(a),.16*math.sin(a)
                vx,vy=x*.147-y*.078,y*.147+x*.078
                ax,ay=-.003*x,-.003*y
                angle+=115
            else:
                x,y=rng.uniform(-.15,.15),rng.uniform(-.59,.54)
                vx,vy=.022*math.cos(a),.012*math.sin(a)
                ax,ay=0,-.00028
                angle+=90
            emit('Drifting sparks %02d'%i,'Mote' if i%3==1 else 'Shard',(x,y),(span*.64,span*2),
                 (vx,vy),(ax,ay),dr=.28,angle=angle,opacity=rng.randint(152,255),start=rng.randint(0,13),
                 life=rng.randint(16,29),fade=13)
    for tag,value in dict(ToolVersion='1.70',Version=3,StartFrame=0,EndFrame=47,IsLoop=True).items():
        xml(project,tag,value)
    ET.indent(project)
    path=SOURCE/(effect+'.efkproj')
    ET.ElementTree(project).write(path,encoding='utf-8',xml_declaration=True)
    binary=path.with_suffix('.efk')
    native=path.with_suffix('.efkefc')
    compiler=Path(os.environ['EFFEKSEER_CLI']).resolve()
    # Check the compiler included every texture and wrote fresh binaries.
    previous = [f.stat().st_mtime_ns if f.exists() else -1 for f in (binary,native)]
    subprocess.run([compiler,'-cui','-in',path,'-o',native,'-e',binary],
                              cwd=compiler.parent,check=True,capture_output=True)
    assert all(f.stat().st_mtime_ns!=t for f,t in zip((binary,native),previous))
    for ref in set(n.text for n in project.iter('ColorTexture')):
        if ref.encode('utf-16le') not in binary.read_bytes():
            raise RuntimeError(ref)
    if not native.read_bytes().startswith(b'EFKE'):
        raise ValueError(native)
    return len(layers)

EFFECTS=('Fire','Smoke','Lightning','Energy')
if __name__=='__main__':
    make_masks()
    for fx in EFFECTS:
        print(fx,author(fx),flush=True)

class LocalRuntime(SimpleHTTPRequestHandler):
    def log_message(self,*args):
        pass

def render():
    hashes={'effekseer.js':'515bf5f0a5bc6c665e3d9884490f986518c3b3c382b8fe04de4ac07a8333b7ad',
            'effekseer.wasm':'ad29bcee74521e6f103b30a4bab012ecd4b6cd57f06053e3cfe87af26f6ff775'}
    proof={}
    with tempfile.TemporaryDirectory() as td, sync_playwright() as p:
        path=Path(td)
        for name,hash_value in hashes.items():
            src=Path(os.environ['EFFEKSEER_WEB'])/name
            assert hashlib.sha256(src.read_bytes()).hexdigest()==hash_value,src
            shutil.copy(src,path)
        for file in SOURCE.iterdir():
            if file.suffix in ('.efk','.png'):
                shutil.copy(file,path)
        (path/'index.html').write_text('<link rel="icon" href="data:,"><script src="effekseer.js"></script><canvas width="512" height="512"></canvas>')
        with ThreadingHTTPServer(('127.0.0.1',0),partial(LocalRuntime,directory=td)) as srv:
            thread=threading.Thread(target=srv.serve_forever,daemon=True)
            thread.start()
            browser=p.chromium.launch(channel='chrome',args=['--enable-unsafe-swiftshader','--use-angle=swiftshader'])
            pg=browser.new_page()
            pg.on('pageerror',lambda exc: print(exc))
            pg.goto(f'http://127.0.0.1:{srv.server_port}/')
            pg.evaluate("""async()=>{
                await new Promise((resolve,reject)=>effekseer.initRuntime("effekseer.wasm",resolve,reject));
                window.cn=document.querySelector('canvas');
                window.gl=cn.getContext("webgl2",{alpha:false,preserveDrawingBuffer:true});
                window.ef=effekseer.createContext();
                ef.init(gl);
                ef.setProjectionOrthographic(2,2,.1,50);
                ef.setCameraLookAt(0,0,10,0,0,0,0,1,0);
            }""")
            for name in EFFECTS:
                pg.evaluate("""async name=>{
                    ef.stopAll();
                    for(let i=0;i<3;i++) ef.update(1);
                    let effect=await new Promise((r,e)=>{
                        let f=ef.loadEffect(name+'.efk',1,()=>r(f),e);
                        setTimeout(()=>e(name+' timeout'),8000);
                    });
                    window.activeEffect=ef.play(effect,0,0,0);
                    activeEffect.setRandomSeed(262);
                }""",name)
                sheet=Image.new('RGBA',(4*N,4*N),(255,255,255,0))
                frames=[]
                for i in range(16):
                    data=pg.evaluate("""step=>{
                        for(let j=0;j<step;j++) ef.update(1);
                        gl.clearColor(0,0,0,1);
                        gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
                        ef.draw();
                        return cn.toDataURL();
                    }""",2 if i==0 else 3)
                    pixels=Image.open(io.BytesIO(base64.b64decode(data.split(',')[1])))
                    # The red channel is additive coverage over black, ready to tint at draw time.
                    channel=pixels.getchannel('R').resize((N,N),Image.Resampling.LANCZOS)
                    a=np.asarray(channel)/255
                    result=alpha(a*ramp((.971-np.maximum(abs(X),abs(Y)))*13))
                    sheet.paste(result,(N*(i%4),N*(i//4)))
                    frames.append(result.getchannel("A").tobytes())
                assert len(set(frames))==16
                file=SHEETS/(name+'.png')
                sheet.save(file,optimize=True)
                proof[name]={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),
                             'nodeCount':len(ET.parse(SOURCE/(name+'.efkproj')).findall('./Root/Children/Node')),
                             'coverage':[round(sum(f)/(N*N*255),4) for f in frames]}
                print(name,proof[name]['coverage'],flush=True)
            browser.close()
            srv.shutdown()
    (SOURCE/'render.json').write_text(json.dumps(proof,indent=2)+'\n')

if __name__=='__main__':
    render()

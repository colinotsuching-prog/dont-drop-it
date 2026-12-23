"""Build the original 48-tick Mythic emitters and bake their 4x4 grayscale masks.

Run with the same environment as score_effekseer.py (Effekseer 1.70e CLI,
EFFEKSEER_WEB, Pillow, numpy, and Playwright with Chrome).
All images are straight-alpha white for in-engine tinting. UVs run left to
right, top to bottom. The shockwave is one-shot, all other cores are periodic.
"""
import base64
import json
import math
import os
from pathlib import Path
import random
import subprocess
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
import score_effekseer as engine
from score_effekseer import N, X, Y, A, R, key, vec, xml, alpha, ramp, turbulence, noise

OUT = Path(__file__).resolve().parents[1] / 'art/phantom/fx'
SOURCE = OUT / 'effekseer'
SHEETS = OUT / 'flipbooks'
sin, cos, tau = np.sin, np.cos, math.tau


def gaussian(x, width):
    return np.exp(-np.square(x / width))


def vortex(t):
    # Three long, torn ribbons carry nebulous smoke into the eye.
    a = A - t * tau / 3 + 4.7 * R + .2 * sin(2 * A + t * tau - 6 * R)
    p = A + 2.85 * R
    n = turbulence(4 * R * cos(p) + .6 * cos(t * tau), 4 * R * sin(p) + .6 * sin(t * tau))
    s = turbulence(13 * X + n * 2.1, 13 * Y + sin(tau * t) + n)
    phase = 3 * a + n + .27 * s
    r = R + .061 * n + .034 * s
    smoke = ramp(.48 + .34 * sin(phase) + .73 * n + .42 * s)
    tendrils = gaussian(1 - cos(phase), .18) + .5 * gaussian(1 - cos(phase + .8 + 1.2 * s), .06)
    veil = gaussian(r - .49, .29) * (.74 * smoke + .6 * tendrils)
    eye = gaussian(r - .245 + .025 * sin(phase), .039)
    return (veil + .55 * eye) * ramp((r - .145) * 12) * ramp((.94 - R) * 10)


def flames(t):
    # Hissing lateral filaments and hollow spear-shaped tongues of ghost fire.
    q = t * tau
    h = (Y + .81) / 1.68
    turbulence_x = .6 * sin(h * 11 - q) + .35 * sin(h * 23 - 2 * q)
    u = X + .19 * turbulence_x * ramp(h * 1.7)
    n = turbulence(6 * u + .75 * sin(6 * h - q), 6 * h + cos(6 * h - q))
    f = np.zeros_like(X)
    for i in (-1, 0, 1):
        height = (1 - abs(i) * .31) * (.93 + .07 * sin(q + i * 2))
        b = h / height
        radius = np.maximum(0, 4 * b * (1 - b)) ** .52 * (1 - b) * (.36 - abs(i) * .17)
        x = u - i * (.15 + .4 * b) - .07 * sin(13 * b - q + 2 * i)
        d = radius - abs(x) + .108 * n
        tongue = (.47 * ramp(.5 + d * 24) + .76 * gaussian(d, .025)) * ramp(11 * (1.01 - b))
        f = np.maximum(f, tongue)
    return f * ramp(h * 12) * ramp((.94 - abs(X)) * 8)


def shockwave(t):
    # Advancing pressure front and broken, radially stretched wake.
    r = .105 + .73 * (1 - (1 - t) ** 2.2)
    u, v = cos(A - .25 * t), sin(A - .25 * t)
    n = turbulence(11 * u + 4 * t, 11 * v - 2 * t)
    delta = R - r - .027 * n - .017 * sin(A * 7 - 5 * t)
    hot = .8 * gaussian(delta, .018) + .38 * gaussian(delta, .065)
    second = .75 * gaussian(delta + .06 + .05 * n, .013) * ramp(.4 + n)
    serrations = .5 + .5 * cos(10 * A + 3 * n + 6 * R)
    wake = .32 * ramp(serrations + n) + .65 * ramp(serrations - .48 + 1.2 * n)
    wake *= ramp(-delta * 18) * ramp((delta + .13 + .29 * serrations + .21 * n) * 9)
    return (hot + second + wake) * ramp(17 * R) * ramp((1.035 - t) * 3.4) * ramp((.96 - R) * 14)


def plasma(t):
    # Spherical field with a hot corona and tendrils twisting around its poles.
    q = tau * t
    n = turbulence(6 * X + sin(q), 6 * Y + cos(q))
    v = R + .068 * n + .025 * sin(8 * A - 2 * q)
    phase = 7 * A + 3.5 * sin(3 * R - q) + 2.2 * n
    filaments = gaussian(1 - cos(phase), .068) + .58 * gaussian(1 - cos(phase + 3 * n + .81), .11)
    core = .79 * gaussian(R, .195) + .35 * ramp((.61 - v) * 6)
    corona = gaussian(v - .59, .026) + .51 * gaussian(v - .59, .096)
    return (core + corona + .63 * filaments * ramp(5 * (.87 - v))) * ramp((.94 - R) * 10)


def arc(t):
    # Vertical channel, several intermittent leaders and a hazy return stroke.
    q = tau * t
    h = Y + 1
    n = noise(11 * h + sin(q), 9 + cos(q)) + .31 * noise(42 * h, 16 + sin(2 * q))
    x = X + .12 * sin(6 * h - q) + .15 * n
    f = gaussian(x, .022) + .49 * gaussian(x, .064) + .19 * gaussian(x, .21)
    for i in range(6):
        b = (h - .19 - .265 * i) / .49
        d = x - (-1) ** i * b * (.48 + .15 * sin(q + i)) + .125 * n * sin(b * 4)
        f += (.72 * gaussian(d, .017) + .31 * gaussian(d, .063)) * ramp(13 * b) * ramp(1 - b)
    return f * ramp(8 * (.96 - abs(Y))) * ramp(9 * (.95 - abs(X)))


EFFECTS = dict(Vortex=vortex, Flames=flames, Shockwave=shockwave, Plasma=plasma, Arc=arc)


def make_masks():
    for name, fn in EFFECTS.items():
        sheet = Image.new('RGBA', (4*N, 4*N), (255, 255, 255, 0))
        for i in range(16):
            sheet.paste(alpha(fn(i / (15 if name == 'Shockwave' else 16))), (N * (i % 4), N * (i // 4)))
        sheet.save(SOURCE / (name + 'Core.png'))
    alpha(.36 * gaussian(R, .44) + gaussian(R, .17)).save(SOURCE/'Spark.png')
    alpha(gaussian(X, .111) * gaussian(Y, .41) + .18 * gaussian(R, .4)).save(SOURCE/'Wisp.png')
    alpha(gaussian(R, .55)).save(SOURCE/'Halo.png')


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
    emit('Current', effect+'Core', fade=0, opacity=238)
    if effect == 'Vortex':
        emit('Counter-rotating mist', 'VortexCore', wh=(1.59,1.59), angle=35, dr=-2.5, opacity=128, fade=0)
        emit('Widening gyre', 'VortexCore', wh=(.95,.95), grow=(.026,.026), dr=1.25, opacity=113, fade=22)
    if effect == 'Flames':
        emit('Glow at source', 'Halo', (0,-.36), (1.39,1.16), fade=0, opacity=85)
        for i in (1,-1):
            emit('Curl', 'FlamesCore', (i*.23,-.23), (.84,1.05), v=(i*.002,.006), angle=-12*i, dr=.32*i, opacity=111, fade=21)
    if effect == 'Shockwave':
        emit('Echo front', 'ShockwaveCore', wh=(1.64,1.64), dr=-2, start=3, life=40, opacity=153, fade=14)
        emit('Ignition', 'Halo', wh=(1,1), life=14, fade=10, opacity=208)
    if effect == 'Plasma':
        emit('Ball lightning', 'PlasmaCore', wh=(1.88,1.88), dr=7.5, opacity=76, fade=0)
        emit('Pole', 'Halo', wh=(1.22,1.22), opacity=138, fade=0)
    if effect == 'Arc':
        emit('Return stroke', 'ArcCore', wh=(1.11,1.76), angle=180, opacity=124, fade=18)
    for i in range(21):
        a=i*137.51
        x,y=math.cos(math.radians(a)),math.sin(math.radians(a))
        if effect == 'Flames':
            pos=(.46*x,-.58+.18*y)
            velocity=(.005*x,rng.uniform(.021,.041))
            acc=(-.00031*x,0)
            a=-12*x
        elif effect == 'Arc':
            pos=(.105*x,.69*y)
            velocity=(.018*x,.013*y)
            acc=(-.00037*x,0)
            a+=90
        elif effect == 'Vortex':
            pos=(.51*x,.51*y)
            velocity=(-y*.024,x*.024)
            acc=(-.0011*x,-.0011*y)
            a+=35
        else:
            r=.13 if effect == 'Shockwave' else .45
            speed=.033 if effect == 'Shockwave' else .015
            pos=(r*x,r*y)
            velocity=(speed*x,speed*y)
            acc=(-x*.00063,-y*.00063)
            a+=90
        emit('Spindrift %02d'%i, 'Spark' if i%3==0 else 'Wisp', pos,
             (rng.uniform(.055,.10),rng.uniform(.144,.26)), velocity, acc,
             angle=a, dr=.74, start=rng.randint(0,12 if effect=='Shockwave' else 24),
             opacity=rng.randint(173,255), life=rng.randint(17,23), fade=10)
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


def pack():
    masks = {}
    proof = Image.new('RGB',(8*128,128*len(EFFECTS)),(7,14,23))
    for row, name in enumerate(EFFECTS):
        atlas = Image.open(SHEETS/(name+'.png')).getchannel('A').resize((512,512),Image.Resampling.LANCZOS)
        assert atlas.size == (512,512)
        frames = set()
        for i in range(16):
            x, y = i % 4 * 128, i // 4 * 128
            frame = atlas.crop((x,y,x+128,y+128))
            frames.add(frame.tobytes())
            assert frame.getextrema()[1] > 0
            if i % 2 == 0:
                colour = (126,253,186) if row < 3 else (118,225,255)
                proof.paste(colour,(i//2*128,row*128,(i//2+1)*128,(row+1)*128),frame)
        assert len(frames) == 16
        masks[name] = base64.b64encode(atlas.tobytes()).decode('ascii')
    proof.save(OUT/'proof.png')
    (OUT/'masks.json').write_text(json.dumps(masks,separators=(',',':')))


if __name__ == '__main__':
    os.environ.setdefault('EFFEKSEER_WEB','/private/tmp/dd-eff')
    os.environ.setdefault('EFFEKSEER_CLI',str(Path(os.environ['EFFEKSEER_WEB'])/'Effekseer.app/Contents/Resources/Effekseer'))
    SOURCE.mkdir(exist_ok=True, parents=True)
    SHEETS.mkdir(exist_ok=True)
    engine.SOURCE, engine.SHEETS, engine.EFFECTS = SOURCE, SHEETS, tuple(EFFECTS)
    make_masks()
    for name in EFFECTS:
        print(name, author(name), flush=True)
    engine.render()
    pack()

"""Procedural moonlit cloud backdrop for the Phantom establishing shot.
Run with Python 3, NumPy and Pillow. The field is generated entirely from seed.
"""
from pathlib import Path
import numpy as np
from PIL import Image

W, H = 2048, 1152
RADIUS, MX, MY = .087, .23, .25
OUT = Path(__file__).resolve().parents[1]/'art/phantom/Sky.png'
rng = np.random.default_rng(62628)
angles = rng.random((256,256),dtype=np.float32) * (np.pi * 2)
gx, gy = np.cos(angles), np.sin(angles)


def fade(a):
    t = np.clip(a, 0, 1)
    return t*t*(3 - 2*t)


def noise(x, y):
    ix, iy = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    fx, fy = x - ix.astype('f'), y - iy.astype('f')
    dx, dy = fx**3*(fx*(fx*6-15)+10), fy**3*(fy*(fy*6-15)+10)
    def corner(i,j):
        index = ((iy+j)&255,(ix+i)&255)
        return (fx-i)*gx[index] + (fy-j)*gy[index]
    a = (1-dx)*corner(0,0)+dx*corner(1,0)
    b = (1-dx)*corner(0,1)+dx*corner(1,1)
    return 1.66*((1-dy)*a+dy*b)


def fbm(x,y,steps=6,gain=.53):
    s,weight = 0.,1.
    for _ in range(steps):
        s = s + weight*noise(x,y)
        x, y = 1.73*x+1.07*y+11.4, 1.73*y-1.07*x+9.1
        weight *= gain
    return s


def lunar(x,y):
    r = np.hypot(x,y)
    z = np.sqrt(np.maximum(0,1-r*r))
    # Foreshortening of the basalt plains near the limb.
    u,v = x/(.73+.28*z), y/(.73+.28*z)
    maria = fbm(u*2.07+8,v*2.07+4,7,.49)
    p = fbm(u*9.2+5,v*9.2+5,5,.62)
    rock = fbm(u*29+21,v*29,4,.54)
    value = .91-.19*fade((maria-.03)*3.1)+.039*p+.057*rock
    crng = np.random.default_rng(1413)
    for _ in range(330):
        cx,cy = crng.uniform(-1,1,2)
        radius = .006 + .092*crng.random()**4
        if cx*cx+cy*cy > .96:
            continue
        d = np.hypot(u-cx,v-cy)/radius
        value += (.071*np.exp(-((d-1)*4)**2)-.047*np.exp(-d*d*2))
    ray = np.arctan2(y-.49,x+.29)
    rays = np.maximum(0,np.cos(ray*23+np.sin(7*ray)*3))**8
    value += .19*np.exp(-np.hypot(x+.29,y-.49)*5)*(.72+rays)
    value *= .78 + .21*z - .055*x - .082*y
    return np.clip(value,0,1)


def tint(mask, rgb):
    return mask[...,None]*np.asarray(rgb,np.float32)


def atmosphere():
    y,x = np.mgrid[:H,:W].astype('f')
    x=(x+.5)/W
    y=(y+.5)/H
    dx, dy = (x-MX)*W/H, y-MY
    r = np.hypot(dx,dy)
    a = fade((y-.04)/.78)
    sky = tint(1-a,(3,12,31)) + tint(a,(16,58,71))
    sky += tint(np.exp(-((y-.82)/.19)**2),(1,19,14))
    halo = .74*np.exp(-r/.32) + .76*np.exp(-r/.136) + .89*np.exp(-abs(r-RADIUS)/.024)
    sky += tint(halo,(42,92,117))
    stars = np.maximum(0,rng.random((H,W),dtype=np.float32)-.99981)/.00019
    sky += tint(stars*fade((.62-y)*4),(45,67,78))
    # Evaluate the lunar sphere only inside its bounding window.
    region = np.s_[180:398,360:582]
    moon = lunar(dx[region]/RADIUS,dy[region]/RADIUS)
    coverage = fade(.5+(RADIUS-r[region])*H)
    surface = tint(moon,(163,178,191))+np.array((66,103,111),dtype='f')
    sky[region] += (surface-sky[region])*coverage[...,None]
    # Compress the cloud banks in perspective as they approach the horizon.
    for layer, seed in enumerate((18.,37.,71.)):
        depth = .51+.8*fade((.8-y)/.64)
        u,v = ((x-.5)*1.78+.19*(y-.45))/depth, (y-.34)/depth
        scale=(5.75,3.8,2.5)[layer]
        u,v = u*scale+seed,v*scale*1.34+seed*.3
        warp = fbm(u*.85,v*.85,3,.62)
        field = fbm(u+.19*warp,v+.09*warp,8,.63)
        # Curl and fray the surface of the nearer, slower-moving bank.
        threshold = (.18,.32,.48)[layer]
        aperture = (.85,.79,1.08)[layer] * fade((.245-r)/.19)
        if layer == 0:
            aperture -= .55*np.exp(-((dy-.074)/.041)**2) * fade((.25-r)/.08)
        field = field + .32*warp - threshold - aperture
        field += .18*fade((y-.39)/.32)
        density = fade((field+.37)*1.23)
        toward = -(dx/(r+.001))
        above = -(dy/(r+.001))
        # Light catches the slopes facing the moon. Evaluate multiple scales
        # for bright strands, broader shoulders and deep occluded pockets.
        rim = 0
        for dist, gain in ((2,.41),(9,.45),(32,.31)):
            h = np.arange(H,dtype='i')[:,None]+np.rint(above*dist).astype('i')
            w = np.arange(W,dtype='i')[None,:]+np.rint(toward*dist).astype('i')
            prior = field[np.clip(h,0,H-1),np.clip(w,0,W-1)]
            rim += gain*np.maximum(0,field-prior)
        light = .32 + 1.79*np.exp(-r/.32) + .52*np.exp(-abs(r-RADIUS)/.12)
        face = .31*(1-density)**2 + 1.19*rim*(1-.79*density)
        fog = fade((y-.4)/.42)
        shade = tint(1-fog,[(9,27,47),(6,18,36),(4,12,26)][layer]) + tint(fog,(16,55,66))
        shade += tint(face*light,(71,141,176))
        shade += tint((.21+rim)*light*(1-fog),(12,23,32))
        opacity = density*fade((.91-y)/.29)*(.81,.93,.99)[layer]
        sky += (shade-sky)*opacity[...,None]
    sky += tint(np.exp(-abs(r-RADIUS)/.026),(12,17,20))
    # Deep, quiet horizon lets the green deck lanterns read against it.
    sky += (np.array([5,22,35],dtype='f')-sky)*fade((y-.63)/.49)[...,None]
    vignette = np.clip(1-.21*((x-.48)**2+(y-.46)**2)*2.2,.7,1)
    sky *= vignette[...,None]
    sky += rng.normal(0,.54,(H,W,1)).astype('f')
    return Image.fromarray(np.clip(sky+.5,0,255).astype(np.uint8))


if __name__=='__main__':
    OUT.parent.mkdir(exist_ok=True,parents=True)
    atmosphere().save(OUT)
    print(OUT)

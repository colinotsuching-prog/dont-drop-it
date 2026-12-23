"""Bake four tintable, straight-alpha score masks with Blender's bundled NumPy.

blender --background --factory-startup --python tools/score_floor.py
"""
from pathlib import Path
from math import tau, sin, cos
import bpy
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "art/score/floor"
OUT.mkdir(parents=True, exist_ok=True)
N = 1024
grid = (np.arange(N, dtype=np.float32) + .5) * (2 / N) - 1
X, Y = np.meshgrid(grid, grid)
R = np.hypot(X, Y)
A = np.arctan2(Y, X)
U = A / tau
turn = np.broadcast_to(np.linspace(0, 1, N, dtype=np.float32), R.shape)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t*t*(3-2*t)


def fade(x, low, high):
    return smooth((x-low)/(high-low))


def glow(dist, width):
    return np.exp(-((dist/width)**2))


def noise(u, v, nx, ny, seed):
    """C1 wrap in the angular direction, including at the cut in atan2."""
    table = np.random.default_rng(seed).uniform(-1, 1, (ny, nx)).astype(np.float32)
    u, v = u*nx, v*ny
    i, j = np.floor(u).astype(np.int32), np.floor(v).astype(np.int32)
    dx, dy = smooth(u-i.astype(np.float32)), smooth(v-j.astype(np.float32))
    l, r = i % nx, (i+1) % nx
    b, t = j % ny, (j+1) % ny
    return ((1-dy)*((1-dx)*table[b,l]+dx*table[b,r])+
            dy*((1-dx)*table[t,l]+dx*table[t,r]))


def point(a, r):
    return np.array([cos(a), sin(a)]) * r


def stroke(mask, start, end, width, tip, strength=1):
    # Rasterise one tapered fracture or brush flick, with a soft one-pixel edge.
    low = np.floor((np.minimum(start, end)+1-max(width,tip))*N/2-2).astype(int)
    high = np.ceil((np.maximum(start, end)+1+max(width,tip))*N/2+2).astype(int)
    x0, y0 = np.clip(low,0,N)
    x1, y1 = np.clip(high,0,N)
    if x1 <= x0 or y1 <= y0:
        return
    area = np.s_[y0:y1,x0:x1]
    x, y = X[area]-start[0], Y[area]-start[1]
    dx, dy = end-start
    frac = np.clip((x*dx+y*dy)/max(dx*dx+dy*dy,1e-9), 0, 1)
    dist = np.hypot(x-dx*frac,y-dy*frac)
    pen = width + (tip-width)*frac
    alpha = np.clip(.5 + (pen-dist)*N/2, 0, 1)
    np.maximum(mask[area], strength*alpha, out=mask[area])


def flakes(mask, rng, count, r0, r1, swirl):
    for _ in range(count):
        a, r = rng.uniform(0,tau), rng.uniform(r0,r1)
        width = .0011 + .006*rng.random()**4
        p = point(a,r)
        stroke(mask, p, p+point(a+swirl+rng.normal(0,.18),width*rng.uniform(.5,5)),
               width, width*.08, rng.uniform(.26,.97))


def bloom(mask, radii):
    # Separable periodic Gaussian kernels in frequency space. A transparent
    # margin around all radial images keeps the tails away from the opposite edge.
    f = np.fft.fftfreq(N).astype(np.float32)
    k2 = f[:N//2+1]**2 + f[:,None]**2
    spectrum = np.fft.rfft2(mask)
    kernel = sum(weight*np.exp(-.5*(tau*radius)**2*k2) for radius,weight in radii)
    return mask + np.fft.irfft2(spectrum*kernel).astype(np.float32)


def shock():
    rng = np.random.default_rng(191)
    # Independent rolling, torn and dry brush scales around the same annulus.
    warp = (.014*noise(U,0,16,1,10)+.006*noise(U,0,49,1,11)
            +.003*noise(U,0,167,1,12))
    d = R-.826-warp
    flake = noise(U+.05*d,d,195,41,13)
    bristle = noise(U,d,80,160,14)
    energy = noise(U,0,23,1,15) + .26*noise(U,0,84,1,16)
    broken = fade(energy+.22*bristle,-.64,-.25)
    cut = d+.004*flake
    main = glow(cut,.010+.004*energy)*broken
    main += glow(cut,.028)*broken*.41
    main += glow(cut+.02,.043)*fade(.48*flake+.74*bristle+energy,-.32,.69)*.83
    # Layered crescents and slashes follow a clockwise spiral into the lip.
    for i,offset in enumerate([-.15,-.108,-.069,-.034,.033,.063]):
        flow = noise(U,0,13+i,1,51+i)
        target = cut-offset-.015*flow
        stripe = fade(flow+noise(U,d,28,18,65+i)*.63,-.07,.51)
        main += stripe*glow(target,.004+.004*stripe)*(.96 if i%2 else .66)
    for i in range(140):
        a = rng.uniform(0,tau)
        reach = rng.random()**2
        p = point(a, .82+rng.normal(0,.021))
        w = .002+.007*reach
        stroke(main,p,p+point(a+.24,.016+.135*reach),w,0,rng.uniform(.2,.97))
        if i%4 == 0:
            stroke(main,p,p-point(a-.46,.06+.16*reach),w*1.9,0,.76)
    flakes(main,rng,730,.64,.966,.4)
    return bloom(main,[(2,.25),(13,.35)])


def scars():
    rng = np.random.default_rng(209)
    image = np.zeros_like(R)

    def fracture(p, angle, length, width, depth):
        points = [p]
        n = rng.integers(9,15) if depth == 2 else rng.integers(3,7)
        forward, lateral = point(angle,length),point(angle+tau/4,length)
        weights = rng.uniform(.2,1.96,n)
        for k,t in enumerate(np.cumsum(weights)/weights.sum()):
            d = rng.uniform(.012,.085)*(-1)**k
            q = p+forward*t+lateral*d
            prev = points[-1]
            pen = width*(1-.88*t)*rng.uniform(.67,1.26)
            stroke(image,prev,q,pen*1.24,pen*.71,1 if depth else .82)
            if depth and .14<t<.81 and rng.random()<.49:
                side = np.sign(d)
                fracture(q,angle+side*rng.uniform(.41,1.22),
                         length*rng.uniform(.11,.39)*(1-.63*t), pen*.49, depth-1)
            if depth==2 and k%3==0 and t<.72:
                joint = (q+prev)*.5+lateral*rng.uniform(-.073,.073)
                stroke(image,q,joint,pen*.17,pen*.55,.8)
                stroke(image,joint,prev,pen*.55,0,.78)
            points.append(q)
        return np.array(points)

    # The radiating pressure fronts connect through incomplete polygonal seams.
    spokes=[]
    for i in range(11):
        a=tau*(i+rng.uniform(-.32,.32))/11
        extent=rng.uniform(.62,.945)
        spokes.append(fracture(point(a,.03),a,extent,rng.uniform(.009,.021),2))
    for i,left in enumerate(spokes):
        right=spokes[(i+1)%len(spokes)]
        for radius in (.16,.32,.51):
            if rng.random()<radius: continue
            def closest(chain):
                return chain[np.argmin(abs(np.linalg.norm(chain,axis=1)-radius))]
            p,q=closest(left),closest(right)
            joint=(p+q)*rng.uniform(.42,.59)
            w=.008*(1-radius*1.6)
            stroke(image,p,joint,w,.002,.82)
            stroke(image,joint,q,.001,w*.78,.71)
    flakes(image,rng,290,.08,.59,.21)
    image += .92*glow(R,.083)
    return bloom(image,[(2.8,.61),(12,.45),(35,.25)])


def spiral():
    rng = np.random.default_rng(476)
    warp=noise(X,Y,6,6,30)*.031+noise(X,Y,22,22,31)*.008
    # Coordinates in a curved brush. Each arm wraps nearly 3/4 of a turn.
    a = U + (.52*R + .128*np.log(R+.035)) + warp
    grain = noise(a,R,74,12,32)*.44 + noise(a,R,187,34,33)*.32
    field = np.zeros_like(R)
    for i in range(3):
        t=(a-i/3+.5)%1-.5
        life=fade(R,.156,.4)*fade(R,.95-i*.038,.47)
        width=.048*life*(1+.37*grain)
        # Unequal inner and outer edges give the blades an undercut shape.
        broad=fade(abs(t+.30*width),width+.003,width*.72)
        ridge=glow(t-.47*width,width*.28+.002)
        field+=life**.58*(ridge*1.35 + broad*(.53+.36*grain)+.21*glow(t,width+.013))
        for j in range(6):
            bend = .022*np.sin((R+j)*5+i)
            d = t+(-1)**j*(.032+.015*j+bend)
            chip=fade(np.sin(R*(13+j)+i+j)+grain*2,-.27,.43)
            field+=life**.55*chip*glow(d,.0025+.004*life)*.87
    # A broken, concentrated inner rim dissolves into the outer filaments.
    field+=glow(R-.203+warp*.39,.021)*(.71+.33*np.sin(3*A+R*13))
    field+=glow(R-.218,.066)*.26
    flakes(field,rng,440,.20,.915,1.97)
    return bloom(field,[(2,.3),(13,.38)]) * fade(R,.131,.18)


def streak():
    # Both sampled edges are identical, including every turbulent filament.
    u=turn
    d=Y-.081*noise(u,0,5,1,100)-.032*noise(u,0,14,1,101)
    field=noise(u,d,9,8,103)
    chaff=noise(u,d,29,22,104)
    v=d+.096*field + .023*chaff
    body=.33*glow(v,.37)+.46*glow(v,.14)+.96*glow(v,.053)
    for i in range(8):
        offset=(i-3.5)*.129
        delta=v-offset-.16*noise(u,d,5+i,4,112+i)
        hot=fade(field+noise(u,0,11+i,1,121+i),-.86,.41)
        body+=hot*(.7*glow(delta,.022)+.35*glow(delta,.071))
    wisps = noise(u,v,17,28,140)*.49+noise(u,v,38,62,141)*.22
    body+=fade(wisps,-.07,.50)*glow(v,.56)*.63
    body*=fade(abs(Y),.93,.41)
    body[:, -1]=body[:,0]
    return body


def save(name, field):
    alpha = np.clip(field,0,1)
    if name!="Streak":
        alpha*=fade(R,.982,.933)
        assert not alpha[0].any() and not alpha[:,0].any()
    else:
        assert np.array_equal(alpha[:,0],alpha[:,-1])
    assert np.isfinite(alpha).all() and alpha.max()>.99
    pixels=np.ones((N,N,4),dtype=np.float32)
    pixels[:,:,3]=alpha
    img=bpy.data.images.new(name,width=N,height=N,alpha=True)
    img.alpha_mode='STRAIGHT'
    img.colorspace_settings.name='Non-Color'
    img.pixels.foreach_set(pixels.ravel())
    img.filepath_raw=str(OUT/(name+'.png'))
    img.file_format='PNG'
    img.save()
    print(name, 'alpha coverage', round(float(alpha.mean()),3))
    bpy.data.images.remove(img)


for make in (shock, scars, spiral, streak):
    save(make.__name__.capitalize(),make())

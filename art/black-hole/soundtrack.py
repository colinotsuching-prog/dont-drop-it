"""Original stereo score cues, synthesized from scratch with Blender's NumPy.
No sampled audio, external codecs or downloads are needed. Times are seconds.
"""
import wave
import numpy as np

RATE = 48000
LENGTH = int(2.5 * RATE)
PI = np.pi


def ramp(x):
    v = np.clip(x, 0, 1)
    return v*v*(3 - 2*v)


def osc(hz):
    return np.sin(np.cumsum(hz) * (2*PI/RATE))


class Mix:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.bus = np.zeros((LENGTH, 2))

    def add(self, when, signal, pan):
        i = round(when * RATE)
        p = (1 + np.clip(pan, -1, 1)) * (PI/4)
        stereo = np.column_stack((signal * np.cos(p), signal * np.sin(p)))
        self.bus[i:i+len(stereo)] += stereo[:LENGTH-i]

    def band(self, n, low, high):
        # Four-pole band shaping in the frequency domain.
        f = np.fft.rfftfreq(n, 1/RATE)
        w = 1 / np.sqrt((1+(low/np.maximum(f, .01))**8) * (1+(f/high)**8))
        out = np.fft.irfft(np.fft.rfft(self.rng.normal(size=n)) * w, n)
        return out / (out.std() + 1e-9)

    def wind(self, at, length, start, end, amp, peak=.35, pan=0, travel=0):
        n = round(length*RATE)
        u = np.arange(n) / n
        env = ramp(u/peak) * ramp((1-u)/(1-peak))
        out = self.band(n, *start)
        if start != end:
            out *= np.cos(u*PI/2)
            out += self.band(n, *end) * np.sin(u*PI/2)
        self.add(at, amp * env * out, pan + travel*(u-.5))

    def tone(self, at, length, hz, amp, pan=0, attack=.003, decay=4, bend=0, tau=.08,
             vibrato=0, sweep=0):
        t = np.arange(round(length * RATE))/RATE
        u = t/length
        freq = hz + bend*np.exp(-t/tau) + sweep*ramp(u) + vibrato*np.sin(2*PI*5*t)
        env = ramp(t/attack) * np.exp(-decay*u) * ramp(7*(1-u))
        self.add(at, amp * env * osc(freq), pan)

    def hit(self, at, root, power):
        self.tone(at, 1.04, root, 1.12*power, bend=145, tau=.029, attack=.0015)
        self.tone(at, .51, root*2.01, .46*power, bend=355, tau=.018)
        self.wind(at, .72, (65,310), (39,133), .39*power, peak=.02)
        self.wind(at, .077, (600,6500), (130,960), .19*power, peak=.027)

    def finish(self, room, wet):
        # Early side reflections and a diffuse, low-passed stereo tail.
        mono = self.bus.mean(axis=1)
        m = int(room * RATE)
        time = np.arange(m)/RATE
        envelope = ramp((time-.013)/.035)*np.exp(-6*time/room)
        n = 1 << (LENGTH+m-1).bit_length()
        src = np.fft.rfft(mono, n)
        for channel in range(2):
            impulse = self.band(m, 200, 5500) * envelope
            impulse *= wet / np.linalg.norm(impulse)
            for i, delay in enumerate((.021, .046, .079, .126)):
                offset = delay + self.rng.uniform(-.004, .004)
                impulse[round(offset*RATE)] += .48*wet/(1+i*.6)
            self.bus[:,channel] += np.fft.irfft(src*np.fft.rfft(impulse, n), n)[:LENGTH]
        t = np.arange(LENGTH)/RATE
        self.bus *= (ramp(t/.024)*ramp((2.5-t)/.17))[:,None]
        # Match perceived energy between cues, leaving space for sharp hits.
        f = np.fft.rfftfreq(LENGTH, 1/RATE)
        weight = (1 + .5*ramp((f-1300)/2900)) / np.sqrt(1+(68/np.maximum(f,.1))**4)
        rms = np.sqrt(np.mean(np.fft.irfft(np.fft.rfft(self.bus,axis=0) *
                                           weight[:,None], axis=0)**2))
        return .84*np.tanh(self.bus * (.145/rms))


def black_hole(m):
    # Counter-rotating, accelerating suction into the compact final hit.
    m.wind(0, .32, (130,520), (1100,5900), .19, .91)
    m.tone(.01, .30, 74, .41, attack=.26, decay=0, sweep=370)
    m.hit(.31, 46, .93)
    m.wind(.285, .85, (800,3600), (125,420), .13, .08)
    t = np.arange(round(RATE*1.8))/RATE
    u = t/1.8
    phase = 2*PI*(1.45*t + 5*u**4)
    env = ramp(u/.2)*ramp((1-u)/.046)
    for side in (-1, 1):
        pan = side*.86*np.sin(phase)
        rotating = m.band(len(t), 170, 950) * (.65+.35*side*np.cos(phase))
        m.add(.31, env*(.066+.08*u**4)*rotating, pan)
        m.add(.31, env*.085*osc(141+side*3+7*pan+173*u**7), pan)
    m.tone(.38, 1.72, 53, .24, decay=1.3, attack=.27, sweep=-16)
    m.wind(1.43, .65, (220,390), (800,6100), .18, .88)
    m.hit(2.10, 54, .97)
    m.tone(2.10, .4, 926, .13, bend=1800, tau=.025, sweep=-640)
    m.wind(2.10, .39, (3900,8700), (220,1100), .083, .04)
    return m.finish(1.35, .23)


def solar_verdict(m):
    m.wind(0, .41, (140,510), (450,2850), .15, .94)
    m.tone(0, .40, 166, .18, attack=.34, decay=0, sweep=385)
    m.hit(.40, 55, 1.08)
    # A bright open fifth blooms above the fire, then fans left and right.
    m.wind(.385, 1.85, (250,1860), (70,750), .154, .065)
    for pitch, side, delay in [(330,-.32,0), (440,.3,.14), (660,-.4,.29),
                               (880,.38,.47), (1105,-.25,.63), (1320,.3,.77)]:
        m.tone(.405+delay, 1.55, pitch, .13, side, .12, 2.7, -11, .09, 2)
    for i, at in enumerate((.55,.74,1.005,1.245)):
        side = (-1)**i
        m.wind(at-.065, .29, (1650,8000), (250,1350), .139, .22, .32*side, 1.28*side)
        m.tone(at, .21, 180+35*i, .255, .51*side, bend=470, tau=.041)
    for i in range(60):
        at = m.rng.uniform(.44, 2.26)
        m.wind(at, m.rng.uniform(.009,.036), (2900,8500), (900,3200),
               m.rng.uniform(.024,.085)*(2.8-at)/2.3, .09, m.rng.uniform(-.93,.93))
    return m.finish(1.87, .30)


def glacier_choir(m):
    m.wind(.005, .4, (950,2500), (1900,6800), .085, .85)
    for i in range(4):
        m.tone(.04+i*.04, .35-i*.04, 670+i*75, .046, .52*(-1)**i, .15, .6, sweep=206)
    m.hit(.4, 58, .92)
    m.wind(.396, 1.38, (490,3300), (2000,5500), .093, .08)
    # Tuned spikes erupt in pairs. Inharmonic partials ring beyond the cracks.
    for i, pitch in enumerate((293.66,440,587.33,659.25,880,1174.66,1318.51,1760)):
        at = .4 + (0,.079,.214,.346,.458,.637,.809,.921)[i]
        pan = (.22+.083*i)*(-1)**i
        m.wind(at, .13, (2100,7850), (350,1700), .157, .03, pan)
        m.tone(at, .29, 97+i*9, .22, pan*.4, bend=280, tau=.022)
        for k, ratio in enumerate((1,2.016,2.753,4.15)):
            m.tone(at, 1.33-.24*k, pitch*ratio, .182/(1+1.55*k), pan,
                   attack=.002, decay=3.5, bend=41, tau=.014, vibrato=.81)
        for _ in range(7):
            m.wind(at + m.rng.uniform(.006,.115), m.rng.uniform(.016,.063),
                   (1460,6500), (370,1320), m.rng.uniform(.05,.107), .022, pan)
    for i in range(39):
        at = m.rng.uniform(.46, 2.21)
        hz = m.rng.uniform(1560, 5050)
        m.tone(at, m.rng.uniform(.065,.223), hz, .044, m.rng.uniform(-.86,.86),
               bend=hz*.21, tau=.004)
    return m.finish(1.95, .38)


def riptide(m):
    m.wind(0, .39, (70,410), (560,2900), .165, .87, -.28, 1.27)
    m.hit(.4, 52, .9)
    m.wind(.37, 1.52, (240,4600), (880,6350), .125, .089, .15, 1.62)
    m.wind(.69, 1.64, (160,1350), (40,505), .19, .265, -.12, -1.43)
    # Breaching call and a pair of swipes across the stereo field.
    t = np.arange(round(RATE*1.53))/RATE
    u = t/1.53
    call = 103 + 117*ramp(u/.44) - 150*ramp((u-.44)/.56) + 6*np.sin(t*29)
    call += 5*m.band(len(t), 7, 30)
    form = ramp(u/.27)*ramp((1-u)/.54)
    voice = osc(call) + .35*osc(2.01*call) + .15*osc(3.02*call)
    voice *= .67+.21*m.band(len(t), 14, 72)
    m.add(.33, .179*form*voice, .65*np.cos(2*PI*u))
    m.wind(1.24, 1.24, (145,3000), (1150,5000), .068, .26, .04, -.59)
    for at, side in ((.67,1),(1.24,-1)):
        m.wind(at, .6, (75,300), (1050,4860), .135, .29, 0, 1.94*side)
    for i in range(87):
        at = m.rng.uniform(.5,2.34)
        hz = m.rng.uniform(530,2570)
        m.tone(at, m.rng.uniform(.035,.121), hz, m.rng.uniform(.024,.093),
               m.rng.uniform(-.94,.94), bend=-hz*.62, tau=.024)
    return m.finish(1.44, .26)


def stormforge(m):
    m.wind(0, .405, (1050,4800), (125,1100), .212, .91, -.15, .81)
    m.tone(0, .397, 108, .25, attack=.344, decay=0, bend=770, tau=.173)
    m.hit(.4, 49, 1.22)
    for i, pitch in enumerate((257,493,841,1541,2267,3981)):
        m.tone(.4, 1.79-i*.224, pitch, .235/(1+i*.6), .16*(-1)**i,
               attack=.001, decay=4, bend=55, tau=.012, vibrato=1.2)
    for i, at in enumerate((.4,.507,.79,1.19,1.49)):
        # Rolling thunder reflections, sharply split by each fork.
        m.wind(at, min(1.47,2.5-at), (53,211), (38,103), .324/(1+.26*i), .09, .32*(-1)**i)
        pan = (0,.54,-.83,.79,-.47)[i]
        m.wind(at, .17, (850,7600), (270,2300), .236/(1+.18*i), .033, pan)
        for _ in range(12):
            onset = at + m.rng.uniform(0,.184)
            m.wind(onset, m.rng.uniform(.004,.035), (3350,8700), (980,3300),
                   m.rng.uniform(.04,.138), .11, .88*pan, -.22)
    m.wind(1.59, .91, (48,160), (40,119), .139, .33, .13)
    return m.finish(1.65, .29)


def synthesize(directory, name):
    cues = {'BlackHole': black_hole, 'SolarVerdict': solar_verdict,
            'GlacierChoir': glacier_choir, 'Riptide': riptide, 'Stormforge': stormforge}
    mix = cues[name](Mix(2201+list(cues).index(name)))
    directory.mkdir(parents=True, exist_ok=True)
    path = directory / (name+'.wav')
    with wave.open(str(path),'wb') as output:
        output.setparams((2,2,RATE,LENGTH,'NONE','not compressed'))
        output.writeframes(np.round(mix*32767).astype('<i2').tobytes())
    return path

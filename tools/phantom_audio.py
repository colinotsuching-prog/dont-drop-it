"""Original, sample-free cinematic cues. Run with Python 3 and NumPy."""
from pathlib import Path
import json
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "art/phantom/audio"
RATE = 48000
TAU = 2 * np.pi
sin, exp = np.sin, np.exp


def clock(sec):
    return np.arange(round(sec * RATE)) / RATE


def glide(freq):
    return TAU / RATE * np.cumsum(freq)


def fade(x):
    s = np.clip(x, 0, 1)
    return s*s*(3 - 2*s)


def window(t, attack, release):
    return fade(t/attack) * fade((t[-1]-t)/release)


def bell(t, middle, width):
    return exp(-.5*((t-middle)/width)**2)


class Mix:
    def __init__(self, seconds, seed):
        self.rng = np.random.default_rng(seed)
        self.t = clock(seconds)
        self.mix = np.zeros((len(self.t), 2))

    def add(self, start, signal, pan=0):
        """Equal power stereo panning. Pan can follow the orb sample by sample."""
        i = round(start * RATE)
        n = min(len(self.t) - i, len(signal))
        pos = (1 + np.clip(pan, -1, 1)) * (TAU / 8)
        stereo = np.column_stack((signal * np.cos(pos), signal * sin(pos)))
        self.mix[i:i+n] += stereo[:n]

    def air(self, t, low, high):
        # Shape the noise spectrum before imposing the source's time envelope.
        n = len(t)
        f = np.fft.rfftfreq(n, 1 / RATE)
        spectrum = np.fft.rfft(self.rng.standard_normal(n))
        gain = (1 - exp(-(f/low)**4)) * exp(-(f/high)**4)
        noise = np.fft.irfft(spectrum * gain, n)
        return noise / max(1e-6, np.std(noise))

    def impact(self, start, note, volume):
        t = clock(1.65)
        phi = glide(note + 118 * exp(-42*t) + 12*exp(-6*t))
        low = (sin(phi) + .45*sin(1.995*phi) + .22*sin(3.024*phi)) * exp(-3*t)
        thud = self.air(t, 70, 285)*exp(-6*t) + .54*self.air(t, 480, 5300)*exp(-31*t)
        self.add(start, volume * window(t, .003, .1) * (low + .5*thud))
        for sign in (-1,1):
            push = self.air(t, 170, 1500) + .26*self.air(t, 2900, 11300)
            self.add(start+.022, volume * .18 * push * window(t, .06, .22)*exp(-3.8*t), sign*.8)

    def whiff(self, center, duration, pan, gain, top=2300):
        t = clock(duration)
        u = t / duration
        signal = self.air(t, 140, top) + .91*self.air(t, 65, 310)
        self.add(center-duration/2, gain*signal*bell(u, .5, .161)*window(t, .035, .08), pan*(2*u-1))

    def arc(self, start, gain, pan):
        t = clock(.128)
        # Sparking streamer followed by quieter re-strikes in the ionized path.
        pulses = sum(amplitude * bell(t, at, width) for at, amplitude, width in
                     ((.003, 1, .0012), (.009, .62, .002), (.021, .48, .0019), (.049, .29, .0035)))
        pitch = self.rng.uniform(760, 1850)
        signal = .64*self.air(t, 1900, 9200) + self.air(t, 450, 2100)
        twang = sin(glide(pitch*(.42+1.66*exp(-t*52)))) * exp(-44*t)
        self.add(start, gain*(pulses*signal + .48*twang)*window(t,.0008,.016), pan)

    def master(self, name, gap, decay):
        # Decorrelated early reflections and diffuse, treble-damped late return.
        n = len(self.t)
        ir = clock(decay)
        fft_n = 1 << (n + len(ir) - 1).bit_length()
        mono = np.fft.rfft(self.mix.mean(axis=1), fft_n)
        for c in range(2):
            room = (self.air(ir,135,5700)*exp(-12*ir/decay) +
                    self.air(ir,90,1300)*exp(-6*ir/decay)) * fade((ir-.02)/.045)
            room *= .10 / np.linalg.norm(room)
            for k in (.029, .051, .107, .193):
                room[round((k+self.rng.uniform(0,.009))*RATE)] += .105 * exp(-6*k)
            self.mix[:,c] += np.fft.irfft(mono * np.fft.rfft(room,fft_n),fft_n)[:n]
        # Silence all buses together, including the convolution tail.
        before, after = gap
        gate = fade((before-self.t)/.064) + fade((self.t-after)/.019)
        self.mix *= (gate*window(self.t, .037, .185))[:,None]
        level = np.sqrt(np.mean(self.mix**2))
        out = .877 * np.tanh(self.mix * .166 / level)
        pcm = np.rint(out*32767).astype('<i2')
        i, j = round(before*RATE), round(after*RATE)
        assert np.count_nonzero(pcm[i:j]) == 0 and np.isfinite(out).all()
        assert (pcm.max() < 32000 and pcm.min() > -32000)
        path = OUT / (name + ".wav")
        with wave.open(str(path), "wb") as writer:
            writer.setparams((2, 2, RATE, 0, 'NONE', 'not compressed'))
            writer.writeframes(pcm.tobytes())
        with wave.open(str(path), "rb") as check:
            assert check.getnframes() == n and check.getnchannels() == 2
        def db(x):
            return round(float(20*np.log10(x)),2)
        return dict(file=path.name, seconds=n/RATE, sampleRate=RATE, channels=2, silence=gap,
                    peakDbfs=db(np.max(abs(out))), rmsDbfs=db(np.sqrt(np.mean(out**2))))


def phantom():
    m = Mix(10, 53)
    t = m.t
    # Staggered surf, close spray and slow rolling thunder under the bow.
    for side in [-1, 1]:
        swell = .46+.27*sin(1.85*t+.8*side)+.15*sin(3.83*t+side)+.09*sin(6.2*t)
        surf = m.air(t,55,480)*.048 + m.air(t,460,2900)*.022 + m.air(t,3600,8100)*.008
        tide = .45 + .55 * fade((4.3-t)/2.4)
        m.add(0, surf*(.38+swell)*tide, .78*side)
    for at, gain, pan in ((.26,.155,-.45),(.61,.074,.34),(1.09,.051,.18)):
        u = clock(2.65)
        rumble = m.air(u,29,108) + .25*m.air(u,105,330)
        m.add(at, gain*rumble*window(u,.065,.25)*exp(-1.54*u),pan)
    # Irregular slip-stick hull creaks with overlapping wood resonances.
    for at, frequency, pan in ((.59,172,-.61),(1.32,126,.46),(1.8,230,.24),(3.93,165,-.46),(4.91,158,.42)):
        u = clock(.76)
        strain = sin(4.2*u)
        phi = glide(frequency*(1 + .36*strain + .052*sin(52*u) + .025*m.air(u,13,86)))
        friction = (.095+.079*sin(glide(16+21*strain)))**.64
        tone = sin(phi) + .5*sin(2.05*phi) + .29*sin(3.34*phi) + .22*m.air(u,750,2050)
        m.add(at, .155*friction*tone*window(u,.127,.33),pan)
    # The captain rises through a slowly detuned D minor cloud.
    for i, f in enumerate((73.416,110,146.83,174.61,220,293.66,440)):
        phase = glide(f*(1 + .004*sin(t*3.8+i) - .164*exp(-2.3*np.maximum(t-2,0))))
        breath = fade((t-1.35-i*.104)/1.6)*(.78+.22*sin(2.4*t+i))
        m.add(0, (.123/(1+i*.5))*sin(phase)*breath, .54*sin(1.76*i))
    for at, direction in ((2.2,-1),(3.2,.92),(4.32,-.8),(5.22,.85)):
        m.whiff(at,1.3,direction,.045,1440)
    # The pre-turn breath is abruptly cut, then the captain snaps forward.
    for start,end,gain in ((2.05,5.75,.062),(6.38,8.30,.104)):
        u = clock(end-start)
        p = u/u[-1]
        chord = sin(glide(141*2**(2.49*p))) + .44*sin(glide(280*2**(2.51*p)))
        m.add(start,gain*p**1.6*window(u,.3,.056)*(chord + .37*m.air(u,930,3200)),.42*sin(15*p))
    m.whiff(6.22,.28,1,.175,3650)
    m.impact(6.25,66,.27)
    m.whiff(8.18,.68,-1,.16,3100)
    m.impact(8.30,47,.86)
    # Crystalline spectral overtones disperse past the camera.
    for i, f in enumerate((293.66,440,586,879,1174,1762,2349)):
        u = clock(1.48)
        ring = sin(TAU*f*u + .21*sin(8*u)) + .46*sin(TAU*(f*1.006)*u)
        m.add(8.31+i*.017,.086*ring*exp(-(1.8+i*.26)*u)*window(u,.016,.18),sin(4*i)*.83)
    return m.master("Phantom",(5.75,6.1),1.53)


def volt():
    m = Mix(9, 341)
    t = clock(6)
    p = t/6
    angle = TAU * (.12*t + 10.28*p**3)
    pan = .79 * sin(angle)
    approach = .56+.44*np.cos(angle)
    speed = .12+10.28*.5*p**2
    # Hum, displaced air and sparks all follow the same orbit as the visual.
    phase = glide((62+60*p**2)*(1-.021*speed*sin(angle)))
    hum = sin(phase) + .48*sin(2*phase) + .31*sin(4*phase+.5*sin(3*angle))
    m.add(0,.157*hum*window(t,.24,.035)*(.48+.52*p),pan*.49)
    rushing = m.air(t,75,630)+.27*m.air(t,1250,4200)
    m.add(0,.119*rushing*window(t,.15,.033)*(.25+.75*p)*(.26+.74*approach**3),pan)
    for i, freq in enumerate((124,246,496)):
        chirp = glide(freq*2**(1.7*p**2)*(1-.019*speed*sin(angle+i*.16)))
        m.add(0,.066*sin(chirp)*fade(p*3-i*.3)*window(t,.46,.05)*(.44+.56*approach),pan)
    for turn in range(1,12):
        index = np.argmin(abs(angle-TAU*turn))
        m.whiff(t[index],min(.63,.59/speed[index]),.94,.053+.055*p[index],2300)
    at = .3
    while at < 6:
        i = int(at*RATE)
        m.arc(at,.053+.054*p[i],pan[i])
        at += m.rng.uniform(.035,.13)/(p[i]**2+.33)
    # Inward pitch dive and an air vacuum before the chest strike.
    u = clock(.50)
    intake = sin(glide(64+970*exp(-8.2*u))) + .49*sin(glide(133+1650*exp(-10*u)))
    m.add(6,.18*(intake+.38*m.air(u,100,1150))*window(u,.023,.105),.61*sin(37*u)*exp(-7*u))
    m.whiff(6.86,.23,1,.116,3650)
    m.arc(6.897,.29,-.12)
    m.impact(6.9,57,.61)
    u = clock(1.05)
    charge = sin(glide(98+392*u**2))+.47*sin(glide(196+785*u**2))
    m.add(6.9,.132*charge*window(u,.14,.05),0)
    for at in (6.99,7.16,7.38,7.53,7.65,7.73,7.80,7.85,7.89,7.92):
        m.arc(at,.125,m.rng.uniform(-.85,.85))
    m.whiff(7.94,.49,-.9,.184,4300)
    m.impact(7.95,48,.89)
    for i in range(9):
        m.arc(7.95+.009*i,.147,(-1)**i*.74)
    for i,f in enumerate((98,147,196,293.66,392,493.88,587,784)):
        u = clock(1.02)
        m.add(7.95,.126*sin(TAU*f*u)*exp(-(1.37+.34*i)*u)*window(u,.02,.19),.62*sin(i*1.4))
    return m.master("Volt",(6.5,6.8),1.13)


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    results = [phantom(), volt()]
    print(json.dumps(results, indent=2))
    (OUT / 'mix.json').write_text(json.dumps(results, indent=2)+'\n')

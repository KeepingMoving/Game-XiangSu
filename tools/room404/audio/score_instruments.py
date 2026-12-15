"""Offline instruments for the Room 404 score. No oscillator schedules notes.

Frequency, note length and (for slurs) the preceding note come from score.py.
These are synthetic approximations, not samples of performers or measured IRs.
"""
import numpy as np
from scipy import signal

import score_mix as studio

SR = studio.SR
TAU = studio.TAU


def curve(rng, t, rate):
    """Slow, non-periodic finger, breath or bow pressure fluctuations."""
    count = max(3, int(t[-1]*rate)+1)
    return np.interp(t, np.linspace(0., t[-1], count), rng.uniform(-1., 1., count))


def ease(x):
    u = np.clip(x, 0., 1.)
    return u*u*(3.-2.*u)


def modes(body, x, dry):
    y = x*dry
    for hz, q, gain in body:
        b, a = signal.iirpeak(hz, q, fs=SR)
        y += gain*signal.lfilter(b, a, x)
    return y


def phase(f, t, cents):
    return np.cumsum((TAU*f / SR)*np.exp2(cents / 1200.))


def erhu(f, hold, rng, interval):
    """Bowed string with a moving Helmholtz corner and membrane radiation.

    Use the previous finger position only where the score allows a slur. On
    longer bows vibrato develops after the slide, then relaxes before release.
    """
    t = np.arange(round((hold+.32)*SR))/SR
    legato = interval and abs(interval) <= 5
    pressure = curve(rng, t, 4.4)
    swell = .73+.27*np.sin(np.pi*np.minimum(1., t/hold))+.12*pressure
    attack = .034 if legato else rng.uniform(.085, .14)
    lift = ease((t-hold*.73)/(.29*hold))
    bow = ease(t/attack)*np.exp(-np.maximum(0., t-hold)*27.)*swell
    if hold > 3.4:
        # A quiet change of direction on the single held A.
        bow *= 1.-.49*np.exp(-((t-hold*.49)/.071)**2)
    width = rng.uniform(22., 38.)*ease((t-.124)/.27)*(.97+.26*pressure)*(1.-.31*lift)
    speed = rng.uniform(5.13, 6.01)+.65*curve(rng, t, 3.2)
    vibrato = width*np.sin(np.cumsum(speed*TAU/SR)+rng.uniform(-1., 1.))
    reach = np.clip(interval*81., -281., 240.) if legato else rng.uniform(-157., -77.)
    slide = min(.32*hold, rng.uniform(.12, .245))
    cents = reach*(1.-ease(t/slide)) + vibrato + 6.8*curve(rng, t, 6.4)-lift*22.
    p = phase(f, t, cents)
    # Finite slip time attenuates the upper harmonics of the moving corner.
    # Some bow hair slips before the string locks to the periodic regime.
    friction = studio.band(rng.normal(size=len(t)), 430, 6150)
    p += .057*studio.band(friction, 520, 1700)
    slip = .049+.022*pressure+.041*(1.-ease(t/.139))
    bridge = np.zeros_like(t)
    for k in range(1, min(23, int(12000/f))):
        amp = np.sinc(k*slip) / k**.98
        bridge += amp*np.sin(k*p + k*.039 + .045*np.cos(k*1.47))
    bridge += friction*(.093+.055*pressure+.072*lift)
    hair = friction*(.18 if legato else .32)*ease(t/.013)*np.exp(-t*19.)
    # String load, membrane and small cavity. A broad lower formant keeps the
    # timbre vocal even when the instrument sits well behind dialogue.
    body = [(512, 3.5, .44), (815, 4.2, .69), (1210, 5.9, .55),
            (1590, 4.1, .49), (2540, 4.4, .81), (3550, 3.6, .35)]
    return modes(body, bridge*bow*(1.-.57*lift)+hair, .35)*.61


def suona(f, hold, rng, interval):
    """Double-reed pressure pulse, tongue, nonlinear aperture and flared bell."""
    t = np.arange(round((hold+.24)*SR))/SR
    breath = curve(rng, t, 8.)
    rise = rng.uniform(.024, .066)
    tongue = np.exp(-t*55.)
    lift = ease((t-hold*.68)/(.35*hold))
    support = ease(t/rise)*(.84+.077*breath+.16*np.sin(np.pi*t/hold))
    support *= (1.-.42*lift)*np.exp(-np.maximum(0., t-hold)*37.)
    vib = np.sin(np.cumsum((rng.uniform(5.7, 6.4)+.34*breath)*TAU/SR))
    support *= 1.+.089*vib*ease(t/.24)
    cents = (6.+18.*ease(t/.37))*vib + 7.8*breath
    cents -= .72*lift*min(106., hold*123.)
    cents += (np.clip(47.*interval, -98., 83.) if interval else -141.)*(1.-ease(t/.099))
    p = phase(f, t, cents)
    air = studio.band(rng.normal(size=len(t)), 790, 8090)
    # Asymmetric aperture under pressure. The two sides close progressively,
    # giving strong even harmonics as well as the odd modes of hard clipping.
    bore = np.sin(p)+.32*np.sin(2.*p-.31)+.19*np.sin(3.*p-.53)
    aperture = .35+.21*support
    reed = np.tanh((bore-aperture)*(1.6+4.1*support))
    reed = studio.band(reed, max(100., f*.55), 8400.)
    reed += air*(.09+.61*tongue)+.12*np.sin(2.*p+.32)
    body = [(725, 2.5, .23), (1230, 3.9, .49), (1830, 3.2, .82),
            (2350, 4.2, .97), (3240, 3.6, .57), (4800, 3.4, .17)]
    y = modes(body, reed*support, .23)
    return (y+.108*air*ease(t/.007)*np.exp(-t*34.))*.61


def wire(f, hold, rng):
    """Frail, struck unisons heard through the decaying soundboard."""
    t = np.arange(round((hold+1.71)*SR))/SR
    out = np.zeros_like(t)
    width = rng.uniform(.9981, .9993)
    for k in range(1, min(10, int(9600/f))):
        p = TAU*f*k*t*np.sqrt(1.+k*k*.00031)
        y = np.sin(p)+.64*np.sin(p*width+.08)
        out += y*np.exp(-(1.04+.16*k*k)*t)*np.cos(.41*k)/k**1.14
    out += .083*studio.band(rng.standard_normal(len(t)), 1310, 6050)*np.exp(-t*85.)
    return out*(1.-np.exp(-510.*t))*np.exp(-4.3*np.maximum(0., t-hold))*.57


def sound(name, f, hold, rng, interval):
    if name == "erhu":
        return erhu(f, hold, rng, interval)
    if name == "suona":
        return suona(f, hold, rng, interval)
    if name == "wire":
        return wire(f, hold, rng)
    if name in ("piano", "felt"):
        return studio.felt(f, hold, rng, name == "felt")
    if name == "bow":
        return studio.bowed(f, hold, rng)
    if name == "pluck":
        return studio.pluck(f, hold, rng)
    if name == "flute":
        return studio.pipe(f, hold, rng, True)
    raise ValueError(name)

#!/usr/bin/env python3
"""
BlobSynth: every original sound effect and music loop of "Blobfall: Rover Blaster".

Python 3 standard library only and fully deterministic (fixed seeds; no clock, no hash()).
Heavy per-sample work is pushed into C through map()/accumulate() wherever the maths allows
(oscillators, FM, envelopes, mixing, block-processed comb/allpass reverb); only filters, chorus
and the limiter run as Python loops.

    python3 sound/blobsynth.py                 # render everything (SFX + music), then print stats
    python3 sound/blobsynth.py coin split      # render only the named items
    python3 sound/blobsynth.py --list          # list item names
    python3 sound/blobsynth.py --analyze       # print stats of the existing files only

Output
    game/assets/audio/sfx/<name>.wav     16-bit PCM mono   44100 Hz, peak-normalised per sound
    game/assets/audio/music/<name>.wav   16-bit PCM stereo 32000 Hz, seamless, RMS ~ -18 dBFS
"""
import math
import os
import random
import sys
import time
import wave
import zlib
from array import array
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from itertools import accumulate, repeat
from operator import add, and_, mul, sub

HERE = os.path.dirname(os.path.abspath(__file__))
AUDIO = os.path.normpath(os.path.join(HERE, "..", "game", "assets", "audio"))
SFX_DIR = os.path.join(AUDIO, "sfx")
MUS_DIR = os.path.join(AUDIO, "music")
SFX_FS = 44100
MUS_FS = 32000
FS = SFX_FS                      # current sample rate; each worker job sets it before rendering
TWO_PI = 2.0 * math.pi
sin, cos, exp, tanh = math.sin, math.cos, math.exp, math.tanh


def set_fs(fs):
    global FS
    FS = fs


def N(sec):
    return max(1, int(round(sec * FS)))


def zeros(n):
    return array("d", bytes(8 * n))


def db(x):
    return 10.0 ** (x / 20.0)


def seed_of(*parts):
    return zlib.crc32(repr(parts).encode())


NOTE_IDX = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7,
            "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def midi(name):
    """'C4' -> 60, 'F#5' -> 78, 'Bb2' -> 46."""
    key = name[:2] if len(name) > 2 and name[1] in "#b" else name[:1]
    return NOTE_IDX[key] + 12 * (int(name[len(key):]) + 1)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def hz(name):
    return mtof(midi(name))


# ---------------------------------------------------------------- vector helpers (C speed)
def gain(x, g):
    return array("d", map(mul, x, repeat(g, len(x))))


def emul(a, b):
    return array("d", map(mul, a, b))


def eadd(a, b):
    """Element-wise sum; result has the longer length."""
    if len(a) < len(b):
        a, b = b, a
    y = array("d", a)
    y[:len(b)] = array("d", map(add, a[:len(b)], b))
    return y


def mix_into(dst, src, i0, g=1.0):
    """dst[i0:] += g * src (clipped to dst)."""
    if i0 < 0:
        src = src[-i0:]
        i0 = 0
    n = min(len(src), len(dst) - i0)
    if n <= 0:
        return
    seg = src if n == len(src) else src[:n]
    if g != 1.0:
        seg = map(mul, seg, repeat(g, n))
    dst[i0:i0 + n] = array("d", map(add, dst[i0:i0 + n], seg))


def peak_of(x):
    return max(max(x), -min(x)) if len(x) else 0.0


def rms_of(x):
    return math.sqrt(sum(map(mul, x, x)) / max(1, len(x)))


def normalize(x, peak_db):
    p = peak_of(x)
    return gain(x, db(peak_db) / p) if p > 1e-12 else x


def saturate(x, drive=1.5):
    """Soft tanh saturation, unity gain for small signals."""
    k = 1.0 / drive
    return array("d", map(mul, map(tanh, map(mul, x, repeat(drive))), repeat(k)))


def fade(x, fin=0.001, fout=0.008):
    n = len(x)
    a = min(n // 2, max(1, int(fin * FS)))
    b = min(n // 2, max(1, int(fout * FS)))
    for i in range(a):
        x[i] *= (i / a) ** 2
    for i in range(b):
        x[n - 1 - i] *= (i / b) ** 2
    return x


def fit(x, n):
    """Pad with zeros or cut to exactly n samples."""
    if len(x) >= n:
        return x[:n]
    return x + zeros(n - len(x))


# ---------------------------------------------------------------- envelopes
def ramp(points, n=None, log=False):
    """Piecewise curve through (sec, value) points; log=True glides exponentially (pitch, cutoff)."""
    if n is None:
        n = N(points[-1][0])
    pts = [(int(round(t * FS)), math.log(max(v, 1e-9)) if log else v) for t, v in points]
    out = array("d", [pts[0][1]]) * n
    for (i0, v0), (i1, v1) in zip(pts, pts[1:]):
        a, b = max(0, i0), min(i1, n)
        if b > a and i1 > i0:
            d = (v1 - v0) / (i1 - i0)
            out[a:b] = array("d", [v0 + d * (i - i0) for i in range(a, b)])
    last_i, last_v = pts[-1]
    if 0 <= last_i < n:
        out[last_i:] = array("d", [last_v]) * (n - last_i)
    if log:
        out = array("d", map(exp, out))
    return out


def decay(n, tau, att=0.0, hold=0.0):
    """Linear attack, optional hold, then exponential decay (time constant tau seconds)."""
    na = int(att * FS)
    nh = int(hold * FS)
    k = exp(-1.0 / max(1e-6, tau * FS))
    head = [i / na for i in range(na)] if na else []
    m = max(0, n - na - nh)
    out = array("d", head) + array("d", [1.0]) * nh + array("d", accumulate(repeat(k, m), mul, initial=1.0))[:m]
    return fit(out, n)


def adsr(n, a, d, s, r, gate):
    """Attack (linear), decay (exponential to s), sustain until `gate` sec, then exponential release."""
    out = zeros(n)
    na, ng = max(1, int(a * FS)), int(gate * FS)
    kd = exp(-1.0 / max(1.0, d * FS / 4.0))
    kr = exp(-1.0 / max(1.0, r * FS / 5.0))
    v = 0.0
    for i in range(n):
        if i < ng:
            if i < na:
                v = i / na
            else:
                v = s + (v - s) * kd
        else:
            v *= kr
        out[i] = v
    return out


def window(n, p=1.0):
    """Smooth sin^p hump over n samples."""
    w = math.pi / max(1, n - 1)
    return array("d", [abs(sin(w * i)) ** p for i in range(n)])


# ---------------------------------------------------------------- oscillators
TS = 4096
MASK = TS - 1
_TABLES = {}
NH_STEPS = (1, 2, 3, 4, 6, 8, 12, 16, 24, 32, 48, 64, 96)


def _table(wave_name, nh):
    key = (wave_name, nh)
    if key in _TABLES:
        return _TABLES[key]
    t = [0.0] * (TS + 1)
    for k in range(1, nh + 1):
        if wave_name == "saw":
            a = 2.0 / math.pi * (-1) ** (k + 1) / k
        elif wave_name == "square":
            a = 4.0 / math.pi / k if k % 2 else 0.0
        elif wave_name == "tri":
            a = 8.0 / math.pi ** 2 * (-1) ** ((k - 1) // 2) / (k * k) if k % 2 else 0.0
        elif wave_name == "pulse":           # 25% pulse
            a = 2.0 / (math.pi * k) * sin(math.pi * k * 0.25) * 2.0
        else:
            a = 1.0 if k == 1 else 0.0
        if not a:
            continue
        a *= (sin(math.pi * k / (nh + 1)) / (math.pi * k / (nh + 1))) if nh > 1 else 1.0   # Lanczos: tame Gibbs
        w = TWO_PI * k / TS
        if wave_name == "pulse":
            for i in range(TS + 1):
                t[i] += a * cos(w * i - math.pi * k * 0.25)
        else:
            for i in range(TS + 1):
                t[i] += a * sin(w * i)
    if wave_name == "pulse":
        m = sum(t[:TS]) / TS
        t = [v - m for v in t]
    pk = max(abs(v) for v in t) or 1.0
    tab = array("d", [v / pk for v in t])
    dtab = array("d", [tab[i + 1] - tab[i] for i in range(TS)]) + array("d", [0.0])
    _TABLES[key] = (tab, dtab)
    return tab, dtab


def phases(f, n, ph0=0.0, scale=TWO_PI):
    """Running phase (radians by default) for constant or per-sample frequency."""
    k = scale / FS
    inc = repeat(f * k, n) if isinstance(f, (int, float)) else map(mul, f[:n], repeat(k, n))
    p = array("d", accumulate(inc, initial=ph0))
    return p[:n]


def osc(f, n, wave_name="sine", ph0=0.0):
    """Band-limited oscillator: sine via math.sin, others via mip-mapped wavetables (linear interp)."""
    if wave_name == "sine":
        return array("d", map(sin, phases(f, n, ph0)))
    fmax = f if isinstance(f, (int, float)) else max(f[:n])
    lim = 0.45 * FS / max(fmax, 1.0)
    nh = 1
    for s in NH_STEPS:
        if s <= lim:
            nh = s
    tab, dtab = _table(wave_name, nh)
    p = phases(f, n, ph0 * TS / TWO_PI, TS)
    ip = array("l", map(int, p))
    fr = map(sub, p, ip)
    idx = array("l", map(and_, ip, repeat(MASK, n)))
    return array("d", map(add, map(tab.__getitem__, idx), map(mul, fr, map(dtab.__getitem__, idx))))


def fm(fc, ratio, index, n, ph0=0.0):
    """Phase-modulation operator pair; `index` may be constant or an envelope array."""
    pc = phases(fc, n, ph0)
    fmod = fc * ratio if isinstance(fc, (int, float)) else array("d", map(mul, fc, repeat(ratio, n)))
    ms = map(sin, phases(fmod, n))
    if isinstance(index, (int, float)):
        ms = map(mul, ms, repeat(index, n))
    else:
        ms = map(mul, ms, index)
    return array("d", map(sin, map(add, pc, ms)))


def noise(n, seed):
    r = random.Random(seed).random
    return array("d", [2.0 * r() - 1.0 for _ in range(n)])


# ---------------------------------------------------------------- filters
def lp1(x, fc):
    a = 1.0 - exp(-TWO_PI * min(fc, 0.45 * FS) / FS)
    y = zeros(len(x))
    s = 0.0
    for i, v in enumerate(x):
        s += a * (v - s)
        y[i] = s
    return y


def hp1(x, fc):
    return array("d", map(sub, x, lp1(x, fc)))


def biquad(x, kind, fc, q=0.707):
    """RBJ biquad with fixed coefficients: lp, hp, bp (0 dB peak)."""
    w = TWO_PI * min(fc, 0.45 * FS) / FS
    c, al = cos(w), sin(w) / (2.0 * q)
    if kind == "lp":
        b0, b1, b2 = (1 - c) / 2, 1 - c, (1 - c) / 2
    elif kind == "hp":
        b0, b1, b2 = (1 + c) / 2, -(1 + c), (1 + c) / 2
    else:
        b0, b1, b2 = al, 0.0, -al
    a0 = 1 + al
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, -2 * c / a0, (1 - al) / a0
    y = zeros(len(x))
    x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(x):
        o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, o
        y[i] = o
    return y


def svf(x, fc, q=0.707, mode="lp"):
    """Zavalishin TPT state-variable filter; fc constant or per-sample array (stable when swept)."""
    n = len(x)
    lim = 0.45 * FS
    if isinstance(fc, (int, float)):
        g_arr = repeat(math.tan(math.pi * min(fc, lim) / FS), n)
    else:
        g_arr = map(math.tan, map(mul, map(min, fc[:n], repeat(lim, n)), repeat(math.pi / FS, n)))
    k = 1.0 / q
    y = zeros(n)
    ic1 = ic2 = 0.0
    m = {"lp": 0, "bp": 1, "hp": 2}[mode]
    for i, (v0, g) in enumerate(zip(x, g_arr)):
        a1 = 1.0 / (1.0 + g * (g + k))
        v3 = v0 - ic2
        v1 = a1 * ic1 + g * a1 * v3
        v2 = ic2 + g * v1
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        y[i] = v2 if m == 0 else (v1 if m == 1 else v0 - k * v1 - v2)
    return y


# ---------------------------------------------------------------- space: reverb, chorus, echo
COMB_T = (1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617)   # Freeverb tunings @ 44.1 kHz
AP_T = (556, 441, 341, 225)


def _comb(x, D, g, d):
    """y[n] = x[n] + g*((1-d)*y[n-D] + d*y[n-D-1]), processed in blocks of D samples (C speed)."""
    n = len(x)
    y = array("d", [0.0]) + x          # y[i+1] holds output sample i; y[0] is a zero guard
    ga, gb = g * (1.0 - d), g * d
    for s in range(D, n, D):
        e = min(s + D, n)
        m = e - s
        fb = map(add, map(mul, y[s - D + 1:e - D + 1], repeat(ga, m)), map(mul, y[s - D:e - D], repeat(gb, m)))
        y[s + 1:e + 1] = array("d", map(add, y[s + 1:e + 1], fb))
    return y[1:]


def _allpass(x, D, g=0.5):
    """Schroeder allpass y[n] = -g x[n] + x[n-D] + g y[n-D], block processed."""
    n = len(x)
    y = array("d", map(mul, x, repeat(-g, n)))
    for s in range(D, n, D):
        e = min(s + D, n)
        y[s:e] = array("d", map(add, y[s:e], map(add, x[s - D:e - D], map(mul, y[s - D:e - D], repeat(g, e - s)))))
    return y


def reverb(x, room=0.84, damp=0.3, pre=0.01, tone=7000.0, spread=23, combs=8):
    """Freeverb-style stereo reverb: mono in, (L, R) out, wet only, roughly unity RMS."""
    sc = FS / 44100.0
    n = len(x)
    xin = lp1(x, tone)
    npre = int(pre * FS)
    if npre:
        xin = (zeros(npre) + xin)[:n]
    norm = math.sqrt(max(1e-6, 1.0 - room * room)) / math.sqrt(combs)
    outs = []
    for side in (0, 1):
        acc = zeros(n)
        for c in COMB_T[:combs]:
            acc = array("d", map(add, acc, _comb(xin, max(2, int((c + side * spread) * sc)), room, damp)))
        for a in AP_T:
            acc = _allpass(acc, max(2, int((a + side * spread) * sc)), 0.5)
        outs.append(gain(acc, norm))
    return outs[0], outs[1]


def reverb_mono(x, room=0.8, damp=0.35, wet=0.25, tone=7000.0, pre=0.008):
    """Dry + mono reverb for sound effects (length kept)."""
    L, R = reverb(x, room, damp, pre, tone, combs=6)
    return array("d", map(add, x, map(mul, map(add, L, R), repeat(0.5 * wet, len(x)))))


def chorus(x, rate=0.7, depth=0.0022, base=0.011, ph=0.0):
    """Mono in -> (L, R) modulated-delay taps in quadrature (offline, so x itself is the delay line)."""
    n = len(x)
    outs = []
    bd, dd = base * FS, depth * FS
    for p in (ph, ph + math.pi / 2):
        dl = array("d", map(sin, phases(rate, n, p)))
        y = zeros(n)
        for i in range(n):
            j = i - bd - dd * dl[i]
            k = int(j)
            if k >= 0:
                a = x[k]
                y[i] = a + (j - k) * (x[k + 1] - a)
        outs.append(y)
    return outs[0], outs[1]


def pingpong(x, delay, fb=0.35, taps=4, tone=4500.0):
    """Ping-pong echo, wet only: returns (L, R)."""
    n = len(x)
    L, R = zeros(n), zeros(n)
    src = lp1(x, tone)
    D = int(delay * FS)
    for k in range(1, taps + 1):
        mix_into(L if k % 2 else R, src, D * k, fb ** k)
    return L, R


class Canvas:
    """Mono canvas for layering sound-effect parts."""

    def __init__(self, sec):
        self.x = zeros(N(sec))

    def add(self, at, src, g=1.0):
        mix_into(self.x, src, int(round(at * FS)), g)
        return self


# ================================================================ SFX building blocks
def tone(freq, dur, wave_name="sine", env=None):
    """freq: Hz or [(sec, Hz), ...] breakpoints (exponential glide)."""
    n = N(dur)
    f = ramp(freq, n, log=True) if isinstance(freq, list) else float(freq)
    x = osc(f, n, wave_name)
    return emul(x, env) if env is not None else x


def ping(f, dur, tau=None, att=0.001, wave_name="sine"):
    n = N(dur)
    return tone(f, dur, wave_name, decay(n, tau or dur / 5.0, att))


def bell(f, dur, ratio=3.5, index=1.8, tau=None, itau=None, att=0.001, body=0.5):
    """FM bell: bright inharmonic strike that mellows as the index decays."""
    n = N(dur)
    tau = tau or dur / 4.0
    itau = itau or tau * 0.4
    x = fm(f, ratio, gain(decay(n, itau), index), n)
    if body:
        x = eadd(x, gain(osc(f, n), body))
    return emul(x, decay(n, tau, att))


def chime(f, dur, bright=1.0, att=0.0015):
    """Glockenspiel-like additive partials (inharmonic ratios of a free bar)."""
    n = N(dur)
    out = zeros(n)
    for r, a, t in ((1.0, 1.0, 0.45), (2.756, 0.45 * bright, 0.22), (5.404, 0.22 * bright, 0.11), (8.933, 0.1 * bright, 0.06)):
        if f * r < 0.42 * FS:
            mix_into(out, emul(osc(f * r, n), decay(n, dur * t, att)), 0, a)
    return out


def bloop(f0, f1, dur, p=0.8):
    """Bubble / gloop chirp: sine glide inside a smooth hump."""
    n = N(dur)
    return emul(osc(ramp([(0, f0), (dur, f1)], n, log=True), n), window(n, p))


def thump(f0, f1, dur, tau_p=0.03, tau=None, att=0.001):
    """Kick-like body: pitch falls exponentially from f0 to f1."""
    n = N(dur)
    k = exp(-1.0 / (tau_p * FS))
    f = array("d", map(add, repeat(f1, n), map(mul, repeat(f0 - f1, n), accumulate(repeat(k, n), mul, initial=1.0))))
    return emul(osc(f, n), decay(n, tau or dur / 3.0, att))


def hiss(dur, seed, fc, q=0.8, mode="bp", env=None):
    """Filtered white noise; fc constant or [(sec, Hz), ...] sweep."""
    n = N(dur)
    fcv = ramp(fc, n, log=True) if isinstance(fc, list) else fc
    y = svf(noise(n, seed), fcv, q, mode)
    return emul(y, env) if env is not None else y


def lfo(rate, n, depth=1.0, offset=0.0, ph=0.0):
    return array("d", map(add, repeat(offset, n), map(mul, map(sin, phases(rate, n, ph)), repeat(depth, n))))


def glitter(dur, count, fmin, fmax, seed, tau=0.05, g=1.0, t0=0.0, t1=None, shape=1.0):
    """Sparkle: random tiny high pings, thinning out over time."""
    rnd = random.Random(seed)
    c = Canvas(dur)
    t1 = dur * 0.8 if t1 is None else t1
    for _ in range(count):
        u = rnd.random() ** shape
        t = t0 + (t1 - t0) * u
        f = fmin * (fmax / fmin) ** rnd.random()
        c.add(t, ping(f, max(0.005, min(tau * 5.0, dur - t)), tau, 0.0008), g * rnd.uniform(0.4, 1.0) * (1.0 - 0.5 * u))
    return c.x


def droplets(dur, count, fmin, fmax, seed, t0, t1, g=1.0):
    """Little wet droplets: short rising bloops at random times."""
    rnd = random.Random(seed)
    c = Canvas(dur)
    for _ in range(count):
        t = rnd.uniform(t0, t1)
        f = fmin * (fmax / fmin) ** rnd.random()
        d = rnd.uniform(0.018, 0.045)
        c.add(t, bloop(f, f * rnd.uniform(1.5, 2.2), d, 0.7), g * rnd.uniform(0.5, 1.0))
    return c.x


def pluck_note(f, dur, wave_name="tri", tau=None, bright=0.6):
    """Bright chip-ish pluck used by jingles (tri/square + sine, soft lowpass)."""
    n = N(dur)
    x = eadd(gain(osc(f, n, wave_name), bright), osc(f, n))
    return lp1(emul(x, decay(n, tau or dur / 3.0, 0.002)), 7000)


def brass(f, dur, rel=0.12, bright=1.0, att=0.025):
    """Synth brass: two detuned saws through a lowpass that 'blats' open then settles."""
    n = N(dur + rel)
    src = eadd(osc(f * 0.997, n, "saw"), osc(f * 1.004, n, "saw"))
    fc = ramp([(0, f * 1.2), (att + 0.03, f * 6 * bright), (dur, f * 3.5 * bright), (dur + rel, f * 1.5)], n, log=True)
    return emul(svf(src, fc, 0.9), adsr(n, att, 0.25, 0.75, rel, dur))


def mono_verb(x, wet=0.25, room=0.78, tail=0.0):
    if tail:
        x = x + zeros(N(tail))
    return reverb_mono(x, room, 0.35, wet)


# ================================================================ SFX
def sfx_shot_blaster():
    d = 0.07
    n = N(d)
    f = ramp([(0, 1250), (0.012, 900), (0.065, 380)], n, log=True)
    body = eadd(gain(osc(f, n, "tri"), 0.6), gain(osc(f, n), 0.6))
    x = emul(body, decay(n, 0.02, att=0.004))
    x = eadd(x, gain(thump(230, 110, d, 0.015, 0.02, 0.003), 0.5))
    return lp1(lp1(x, 4800), 7000)


def sfx_shot_spread():
    c = Canvas(0.08)
    for k in range(3):
        dd = 0.034
        n = N(dd)
        puff = hiss(dd, seed_of("spread", k), [(0, 2900 - 300 * k), (dd, 1600 - 200 * k)], 1.1, "bp", decay(n, 0.009, 0.004))
        c.add(k * 0.019, puff, 1.0 - 0.15 * k)
        c.add(k * 0.019, ping(980 + 140 * k, 0.03, 0.009, 0.003), 0.22)
    return lp1(lp1(c.x, 5500), 6500)


def sfx_laser_loop():
    """Exactly periodic over 1 s: every partial and modulator is an integer number of Hz."""
    n = N(1.0)
    x = zeros(n)
    for f, a in ((110, 0.45), (330, 0.3), (440, 0.35), (660, 0.1), (880, 0.08)):
        mix_into(x, osc(float(f), n), 0, a)
    mix_into(x, fm(220.0, 5.0 / 220.0, 0.9, n), 0, 1.0)            # 220 Hz with 5 Hz vibrato
    for f1, f2, a in ((1320, 1323, 0.07), (1760, 1764, 0.05), (2640, 2645, 0.025)):   # slow beating shimmer
        mix_into(x, osc(float(f1), n), 0, a)
        mix_into(x, osc(float(f2), n), 0, a)
    nz = noise(n, seed_of("laser"))
    hum = svf(nz + nz, 1800.0, 1.4, "bp")[n:]                       # second pass = steady state, wraps cleanly
    mix_into(x, hum, 0, 0.35)
    return emul(x, lfo(8.0, n, 0.12, 0.88))


def sfx_shot_ricochet():
    d = 0.12
    n = N(d)
    f = ramp([(0, 420), (0.09, 1500), (d, 1700)], n, log=True)
    body = emul(osc(f, n, "tri"), lfo(70.0, n, 0.45, 0.55))
    air = hiss(d, seed_of("rico"), [(0, 900), (d, 4200)], 2.0)
    env = ramp([(0, 0), (0.025, 1), (0.08, 0.7), (d, 0)], n)
    return lp1(emul(eadd(gain(body, 0.7), gain(air, 0.6)), env), 7000)


def sfx_shot_rocket():
    c = Canvas(0.25)
    pop = eadd(thump(320, 90, 0.08, 0.01, 0.025), gain(hiss(0.02, seed_of("rk", 1), 2500, 0.9, "bp", decay(N(0.02), 0.004)), 0.6))
    c.add(0, pop, 0.9)
    d = 0.23
    c.add(0.015, hiss(d, seed_of("rk", 2), [(0, 700), (d, 2600)], 1.4, "bp", ramp([(0, 0), (0.03, 1), (0.15, 0.6), (d, 0)], N(d))), 0.8)
    rnd = random.Random(seed_of("rk", 3))
    for _ in range(14):
        c.add(rnd.uniform(0.03, 0.2), hiss(0.004, rnd.randrange(1 << 30), 3200, 1.5, "bp", decay(N(0.004), 0.001)), rnd.uniform(0.1, 0.3))
    return lp1(c.x, 9000)


def sfx_shot_gatling():
    """Tiny dry tick for the six-barrel stream (plays many times a second, so very short)."""
    d = 0.05
    n = N(d)
    f = ramp([(0, 1700), (0.01, 1150), (d, 540)], n, log=True)
    body = emul(osc(f, n, "tri"), decay(n, 0.011, att=0.002))
    click = fit(hiss(0.012, seed_of("gatling"), 3800, 1.2, "bp", decay(N(0.012), 0.003)), n)
    return lp1(eadd(gain(body, 0.6), gain(click, 0.7)), 7500)


def sfx_shot_tesla():
    """Electric crack: a burst of tiny crackles over a short FM buzz."""
    d = 0.22
    n = N(d)
    c = Canvas(d)
    rnd = random.Random(seed_of("tesla"))
    for _ in range(24):
        c.add(rnd.uniform(0.0, 0.15), hiss(0.006, rnd.randrange(1 << 30), rnd.uniform(2500, 6500), 2.0, "bp", decay(N(0.006), 0.0015)), rnd.uniform(0.25, 0.7))
    c.add(0, emul(fm(170.0, 0.5, 2.6, n), decay(n, 0.05, att=0.003)), 0.45)
    c.add(0, ping(2400, 0.05, 0.012, 0.001, "tri"), 0.2)
    return lp1(c.x, 9500)


def sfx_shot_plasma():
    """Soft whoomp with a wobbling glow tail."""
    d = 0.3
    n = N(d)
    f = ramp([(0, 210), (0.04, 560), (d, 170)], n, log=True)
    body = emul(osc(f, n), lfo(19.0, n, 0.35, 0.65))
    air = hiss(d, seed_of("plasma"), [(0, 600), (d, 2600)], 1.3, "bp")
    env = ramp([(0, 0), (0.02, 1), (0.12, 0.55), (d, 0)], n)
    return mono_verb(lp1(emul(eadd(gain(body, 0.8), gain(air, 0.35)), env), 6000), 0.15)


def sfx_shot_frost():
    """Crystalline ping with an icy hiss."""
    c = Canvas(0.16)
    c.add(0, chime(hz("B6"), 0.15, 0.8), 0.5)
    c.add(0.004, ping(2900, 0.08, 0.02), 0.25)
    c.add(0, hiss(0.05, seed_of("frost"), [(0, 6000), (0.05, 3000)], 1.5, "bp", decay(N(0.05), 0.012)), 0.4)
    return lp1(c.x, 10000)


def sfx_hit_soft():
    d = 0.05
    n = N(d)
    body = emul(osc(ramp([(0, 380), (0.04, 150)], n, log=True), n), decay(n, 0.014, 0.0025))
    squish = hiss(0.03, seed_of("hs"), [(0, 1400), (0.03, 600)], 1.5, "bp", decay(N(0.03), 0.006, 0.002))
    return lp1(eadd(body, gain(squish, 0.5)), 4500)


def sfx_hit_shell():
    x = eadd(chime(2350, 0.07, 0.6), gain(chime(3170, 0.06, 0.4), 0.5))
    click = hiss(0.006, seed_of("shell"), 4500, 1.0, "bp", decay(N(0.006), 0.0015))
    return lp1(lp1(eadd(x, gain(click, 0.3)), 8000), 9000)


def sfx_hit_metal():
    n = N(0.09)
    x = emul(fm(1480.0, 1.41, gain(decay(n, 0.02), 2.5), n), decay(n, 0.03, 0.0008))
    x = eadd(x, gain(emul(osc(3167.0, n), decay(n, 0.015, 0.0008)), 0.35))
    x = eadd(x, gain(hiss(0.008, seed_of("metal"), 5000, 1.0, "bp", decay(N(0.008), 0.002)), 0.25))
    return lp1(lp1(x, 7500), 9000)


def sfx_split():
    c = Canvas(0.26)
    n = N(0.24)
    f = ramp([(0, 170), (0.05, 260), (0.24, 140)], n, log=True)
    f = emul(f, lfo(22.0, n, 0.12, 1.0))
    body = emul(osc(f, n), emul(ramp([(0, 0), (0.01, 1), (0.24, 0)], n), decay(n, 0.09)))
    c.add(0, body, 0.6)
    c.add(0.0, bloop(380, 900, 0.09, 0.7), 0.8)
    c.add(0.075, bloop(480, 1150, 0.08, 0.7), 0.7)
    c.add(0.0, hiss(0.12, seed_of("split"), [(0, 1800), (0.12, 500)], 3.0, "bp", decay(N(0.12), 0.03, 0.003)), 0.35)
    return lp1(c.x, 6000)


def sfx_pop_small():
    c = Canvas(0.2)
    m = N(0.04)
    c.add(0, emul(osc(ramp([(0, 950), (0.03, 260)], m, log=True), m), decay(m, 0.012, 0.001)), 0.9)
    c.add(0.004, hiss(0.12, seed_of("ps"), [(0, 2600), (0.12, 700)], 0.9, "bp", decay(N(0.12), 0.025, 0.002)), 0.6)
    c.add(0, droplets(0.2, 5, 900, 2200, seed_of("ps", 2), 0.03, 0.15, 0.4))
    return lp1(c.x, 9000)


def sfx_pop_big():
    c = Canvas(0.45)
    c.add(0, thump(170, 48, 0.3, 0.035, 0.11), 0.9)
    n = N(0.4)
    f = emul(ramp([(0, 95), (0.4, 70)], n, log=True), map(add, repeat(1.0, n), emul(lfo(9.0, n, 0.25), decay(n, 0.12))))
    c.add(0, emul(osc(f, n), decay(n, 0.12, 0.01)), 0.6)
    m = N(0.05)
    c.add(0, emul(osc(ramp([(0, 700), (0.05, 180)], m, log=True), m), decay(m, 0.02, 0.001)), 0.6)
    c.add(0.003, hiss(0.25, seed_of("pb", 1), [(0, 2200), (0.25, 450)], 0.8, "bp", decay(N(0.25), 0.05, 0.002)), 0.7)
    c.add(0, hiss(0.05, seed_of("pb", 2), 5000, 0.7, "bp", decay(N(0.05), 0.01)), 0.25)
    c.add(0, droplets(0.45, 9, 700, 2000, seed_of("pb", 3), 0.05, 0.35, 0.35))
    return lp1(saturate(c.x, 1.3), 8000)


def coin_blip(f, g2=0.9):
    """Two quick notes a fifth apart, soft triangle+sine, with a little bell overtone."""
    c = Canvas(0.12)
    n1, n2 = N(0.04), N(0.085)
    c.add(0, emul(eadd(gain(osc(f, n1, "tri"), 0.5), osc(f, n1)), decay(n1, 0.03, 0.002)), 0.7)
    f2 = f * 1.4983
    c.add(0.035, emul(eadd(gain(osc(f2, n2, "tri"), 0.5), osc(f2, n2)), decay(n2, 0.032, 0.0012)), g2)
    c.add(0.035, chime(f2 * 2, 0.07, 0.3), 0.12)
    return lp1(c.x, 7000)


def sfx_coin():
    return coin_blip(hz("C6"))


def sfx_coin_burst():
    c = Canvas(0.6)
    rnd = random.Random(seed_of("burst"))
    pent = [hz(x) for x in ("C6", "D6", "E6", "G6", "A6", "C7")]
    for k in range(9):
        t = 0.01 + k * 0.052 + rnd.uniform(-0.008, 0.008)
        c.add(t, coin_blip(pent[(k * 2 + rnd.randrange(2)) % len(pent)]), 0.9 - 0.06 * k)
    c.add(0.0, glitter(0.6, 14, 3500, 8500, seed_of("burst", 2), 0.03, 0.18, 0.02, 0.5), 1.0)
    return mono_verb(c.x, 0.18)


def sfx_gem():
    c = Canvas(0.4)
    c.add(0, chime(hz("A6"), 0.4, 0.9), 0.6)
    c.add(0.045, chime(hz("E7"), 0.35, 0.7), 0.45)
    c.add(0, bell(hz("A5"), 0.4, 3.0, 1.2), 0.3)
    c.add(0, glitter(0.4, 10, 4000, 9000, seed_of("gem"), 0.03, 0.25, 0.02, 0.3))
    return mono_verb(c.x, 0.22)


def sfx_powerup():
    c = Canvas(0.6)
    for k, nm in enumerate(("C5", "E5", "G5", "C6", "E6", "G6", "C7")):
        c.add(k * 0.055, pluck_note(hz(nm), 0.16, "tri", 0.05), 0.55)
    n = N(0.55)
    f = emul(ramp([(0, 300), (0.55, 2400)], n, log=True), lfo(7.0, n, 0.03, 1.0))
    c.add(0, emul(osc(f, n), ramp([(0, 0), (0.1, 0.6), (0.45, 0.4), (0.55, 0)], n)), 0.4)
    c.add(0.1, glitter(0.5, 16, 3000, 8000, seed_of("pu"), 0.035, 0.25, 0.0, 0.45), 1.0)
    return mono_verb(c.x, 0.25)


def sfx_shield_up():
    c = Canvas(0.5)
    n = N(0.5)
    f = ramp([(0, 200), (0.45, 330)], n, log=True)
    x = eadd(eadd(osc(f, n), osc(gain(f, 1.006), n)), gain(osc(gain(f, 2.0), n), 0.3))
    env = emul(ramp([(0, 0), (0.18, 1), (0.38, 0.8), (0.5, 0)], n), lfo(14.0, n, 0.25, 0.75))
    c.add(0, emul(x, env), 0.5)
    c.add(0, hiss(0.5, seed_of("shu"), [(0, 400), (0.45, 1600)], 4.0, "bp", ramp([(0, 0), (0.2, 1), (0.5, 0)], n)), 0.35)
    c.add(0.3, bell(hz("E6"), 0.2, 2.0, 0.8), 0.25)
    return mono_verb(c.x, 0.25)


def sfx_shield_break():
    c = Canvas(0.4)
    m = N(0.05)
    c.add(0, emul(osc(ramp([(0, 1500), (0.05, 300)], m, log=True), m), decay(m, 0.015, 0.001)), 0.8)
    rnd = random.Random(seed_of("shb"))
    for k in range(7):
        c.add(rnd.uniform(0.0, 0.12), chime(rnd.uniform(2200, 5200), 0.25, 0.7), 0.4 - 0.03 * k)
    c.add(0, hiss(0.3, seed_of("shb", 2), 4500, 0.6, "bp", decay(N(0.3), 0.06, 0.001)), 0.35)
    return lp1(mono_verb(c.x, 0.2), 11000)


def sfx_freeze():
    c = Canvas(0.7)
    n = N(0.7)
    glass = emul(fm(hz("B6"), 3.01, ramp([(0, 0.2), (0.25, 1.5), (0.7, 0.3)], n), n), ramp([(0, 0), (0.12, 1), (0.7, 0)], n))
    c.add(0, glass, 0.3)
    c.add(0, glitter(0.7, 22, 2500, 8000, seed_of("frz"), 0.06, 0.5, 0.0, 0.55, 0.7))
    c.add(0, hiss(0.7, seed_of("frz", 2), [(0, 4500), (0.7, 7500)], 0.8, "bp", ramp([(0, 0), (0.15, 1), (0.7, 0)], n)), 0.15)
    c.add(0, chime(hz("E6"), 0.6, 0.8), 0.3)
    c.add(0.05, chime(hz("B6"), 0.55, 0.8), 0.25)
    return mono_verb(c.x, 0.35)


def sfx_bomb():
    c = Canvas(0.9)
    c.add(0, thump(140, 38, 0.85, 0.06, 0.28, 0.002), 1.0)
    c.add(0, hiss(0.85, seed_of("bomb"), [(0, 2600), (0.2, 900), (0.85, 180)], 0.7, "lp", decay(N(0.85), 0.18, 0.004)), 0.9)
    c.add(0, hiss(0.06, seed_of("bomb", 2), 3000, 0.8, "bp", decay(N(0.06), 0.012)), 0.4)
    for k, t in enumerate((0.15, 0.26, 0.4)):
        c.add(t, bloop(210 - 20 * k, 130 - 10 * k, 0.12, 0.8), 0.25)
    return mono_verb(lp1(saturate(c.x, 1.8), 6000), 0.12)


def sfx_magnet():
    n = N(0.5)
    f = emul(ramp([(0, 95), (0.25, 120), (0.5, 105)], n, log=True), lfo(6.0, n, 0.01, 1.0))
    src = eadd(osc(f, n, "saw"), osc(gain(f, 1.012), n, "saw"))
    x = svf(src, ramp([(0, 250), (0.22, 2200), (0.5, 500)], n, log=True), 3.0)
    x = eadd(gain(x, 0.6), gain(osc(gain(f, 2.0), n), 0.35))
    return emul(x, emul(ramp([(0, 0), (0.2, 1), (0.4, 0.7), (0.5, 0)], n), lfo(18.0, n, 0.12, 0.88)))


def sfx_fever_start():
    c = Canvas(1.2)
    for k, nm in enumerate(("C5", "E5", "G5", "C6", "D6", "E6", "G6", "A6", "C7", "D7", "E7", "G7")):
        c.add(k * 0.058, pluck_note(hz(nm), 0.18, "square", 0.05, 0.35), 0.5)
    c.add(0, hiss(1.0, seed_of("fev"), [(0, 300), (0.8, 6000), (1.0, 7000)], 1.2, "bp", ramp([(0, 0), (0.7, 1), (0.85, 0.6), (1.0, 0)], N(1.0))), 0.5)
    for k, nm in enumerate(("C6", "E6", "G6", "C7")):
        c.add(0.72 + 0.02 * k, bell(hz(nm), 0.45, 2.0, 1.0), 0.3)
    c.add(0.7, glitter(0.5, 18, 3500, 9000, seed_of("fev", 2), 0.04, 0.3, 0.0, 0.4))
    return mono_verb(c.x, 0.3)


def sfx_combo():
    c = Canvas(0.15)
    c.add(0, bell(hz("A6"), 0.15, 2.0, 1.2, tau=0.04), 0.8)
    c.add(0, chime(hz("E7"), 0.12, 0.5), 0.35)
    c.add(0, hiss(0.005, seed_of("combo"), 5000, 1.0, "bp", decay(N(0.005), 0.0012)), 0.2)
    return lp1(c.x, 11000)


def sfx_dash():
    d = 0.25
    n = N(d)
    env = ramp([(0, 0), (0.08, 1), (d, 0)], n)
    x = hiss(d, seed_of("dash"), [(0, 500), (0.11, 3200), (d, 900)], 1.6, "bp", env)
    return lp1(eadd(x, gain(hiss(d, seed_of("dash", 2), [(0, 300), (0.1, 1200), (d, 400)], 0.7, "lp", env), 0.4)), 6000)


def sfx_rover_hit():
    c = Canvas(0.45)
    m = N(0.13)
    c.add(0, emul(osc(ramp([(0, 650), (0.12, 170)], m, log=True), m, "tri"), decay(m, 0.05, 0.001)), 0.9)
    c.add(0, hiss(0.03, seed_of("rh"), 900, 5.0, "bp", decay(N(0.03), 0.008, 0.0005)), 0.7)
    steps = (520, 470, 400, 330, 290)                     # robot "oof": sample-and-hold pitch steps
    n = N(0.3)
    pts = []
    for k, s in enumerate(steps):
        pts += [(0.055 * k, s), (0.055 * k + 0.05, s)]
    f = ramp(pts + [(0.3, 260)], n, log=True)
    bleep = lp1(osc(f, n, "square"), 2600)
    bleep = emul(emul(bleep, lfo(60.0, n, 0.4, 0.6)), adsr(n, 0.008, 0.1, 0.7, 0.06, 0.24))
    c.add(0.13, bleep, 0.45)
    return c.x


def sfx_heart_lost():
    c = Canvas(0.5)
    n1 = N(0.2)
    c.add(0, emul(eadd(osc(hz("E5"), n1, "tri"), osc(hz("E5"), n1)), adsr(n1, 0.01, 0.1, 0.7, 0.05, 0.16)), 0.5)
    n2 = N(0.3)
    f = emul(ramp([(0, hz("C5")), (0.15, hz("C5")), (0.3, hz("C5") * 0.95)], n2, log=True), lfo(5.5, n2, 0.012, 1.0))
    c.add(0.19, emul(eadd(osc(f, n2, "tri"), osc(f, n2)), adsr(n2, 0.012, 0.15, 0.6, 0.1, 0.2)), 0.5)
    return mono_verb(lp1(c.x, 3000), 0.15)


def sfx_super_ready():
    c = Canvas(0.6)
    for k, nm in enumerate(("G6", "B6", "D7")):
        c.add(k * 0.06, bell(hz(nm), 0.45, 2.0, 1.1), 0.4)
    c.add(0.02, glitter(0.6, 16, 3500, 9000, seed_of("sr"), 0.04, 0.3, 0.0, 0.45))
    return mono_verb(c.x, 0.25)


def sfx_super_beam():
    c = Canvas(1.6)
    n = N(0.36)
    f = ramp([(0, 180), (0.36, 1100)], n, log=True)
    trem = array("d", map(add, repeat(0.7, n), map(mul, map(sin, phases(ramp([(0, 10), (0.36, 32)], n), n)), repeat(0.3, n))))
    c.add(0, emul(emul(osc(f, n, "tri"), trem), ramp([(0, 0), (0.3, 0.8), (0.36, 0.5)], n)), 0.35)
    t0 = 0.35
    c.add(t0, thump(200, 45, 0.6, 0.03, 0.2), 0.9)
    d = 1.25
    m = N(d)
    env = ramp([(0, 0), (0.02, 1), (0.9, 0.7), (d, 0)], m)
    chord = zeros(m)
    for fr in (hz("A2"), hz("E3"), hz("A3"), hz("C#4")):
        mix_into(chord, osc(fr * 0.996, m, "saw"), 0, 0.25)
        mix_into(chord, osc(fr * 1.005, m, "saw"), 0, 0.25)
    chord = svf(chord, ramp([(0, 300), (0.08, 3500), (1.2, 900)], m, log=True), 1.2)
    c.add(t0, emul(chord, env), 0.55)
    c.add(t0, hiss(d, seed_of("beam"), 1500, 1.2, "bp", env), 0.3)
    shimmer = eadd(osc(emul(repeat(880.0, m), lfo(6.0, m, 0.01, 1.0)), m), gain(osc(1320.0, m), 0.5))
    c.add(t0, emul(shimmer, env), 0.15)
    return mono_verb(lp1(saturate(c.x, 1.4), 7000), 0.2)


def sfx_super_freeze():
    c = Canvas(1.2)
    c.add(0, thump(160, 50, 0.4, 0.03, 0.12), 0.8)
    c.add(0, hiss(0.08, seed_of("sf"), 5000, 0.7, "hp", decay(N(0.08), 0.015)), 0.4)
    c.add(0, glitter(1.2, 40, 2000, 9000, seed_of("sf", 2), 0.08, 0.45, 0.02, 0.9, 1.6))
    for k, nm in enumerate(("E6", "G#6", "B6", "E7")):
        c.add(0.03 + 0.035 * k, chime(hz(nm), 1.0, 0.8), 0.25)
    n = N(1.2)
    c.add(0, hiss(1.2, seed_of("sf", 3), [(0, 9000), (1.2, 3000)], 0.7, "bp", decay(n, 0.4, 0.01)), 0.3)
    c.add(0, hiss(0.6, seed_of("sf", 4), [(0, 4000), (0.6, 600)], 1.0, "bp", decay(N(0.6), 0.2, 0.005)), 0.35)
    return mono_verb(c.x, 0.4)


def impact(seed, size=1.0):
    c = Canvas(0.6)
    c.add(0, thump(130, 40, 0.45, 0.03, 0.15), 1.0)
    c.add(0, hiss(0.5, seed, [(0, 3000), (0.4, 300)], 0.7, "lp", decay(N(0.5), 0.1, 0.002)), 0.8 * size)
    return saturate(c.x, 1.6)


def sfx_super_meteor():
    c = Canvas(1.8)
    for k, (t, f0) in enumerate(((0.0, 2600), (0.35, 2300), (0.65, 2450))):
        d = 0.6
        n = N(d)
        f = emul(ramp([(0, f0), (d, f0 * 0.27)], n, log=True), lfo(9.0, n, 0.01, 1.0))
        w = emul(osc(f, n), ramp([(0, 0), (0.4, 1), (d, 0.6)], n))
        c.add(t, eadd(w, gain(hiss(d, seed_of("mw", k), [(0, f0), (d, f0 * 0.3)], 4.0, "bp", ramp([(0, 0), (d, 1)], n)), 0.3)), 0.3)
        c.add(t + d, impact(seed_of("mi", k), 1.0 - 0.1 * k), 0.9)
    n = N(1.2)
    c.add(0.6, hiss(1.2, seed_of("rumble"), 180, 0.7, "lp", decay(n, 0.4, 0.05)), 0.6)
    return mono_verb(c.x, 0.2)


def sfx_boss_roar():
    d = 1.5
    n = N(d)
    jit = lp1(lp1(noise(n, seed_of("roar")), 12), 12)
    jit = gain(jit, 0.12 / max(1e-6, peak_of(jit)))
    f = ramp([(0, 62), (0.25, 92), (0.9, 84), (d, 55)], n, log=True)
    f = emul(emul(f, lfo(5.5, n, 0.05, 1.0)), map(add, repeat(1.0, n), jit))
    src = eadd(osc(f, n, "saw"), gain(osc(gain(f, 1.005), n, "square"), 0.5))
    F1 = ramp([(0, 350), (0.3, 700), (1.0, 600), (d, 380)], n, log=True)
    F2 = ramp([(0, 800), (0.3, 1150), (1.0, 1000), (d, 700)], n, log=True)
    x = gain(svf(src, F1, 6.0, "bp"), 1.0)
    x = eadd(x, gain(svf(src, F2, 7.0, "bp"), 0.6))
    x = eadd(x, gain(svf(src, 2400.0, 8.0, "bp"), 0.15))
    x = eadd(x, gain(lp1(lp1(src, 300), 300), 0.5))
    x = emul(x, lfo(13.0, n, 0.17, 0.83))                       # jelly wobble
    x = emul(x, ramp([(0, 0), (0.12, 1), (1.1, 0.85), (d, 0)], n))
    c = Canvas(d)
    c.add(0, saturate(gain(x, 1.0 / max(1e-6, peak_of(x))), 2.0), 1.0)
    c.add(0, droplets(d, 12, 250, 700, seed_of("roar", 2), 0.1, 1.3, 0.25))
    c.add(0, thump(110, 45, 0.5, 0.05, 0.2, 0.01), 0.4)
    return mono_verb(lp1(c.x, 5000), 0.15)


def sfx_boss_warning():
    c = Canvas(0.6)
    for t in (0.0, 0.3):
        d = 0.26
        n = N(d)
        f = emul(ramp([(0, 620), (0.2, 940), (d, 960)], n, log=True), lfo(11.0, n, 0.008, 1.0))
        x = eadd(svf(osc(f, n, "saw"), 3500.0, 0.8), gain(osc(gain(f, 0.5), n), 0.6))
        c.add(t, emul(x, ramp([(0, 0), (0.015, 1), (0.21, 0.9), (d, 0)], n)), 1.0)
    return c.x


def sfx_boss_hit():
    c = Canvas(0.2)
    c.add(0, thump(130, 48, 0.2, 0.02, 0.06), 1.0)
    m = N(0.15)
    sq = hiss(0.15, seed_of("bh"), [(0, 900), (0.15, 280)], 3.5, "bp", decay(m, 0.04, 0.002))
    c.add(0, emul(sq, lfo(30.0, m, 0.3, 0.7)), 0.7)
    return lp1(saturate(c.x, 1.6), 7000)


def sfx_boss_defeat():
    c = Canvas(2.5)
    c.add(0, thump(150, 35, 0.9, 0.05, 0.3, 0.002), 1.0)
    c.add(0, hiss(0.7, seed_of("bd", 1), [(0, 2400), (0.6, 300)], 0.8, "bp", decay(N(0.7), 0.18, 0.003)), 0.8)
    n = N(0.9)
    f = emul(ramp([(0, 90), (0.9, 62)], n, log=True), map(add, repeat(1.0, n), emul(lfo(7.0, n, 0.3), decay(n, 0.3))))
    c.add(0, emul(osc(f, n), decay(n, 0.3, 0.01)), 0.6)
    c.add(0.12, sfx_pop_big(), 0.6)
    c.add(0, droplets(1.4, 20, 600, 2200, seed_of("bd", 2), 0.1, 1.2, 0.3))
    for k, nm in enumerate(("C6", "E6", "G6", "C7", "E7", "G7", "C8")):
        c.add(0.6 + k * 0.09, chime(hz(nm), 0.9, 0.7), 0.3)
    c.add(0.7, glitter(1.8, 40, 3500, 9500, seed_of("bd", 3), 0.06, 0.3, 0.0, 1.4, 1.3))
    for nm in ("C5", "E5", "G5", "C6"):
        c.add(1.1, bell(hz(nm), 1.3, 2.0, 0.7, tau=0.4), 0.12)
    return mono_verb(lp1(saturate(c.x, 1.3), 11000), 0.35)


def sfx_portal_open():
    c = Canvas(0.7)
    d = 0.7
    n = N(d)
    env = ramp([(0, 0), (0.5, 1), (d, 0)], n)
    for k, f0 in enumerate((330.0, 415.0, 494.0, 622.0)):
        f = emul(ramp([(0, f0), (d, f0 * 1.5)], n, log=True), lfo(4.0 + k * 1.3, n, 0.012, 1.0, k))
        c.add(0, emul(osc(f, n), env), 0.15)
    fc = emul(ramp([(0, 600), (d, 4800)], n, log=True), lfo(9.0, n, 0.3, 1.0))
    c.add(0, emul(svf(noise(n, seed_of("portal")), fc, 5.0, "bp"), env), 0.5)
    c.add(0, hiss(0.65, seed_of("portal", 2), [(0, 300), (0.65, 5000)], 1.0, "bp", ramp([(0, 0), (0.55, 1), (0.65, 0)], N(0.65))), 0.3)
    c.add(0.55, chime(hz("E7"), 0.15, 0.6), 0.2)
    return mono_verb(c.x, 0.4)


def sfx_level_start():
    c = Canvas(0.9)
    c.add(0, hiss(0.45, seed_of("ls"), [(0, 400), (0.4, 4500)], 1.2, "bp", ramp([(0, 0), (0.35, 1), (0.45, 0)], N(0.45))), 0.5)
    t = 0.36
    for nm in ("C6", "G6", "C7"):
        c.add(t, bell(hz(nm), 0.5, 2.0, 1.0), 0.28)
    for nm in ("C5", "E5", "G5"):
        c.add(t, brass(hz(nm), 0.22, 0.12), 0.22)
    c.add(t, glitter(0.5, 12, 3500, 9000, seed_of("ls", 2), 0.04, 0.25, 0.0, 0.35))
    return mono_verb(c.x, 0.25)


def sfx_win_fanfare():
    c = Canvas(2.5)
    mel = ((0.00, "G5", 0.12), (0.13, "C6", 0.12), (0.26, "E6", 0.12), (0.39, "G6", 0.27), (0.69, "E6", 0.13), (0.84, "G6", 1.3))
    for t, nm, d in mel:
        f = hz(nm)
        c.add(t, brass(f, d, 0.15, 1.1), 0.32)
        c.add(t, chime(f * 2, min(1.2, d + 0.5), 0.6), 0.12)
    t = 0.84
    for nm in ("C5", "E5", "G5"):
        c.add(t, brass(hz(nm), 1.25, 0.3), 0.2)
    c.add(t, brass(hz("C3"), 1.25, 0.3, 0.6), 0.3)
    for k, nm in enumerate(("C7", "E7", "G7")):
        c.add(t + 0.05 * k, bell(hz(nm), 1.4, 2.0, 0.9, tau=0.35), 0.12)
    c.add(t, thump(150, 50, 0.4, 0.03, 0.12), 0.45)
    c.add(t, hiss(1.4, seed_of("win"), 7000, 0.6, "bp", decay(N(1.4), 0.35, 0.002)), 0.12)
    c.add(t, glitter(1.6, 30, 3500, 9000, seed_of("win", 2), 0.05, 0.25, 0.0, 1.3, 1.2))
    return mono_verb(c.x, 0.3)


def sfx_lose_sting():
    c = Canvas(1.6)
    notes = ((0.0, "G5", 0.26), (0.3, "F#5", 0.26), (0.6, "F5", 0.26), (0.9, "E5", 0.62))
    for k, (t, nm, d) in enumerate(notes):
        f0 = hz(nm)
        n = N(d + 0.15)
        f = ramp([(0, f0), (d * 0.6, f0), (d + 0.15, f0 * (0.94 if k == 3 else 0.99))], n, log=True)
        if k == 3:
            f = emul(f, map(add, repeat(1.0, n), emul(lfo(5.0, n, 0.015), ramp([(0, 0), (0.25, 1)], n))))
        src = eadd(osc(f, n, "saw"), gain(osc(f, n, "tri"), 0.8))
        wah = svf(src, ramp([(0, f0 * 0.8), (0.08, f0 * 3.2), (d, f0 * 1.4), (d + 0.15, f0)], n, log=True), 1.8)
        c.add(t, emul(wah, adsr(n, 0.03, 0.2, 0.8, 0.12, d)), 0.4)
    for nm in ("C4", "E4", "G4"):
        n = N(0.7)
        c.add(0.9, emul(eadd(osc(hz(nm), n), gain(osc(hz(nm), n, "tri"), 0.4)), adsr(n, 0.12, 0.3, 0.6, 0.25, 0.45)), 0.12)
    return mono_verb(lp1(c.x, 4000), 0.25)


def sfx_star(k):
    f = hz(("C6", "E6", "G6")[k])
    c = Canvas(0.5)
    c.add(0, bell(f, 0.5, 2.0, 1.0 + 0.2 * k, tau=0.13), 0.6)
    c.add(0, chime(f * 2, 0.4, 0.5), 0.2)
    c.add(0, glitter(0.5, 4 + 3 * k, 4000, 9000, seed_of("star", k), 0.03, 0.15, 0.02, 0.3))
    return mono_verb(c.x, 0.2)


def sfx_ui_tap():
    n = N(0.06)
    x = emul(osc(ramp([(0, 950), (0.05, 620)], n, log=True), n), decay(n, 0.012, 0.0015))
    return lp1(x, 5000)


def sfx_ui_back():
    n = N(0.06)
    x = emul(osc(ramp([(0, 640), (0.05, 420)], n, log=True), n), decay(n, 0.013, 0.002))
    return lp1(x, 3500)


def sfx_ui_tab():
    c = Canvas(0.09)
    c.add(0, bloop(650, 1350, 0.06, 0.7), 0.8)
    c.add(0.05, ping(1800, 0.035, 0.008, 0.001), 0.25)
    return lp1(c.x, 6000)


def sfx_ui_open():
    d = 0.25
    n = N(d)
    env = window(n, 1.2)
    x = hiss(d, seed_of("uio"), [(0, 450), (0.22, 2600)], 1.3, "bp", env)
    return eadd(x, gain(emul(osc(ramp([(0, 300), (d, 620)], n, log=True), n), env), 0.25))


def sfx_ui_close():
    d = 0.22
    n = N(d)
    env = window(n, 1.2)
    x = hiss(d, seed_of("uic"), [(0, 2400), (0.2, 420)], 1.3, "bp", env)
    return eadd(x, gain(emul(osc(ramp([(0, 600), (d, 290)], n, log=True), n), env), 0.25))


def sfx_ui_error():
    c = Canvas(0.25)
    for t, f0 in ((0.0, 233.1), (0.12, 196.0)):
        n = N(0.11)
        f = emul(repeat(f0, n), lfo(16.0, n, 0.01, 1.0))
        x = lp1(lp1(eadd(osc(f, n, "square"), gain(osc(f, n), 0.8)), 1400), 2000)
        c.add(t, emul(x, adsr(n, 0.008, 0.06, 0.7, 0.03, 0.08)), 0.6)
    return c.x


def sfx_upgrade():
    c = Canvas(0.7)
    for k, nm in enumerate(("C6", "E6", "G6", "C7")):
        c.add(k * 0.07, bell(hz(nm), 0.5, 2.0, 1.0), 0.35)
    n = N(0.4)
    c.add(0, emul(osc(ramp([(0, 400), (0.4, 1600)], n, log=True), n), ramp([(0, 0), (0.1, 0.5), (0.4, 0)], n)), 0.3)
    c.add(0.2, glitter(0.5, 18, 3500, 9000, seed_of("upg"), 0.04, 0.3, 0.0, 0.4))
    return mono_verb(c.x, 0.25)


def sfx_purchase():
    c = Canvas(0.6)
    c.add(0, hiss(0.01, seed_of("buy"), 2500, 2.0, "bp", decay(N(0.01), 0.003)), 0.6)
    m = N(0.03)
    c.add(0, emul(fm(2800.0, 1.41, 1.5, m), decay(m, 0.008)), 0.35)
    t = 0.07
    n = N(0.5)
    trem = lfo(16.0, n, 0.25, 0.75)
    for nm, g in (("E6", 0.35), ("B6", 0.3)):
        c.add(t, emul(fit(chime(hz(nm), 0.5, 0.8), n), trem), g)
    c.add(t, bell(hz("E7"), 0.45, 2.0, 1.0), 0.2)
    c.add(0.1, glitter(0.5, 14, 3500, 7500, seed_of("buy", 2), 0.03, 0.25, 0.0, 0.35))
    return mono_verb(c.x, 0.2)


def sfx_chest_open():
    c = Canvas(1.2)
    rnd = random.Random(seed_of("chest"))
    imp = zeros(N(0.5))                                   # stick-slip creak: irregular impulse train
    t = 0.0
    while t < 0.48:
        i = int(t * FS)
        imp[i] += 1.0
        t += 1.0 / (90.0 + 50.0 * (t / 0.48) + rnd.uniform(-8, 8))
    creak = eadd(svf(imp, 520.0, 4.0, "bp"), gain(svf(imp, 1150.0, 5.0, "bp"), 0.6))
    creak = emul(creak, ramp([(0, 0), (0.06, 1), (0.4, 0.8), (0.5, 0)], len(imp)))
    c.add(0, gain(creak, 1.0 / max(1e-6, peak_of(creak))), 0.5)
    c.add(0.5, thump(180, 80, 0.12, 0.02, 0.04), 0.6)
    c.add(0.5, hiss(0.03, seed_of("chest", 2), 700, 3.0, "bp", decay(N(0.03), 0.008)), 0.5)
    t = 0.55
    c.add(t, hiss(0.5, seed_of("chest", 3), [(0, 1000), (0.5, 7000)], 1.0, "bp", ramp([(0, 0), (0.1, 1), (0.5, 0)], N(0.5))), 0.25)
    for k, nm in enumerate(("G6", "B6", "D7", "G7")):
        c.add(t + 0.04 * k, bell(hz(nm), 0.6, 2.0, 1.0), 0.25)
    c.add(t, glitter(0.65, 30, 3500, 9500, seed_of("chest", 4), 0.04, 0.3, 0.0, 0.5, 1.2))
    return mono_verb(c.x, 0.25)


def sfx_unlock():
    c = Canvas(0.6)
    for k, t in enumerate((0.0, 0.055)):
        c.add(t, hiss(0.008, seed_of("unl", k), 3200, 3.0, "bp", decay(N(0.008), 0.002)), 0.6)
        m = N(0.03)
        c.add(t, emul(fm(2400.0 + 400 * k, 1.41, 1.2, m), decay(m, 0.006)), 0.3)
    c.add(0.11, chime(hz("E6"), 0.45, 0.8), 0.4)
    c.add(0.14, chime(hz("B6"), 0.42, 0.8), 0.35)
    return mono_verb(c.x, 0.2)


def sfx_reward_claim():
    c = Canvas(0.8)
    for k, nm in enumerate(("C6", "E6", "G6", "C7", "E7")):
        c.add(k * 0.05, bell(hz(nm), 0.45, 2.0, 1.0), 0.3)
    for nm in ("C6", "E6", "G6"):
        c.add(0.3, bell(hz(nm), 0.5, 2.0, 0.6, tau=0.15), 0.15)
    c.add(0.05, glitter(0.75, 28, 3500, 9000, seed_of("rew"), 0.04, 0.3, 0.0, 0.6, 1.2))
    for k in range(4):
        c.add(0.08 + k * 0.07, coin_blip(hz(("E6", "G6", "A6", "C7")[k])), 0.25)
    return mono_verb(c.x, 0.25)


def sfx_countup():
    n = N(0.04)
    x = emul(osc(1900.0, n), decay(n, 0.006, 0.0008))
    return lp1(eadd(x, gain(hiss(0.004, seed_of("cnt"), 4000, 1.0, "bp", decay(N(0.004), 0.001)), 0.2)), 8000)


def boing(f, dur=0.35, big=1.0):
    n = N(dur)
    k = exp(-1.0 / (0.02 * FS))
    drop = map(add, repeat(1.0, n), map(mul, repeat(0.6, n), accumulate(repeat(k, n), mul, initial=1.0)))
    wob = map(add, repeat(1.0, n), emul(lfo(13.0, n, 0.08 * big), decay(n, 0.12)))
    fr = array("d", map(mul, map(mul, repeat(f, n), drop), wob))
    x = eadd(osc(fr, n), gain(osc(fr, n, "tri"), 0.3))
    x = emul(x, decay(n, 0.1 * big, 0.002))
    return eadd(x, gain(thump(f * 0.6, f * 0.35, min(dur, 0.12), 0.02, 0.03), 0.5))


def sfx_splash_logo():
    c = Canvas(1.6)
    for k, (t, nm) in enumerate(((0.0, "C4"), (0.16, "E4"), (0.32, "G4"), (0.48, "A4"), (0.64, "C5"))):
        c.add(t, boing(hz(nm)), 0.5)
    c.add(0.86, boing(hz("E5"), 0.6, 1.6), 0.7)
    c.add(0.9, chime(hz("E7"), 0.5, 0.6), 0.2)
    c.add(0.9, glitter(0.7, 18, 3500, 9000, seed_of("logo"), 0.04, 0.25, 0.0, 0.55, 1.2))
    return mono_verb(c.x, 0.18)


SFX = {   # name: (renderer, peak dBFS)
    "shot_blaster": (sfx_shot_blaster, -9), "shot_spread": (sfx_shot_spread, -9), "laser_loop": (sfx_laser_loop, -6),
    "shot_gatling": (sfx_shot_gatling, -10), "shot_tesla": (sfx_shot_tesla, -6), "shot_plasma": (sfx_shot_plasma, -6),
    "shot_frost": (sfx_shot_frost, -8),
    "shot_ricochet": (sfx_shot_ricochet, -6), "shot_rocket": (sfx_shot_rocket, -4), "hit_soft": (sfx_hit_soft, -10),
    "hit_shell": (sfx_hit_shell, -7), "hit_metal": (sfx_hit_metal, -7), "split": (sfx_split, -4),
    "pop_small": (sfx_pop_small, -4), "pop_big": (sfx_pop_big, -3), "coin": (sfx_coin, -5),
    "coin_burst": (sfx_coin_burst, -3), "gem": (sfx_gem, -3), "powerup": (sfx_powerup, -3),
    "shield_up": (sfx_shield_up, -3), "shield_break": (sfx_shield_break, -3), "freeze": (sfx_freeze, -3),
    "bomb": (sfx_bomb, -3), "magnet": (sfx_magnet, -4), "fever_start": (sfx_fever_start, -3),
    "combo": (sfx_combo, -5), "dash": (sfx_dash, -4), "rover_hit": (sfx_rover_hit, -3),
    "heart_lost": (sfx_heart_lost, -4), "super_ready": (sfx_super_ready, -3), "super_beam": (sfx_super_beam, -3),
    "super_freeze": (sfx_super_freeze, -3), "super_meteor": (sfx_super_meteor, -3), "boss_roar": (sfx_boss_roar, -3),
    "boss_warning": (sfx_boss_warning, -3), "boss_hit": (sfx_boss_hit, -4), "boss_defeat": (sfx_boss_defeat, -3),
    "portal_open": (sfx_portal_open, -3), "level_start": (sfx_level_start, -3), "win_fanfare": (sfx_win_fanfare, -3),
    "lose_sting": (sfx_lose_sting, -4), "star_1": (lambda: sfx_star(0), -3), "star_2": (lambda: sfx_star(1), -3),
    "star_3": (lambda: sfx_star(2), -3), "ui_tap": (sfx_ui_tap, -8), "ui_back": (sfx_ui_back, -10),
    "ui_tab": (sfx_ui_tab, -8), "ui_open": (sfx_ui_open, -7), "ui_close": (sfx_ui_close, -7),
    "ui_error": (sfx_ui_error, -9), "upgrade": (sfx_upgrade, -3), "purchase": (sfx_purchase, -3),
    "chest_open": (sfx_chest_open, -3), "unlock": (sfx_unlock, -3), "reward_claim": (sfx_reward_claim, -3),
    "countup": (sfx_countup, -11), "splash_logo": (sfx_splash_logo, -3),
}
SFX_LEN = {   # exact target lengths (sec); renders are cut/padded to these
    "shot_blaster": 0.07, "shot_spread": 0.08, "laser_loop": 1.0, "shot_ricochet": 0.12, "shot_rocket": 0.25,
    "shot_gatling": 0.05, "shot_tesla": 0.22, "shot_plasma": 0.3, "shot_frost": 0.16,
    "hit_soft": 0.05, "hit_shell": 0.07, "hit_metal": 0.09, "split": 0.26, "pop_small": 0.2, "pop_big": 0.45,
    "coin": 0.12, "coin_burst": 0.6, "gem": 0.4, "powerup": 0.6, "shield_up": 0.5, "shield_break": 0.4,
    "freeze": 0.7, "bomb": 0.9, "magnet": 0.5, "fever_start": 1.2, "combo": 0.15, "dash": 0.25, "rover_hit": 0.45,
    "heart_lost": 0.5, "super_ready": 0.6, "super_beam": 1.6, "super_freeze": 1.2, "super_meteor": 1.8,
    "boss_roar": 1.5, "boss_warning": 0.6, "boss_hit": 0.2, "boss_defeat": 2.5, "portal_open": 0.7,
    "level_start": 0.9, "win_fanfare": 2.5, "lose_sting": 1.6, "star_1": 0.5, "star_2": 0.5, "star_3": 0.5,
    "ui_tap": 0.06, "ui_back": 0.06, "ui_tab": 0.09, "ui_open": 0.25, "ui_close": 0.22, "ui_error": 0.25,
    "upgrade": 0.7, "purchase": 0.6, "chest_open": 1.2, "unlock": 0.6, "reward_claim": 0.8, "countup": 0.04,
    "splash_logo": 1.6,
}


def render_sfx(name):
    set_fs(SFX_FS)
    fn, pk = SFX[name]
    x = fit(fn(), N(SFX_LEN[name]))
    if name == "laser_loop":                    # periodic by construction: no fades, no filtering
        m = sum(x) / len(x)
        x = array("d", map(sub, x, repeat(m, len(x))))
        return normalize(x, pk)
    x = hp1(x, 25.0)                            # remove DC / sub rumble
    fade(x, 0.0015 if SFX_LEN[name] > 0.1 else 0.0008, min(0.04, SFX_LEN[name] * 0.12))
    return normalize(x, pk)


# ================================================================ music: instruments (cached per process)
SQ2 = math.sqrt(2.0)


@lru_cache(maxsize=None)
def m_marimba(m, bright=1.0):
    f = mtof(m)
    tau = 0.3 * (523.0 / f) ** 0.35
    n = N(min(1.6, tau * 5.0))
    x = zeros(n)
    for r, a, t in ((1.0, 1.0, tau), (3.93, 0.2 * bright, tau * 0.2), (9.86, 0.04 * bright, tau * 0.07)):
        if f * r < 0.42 * FS:
            mix_into(x, emul(osc(f * r, n), decay(n, t, 0.0015)), 0, a)
    k = N(0.004)
    mix_into(x, lp1(emul(noise(k, m), decay(k, 0.001)), 3000), 0, 0.15)
    return x


@lru_cache(maxsize=None)
def m_kalimba(m):
    f = mtof(m)
    tau = 0.45 * (523.0 / f) ** 0.3
    n = N(min(2.0, tau * 5.0))
    x = zeros(n)
    for r, a, t in ((1.0, 1.0, tau), (3.0, 0.05, tau * 0.2), (6.27, 0.12, 0.03)):
        if f * r < 0.42 * FS:
            mix_into(x, emul(osc(f * r, n), decay(n, t, 0.002)), 0, a)
    return x


@lru_cache(maxsize=None)
def m_bell(m, dur=1.2):
    return bell(mtof(m), dur, 3.5, 1.4, tau=dur / 3.5, body=0.6)


@lru_cache(maxsize=None)
def m_lead(m, dur, patch):
    f = mtof(m)
    rel = 0.09
    n = N(dur + rel)
    vib = emul(lfo(5.5, n, 0.006), ramp([(0, 0), (0.16, 0), (0.45, 1)], n))
    fr = array("d", map(mul, repeat(f, n), map(add, repeat(1.0, n), vib)))
    if patch == "chip":
        src = eadd(osc(fr, n, "pulse"), gain(osc(fr, n, "tri"), 0.5))
        fc = ramp([(0, min(f * 9, 9000)), (0.08, min(f * 5, 7000))], n, log=True)
        env = adsr(n, 0.004, 0.12, 0.65, rel, dur)
    elif patch == "saw":
        src = eadd(eadd(osc(gain(fr, 0.996), n, "saw"), osc(gain(fr, 1.004), n, "saw")), gain(osc(gain(fr, 0.5), n), 0.6))
        fc = ramp([(0, f * 2.0), (0.025, min(f * 7, 8000)), (0.25, min(f * 4, 6000))], n, log=True)
        env = adsr(n, 0.008, 0.2, 0.7, rel, dur)
    else:   # "square": hollow, a little nasal (boss)
        src = eadd(osc(fr, n, "square"), gain(osc(gain(fr, 1.003), n, "saw"), 0.4))
        fc = ramp([(0, min(f * 6, 8000)), (0.1, min(f * 3.5, 6000))], n, log=True)
        env = adsr(n, 0.006, 0.15, 0.7, rel, dur)
    return emul(svf(src, fc, 0.8), env)


@lru_cache(maxsize=None)
def m_pluck(m, dur, patch):
    """Short arpeggio voices: chip (pulse), funk (resonant saw), ost (boss staccato)."""
    f = mtof(m)
    n = N(dur + 0.06)
    if patch == "chip":
        src = eadd(osc(f, n, "pulse"), gain(osc(f, n), 0.4))
        fc = ramp([(0, min(f * 7, 8000)), (0.06, f * 2.5)], n, log=True)
        q, tau = 0.8, 0.07
    elif patch == "funk":
        src = osc(f, n, "saw")
        fc = ramp([(0, min(f * 12, 9000)), (0.07, f * 1.6)], n, log=True)
        q, tau = 2.6, 0.08
    else:
        src = eadd(osc(f, n, "square"), gain(osc(f, n, "saw"), 0.5))
        fc = ramp([(0, min(f * 6, 7000)), (0.05, f * 2.0)], n, log=True)
        q, tau = 1.4, 0.06
    env = emul(decay(n, tau, 0.002), adsr(n, 0.001, 1.0, 1.0, 0.04, dur))
    return emul(svf(src, fc, q), env)


@lru_cache(maxsize=None)
def m_bass(m, dur, patch, rate=0.0):
    f = mtof(m)
    rel = 0.05
    n = N(dur + rel)
    if patch == "round":
        src = eadd(osc(f, n), gain(osc(f, n, "saw"), 0.45))
        fc = ramp([(0, f * 8), (0.1, f * 3)], n, log=True)
        q, env = 0.9, adsr(n, 0.004, 0.3, 0.7, rel, dur)
    elif patch == "pick":
        src = eadd(osc(f, n, "saw"), gain(osc(f, n), 0.8))
        fc = ramp([(0, f * 14), (0.09, f * 3.5)], n, log=True)
        q, env = 1.1, adsr(n, 0.002, 0.18, 0.6, rel, dur)
    elif patch == "funk":
        src = eadd(osc(f, n, "saw"), gain(osc(f, n, "square"), 0.4))
        fc = ramp([(0, f * 16), (0.07, f * 2.2)], n, log=True)
        q, env = 1.8, adsr(n, 0.002, 0.15, 0.55, rel, dur)
        src = eadd(src, gain(osc(f, n), 0.9))
    elif patch == "wobble":
        src = eadd(osc(f, n, "saw"), gain(osc(f * 1.007, n, "square"), 0.6))
        fc = array("d", map(add, repeat(170.0, n), map(mul, map(sub, repeat(1.0, n), map(cos, phases(rate, n))), repeat(800.0, n))))
        q, env = 3.2, adsr(n, 0.004, 0.2, 0.85, rel, dur)
        x = svf(src, fc, q)
        x = eadd(gain(x, 0.8), gain(osc(f, n), 0.7))
        return emul(saturate(x, 1.6), env)
    else:   # "pump": saw sub bass for the fever loop
        src = eadd(osc(f, n, "saw"), gain(osc(f, n), 1.0))
        fc = ramp([(0, f * 6), (0.12, f * 3)], n, log=True)
        q, env = 1.0, adsr(n, 0.003, 0.2, 0.7, rel, dur)
    return emul(svf(src, fc, q), env)


@lru_cache(maxsize=None)
def m_pad(notes, dur, bright=1.0, att=0.3, rel=0.7, voices=2):
    """Detuned saw pad, voices spread left/right (stereo by construction). Returns (L, R)."""
    n = N(dur + rel)
    L, R = zeros(n), zeros(n)
    rnd = random.Random(seed_of("pad", notes))
    dets = ((-11, 4), (-4, 11)) if voices == 2 else ((-18, -6, 9), (-9, 6, 18))
    for m in notes:
        f = mtof(m)
        for side, cents in ((L, dets[0]), (R, dets[1])):
            for c in cents:
                mix_into(side, osc(f * 2 ** (c / 1200.0), n, "saw", rnd.uniform(0, TWO_PI)), 0, 1.0)
    env = adsr(n, att, 0.6, 0.85, rel, dur)
    k = 1.0 / (len(notes) * len(dets[0]))
    fc = 1500.0 * bright
    return tuple(gain(emul(svf(ch, fc, 0.6), env), k) for ch in (L, R))


@lru_cache(maxsize=None)
def m_brass(notes, dur):
    x = zeros(N(dur + 0.15))
    for m in notes:
        mix_into(x, brass(mtof(m), dur, 0.12, 0.9, 0.015), 0, 1.0 / len(notes))
    return x


# ---------------------------------------------------------------- drums (cached)
@lru_cache(maxsize=None)
def d_kick(kind):
    if kind == "soft":
        x = thump(125, 52, 0.35, 0.022, 0.11, 0.0015)
        return saturate(x, 1.2)
    if kind == "big":
        x = thump(175, 45, 0.5, 0.04, 0.17, 0.001)
        x = eadd(x, gain(hiss(0.008, 11, 3000, 1.0, "bp", decay(N(0.008), 0.002)), 0.35))
        return saturate(x, 2.0)
    x = thump(160, 50, 0.42, 0.03, 0.13, 0.001)
    x = eadd(x, gain(hiss(0.006, 12, 3500, 1.0, "bp", decay(N(0.006), 0.0015)), 0.3))
    return saturate(x, 1.6)


@lru_cache(maxsize=None)
def d_snare(kind="pop"):
    n = N(0.25)
    tone_ = eadd(emul(osc(190.0, n), decay(n, 0.05, 0.001)), gain(emul(osc(330.0, n), decay(n, 0.03, 0.001)), 0.5))
    nz = eadd(hiss(0.25, 21, 4200, 0.7, "bp", decay(n, 0.11 if kind == "big" else 0.08, 0.001)),
              gain(hiss(0.25, 22, 7000, 0.7, "hp", decay(n, 0.05, 0.001)), 0.5))
    return saturate(eadd(gain(tone_, 0.7), nz), 1.3)


@lru_cache(maxsize=None)
def d_clap():
    c = Canvas(0.3)
    for k, t in enumerate((0.0, 0.009, 0.018, 0.027)):
        d = 0.2 if k == 3 else 0.012
        c.add(t, hiss(d, 30 + k, 1200, 1.4, "bp", decay(N(d), 0.1 if k == 3 else 0.004, 0.0005)), 1.0 if k == 3 else 0.8)
    return eadd(c.x, gain(hiss(0.3, 35, 2400, 1.0, "bp", decay(N(0.3), 0.06)), 0.4))


@lru_cache(maxsize=None)
def d_hat(open_=False):
    d = 0.35 if open_ else 0.06
    n = N(d)
    env = decay(n, 0.12 if open_ else 0.018, 0.0005)
    x = eadd(hiss(d, 41 + open_, 7500, 0.7, "hp"), gain(hiss(d, 43 + open_, 10500, 1.2, "bp"), 0.7))
    return emul(x, env)


@lru_cache(maxsize=None)
def d_shaker():
    d = 0.08
    n = N(d)
    return hiss(d, 51, 6500, 1.0, "bp", emul(ramp([(0, 0), (0.012, 1), (d, 0)], n), decay(n, 0.03)))


@lru_cache(maxsize=None)
def d_crash():
    d = 2.0
    n = N(d)
    x = eadd(hiss(d, 61, 5000, 0.7, "hp"), gain(hiss(d, 62, 8000, 1.5, "bp"), 0.6))
    return emul(x, decay(n, 0.55, 0.002))


@lru_cache(maxsize=None)
def d_tom(m):
    f = mtof(m)
    return eadd(thump(f * 1.7, f, 0.4, 0.03, 0.13), gain(hiss(0.05, 70 + m, f * 4, 1.0, "bp", decay(N(0.05), 0.012)), 0.3))


@lru_cache(maxsize=None)
def d_riser(dur):
    n = N(dur)
    env = ramp([(0, 0), (dur * 0.85, 1), (dur, 0.2)], n)
    return emul(svf(noise(n, 81), ramp([(0, 400), (dur, 7000)], n, log=True), 1.3, "bp"), env)


# ---------------------------------------------------------------- sequencer
VEL = {"x": 1.0, "o": 0.7, "-": 0.4}


class Track:
    """Tempo grid + named stereo buses on an extended timeline (loop length + tail)."""

    def __init__(self, bpm, bars, tail=4.0):
        self.bpm, self.bars = bpm, bars
        self.s16 = 15.0 / bpm
        self.n = int(round(bars * 16 * self.s16 * FS))
        self.ext = self.n + N(tail)
        self.buses = {}
        self.kicks = []

    def pos(self, bar, step=0.0):
        return int(round((bar * 16 + step) * self.s16 * FS))

    def put(self, bus, bar, step, x, g=1.0, pan=0.0):
        if bus not in self.buses:
            self.buses[bus] = (zeros(self.ext), zeros(self.ext))
        L, R = self.buses[bus]
        i0 = self.pos(bar, step)
        if isinstance(x, tuple):
            mix_into(L, x[0], i0, g * min(1.0, 1.0 - pan))
            mix_into(R, x[1], i0, g * min(1.0, 1.0 + pan))
        else:
            a = (pan + 1.0) * math.pi / 4.0
            mix_into(L, x, i0, g * cos(a) * SQ2)
            mix_into(R, x, i0, g * sin(a) * SQ2)

    def drums(self, bus, bar, pattern, hit, g, pan=0.0, swing=0.0, kick=False):
        for s, chr_ in enumerate(pattern):
            v = VEL.get(chr_, 0.0)
            if v:
                st = s + (swing if s % 2 else 0.0)
                self.put(bus, bar, st, hit, g * v, pan)
                if kick:
                    self.kicks.append(self.pos(bar, st))

    def play(self, bus, bar0, text, inst, g, pan=0.0, legato=0.92, transpose=0, swing=0.0):
        """Melody string: 'A5/2 C6/2 r/2 ...' (pitch/length in 16ths)."""
        step = 0.0
        for tok in text.split():
            nm, ln = tok.split("/")
            ln = float(ln)
            if nm != "r":
                st = step + (swing if int(step) % 2 else 0.0)
                self.put(bus, bar0, st, inst(midi(nm) + transpose, round(ln * self.s16 * legato, 4)), g, pan)
            step += ln
        return step


def ch(bass, pad, arp=None, bass2=None):
    """Chord: (bass midi, pad notes, arpeggio notes, optional 2nd-half bass)."""
    toms = lambda s: tuple(midi(x) for x in s.split())
    return midi(bass), toms(pad), toms(arp or pad), (midi(bass2) if bass2 else None)


def pump_curve(tr, depth, rel=0.12, att=0.004):
    """Periodic side-chain gain from the kick grid (kicks repeat into the tail so the fold stays seamless)."""
    g = array("d", [1.0]) * tr.ext
    na = N(att)
    m = N(rel * 5.0)
    shape = array("d", [1.0 - depth * (i / na) for i in range(na)] +
                  [1.0 - depth * exp(-i / (rel * FS)) for i in range(m)])
    for k in sorted(set(tr.kicks)):
        for kk in (k, k + tr.n):
            i0 = kk - na
            seg = shape
            if i0 < 0:
                seg, i0 = shape[-i0:], 0
            j = min(tr.ext, i0 + len(seg))
            if j > i0:
                g[i0:j] = array("d", map(min, g[i0:j], seg[:j - i0]))
    return g


# ---------------------------------------------------------------- mixdown + master
def limit(L, R, ceil, blk=64, release=0.15):
    """Look-ahead block limiter on a circular (looping) signal: gain never exceeds ceil/peak."""
    n = len(L)
    nb = (n + blk - 1) // blk
    need = []
    for b in range(nb):
        s, e = b * blk, min(n, b * blk + blk)
        p = max(max(L[s:e]), -min(L[s:e]), max(R[s:e]), -min(R[s:e]))
        need.append(min(1.0, ceil / p) if p > 1e-12 else 1.0)
    tgt = [min(need[b - 1], need[b], need[(b + 1) % nb]) for b in range(nb)]
    k = exp(-blk / (release * FS))
    gs = [1.0] * nb
    g = 1.0
    for _ in range(2):                    # second lap = circular steady state
        for b in range(nb):
            g = 1.0 - (1.0 - g) * k
            if tgt[b] < g:
                g = tgt[b]
            gs[b] = g
    if os.environ.get("BLOB_DEBUG"):
        print("   limiter: max gain reduction %.1f dB, %.1f%% of blocks limited" %
              (-20 * math.log10(min(gs)), 100.0 * sum(1 for v in gs if v < 0.999) / nb))
    curve = array("d")
    one = array("d", [1.0]) * blk
    for b in range(nb):
        g0, g1 = gs[b], gs[(b + 1) % nb]
        m = min(blk, n - b * blk)
        if g0 == 1.0 and g1 == 1.0:
            curve.extend(one[:m])
        else:
            d = (g1 - g0) / blk
            curve.extend(array("d", [g0 + d * j for j in range(m)]))
    out = []
    for ch_ in (L, R):
        y = emul(ch_, curve)
        out.append(array("d", map(max, map(min, y, repeat(ceil, n)), repeat(-ceil, n))))
    return out[0], out[1]


def mixdown(tr, cfg, room=0.82, damp=0.3, rms_db=-17.6, ceil_db=-1.3):
    """Sum buses with per-bus fx, shared reverb, fold the tail into the start, then loudness + limiter."""
    ext, n = tr.ext, tr.n
    L, R, send = zeros(ext), zeros(ext), zeros(ext)
    pumps = {}
    debug = os.environ.get("BLOB_DEBUG")
    for name in sorted(tr.buses):
        bl, br = tr.buses[name]
        c = cfg.get(name, {})
        g = c.get("g", 1.0)
        if c.get("chorus") or c.get("echo"):
            mono = array("d", map(mul, map(add, bl, br), repeat(0.5, ext)))
            if c.get("chorus"):
                cl, cr = chorus(mono, 0.6, 0.0025, 0.012)
                bl, br = eadd(bl, gain(cl, c["chorus"])), eadd(br, gain(cr, c["chorus"]))
            if c.get("echo"):
                el, er = pingpong(mono, c["echo"][0] * tr.s16, c["echo"][1], 4)
                bl, br = eadd(bl, el), eadd(br, er)
        if c.get("pump"):
            key = c["pump"]
            if key not in pumps:
                pumps[key] = pump_curve(tr, key[0], key[1])
            bl, br = emul(bl, pumps[key]), emul(br, pumps[key])
        if debug:
            print("   %-8s %-6s rms %6.1f dB" % (tr.bpm, name, 20 * math.log10(1e-9 + g * math.sqrt((rms_of(bl) ** 2 + rms_of(br) ** 2) / 2))))
        mix_into(L, bl, 0, g)
        mix_into(R, br, 0, g)
        if c.get("rev"):
            mix_into(send, bl, 0, 0.5 * g * c["rev"])
            mix_into(send, br, 0, 0.5 * g * c["rev"])
    wl, wr = reverb(send, room, damp, 0.015, 6500.0)
    mix_into(L, wl, 0, 1.0)
    mix_into(R, wr, 0, 1.0)
    out = []
    for ch_ in (L, R):
        ch_ = hp1(ch_, 24.0)
        y = ch_[:n]
        for s in range(n, ext, n):         # fold the tail: what rings past the loop end sounds at its start
            seg = ch_[s:min(ext, s + n)]
            y[:len(seg)] = array("d", map(add, y[:len(seg)], seg))
        out.append(y)
    L, R = out
    target, ceil = db(rms_db), db(ceil_db)
    lv = math.sqrt((rms_of(L) ** 2 + rms_of(R) ** 2) / 2.0)
    g = target / max(1e-9, lv)
    for _ in range(3):
        oL, oR = limit(gain(L, g), gain(R, g), ceil)
        got = math.sqrt((rms_of(oL) ** 2 + rms_of(oR) ** 2) / 2.0)
        if abs(20 * math.log10(got / target)) < 0.25:
            break
        g *= target / got
    return oL, oR


# ================================================================ music: compositions
def music_menu():
    """Relaxed bouncy synth-pop in F major, 100 BPM, 32 bars: kalimba arps, marimba lead, warm pads."""
    tr = Track(100, 32)
    A = [ch("F2", "F3 A3 C4 E4", "A4 C5 E5 F5"), ch("A2", "E3 G3 A3 C4", "A4 C5 E5 G5"),
         ch("Bb2", "F3 A3 Bb3 D4", "Bb4 D5 F5 A5"), ch("C3", "E3 G3 C4 D4", "C5 D5 E5 G5")]
    C = [ch("D2", "F3 A3 C4 D4", "D5 F5 A5 C6"), ch("G2", "F3 G3 Bb3 D4", "G4 Bb4 D5 F5"),
         ch("Bb2", "F3 A3 Bb3 D4", "Bb4 D5 F5 A5"), ch("C3", "E3 G3 Bb3 C4", "C5 E5 G5 Bb5")]
    M1 = ["A5/2 C6/2 r/2 A5/2 G5/2 F5/2 r/4", "E5/2 G5/2 r/2 A5/2 C6/4 A5/4", "D6/2 C6/2 A5/2 F5/2 r/2 G5/2 A5/4",
          "G5/6 r/2 E5/2 F5/2 G5/4", "A5/2 C6/2 r/2 A5/2 G5/2 F5/2 r/2 C5/2", "E5/2 G5/2 r/2 C6/2 E6/4 D6/4",
          "D6/3 C6/3 A5/2 r/2 F5/2 G5/2 A5/2", "G5/8 r/4 E5/2 G5/2"]
    M2 = ["F5/4 E5/2 D5/2 A5/6 r/2", "Bb5/4 A5/2 G5/2 D5/6 r/2", "F5/2 G5/2 A5/2 Bb5/2 C6/4 D6/4", "C6/6 r/2 Bb5/2 A5/2 G5/4",
          "F5/4 E5/2 D5/2 A5/4 C6/4", "Bb5/4 D6/4 C6/2 Bb5/2 A5/4", "G5/2 A5/2 Bb5/2 D6/2 F6/4 D6/4", "C6/8 r/4 G5/2 A5/2"]
    arp_pat = (0, 2, 1, 3, 2, 1, 3, 2)
    for bar in range(32):
        sec = bar // 8
        bass, pad, tones, _ = (C if sec == 2 else A)[bar % 4]
        tr.put("pad", bar, 0, m_pad(pad, round(16 * tr.s16, 4), 0.8, 0.35, 0.8), 1.0)
        for st, ln, off in ((0, 4, 0), (6, 2, 0), (8, 4, 7), (14, 2, 12)):
            tr.put("bass", bar, st, m_bass(bass + off, round(ln * tr.s16 * 0.85, 4), "round"), 1.0)
        kg = 0.55 if sec in (1, 2) else 0.8
        for s in range(8):
            m = tones[arp_pat[(s + bar) % 8]] + (12 if (s == 7 and bar % 2) else 0)
            tr.put("keys", bar, 2 * s, m_kalimba(m), kg * (1.0 if s % 2 == 0 else 0.75), -0.35 if s % 2 else 0.35)
        tr.drums("drums", bar, "x.....x.x......." if bar % 4 != 3 else "x.....x.x.....x.", d_kick("soft"), 1.0, kick=True)
        if bar >= 4:
            clap = "....x.......x..." if bar % 8 != 7 else "....x.......x.ox"
            tr.drums("drums", bar, clap, d_clap(), 0.45)
        tr.drums("drums", bar, "--o---o---o---o-", d_shaker(), 0.3, 0.25, swing=0.15)
        tr.drums("drums", bar, "..o...o...o...o.", d_hat(), 0.16, -0.3)
        if sec == 1:
            tr.play("lead", bar, M1[bar % 8], lambda m, d: m_marimba(m), 1.0)
        elif sec == 2:
            tr.play("lead", bar, M2[bar % 8], lambda m, d: m_marimba(m), 0.95)
        elif sec == 3:
            tr.play("lead", bar, M1[bar % 8], lambda m, d: m_marimba(m), 1.0)
            tr.play("bell", bar, M1[bar % 8], lambda m, d: m_bell(m + 12, 1.0), 1.0, 0.2)
        if bar % 8 == 0 and bar:
            tr.put("drums", bar, 0, d_crash(), 0.12)
    cfg = {"drums": {"g": 0.8, "rev": 0.08}, "bass": {"g": 0.18}, "pad": {"g": 0.55, "rev": 0.35, "pump": (0.25, 0.18)},
           "keys": {"g": 0.19, "rev": 0.3, "echo": (3, 0.3)}, "lead": {"g": 0.3, "rev": 0.25, "chorus": 0.35, "echo": (3, 0.22)},
           "bell": {"g": 0.09, "rev": 0.5}}
    return mixdown(tr, cfg, room=0.86)


def music_battle_a():
    """Energetic synth-pop / chiptune in G major, 124 BPM, 32 bars: chip hook, driving bass, 4-on-the-floor."""
    tr = Track(124, 32)
    A = [ch("G2", "G3 B3 D4 A4", "G4 B4 D5 G5"), ch("E2", "G3 B3 D4 E4", "E4 G4 B4 D5"),
         ch("C3", "G3 B3 C4 E4", "C5 E5 G5 B5"), ch("D3", "F#3 A3 B3 D4", "D5 F#5 A5 B5")]
    B = [ch("A2", "G3 A3 C4 E4", "A4 C5 E5 G5"), ch("B2", "F#3 A3 B3 D4", "B4 D5 F#5 A5"),
         ch("C3", "G3 B3 C4 E4", "C5 E5 G5 B5"), ch("D3", "F#3 A3 D4", "D5 F#5 A5 D6")]
    HOOK = ["G5/2 B5/2 D6/2 B5/1 r/1 G5/2 A5/2 B5/4", "E5/2 G5/2 B5/2 G5/1 r/1 E5/2 F#5/2 G5/4",
            "E5/2 G5/2 C6/2 B5/2 G5/2 E5/2 D5/2 E5/2", "F#5/3 G5/3 A5/2 B5/4 A5/2 F#5/2",
            "G5/2 B5/2 D6/2 B5/1 r/1 G5/2 A5/2 B5/4", "E5/2 G5/2 B5/2 E6/2 D6/2 B5/2 G5/4",
            "C6/2 B5/2 G5/2 E5/2 G5/2 A5/2 B5/2 C6/2", "D6/4 B5/2 A5/2 F#5/4 A5/4"]
    LB = ["E6/4 D6/2 C6/2 A5/6 r/2", "F#6/4 E6/2 D6/2 B5/6 r/2", "G6/4 E6/2 C6/2 D6/2 E6/2 G6/4", "F#6/8 E6/4 D6/4",
          "C6/2 E6/2 A6/4 G6/2 E6/2 C6/4", "D6/2 F#6/2 B6/4 A6/2 F#6/2 D6/4", "E6/2 G6/2 C7/4 B6/2 G6/2 E6/2 D6/2", "D6/8 r/8"]
    chip = lambda m, d: m_lead(m, d, "chip")
    saw = lambda m, d: m_lead(m, d, "saw")
    arp_pat = (0, 1, 2, 3, 2, 1, 2, 3)
    for bar in range(32):
        sec = bar // 8
        bass, pad, tones, _ = (B if sec == 2 else A)[bar % 4]
        brk = 24 <= bar < 28
        tr.put("pad", bar, 0, m_pad(pad, round(16 * tr.s16, 4), 1.0 if sec != 3 else 0.7, 0.05 if not brk else 0.4, 0.4), 1.0)
        if brk:
            tr.put("bass", bar, 0, m_bass(bass, round(14 * tr.s16, 4), "pick"), 0.8)
            tr.put("bass", bar, 14, m_bass(bass + 12, round(1.6 * tr.s16, 4), "pick"), 0.6)
        else:
            for s, off in enumerate((0, 0, 12, 0, 7, 0, 12, 0)):
                tr.put("bass", bar, 2 * s, m_bass(bass + off, round(1.7 * tr.s16, 4), "pick"), 1.0 if s % 2 == 0 else 0.8)
        if bar >= 8 or brk or bar >= 28:
            for s in range(16):
                m = tones[arp_pat[s % 8]] + (12 if s >= 8 and sec == 1 else 0)
                tr.put("arp", bar, s, m_pluck(m, round(0.9 * tr.s16, 4), "chip"), 1.0 if s % 4 == 0 else 0.7, 0.4 if s % 2 else -0.4)
        if not brk:
            tr.drums("drums", bar, "x...x...x...x...", d_kick("punch"), 1.0, kick=True)
        snare = "....x.......x..."
        if bar % 8 == 7:
            snare = "....x.......x.xx"
        if bar == 30:
            snare = "x.x.x.x.x.x.x.x."
        if bar == 31:
            snare = "xxxxxxxxxxxxoooo"
        if not brk or bar == 27:
            tr.drums("drums", bar, snare, d_snare(), 0.5 if bar < 30 else 0.38)
            tr.drums("drums", bar, "....x.......x...", d_clap(), 0.3)
        tr.drums("drums", bar, "-.x.-.x.-.x.-.x." if not brk else "..x...x...x...x.", d_hat(), 0.22, 0.3)
        if bar % 2 == 1 and not brk:
            tr.drums("drums", bar, "..............x.", d_hat(True), 0.14, -0.3)
        if bar % 8 == 0:
            tr.put("drums", bar, 0, d_crash(), 0.2)
        if bar == 30:
            tr.put("fx", bar, 0, d_riser(round(32 * tr.s16, 4)), 0.25)
        if sec in (0, 1):
            tr.play("lead", bar, HOOK[bar % 8], chip, 1.0)
            if sec == 1:
                tr.play("bell", bar, HOOK[bar % 8], lambda m, d: m_bell(m + 12, 0.6), 1.0, 0.25)
        elif sec == 2:
            tr.play("lead", bar, LB[bar % 8], saw, 0.75)
        elif bar >= 28:
            tr.play("lead", bar, HOOK[bar % 4], lambda m, d: m_marimba(m - 12), 1.1)
    cfg = {"drums": {"g": 0.85, "rev": 0.06}, "bass": {"g": 0.2}, "pad": {"g": 0.6, "rev": 0.3, "pump": (0.45, 0.14)},
           "arp": {"g": 0.28, "rev": 0.2, "echo": (3, 0.25)}, "lead": {"g": 0.25, "rev": 0.18, "chorus": 0.3, "echo": (3, 0.2)},
           "bell": {"g": 0.075, "rev": 0.4}, "fx": {"g": 1.0, "rev": 0.3}}
    return mixdown(tr, cfg, room=0.8)


def music_battle_b():
    """Funky synth-pop in Bb major, 128 BPM, 32 bars: swung resonant arps, slap-ish bass, brass stabs."""
    tr = Track(128, 32)
    sw = 0.18
    A = [ch("Bb2", "F3 A3 Bb3 D4", "Bb4 D5 F5 A5"), ch("C3", "G3 Bb3 C4 Eb4", "C5 Eb5 G5 Bb5"),
         ch("D3", "F3 A3 C4 D4", "D5 F5 A5 C6"), ch("Eb2", "Eb3 G3 Bb3 D4", "Eb5 G5 Bb5 D6", "F2")]
    B = [ch("G2", "F3 G3 Bb3 D4", "G4 Bb4 D5 F5"), ch("Eb2", "Eb3 G3 Bb3 D4", "Eb5 G5 Bb5 D6"),
         ch("C3", "G3 Bb3 C4 Eb4", "C5 Eb5 G5 Bb5"), ch("F2", "Eb3 F3 Bb3 C4", "F4 Bb4 C5 Eb5")]
    MEL = ["D6/2 r/1 F6/1 r/2 D6/2 C6/2 Bb5/2 C6/4", "Eb6/2 r/1 G6/1 r/2 Eb6/2 D6/2 C6/2 Bb5/4",
           "F6/2 r/1 A6/1 r/2 F6/2 D6/2 C6/2 D6/4", "Eb6/3 D6/3 C6/2 F6/4 r/4",
           "D6/2 r/1 F6/1 r/2 Bb6/2 A6/2 F6/2 D6/4", "Eb6/2 r/1 G6/1 r/2 C7/2 Bb6/2 G6/2 Eb6/4",
           "F6/2 A6/2 C7/2 A6/2 F6/2 D6/2 C6/2 A5/2", "Bb5/4 C6/4 D6/4 F6/4"]
    CTR = ["D6/6 r/2 F6/4 r/4", "G6/6 r/2 Eb6/4 r/4", "Eb6/6 r/2 G6/4 r/4", "F6/8 Eb6/4 C6/4"]
    pat = (0, None, 2, 3, None, 1, 4, None, 2, 0, None, 3, 5, 2, None, 1)
    bass_pat = ((0, 2, 0), (3, 1, 0), (4, 1, 12), (6, 1, 0), (7, 1, 12), (8, 2, 0), (11, 1, 7), (12, 1, 12), (14, 2, 7))
    saw = lambda m, d: m_lead(m, d, "saw")
    for bar in range(32):
        sec = bar // 8
        bass, pad, tones, bass2 = (B if sec == 2 else A)[bar % 4]
        tr.put("pad", bar, 0, m_pad(pad, round(16 * tr.s16, 4), 0.9, 0.08, 0.4), 1.0)
        for st, ln, off in bass_pat:
            root = bass2 if (bass2 is not None and st >= 8) else bass
            tr.put("bass", bar, st + (sw if st % 2 else 0), m_bass(root + off, round(ln * tr.s16 * 0.8, 4), "funk"), 1.0 if off == 0 else 0.75)
        for s, idx in enumerate(pat):
            if idx is None:
                continue
            m = tones[idx % 4] + 12 * (idx // 4)
            acc = 1.0 if s in (0, 6, 12) else 0.65
            tr.put("arp", bar, s + (sw if s % 2 else 0), m_pluck(m, round(0.8 * tr.s16, 4), "funk"), acc, 0.45 if s % 2 else -0.45)
        kick = "x.....x.x.....x." if bar % 2 == 0 else "x.....x...x...x."
        tr.drums("drums", bar, kick, d_kick("punch"), 1.0, swing=sw, kick=True)
        snare = "....x..-....x.-." if bar % 8 != 7 else "....x..-....x-xx"
        tr.drums("drums", bar, snare, d_snare(), 0.5, swing=sw)
        tr.drums("drums", bar, "....x.......x...", d_clap(), 0.25)
        tr.drums("drums", bar, "o-x-o-x-o-x-o-x-", d_hat(), 0.2, 0.3, swing=sw)
        if bar % 4 == 3:
            tr.drums("drums", bar, "..............x.", d_hat(True), 0.15, -0.3)
        if bar % 8 == 0:
            tr.put("drums", bar, 0, d_crash(), 0.18)
        if sec in (0, 3):
            for st in (6, 10) if bar % 2 == 0 else (6, 14):
                tr.put("stab", bar, st + sw, m_brass(pad, round(1.2 * tr.s16, 4)), 1.0)
        if sec in (1, 3):
            tr.play("lead", bar, MEL[bar % 8], saw, 1.0, swing=sw)
        if sec == 2:
            tr.play("bell", bar, CTR[bar % 4], lambda m, d: m_bell(m, 1.0), 1.0, 0.2)
            if bar == 23:
                tr.put("fx", bar, 0, d_riser(round(16 * tr.s16, 4)), 0.25)
    cfg = {"drums": {"g": 0.85, "rev": 0.06}, "bass": {"g": 0.165}, "pad": {"g": 0.6, "rev": 0.3, "pump": (0.35, 0.14)},
           "arp": {"g": 0.33, "rev": 0.15, "echo": (3, 0.25)}, "lead": {"g": 0.2, "rev": 0.2, "chorus": 0.3, "echo": (3, 0.2)},
           "stab": {"g": 0.48, "rev": 0.2}, "bell": {"g": 0.11, "rev": 0.45}, "fx": {"g": 0.9, "rev": 0.3}}
    return mixdown(tr, cfg, room=0.8)


def music_boss():
    """Tense-but-fun boss loop in D minor, 138 BPM, 24 bars: big drums, wobble bass, staccato ostinato."""
    tr = Track(138, 24)
    A = [ch("D2", "D3 F3 A3 D4", "D5 F5 A5"), ch("Bb1", "D3 F3 Bb3 D4", "Bb4 D5 F5"),
         ch("G2", "D3 G3 Bb3 D4", "G4 Bb4 D5"), ch("A2", "C#3 E3 A3 C#4", "A4 C#5 E5")]
    C = [ch("Bb1", "D3 F3 Bb3 D4", "Bb4 D5 F5"), ch("C2", "C3 E3 G3 C4", "C5 E5 G5"), ch("D2", "D3 F3 A3 D4", "D5 F5 A5"),
         ch("D2", "D3 F3 A3 D4", "D5 F5 A5"), ch("Bb1", "D3 F3 Bb3 D4", "Bb4 D5 F5"), ch("C2", "C3 E3 G3 C4", "C5 E5 G5"),
         ch("A1", "C#3 E3 A3 C#4", "A4 C#5 E5"), ch("A1", "C#3 E3 A3 C#4", "A4 C#5 E5")]
    MA = ["D5/2 r/2 A5/2 r/2 G5/2 F5/2 E5/2 F5/2", "D5/2 r/2 Bb5/2 r/2 A5/2 G5/2 F5/2 G5/2", "G5/4 Bb5/4 D6/4 C6/2 Bb5/2",
          "A5/6 C#6/2 E6/4 C#6/4", "D6/2 r/2 A5/2 r/2 F6/2 E6/2 D6/2 C#6/2", "D6/2 r/2 Bb5/2 r/2 F6/2 E6/2 D6/2 F6/2",
          "G6/3 F6/3 E6/2 D6/3 C6/3 Bb5/2", "A5/4 E5/2 A5/2 C#6/4 E6/4"]
    MC = ["D6/6 C6/2 Bb5/4 F5/4", "E6/6 D6/2 C6/4 G5/4", "F6/4 E6/4 D6/4 A5/4", "D6/12 r/4",
          "D6/4 F6/4 Bb6/4 A6/2 G6/2", "G6/4 E6/4 C6/4 E6/2 G6/2", "A6/8 G6/4 E6/4", "C#6/8 r/8"]
    ost = (0, 0, 2, 0, 1, 0, 2, 1, 0, 0, 2, 0, 1, 2, 1, 2)
    sq = lambda m, d: m_lead(m, d, "square")
    rate8 = 2.0 * tr.bpm / 60.0
    for bar in range(24):
        sec = bar // 8
        bass, pad, tones, _ = (C[bar % 8] if sec == 2 else A[bar % 4])
        tr.put("pad", bar, 0, m_pad(pad, round(16 * tr.s16, 4), 0.9 if sec < 2 else 1.2, 0.1, 0.4, 2 if sec < 2 else 3), 1.0)
        if sec < 2:
            for st, ln, off in ((0, 6, 0), (6, 2, 12), (8, 6, 0), (14, 2, 7)):
                tr.put("bass", bar, st, m_bass(bass + off, round(ln * tr.s16 * 0.95, 4), "wobble", rate8), 1.0)
        else:
            tr.put("bass", bar, 0, m_bass(bass, round(8 * tr.s16 * 0.95, 4), "wobble", rate8 * 0.5), 1.0)
            tr.put("bass", bar, 8, m_bass(bass, round(8 * tr.s16 * 0.95, 4), "wobble", rate8 * 1.5), 0.9)
        for s in range(16):
            m = tones[ost[s] % len(tones)]
            tr.put("ost", bar, s, m_pluck(m, round(0.6 * tr.s16, 4), "ost"), 1.0 if s % 4 == 0 else 0.6, 0.3 if s % 2 else -0.3)
        if sec < 2:
            tr.drums("drums", bar, "x.....x...x....." if bar % 2 == 0 else "x.....x...x...x.", d_kick("big"), 1.0, kick=True)
            tr.drums("drums", bar, "....x.......x..." if bar % 8 != 7 else "....x.......xxxx", d_snare("big"), 0.55)
            tr.drums("drums", bar, "o-x-o-x-o-x-o-x-", d_hat(), 0.2, 0.3)
        else:
            tr.drums("drums", bar, "x.........x.....", d_kick("big"), 1.0, kick=True)
            tr.drums("drums", bar, "........x.......", d_snare("big"), 0.65)
            tr.drums("drums", bar, "........x.......", d_clap(), 0.35)
            tr.drums("drums", bar, "x.o.x.o.x.o.x.o.", d_hat(), 0.18, 0.3)
            if bar % 2 == 1:
                tr.drums("drums", bar, "..............x.", d_hat(True), 0.15, -0.3)
        if bar == 23:
            for k, (st, nm) in enumerate(((8, "A3"), (10, "F3"), (12, "D3"), (14, "A2"))):
                tr.put("drums", bar, st, d_tom(midi(nm)), 0.6, 0.4 - 0.25 * k)
                tr.put("drums", bar, st + 1, d_tom(midi(nm)), 0.45, 0.4 - 0.25 * k)
        if bar % 8 == 0:
            tr.put("drums", bar, 0, d_crash(), 0.22)
        if sec == 1:
            tr.play("lead", bar, MA[bar % 8], sq, 1.0)
            if bar % 4 == 0:
                tr.put("stab", bar, 0, m_brass(pad, round(3 * tr.s16, 4)), 1.0)
        elif sec == 2:
            tr.play("lead", bar, MC[bar % 8], sq, 0.9)
            tr.play("bell", bar, MC[bar % 8], lambda m, d: m_bell(m + 12, 0.8), 1.0, 0.25)
    cfg = {"drums": {"g": 0.9, "rev": 0.1}, "bass": {"g": 0.31}, "pad": {"g": 0.58, "rev": 0.35, "pump": (0.35, 0.12)},
           "ost": {"g": 0.16, "rev": 0.15, "echo": (3, 0.2)}, "lead": {"g": 0.2, "rev": 0.2, "chorus": 0.3, "echo": (3, 0.22)},
           "stab": {"g": 0.5, "rev": 0.3}, "bell": {"g": 0.09, "rev": 0.45}}
    return mixdown(tr, cfg, room=0.82)


def music_fever():
    """Hype layer in C major, 140 BPM, 8 bars: 16th arpeggio over side-chain pumping supersaw chords."""
    tr = Track(140, 8)
    P = [ch("C2", "C4 E4 G4 C5", "C5 E5 G5"), ch("A1", "A3 C4 E4 A4", "A4 C5 E5"),
         ch("F1", "F3 A3 C4 F4", "F4 A4 C5"), ch("G1", "G3 B3 D4 G4", "G4 B4 D5")]
    up = (0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5)
    for bar in range(8):
        bass, pad, tones, _ = P[bar % 4]
        tr.put("saw", bar, 0, m_pad(pad, round(16 * tr.s16, 4), 2.4, 0.01, 0.25, 3), 1.0)
        for s in range(16):
            idx = up[s]
            m = tones[idx % 3] + 12 * (idx // 3) + (12 if bar % 2 else 0)
            tr.put("arp", bar, s, m_pluck(m, round(0.85 * tr.s16, 4), "chip"), 1.0 if s % 4 == 0 else 0.7, 0.4 if s % 2 else -0.4)
        for st in (2, 6, 10, 14):
            tr.put("bass", bar, st, m_bass(bass + 12, round(1.7 * tr.s16, 4), "pump"), 1.0)
        tr.drums("drums", bar, "x...x...x...x...", d_kick("punch"), 1.0, kick=True)
        tr.drums("drums", bar, "....x.......x...", d_clap(), 0.4)
        tr.drums("drums", bar, "....x.......x..." if bar != 7 else "....x...x.x.xxxx", d_snare(), 0.3)
        tr.drums("drums", bar, "..x...x...x...x.", d_hat(True), 0.13, -0.25)
        tr.drums("drums", bar, "x-o-x-o-x-o-x-o-", d_hat(), 0.13, 0.3)
        if bar % 4 == 0:
            tr.put("drums", bar, 0, d_crash(), 0.2)
        if bar in (1, 5):
            tr.play("bell", bar, "E6/2 G6/2 C7/4 G6/2 E7/6", lambda m, d: m_bell(m, 0.9), 1.0, 0.2)
    tr.put("fx", 6, 0, d_riser(round(32 * tr.s16, 4)), 0.3)
    cfg = {"drums": {"g": 0.85, "rev": 0.05}, "bass": {"g": 0.2, "pump": (0.6, 0.1)},
           "saw": {"g": 1.1, "rev": 0.3, "pump": (0.85, 0.13)}, "arp": {"g": 0.32, "rev": 0.2, "echo": (3, 0.25)},
           "bell": {"g": 0.15, "rev": 0.4}, "fx": {"g": 1.0, "rev": 0.3}}
    return mixdown(tr, cfg, room=0.78)


MUSIC = {"music_menu": music_menu, "music_battle_a": music_battle_a, "music_battle_b": music_battle_b,
         "music_boss": music_boss, "music_fever": music_fever}


# ================================================================ output + analysis
def to_pcm(x):
    return array("h", map(round, map(mul, map(max, map(min, x, repeat(1.0)), repeat(-1.0)), repeat(32767.0))))


def write_wav(path, chans, fs):
    if len(chans) == 1:
        pcm = to_pcm(chans[0])
    else:
        a, b = to_pcm(chans[0]), to_pcm(chans[1])
        pcm = array("h", bytes(4 * len(a)))
        pcm[0::2], pcm[1::2] = a, b
    if sys.byteorder == "big":
        pcm.byteswap()
    tmp = path + ".tmp"
    with wave.open(tmp, "wb") as f:
        f.setnchannels(len(chans))
        f.setsampwidth(2)
        f.setframerate(fs)
        f.writeframes(pcm.tobytes())
    os.replace(tmp, path)


def make(name):
    t0 = time.time()
    if name in MUSIC:
        set_fs(MUS_FS)
        L, R = MUSIC[name]()
        os.makedirs(MUS_DIR, exist_ok=True)
        write_wav(os.path.join(MUS_DIR, name + ".wav"), [L, R], MUS_FS)
    else:
        x = render_sfx(name)
        os.makedirs(SFX_DIR, exist_ok=True)
        write_wav(os.path.join(SFX_DIR, name + ".wav"), [x], SFX_FS)
    return name, time.time() - t0


def analyze(path):
    with wave.open(path, "rb") as f:
        ch_, fs, n = f.getnchannels(), f.getframerate(), f.getnframes()
        pcm = array("h", f.readframes(n))
    if sys.byteorder == "big":
        pcm.byteswap()
    x = array("d", map(mul, pcm, repeat(1.0 / 32768.0)))
    chans = [x[c::ch_] for c in range(ch_)]
    pk = max(peak_of(c) for c in chans)
    rms = math.sqrt(sum(rms_of(c) ** 2 for c in chans) / ch_)
    dc = max(abs(sum(c) / len(c)) for c in chans)
    seam = 0.0
    if ch_ == 2 or os.path.basename(path).startswith("laser"):
        # loop seam: jump last->first sample relative to the neighbouring steps (about 1 = continuous)
        typ = sum(abs(c[i + 1] - c[i]) for c in chans for i in range(0, len(c) - 1, 97)) / (len(chans) * len(range(0, len(chans[0]) - 1, 97)))
        seam = max(abs(c[0] - c[-1]) / max(typ, 0.5 * (abs(c[1] - c[0]) + abs(c[-1] - c[-2]))) for c in chans)
    return {"dur": n / fs, "ch": ch_, "fs": fs, "peak": 20 * math.log10(max(pk, 1e-9)), "rms": 20 * math.log10(max(rms, 1e-9)),
            "dc": dc, "seam": seam, "bytes": os.path.getsize(path)}


def report(names=None):
    rows, total = [], 0
    for d, items in ((MUS_DIR, list(MUSIC)), (SFX_DIR, list(SFX))):
        for nm in items:
            if names and nm not in names:
                continue
            p = os.path.join(d, nm + ".wav")
            if not os.path.exists(p):
                rows.append("%-15s MISSING" % nm)
                continue
            a = analyze(p)
            total += a["bytes"]
            extra = ("  seam x%.2f" % a["seam"]) if a["seam"] else ""
            rows.append("%-15s %7.3f s  %dch %5d Hz  peak %6.1f dBFS  rms %6.1f dBFS  dc %.4f  %7.1f kB%s" %
                        (nm, a["dur"], a["ch"], a["fs"], a["peak"], a["rms"], a["dc"], a["bytes"] / 1024.0, extra))
    print("\n".join(rows))
    allbytes = sum(os.path.getsize(os.path.join(d, f)) for d in (SFX_DIR, MUS_DIR) if os.path.isdir(d)
                   for f in os.listdir(d) if f.endswith(".wav"))
    print("listed: %.2f MB   game/assets/audio total: %.2f MB" % (total / 1048576.0, allbytes / 1048576.0))


def main(argv):
    if "--list" in argv:
        print("\n".join(list(MUSIC) + list(SFX)))
        return
    if "--analyze" in argv:
        report()
        return
    todo = [a for a in argv if not a.startswith("-")] or (list(MUSIC) + list(SFX))
    bad = [t for t in todo if t not in MUSIC and t not in SFX]
    if bad:
        sys.exit("unknown item(s): %s  (try --list)" % ", ".join(bad))
    order = sorted(todo, key=lambda t: (t not in MUSIC, -SFX_LEN.get(t, 0.0)))   # long jobs first
    t0 = time.time()
    with ProcessPoolExecutor(max_workers=min(len(order), os.cpu_count() or 4)) as pool:
        for name, dt in pool.map(make, order):
            print("made %-15s %6.1f s" % (name, dt), flush=True)
    print("rendered %d item(s) in %.1f s\n" % (len(order), time.time() - t0))
    report(set(todo))


if __name__ == "__main__":
    main(sys.argv[1:])

"""The first eight sounds, and the small helpers that all the others use."""
import sys; sys.dont_write_bytecode = True
from functools import lru_cache
from dsp import *
OUT = f"{HERE}/out"
R = np.random.default_rng

@lru_cache(12)
def _dry(lo, hi): return even(calm(band(load("1635", 1, 60), lo, hi), -42, 12, 0.004), 0.1, 9)
def sand(t, seed=1, lo=700, hi=9000, size=0.16):
    """Dry sand running: shovelled limestone, its knocks taken out, broken into thousands of short pieces."""
    return grains(_dry(lo, hi), secs(t), size, seed, 0.35, 8)
def ring(y, x, at, gain=0.0):
    """Like put, but what runs over the end comes in again at the start, for loops."""
    n = len(y); a = secs(at) % n; x = x * 10 ** (gain / 20)
    while len(x): k = min(n - a, len(x)); y[a:a + k] += x[:k]; x = x[k:]; a = 0
    return y
def swell(n, seed, low=0.3, pace=0.25):
    """A slow, uneven rise and fall between low and 1 that closes on itself."""
    r = R(seed); t = np.arange(n) / n * 2 * np.pi; c = max(int(n / SR * pace), 1); s = sum(np.sin(t * k + r.uniform(0, 6.28)) / (1 + 0.4 * abs(k - c)) for k in range(1, 2 * c + 2)); s = (s - s.min()) / (s.max() - s.min()); return (low + (1 - low) * s)[:, None]
def hits(name, least=0.35, gap=0.35):
    """Where something is struck in a recording: (second, loudness), only strikes that stand alone."""
    x = np.abs(load(name).mean(1)); k = SR // 100; e = x[:len(x) // k * k].reshape(-1, k).max(1); out = []
    for i in np.argsort(-e):
        if e[i] < least * e.max(): break
        if all(abs(i - j) > gap * 100 for j, _ in out): out.append((int(i), float(e[i])))
    return [(max(i / 100 - 0.012, 0), v) for i, v in sorted(out)]

def tight(x):
    """Starts on the strike itself, not on the silence before it."""
    e = np.abs(x).max(1); i = int(np.argmax(e > e.max() * 0.12)); return fade(x[max(i - 60, 0):], 0.001, 0)
def drum(k, lo, hi): return peak(tight(band(speed(load("2338"), k), lo, hi)))
def iron(i, k, lo, hi, t=0.8): m = hits("1084", 0.2); return peak(tight(band(speed(load("1084", m[i % len(m)][0], t), k), lo, hi)))
def shape(x, *pts): return x * env(len(x), *pts)

# ---- the eight ----
def wind_open():
    t = 31.5; n = secs(t); a = speed(load("1714", 30, 36), 0.86)[:n]; a = tilt(band(a, 45, 7000), 1.3, 300); far = room(speed(load("0155", 14, 17), 0.5), 3.0, 1500, 0.8)[:n]; far = band(far, 90, 900)
    x = level(a, -27) + level(wide(far, 1.0), -35) * swell(n, 3, 0.25, 0.12); hiss = sand(t, 4, 2500, 11000, 0.22) * swell(n, 5, 0.08, 0.2) ** 1.6; x += level(hiss, -46); return level(loop(x, 2.5), -27)
def beat(k=0.42):
    """One tread of the harvester: a drum far below its pitch, iron on iron, the sand giving way."""
    y = blank(3.0); put(y, drum(k, 28, 900), 0, -3); put(y, iron(2, 0.3, 90, 1800), 0.01, -13); put(y, shape(peak(sand(0.9, 9, 500, 6000)), (0, 0), (0.05, 1), (0.9, 0)), 0.03, -14); return fade(room(y, 1.4, 700, 0.3)[:secs(3.4)], 0.001, 0.8)
def harvester():
    t = 16.0; o = t + 1.5; n = secs(o); eng = speed(load("2148", 16, 14), 0.5)[:n]; eng = band(eng, 26, 1100); press = speed(load("3404", 8, 12), 0.5)[:n]; press = band(press, 60, 2200); mast = band(speed(load("3224", 40, 14), 0.6)[:n], 30, 500); groan = band(speed(load("0580", 4.6, 5.2), 0.28), 45, 700)
    x = level(eng, -21) + level(calm(press, -30, 3), -25) + level(mast, -27); x = loop(x[:n], 1.5); m = len(x); w = (np.arange(m) / SR) % 2.0; gulp = np.interp(w, [0, 0.25, 0.9, 1.6, 2.0], [0.35, 1, 0.75, 0.3, 0.35])[:, None]; x = x * (0.7 + 0.3 * gulp)
    s = loop(sand(o, 11, 350, 6000, 0.2), 1.5); x += level(s * gulp ** 1.5, -31); g = [0, 2, 1, 2, 0, 3, 1, 2]
    for i in range(8): ring(x, beat(0.42 + 0.012 * g[i]), i * 2.0, -11.0 - 0.8 * g[i])
    for i, at in enumerate((3.1, 11.2)): ring(x, level(fade(groan[secs(i * 7):secs(i * 7 + 5)], 1.2, 2.0), -27), at)
    return level(tilt(warm(x, 1.6), 0.8, 200), -19)
def scout():
    """Four stiff blades: every beat is a crack of heavy cloth, over a beetle's hum and a purr below."""
    t = 12.0; o = t + 1.5; n = secs(o); r = R(5); c = load("1633"); w = [c[secs(a):secs(a + 0.075)] for a, _ in hits("1633", 0.42, 0.3)]; w = [peak(band(q, 110, 3800), 0) * np.interp(np.arange(len(q)) / SR, [0, 0.006, 0.03, 0.075], [0, 1, 0.45, 0])[:, None] for q in w if len(q) == secs(0.075)]
    y = np.zeros((n + SR, 2)); at = 0.0; k = 0
    while at < o:
        q = w[r.integers(len(w))]; q = speed(q, 2 ** r.uniform(-0.25, 0.1) * (0.8 if k % 2 else 0.95)); p = 0.5 + 0.22 * (1 if k % 2 else -1); put(y, q * np.array([[1 - p, p]]) * 2, at, r.uniform(-3, 0) - (2.5 if k % 2 else 0)); at += (1 / 17.0) * (1 + 0.05 * np.sin(at * 1.3) + r.uniform(-0.03, 0.03)); k += 1
    y = y[:n]; bug = grains(even(load("1833", 1.0, 1.7), 0.05), n, 0.4, 6, 0.04, 6); bug = band(speed(np.concatenate([bug, bug]), 0.8)[:n], 90, 5000); purr = grains(even(load("0436", 0.4, 0.75), 0.05), n, 0.3, 8, 0.02, 4); purr = band(purr, 45, 700)
    x = level(y, -18) + level(bug, -25) + level(purr, -25); return level(warm(loop(tilt(x, -0.8), 1.5), 1.3), -20)
def thumper():
    """The weight falls: a hard blow whose pitch drops at once onto a deep note, and the ground answering a moment later."""
    y = blank(2.2); d = tight(band(load("2338"), 40, 5000)); t = np.arange(secs(1.0)) / SR; f0 = 71.0 # the pitch of that drum, in Hz
    low = tight(band(load("2338"), 60, 80, 0.12)); low = np.concatenate([low, low[::-1] * 0]); e = np.sqrt(smooth((low ** 2).mean(1, keepdims=True), 0.05)); low = low[:len(e)] / np.maximum(e, e.max() * 0.004) # only its deepest note, held at one loudness
    body = warp(low, 54 / f0 + 1.9 * np.exp(-t / 0.018)); q = np.sqrt(smooth((body ** 2).mean(1, keepdims=True), 0.03)); body = shape(peak(warm(body[:len(q)] / (q + 1e-3) * 0.7, 1.2)), (0, 1), (0.04, 1), (0.11, 0.7), (0.2, 0.34), (0.36, 0.1), (0.6, 0)); knock = shape(peak(warp(d, 1.1 + 1.5 * np.exp(-t / 0.012))), (0, 1), (0.04, 0.5), (0.13, 0)); h = hits("1022", 0.3, 0.5)
    put(y, body, 0, -1); put(y, shape(drum(0.62, 85, 1800), (0, 1), (0.1, 0.6), (0.35, 0.12), (0.7, 0)), 0, -6); put(y, band(knock, 120, 2500), 0, -8); put(y, shape(peak(tight(band(speed(load("1022", h[5 % len(h)][0], 0.2), 0.3), 90, 900))), (0, 1), (0.05, 0.4), (0.18, 0)), 0, -7)
    put(y, shape(iron(5, 0.42, 180, 2200, 0.5), (0, 1), (0.05, 0.25), (0.25, 0)), 0, -21); put(y, shape(peak(sand(0.7, 21, 700, 8000)), (0, 0), (0.02, 1), (0.12, 0.3), (0.7, 0)), 0.015, -13)
    put(y, shape(band(body, 30, 130), (0, 0), (0.05, 1), (0.3, 0.4), (0.7, 0)), 0.19, -14); y = warm(peak(y), 1.3); return peak(fade(put(y, band(room(y, 1.1, 400, 1.0)[:secs(2.0)] - y[:secs(2.0)], 45, 400), 0.09, -31)[:secs(2.0)], 0.0005, 0.8), -1)
def worm_near():
    """No voice: stone dragged two octaves down, thunder that never breaks, sand pouring past."""
    t = 18.0; o = t + 2.5; n = secs(o); stone = load("0580", 4.8, 5.0); drag = grains(speed(stone, 0.3), n, 1.6, 31, 0.1, 5); deep = grains(speed(load("3181", 1, 14), 0.4), n, 2.5, 32, 0.08, 5); fast = grains(speed(stone, 0.55), n, 0.5, 33, 0.2, 5)
    r = R(3); q = smooth(r.standard_normal((n, 2)), 0.03); q = 1 + 0.55 * q / np.abs(q).max() * 1.6; x = level(even(band(drag, 28, 420), 0.5) * q, -18) + level(band(deep, 24, 150), -19) + level(band(fast, 180, 1500), -28)
    x += level(sand(o, 34, 400, 7000, 0.25) * swell(n, 35, 0.35, 0.35), -27); x = loop(x, 2.5); return level(warm(x * swell(len(x), 36, 0.6, 0.2), 1.8), -17)
def worm_strike():
    y = blank(11.0); th = load("3181"); st = load("1022"); gr = load("0580", 4.8, 5.5); r = R(43)
    # the ground draws in, then for a moment nothing
    b = 2.15; put(y, shape(peak(sand(2.0, 41, 400, 7000)), (0, 0), (1.2, 0.2), (1.97, 1), (2.0, 0)), 0, -15); put(y, shape(peak(grains(speed(gr, 0.4), secs(2.0), 0.8, 45, 0.1)), (0, 0), (1.95, 1), (2.0, 0)), 0, -15)
    # it breaks open
    put(y, drum(0.26, 22, 500), b, 0); put(y, shape(peak(band(speed(th[secs(0.7):secs(9)], 0.7), 28, 2500)), (0, 1), (0.5, 0.7), (2.2, 0.28), (6, 0.08), (8.5, 0)), b, -2); put(y, shape(peak(tilt(grains(speed(gr, 0.45), secs(4.5), 0.9, 42, 0.15), 1.5)), (0, 0.4), (0.2, 1), (1.6, 0.6), (4.5, 0)), b, -7)
    h = hits("1022", 0.25, 0.4)
    for i in range(34): a = h[r.integers(len(h))][0]; put(y, peak(tight(band(speed(st[secs(a):secs(a + 0.55)], r.uniform(0.25, 0.65)), 60, 5000))) * (0.4 + 0.6 * r.random()), b + 0.03 + 4.2 * r.random() ** 1.9, -10 - 8 * r.random())
    # iron gives way, and the pit swallows
    for at, i, k, g in ((0.5, 0, 0.23, -9), (0.9, 3, 0.17, -8), (1.75, 5, 0.2, -11), (2.5, 7, 0.15, -12)): put(y, fade(warm(iron(i, k, 70, 2600), 3), 0.002, 1.0), b + at, g)
    put(y, peak(fade(band(speed(load("3177", 0.15, 1.0), 0.17), 28, 330), 0.5, 2.5)), b + 1.6, -13); pour = shape(peak(sand(8.8, 44, 400, 10000, 0.2)), (0, 0), (0.06, 1), (1.6, 0.6), (4, 0.25), (8.8, 0)); put(y, pour, b, -5)
    return peak(fade(warm(room(y, 2.6, 1100, 0.2)[:secs(12)] * 0.62, 1.0), 0.02, 2.5), -1)
def danger():
    h = load("0261", 0.05, 5.4); a = band(speed(h, 0.62), 50, 1700); b = band(speed(h, 0.413), 38, 900); n = secs(5.2); e = env(n, (0, 0), (0.45, 1), (2.9, 0.92), (4.4, 0)) ; y = level(a[:n] * e, -18) + level(b[:n] * e, -19); y = calm(y, -20, 3); return peak(fade(tilt(room(y, 4.5, 900, 0.75, 0.05), -1.2, 300)[:secs(8.5)], 0.02, 3.0), -3)
def click(i=0):
    """A small stone tile pressed home."""
    h = hits("1022", 0.3, 0.5); x = tight(band(speed(load("1022", h[(3, 7, 11)[i] % len(h)][0], 0.12), 0.72), 160, 4500)); y = blank(0.4); put(y, shape(peak(x), (0, 1), (0.05, 0.35), (0.15, 0)), 0, -3); put(y, shape(drum(1.25, 90, 420)[:secs(0.12)], (0, 1), (0.112, 0)), 0, -9); return peak(fade(room(y, 0.35, 1500, 0.10)[:secs(0.4)], 0.001, 0.2), -6)
def click2(): return click(1)
def click3(): return click(2)

# ---- helpers for the rest ----
def slide(t, k=0.5, lo=60, hi=1500, seed=50, size=0.8, spread=0.12):
    """Stone dragged over stone, as long as you like."""
    return level(even(band(grains(speed(load("0580", 4.8, 5.0), k), secs(t), size, seed, spread, 5), lo, hi), 0.4), -18)
def pebble(i, k, lo=80, hi=5000, t=0.5): h = hits("1022", 0.25, 0.4); return peak(tight(band(speed(load("1022", h[i % len(h)][0], t), k), lo, hi)))
def pad(n, notes=(0.18, 0.135), seed=60, lo=28, hi=400):
    """A very low, endless hum: the ship's horn, far below its pitch, in long overlapping pieces."""
    y = np.zeros((n, 2))
    for i, k in enumerate(notes): y += level(even(grains(speed(load("0261", 0.8, 3.2), k), n, 3.0, seed + i, 0.004, 6), 1.0), -20 - 2 * i)
    return band(y, lo, hi)
def gale(n, k=0.8, seed=1, lo=40, hi=9000, at=20):
    """Storm wind, any length."""
    return level(band(grains(speed(load("1714", at, 45), k), n, 3.0, seed, 0.06, 5), lo, hi), -18)
def howl(n, name="0155", k=0.6, seed=2, lo=90, hi=2500, at=8): return level(band(grains(speed(load(name, at, 26), k), n, 2.6, seed, 0.05, 5), lo, hi), -18)
def rumble(n, k=0.4, seed=3, lo=24, hi=160): return level(band(grains(speed(load("3181", 1, 14), k), n, 2.5, seed, 0.08, 5), lo, hi), -18)
def flaps(): c = load("1633"); return [peak(band(c[secs(a):secs(a + 0.11)], 90, 3800)) * np.interp(np.arange(secs(0.11)) / SR, [0, 0.006, 0.04, 0.11], [0, 1, 0.45, 0])[:, None] for a, _ in hits("1633", 0.42, 0.3) if secs(a + 0.11) < len(c)]
def cloth(t, k=0.6, seed=9, lo=80, hi=3500): return level(grains(band(speed(load("1633", 2, 40), k), lo, hi), secs(t), 0.5, seed, 0.1, 4), -20)
def throb(n, rate, depth=0.6, sharp=1.5): t = np.arange(n) / SR; return (1 - depth + depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t)) ** sharp)[:, None]
def one(y, a=0.004, b=0.6, top=-1.5): return peak(fade(y, a, b), top)
def dust(t, seed=1, lo=700, hi=9000, size=0.16):
    """sand() without the small knocks: finer and softer."""
    x = sand(t, seed, lo, hi, size); q = np.sqrt(smooth((x ** 2).mean(1, keepdims=True), 0.05)); x = x[:len(q)] / (q + rms(x) * 0.1); return np.pad(np.tanh(x / 2.2) * 2.2, ((0, secs(t) - len(x)), (0, 0))) * 0.05

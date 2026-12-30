"""Harvester, ships, flyers, thumper, spice."""
from first import *

def engine(curve): return band(warp(np.tile(speed(load("2148", 16, 12), 1.0), (2, 1)), curve), 24, 1300)
def harvester_step():
    y = blank(4.0); put(y, fade(slide(1.3, 0.34, 60, 1100, 301), 0.4, 0.4), 0.0, -4); put(y, drum(0.3, 24, 700), 1.0, 0); put(y, drum(0.21, 22, 200), 1.03, -3); put(y, iron(2, 0.24, 80, 1600), 1.0, -13); put(y, shape(peak(dust(1.6, 302, 350, 7000)), (0, 0), (0.05, 1), (0.5, 0.4), (1.6, 0)), 1.02, -9)
    return one(warm(room(y, 1.5, 600, 0.2)[:secs(4)], 1.3), 0.05, 1.2)
def harvester_start():
    n = secs(5.5); t = np.arange(n) / SR; k = 0.06 + 0.44 * (1 - np.exp(-np.maximum(t - 0.3, 0) / 1.3)); x = engine(k)[:n]; y = level(x, -15) * env(n, (0, 0), (0.35, 0.25), (3, 1), (5.5, 1)); put(y, iron(4, 0.3, 90, 2000), 0.12, -9); put(y, drum(0.3, 26, 500), 0.3, -7)
    for a in (2.4, 3.5, 4.5): put(y, drum(0.42, 30, 700), a, -12)
    return one(warm(y, 1.3), 0.01, 1.2)
def harvester_stop():
    n = secs(6.5); t = np.arange(n) / SR; k = 0.5 * np.exp(-t / 1.5) + 0.03; x = engine(k)[:n]; y = level(x, -14) * env(n, (0, 1), (1.2, 0.8), (3.4, 0.12), (4.2, 0)); put(y, fade(slide(1.6, 0.3, 60, 700, 311), 0.3, 0.8), 2.0, -7); put(y, drum(0.28, 26, 500), 3.3, -7)
    for i, a in enumerate((3.9, 4.35, 4.95, 5.75)): put(y, iron(i + 2, 0.9, 600, 4000, 0.25), a, -21 - 2 * i) # hot iron ticking as it cools
    return one(room(y, 1.2, 1200, 0.12)[:n], 0.01, 0.8)

def lifters(n, seed, rate=3.0, k=0.35):
    """What holds a ship up: air pressed down in slow beats. Thunder, a purring cat two octaves down, storm wind."""
    p = grains(even(load("0436", 0.4, 0.75), 0.05), secs(6), 0.35, seed, 0.02, 4); p = band(np.tile(speed(p, k), (3, 1))[:n], 24, 420); p = np.tile(p, (int(np.ceil(n / len(p))), 1))[:n]
    x = level(rumble(n, 0.45, seed + 1, 26, 200) * throb(n, rate, 0.75), -18) + level(p * throb(n, rate, 0.4), -20) + level(gale(n, 0.5, seed + 2, 60, 1400) * throb(n, rate, 0.55, 2), -26) + level(band(cloth(6, 0.3, seed + 3), 60, 900)[np.arange(n) % secs(5.9)] * throb(n, rate, 0.8, 3), -31); return x
def carrier(): t = 18.0; n = secs(t + 2); return level(loop(warm(lifters(n, 321), 1.5), 2), -19)
def carrier_rise():
    n = secs(8); t = np.arange(n) / SR; x = lifters(secs(12), 331); y = level(warp(x, np.interp(t, [0, 1.2, 4.5, 8], [0.55, 0.8, 1.25, 1.35]))[:n], -15) * env(n, (0, 0), (1.0, 0.6), (2.2, 1), (4.5, 0.6), (8, 0)); put(y, shape(peak(dust(6, 332, 400, 9000, 0.12)), (0, 0), (0.9, 0.7), (1.6, 1), (3.5, 0.35), (6, 0)), 0.5, -11); put(y, fade(slide(1.2, 0.35, 60, 900, 333), 0.2, 0.6), 0.7, -10); return one(warm(y, 1.3), 0.1, 2)
def carrier_land():
    n = secs(8); t = np.arange(n) / SR; x = lifters(secs(12), 341); b = 4.6; y = level(warp(x, np.interp(t, [0, 3, b, 6.5, 8], [1.25, 1.0, 0.8, 0.4, 0.3]))[:n], -15) * env(n, (0, 0), (2, 0.6), (3.8, 1), (b, 0.8), (6.2, 0.12), (7.2, 0)); put(y, shape(peak(dust(4, 342, 400, 9000, 0.12)), (0, 0), (2.4, 1), (4, 0)), 2.2, -12)
    put(y, drum(0.27, 24, 600), b, -2); put(y, pebble(4, 0.25, 40, 900), b + 0.02, -8); put(y, iron(3, 0.22, 70, 1500), b + 0.05, -14); put(y, shape(peak(band(gale(secs(1.8), 1.3, 343), 900, 9000)), (0, 0), (0.05, 1), (0.5, 0.35), (1.8, 0)), b + 0.7, -17); return one(warm(room(y, 1.8, 900, 0.2)[:n], 1.2), 0.1, 1.2)
def pull_free():
    y = blank(6.5); put(y, fade(slide(3.2, 0.26, 45, 700, 351, 1.2), 0.8, 0.5), 0, -1); g = band(speed(load("3177", 0.15, 1.6), 0.24), 35, 500); put(y, shape(peak(g), (0, 0), (1.0, 0.5), (3.0, 1), (3.3, 0.2), (6, 0)), 0.2, -5); put(y, fade(warm(iron(3, 0.16, 60, 1500), 2.5), 0.05, 0.5), 1.3, -12); put(y, drum(0.25, 24, 420), 3.1, 0)
    put(y, shape(peak(dust(3.4, 352, 350, 9000)), (0, 0), (0.1, 1), (1.2, 0.5), (3.4, 0)), 3.05, -5); put(y, shape(peak(dust(3, 353, 400, 4000)), (0, 0), (2.9, 0.8), (3, 0)), 0.1, -15); return one(warm(room(y, 1.6, 700, 0.18)[:secs(6.5)], 1.3), 0.05, 1.2)
def freighter():
    """Far overhead and too big to see whole."""
    t = 26.0; n = secs(t + 3); x = level(pad(n, (0.2, 0.15), 361, 24, 230), -20) + level(lifters(n, 362, 1.0, 0.22), -21) + level(band(speed(load("3224", 5, 14), 0.4)[:n], 26, 300), -26); return level(loop(warm(room(x, 4, 400, 0.4)[:n], 1.3), 3), -21)
def lander():
    n = secs(8); t = np.arange(n) / SR; x = lifters(secs(11), 371, 6.0, 0.55); b = 3.4; y = level(warp(x, np.interp(t, [0, b, 5], [1.35, 1.0, 0.4]))[:n], -15) * env(n, (0, 0), (1.5, 0.7), (3, 1), (b + 0.2, 0.6), (5, 0)); put(y, shape(peak(dust(3, 372, 500, 9000)), (0, 0), (1.8, 1), (3, 0)), 1.6, -13); put(y, drum(0.36, 28, 700), b, -4); put(y, iron(1, 0.35, 90, 1800), b + 0.03, -14)
    put(y, fade(slide(1.7, 0.5, 90, 1600, 373), 0.2, 0.2), 4.7, -9); put(y, drum(0.45, 32, 800), 6.35, -7); put(y, pebble(9, 0.35, 60, 1500), 6.35, -11); return one(warm(room(y, 1.4, 1100, 0.18)[:n], 1.2), 0.1, 1.0)
def wings(n, rate, k=1.0, seed=5):
    """Wing beats at a rate that may change along the way."""
    w = flaps(); r = R(seed); y = np.zeros((n + SR, 2)); at = 0.0; i = 0
    while at < n / SR: q = speed(w[r.integers(len(w))], k * 2 ** r.uniform(-0.2, 0.1) * (0.82 if i % 2 else 0.95)); p = 0.5 + 0.2 * (1 if i % 2 else -1); put(y, q * np.array([[1 - p, p]]) * 2, at, r.uniform(-2.5, 0)); at += 1 / rate(at); i += 1
    return y[:n]
def scout_fold():
    n = secs(3.4); y = level(wings(n, lambda a: max(17 - 6.2 * a, 2.2), 0.9, 381), -16) * env(n, (0, 0.8), (1.5, 1), (2.4, 0.7), (2.62, 0)); bug = band(grains(even(load("1833", 1.0, 1.7), 0.05), n, 0.4, 382, 0.04, 6), 90, 4000); t = np.arange(n) / SR; put(y, level(warp(np.tile(bug, (2, 1)), 0.8 - 0.22 * t)[:n], -25) * env(n, (0, 1), (2, 0.3), (2.5, 0)))
    put(y, peak(speed(flaps()[2], 0.55)), 2.6, -5); put(y, shape(peak(cloth(0.7, 0.8, 383, 200, 5000)), (0, 1), (0.7, 0)), 2.6, -13); put(y, pebble(6, 0.7, 120, 2500, 0.2), 2.82, -13); return one(y, 0.02, 0.4)
def spice_in():
    """Powder running into a deep stone jar: the jar's own low note comes up as it fills."""
    n = secs(5.5); d = dust(5.5, 391, 1500, 14000, 0.1); e = env(n, (0, 0), (0.25, 1), (3.8, 0.8), (5.0, 0.08), (5.5, 0)); y = level(d, -21) * e; f = np.zeros((n, 2))
    for i, (a, b) in enumerate(((190, 240), (520, 640), (1050, 1250))): f += level(band(dust(5.5, 392 + i, 120, 3000, 0.1), a, b, 0.15), -25 - 3 * i) * env(n, (0, 0.5 + i * 0.2), (4, 1), (5.5, 0))
    return one(room(y + f * e, 1.3, 2500, 0.3)[:n], 0.02, 0.6, -4)
def spice_found():
    n = secs(5.5); y = level(dust(5.5, 401, 3500, 15000, 0.3), -26) * env(n, (0, 0), (1.6, 1), (2.6, 0.5), (3.4, 0.8), (5.5, 0)); w = howl(n, "0155", 1.25, 402, 500, 2600, 10); y += level(w, -26) * env(n, (0, 0), (2, 1), (5.5, 0)); y += level(pad(n, (0.6, 0.45), 403, 90, 900), -32) * env(n, (0, 0), (2.4, 1), (5.5, 0)); return one(room(y, 3.5, 5000, 0.6)[:n], 0.2, 2.0, -5)
ALL = [harvester_step, harvester_start, harvester_stop, carrier, carrier_rise, carrier_land, pull_free, freighter, lander, scout_fold, spice_in, spice_found]

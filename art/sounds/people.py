"""Life in the refuge, the desert people, and the messages that ring."""
from first import *

DROPS = (1.45, 3.05, 4.35, 5.75, 7.25, 8.65, 10.05, 11.55, 12.95, 14.45, 15.85, 17.35)
def drop(i, k=0.6): return peak(tight(band(speed(load("1384", DROPS[i % 12] - 0.05, 0.7), k), 180, 6000)))
def drops(n, times, long=5.0, seed=1):
    """Water falling into a deep jar, a long way down."""
    r = R(seed); y = np.zeros((n, 2))
    for i, a in enumerate(times): p = r.uniform(0.3, 0.7); ring(y, drop(i * 5, r.uniform(0.42, 0.7)) * np.array([[1 - p, p]]) * 2, a, -r.uniform(0, 7))
    z = room(np.concatenate([y, y]), long, 1900, 0.9)[n:2 * n]; return z
def steps(k=0.8, lo=110, hi=4200):
    """Snow gives way under a foot much as sand does. The squeak is filtered out."""
    return [fade(peak(tilt(band(speed(load("2890", max(a - 0.05, 0), 0.5), k), lo, hi), -1.6)), 0.03, 0.15) for a, _ in hits("2890", 0.3, 0.45)]
def bowl(k, t, hi=2500): return peak(fade(tight(band(speed(load("1110", 0.0, min(t * k + 0.5, 29)), k), 60, hi))[:secs(t)], 0.0005, t * 0.5))
def rope(at, t, k=0.6, lo=60, hi=1600): return peak(band(speed(load("3426", at, t * k + 0.05), k), lo, hi)[:secs(t)])
def anvil(i, k, lo, hi, t=1.0): m = hits("3589", 0.3, 0.45); return peak(tight(band(speed(load("3589", m[i % len(m)][0], t * k), k), lo, hi)))

def murmur(t, k=0.9, seed=1, lo=130, hi=2200, size=0.34, name="3515", dense=6):
    """Many people talking. The recording is cut into short pieces laid over each other, so no word survives."""
    n = secs(t); a = grains(even(band(speed(load(name, 8, 85), k), lo, hi), 0.6, 8), n, size, seed, 0.1, dense); return level(np.tanh(level(a, -18) * 3) / 3, -20)
def chant(t, k, seed=1, hi=900):
    """One man's throat singing, an octave down or more, sung by many."""
    n = secs(t); v = band(speed(load("3034", 1.0, 16.5), k), 40, hi); y = np.zeros((n, 2)); r = R(seed)
    for i in range(5): p = r.uniform(0.2, 0.8); y += grains(speed(v, 2 ** r.uniform(-0.012, 0.012)), n, 2.4, seed * 10 + i, 0.003, 4) * np.array([[1 - p, p]])
    return level(even(y, 0.8), -20)

def camp():
    t = 22.0; n = secs(t + 2.5); x = level(murmur(t + 2.5, 0.88, 911, 160, 1700, 0.3, dense=3) * swell(n, 91, 0.12, 0.5), -31) + level(cloth(t + 2.5, 0.6, 912, 80, 2600) * swell(n, 92, 0.05, 0.4) ** 2, -32) + level(gale(n, 0.7, 913, 60, 1800), -34); q = rms(x) * 4; x = loop(np.tanh(x / q) * q, 2.5); m = len(x)
    for a, b, d, g in ((3.1, 18.0, 1.1, -26), (9.4, 26.0, 0.9, -28), (15.2, 33.0, 1.3, -26), (19.6, 40.0, 0.8, -30)): ring(x, fade(rope(b, d, 0.8, 120, 1900), 0.2, 0.4), a, g)
    for a, i in ((6.2, 3), (6.75, 3), (13.1, 7), (17.4, 5)): ring(x, room(pebble(i, 0.9, 200, 3000, 0.2), 0.8, 1500, 0.2), a, -29)
    return level(x, -29)
def crowd():
    """A great city from above: thousands, and the walls between them."""
    t = 26.0; n = secs(t + 3); x = level(murmur(t + 3, 0.8, 921, 110, 1100, 0.4, dense=8) * swell(n, 93, 0.6, 0.2), -24) + level(murmur(t + 3, 0.92, 922, 200, 1500, 0.3, "3346") * swell(n, 94, 0.35, 0.3), -29); x = room(x, 4.2, 900, 1.0)[:n]; x += level(gale(n, 0.5, 923, 40, 500), -34); return level(loop(x, 3), -28)
def market():
    t = 22.0; n = secs(t + 2.5); r = R(93); x = level(murmur(t + 2.5, 0.92, 931, 130, 2800, 0.36, dense=5) * swell(n, 95, 0.6, 0.4), -23) + level(murmur(t + 2.5, 0.88, 932, 130, 2600, 0.5, "3346"), -26); x = loop(x, 2.5); m = len(x); y = np.zeros((m, 2)); s = steps(0.9, 120, 3000); at = 0.3
    while at < t - 0.3:
        w = r.random(); p = r.uniform(0.15, 0.85); q = pebble(r.integers(12), r.uniform(0.9, 1.5), 250, 5000, 0.2) if w < 0.45 else shape(iron(r.integers(8), r.uniform(1.0, 1.6), 400, 5000, 0.3), (0, 1), (0.05, 0.4), (0.3, 0)) if w < 0.6 else s[r.integers(len(s))]
        ring(y, q * np.array([[1 - p, p]]) * 2, at, -21 - r.uniform(0, 7)); at += r.uniform(0.25, 0.9)
    return level(room(np.concatenate([x + y, x + y]), 1.8, 1600, 0.5)[m:2 * m], -26)
def city_night():
    t = 24.0; n = secs(t + 3); x = level(murmur(t + 3, 0.7, 941, 90, 480, 0.6, dense=8) * swell(n, 96, 0.25, 0.15), -36) + level(gale(n, 0.4, 942, 32, 480), -35) + level(pad(n, (0.2, 0.15), 943, 30, 240), -37); x = loop(x, 3); m = len(x); y = np.zeros((m, 2)); s = steps(0.95, 150, 2600)
    for i in range(7): ring(y, s[i * 3 % len(s)] * np.array([[1.3 - 0.12 * i, 0.5 + 0.12 * i]]), 11.0 + 0.64 * i, -20 - abs(i - 3))
    return level(x + room(np.concatenate([y, y]), 3.4, 1500, 0.7)[m:2 * m] * 0.35, -33)

def refuge_air():
    """Sheltered: the wind stays up on the rock, cloth stirs, now and then a drop."""
    t = 26.0; n = secs(t + 3); x = level(howl(n, "0147", 0.36, 801, 60, 800, 40) * swell(n, 81, 0.35, 0.12), -28) + level(gale(n, 0.4, 802, 30, 350), -33) + level(cloth(t + 3, 0.5, 803, 70, 1400) * swell(n, 82, 0.04, 0.35) ** 2, -34); x = loop(x, 3); return level(x + drops(len(x), (4.2, 13.7, 15.1, 22.8), 5, 83) * 0.1, -29)
def hearth():
    t = 24.0; n = secs(t + 2); f = np.concatenate([load("0031", 1, 32), load("0031", 36, 11)]); f = speed(f, 0.85); f = f[:n]; c = band(f, 500, 11000); q = np.sqrt(smooth((c ** 2).mean(1, keepdims=True), 1.0)); c = c[:len(q)] / (q + rms(c)); c = np.tanh(c / 9) * 9; n = len(c)
    x = level(c, -30) + level(band(gale(n, 0.35, 811), 40, 260) * swell(n, 84, 0.5, 0.5), -35) + level(dust(n / SR, 812, 300, 1500, 0.5), -45); return level(loop(x, 2), -29)
def craft():
    """A few people at work in a cave, none of them in a hurry, none of them in time."""
    t = 22.0; n = secs(t); r = R(82); y = np.zeros((n, 2)); at = 0.4
    while at < t - 0.5:
        w = r.random(); p = r.uniform(0.25, 0.75); pan = np.array([[1 - p, p]]) * 2
        if w < 0.45:
            for i in range(r.integers(2, 5)): ring(y, shape(anvil(r.integers(20), 0.62, 200, 3800, 0.6), (0, 1), (0.1, 0.3), (0.6, 0)) * pan, at, -13 - r.uniform(0, 5)); at += r.uniform(0.42, 0.62)
        elif w < 0.75: d = r.uniform(0.5, 1.1); ring(y, fade(slide(d, 1.2, 300, 4000, int(at * 10) + 820, 0.2), 0.12, 0.25) * pan, at, -14); at += d
        else:
            for i in range(r.integers(1, 4)): ring(y, pebble(r.integers(12), 0.7, 150, 3000, 0.25) * pan, at, -16 - r.uniform(0, 4)); at += r.uniform(0.3, 0.5)
        at += r.uniform(0.3, 1.3)
    b = loop(level(howl(secs(t + 2), "0155", 0.35, 829, 50, 600), -20) + level(gale(secs(t + 2), 0.4, 828, 40, 400), -23), 2)[:n]
    z = room(np.concatenate([y, y]), 2.2, 1500, 0.55)[n:2 * n]; return level(level(z, -27) + level(b, -37), -29)
def dew(): t = 18.0; n = secs(t); return level(drops(n, (0.3, 2.9, 4.1, 7.6, 9.0, 12.4, 13.1, 16.2), 6, 84), -31)
def walk_party():
    """Six on soft sand, out of step on purpose."""
    t = 18.0; n = secs(t); r = R(83); s = steps(); puff = [shape(peak(dust(0.3, 832 + i, 500, 6000)), (0, 0), (0.05, 1), (0.3, 0)) for i in range(12)]; y = np.zeros((n, 2))
    for who in range(6):
        at = r.uniform(0, 0.8); p = 0.18 + 0.128 * who; g = -r.uniform(0, 5)
        while at < t - 0.1: ring(y, s[r.integers(len(s))] * np.array([[1 - p, p]]) * 2, at, g - r.uniform(0, 4)); ring(y, puff[r.integers(12)], at + 0.05, g - 13); at += r.uniform(0.62, 0.95) + r.choice([0, 0, 0, 0.5])
    c = loop(cloth(t + 1, 0.7, 831, 150, 3000), 1)[:n]; return level(level(y, -26) + level(c * swell(n, 85, 0.2, 0.6), -39), -28)
def walk_soft():
    """One foot drawn over the sand. A wait. Another, longer. Nothing the worm could count."""
    t = 16.0; n = secs(t); r = R(84); s = steps(0.65, 90, 2600); y = np.zeros((n, 2)); at = 0.5
    while at < t - 1.2: d = r.choice([0.35, 0.6, 0.9]); p = r.uniform(0.4, 0.6); q = shape(peak(dust(d + 0.2, r.integers(900), 350, 5000, 0.1)), (0, 0), (d * 0.4, 1), (d, 0.5), (d + 0.2, 0)); ring(y, q * np.array([[1 - p, p]]) * 2, at, -6); ring(y, s[r.integers(len(s))], at + d, -13); at += d + r.choice([0.4, 0.7, 1.3, 1.9])
    c = loop(level(howl(secs(t + 1), "0155", 0.4, 841, 60, 700), -46), 1)[:n]; return level(level(y, -28) + c, -31)
def wreck():
    y = blank(6.0); d = lambda a, t, k: peak(band(speed(load("0616", a, t * k), k), 90, 4200)); put(y, fade(d(22.0, 1.5, 0.5), 0.1, 0.3), 0.1, -7); put(y, anvil(3, 0.38, 100, 3000), 1.55, -8); put(y, fade(d(31.0, 2.2, 0.42), 0.15, 0.5), 1.9, -6); put(y, fade(warm(iron(4, 0.24, 70, 2400), 2), 0.002, 0.6), 3.7, -4); put(y, drum(0.4, 34, 600), 3.72, -8); put(y, peak(band(speed(load("0359", 1.9, 1.6), 0.5), 150, 6000)), 3.9, -14)
    put(y, shape(peak(dust(2.0, 851, 400, 8000)), (0, 0), (0.1, 1), (2, 0)), 3.8, -11); put(y, level(gale(secs(6), 0.8, 852, 80, 3000), -36)); return one(room(y, 1.6, 1500, 0.18)[:secs(6)], 0.05, 1.0, -3)
def hush():
    """Someone draws breath. Then no one does."""
    y = blank(4.6); b = band(speed(load("2195", 4.0, 1.3), 0.88), 150, 5000); put(y, shape(peak(b), (0, 0), (0.25, 0.5), (0.95, 1), (1.3, 0.05), (1.47, 0)), 0, -5); put(y, shape(peak(band(speed(load("1104", 3.4, 0.8), 0.7), 100, 3500)), (0, 0), (0.1, 1), (1.1, 0)), 1.25, -13); put(y, shape(drum(0.42, 30, 300), (0, 1), (1.5, 0)), 1.45, -12); put(y, shape(peak(dust(2.0, 861, 1500, 8000)), (0, 1), (0.5, 0.25), (2, 0)), 1.5, -25); return one(room(y, 2.6, 900, 0.25)[:secs(4.6)], 0.05, 1.5, -6)
def thumper_set():
    """The stake goes in, and the spring is wound."""
    y = blank(4.4)
    for a, i, g in ((0.05, 2, -3), (0.6, 7, -5)): put(y, shape(anvil(i, 0.5, 120, 3200, 0.5), (0, 1), (0.08, 0.3), (0.4, 0)), a, g - 4); put(y, drum(0.6, 45, 700), a, g); put(y, shape(peak(dust(0.5, 871, 400, 6000)), (0, 1), (0.5, 0)), a, g - 9)
    at = 1.35; k = hits("0795", 0.35, 0.5)
    for i in range(13): put(y, shape(iron(i % 3 + 3, 1.25, 500, 5000, 0.2), (0, 1), (0.02, 0.4), (0.1, 0)), at, -7 + 0.3 * i); put(y, shape(pebble(i % 4, 1.2, 300, 4000, 0.1), (0, 1), (0.1, 0)), at + 0.012, -12); put(y, shape(peak(tight(band(speed(load("0795", k[i % len(k)][0], 0.12), 0.45), 300, 7000))), (0, 1), (0.06, 0.4), (0.2, 0)), at, -9 + 0.3 * i); at += 0.125 + 0.009 * i
    put(y, fade(rope(2.0, 2.0, 0.7, 90, 1400), 0.3, 0.3), 1.4, -17); put(y, shape(iron(2, 0.7, 200, 3500, 0.4), (0, 1), (0.3, 0)), at + 0.1, -7); return one(room(y, 0.8, 1500, 0.1)[:secs(4.4)], 0.002, 0.6, -4)
def weave():
    """Two looms: the comb falls, the thread draws, wood gives a little."""
    t = 19.2; n = secs(t); r = R(87); y = np.zeros((n, 2))
    for p, step, off in ((0.33, 1.6, 0.0), (0.68, 1.92, 0.7)):
        pan = np.array([[1 - p, p]]) * 2
        for i in range(int(round(t / step))):
            a = i * step + off + r.uniform(-0.05, 0.05); ring(y, shape(drum(1.15 + 0.1 * r.random(), 120, 1600)[:secs(0.2)], (0, 1), (0.2, 0)) * pan, a, -8 - r.uniform(0, 3)); ring(y, shape(pebble(r.integers(9), 0.8, 250, 3000, 0.12), (0, 1), (0.12, 0)) * pan, a, -17)
            ring(y, shape(peak(band(speed(load("1104", r.choice([0.3, 1.3, 2.4, 4.4]), 0.6), 0.9), 300, 6500)), (0, 0), (0.15, 1), (0.6, 0)) * pan, a + step * 0.42, -17 - r.uniform(0, 3))
            if r.random() < 0.4: ring(y, fade(rope(r.uniform(16, 40), 0.6, 0.9, 120, 1800), 0.1, 0.25) * pan, a + step * 0.7, -17)
    return level(room(np.concatenate([y, y]), 1.3, 1200, 0.3)[n:2 * n], -28)
def mount():
    """The hook bites between two rings, the rope sings, and the ground begins to carry you."""
    y = blank(7.0); w = secs(7); put(y, level(slide(7, 0.32, 30, 500, 881, 1.4), -18) * env(w, (0, 0.25), (2.6, 0.5), (4.5, 1), (6, 0.8), (7, 0))); put(y, level(gale(w, 1.0, 882, 100, 6000), -24) * env(w, (0, 0.1), (2.5, 0.3), (5, 1), (7, 0))); put(y, level(dust(7, 883, 500, 9000), -27) * env(w, (0, 0.3), (4, 1), (7, 0)))
    for a, i, g in ((0.5, 2, -5), (1.7, 5, -4)): put(y, fade(iron(i, 0.6, 180, 4500, 0.6), 0.001, 0.3), a, g); put(y, drum(0.5, 40, 800), a + 0.01, g - 3); put(y, fade(rope(4.0 + a * 3, 1.3, 0.55, 80, 1800), 0.1, 0.5), a + 0.15, g - 2)
    return one(warm(y, 1.3), 0.1, 1.4, -2)

def note(): y = blank(3.2); put(y, bowl(0.42, 3.2, 1700), 0, -3); put(y, shape(pebble(3, 0.8, 200, 2500, 0.12), (0, 1), (0.12, 0)), 0, -13); return one(room(y, 1.8, 1200, 0.15)[:secs(3.2)], 0.0005, 1.5, -8)
def friend():
    y = blank(4.0)
    for a, k, g in ((0, 0.42, -4), (0.42, 0.63, -7)): put(y, bowl(k, 3.4, 2200), a, g)
    return one(room(y, 2.2, 1500, 0.2)[:secs(4)], 0.0005, 1.8, -8)
def milestone():
    """One blow in a hall too large to see the end of, and out of it something like voices."""
    n = secs(11); y = blank(11); put(y, drum(0.3, 24, 700), 0.02, 3); put(y, drum(0.2, 22, 200), 0.03, 1); g = band(speed(load("1485", 0.1, 4.0), 0.24), 60, 1800); put(y, shape(peak(g), (0, 0.6), (0.5, 1), (4, 0.4), (10.5, 0)), 0.02, -7)
    v = level(chant(11, 0.5, 6, 1100), -20) + level(chant(11, 0.375, 7, 800), -22) + level(pad(n, (0.27, 0.36), 891, 45, 600), -26)
    put(y, v * env(n, (0, 0), (1.2, 0.3), (4.2, 1), (6.5, 0.7), (11, 0)), 0, -6); put(y, drum(0.3, 24, 600), 4.3, -11); return one(warm(room(y, 6, 900, 0.5)[:n], 1.2), 0.001, 3.5, -1.5)
def folk_come():
    """A few feet in the sand, and they stop. Two stones struck together, twice: they are here, and they are not hiding it."""
    y = blank(6.0); s = steps(0.72, 100, 3200); r = R(89); at = 0.1
    for i in range(8): put(y, s[r.integers(len(s))] * np.array([[0.7 + 0.05 * i, 1.2 - 0.05 * i]]), at, -15 + 0.6 * i); at += r.uniform(0.26, 0.42)
    at += 0.45
    for a, i, g in ((0, 3, -3), (0.3, 3, -5)): put(y, shape(pebble(i, 1.15, 350, 6000, 0.2), (0, 1), (0.04, 0.4), (0.2, 0)), at + a, g); put(y, shape(drum(1.5, 200, 1500)[:secs(0.1)], (0, 1), (0.1, 0)), at + a, g - 8)
    return one(room(y, 3.0, 2200, 0.3)[:secs(6)], 0.02, 1.2, -5)
def trust():
    """A bowl begins to sing under a wet finger."""
    n = secs(8); y = blank(8); b = band(speed(load("1109", 1.0, 5.5), 0.5), 60, 1500)[:n]; put(y, shape(peak(b), (0, 0), (2.5, 0.6), (4.5, 1), (8, 0)), 0, -5); put(y, shape(peak(band(speed(load("1109", 1.0, 5.5), 0.75), 60, 1500)), (0, 0), (2, 1), (5, 0)), 2.2, -12); put(y, drum(0.42, 30, 500), 0.05, -9); put(y, level(chant(8, 0.5, 8, 700), -31) * env(n, (0, 0), (4, 1), (8, 0))); return one(room(y, 4, 1300, 0.35)[:n], 0.01, 2.5, -5)
def wronged():
    """Two notes that don't agree, a door of stone, and water running away."""
    n = secs(6.5); y = blank(6.5); put(y, bowl(0.3, 5, 900), 0, -5); put(y, bowl(0.318, 5, 900), 0.06, -6); put(y, drum(0.34, 28, 500), 0, -4); put(y, pebble(5, 0.3, 50, 900), 0.02, -9); at = 1.6
    for i in range(9): put(y, room(drop(i, 0.75 - 0.03 * i), 3, 1500, 0.5), at, -15 - i * 1.3); at += 0.16 + 0.05 * i
    return one(room(y, 3.5, 800, 0.35)[:n], 0.001, 2.5, -5)
ALL = [camp, crowd, market, city_night, refuge_air, hearth, craft, dew, walk_party, walk_soft, wreck, hush, thumper_set, weave, mount, note, friend, milestone, folk_come, trust, wronged]

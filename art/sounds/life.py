"""People and what they do: wells, convoys, the desert people."""
from first import *

def wells():
    """A stone scoop breathing the wind in, and far below a little water."""
    t = 21.0; n = secs(t + 3); b = np.arange(n) / SR; g = (0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * b / 7.0 - 1.5)) ** 1.3)[:, None]; w = howl(n, "0147", 0.5, 701, 110, 1500, 30); y = level(w * g, -22)
    for i, f in enumerate((118, 236, 351)): y += level(band(gale(n, 0.7, 702 + i, 60, 900), f * 0.94, f * 1.06, 0.12) * g, -25 - 4 * i)
    x = room(y, 3.2, 900, 0.5)[:n]; x = loop(x, 3); from people import drops
    return level(x + drops(len(x), (3.4, 4.0, 9.8, 11.0, 11.5, 16.5, 19.2), 4.5, 77) * 0.35, -25)
def hook():
    """Two great clamps, and then the rope takes the weight."""
    y = blank(5.0)
    for a, i, k, g in ((0.1, 2, 0.26, -3), (0.72, 5, 0.23, -1)): put(y, iron(i, k, 60, 2600, 0.8), a, g); put(y, iron(i + 1, k * 1.9, 200, 4000, 0.4), a + 0.012, g - 12); put(y, drum(0.34, 28, 700), a, g - 2)
    ch = load("0359", 1.9, 2.2); put(y, fade(peak(band(speed(ch, 0.38), 120, 5000)), 0.02, 0.8), 0.8, -11); put(y, fade(peak(band(speed(load("3426", 4.0, 2.0), 0.5), 60, 1600)), 0.3, 1.2), 1.1, -8); put(y, fade(slide(2.8, 0.55, 110, 1500, 711, 1.6, 0.03), 0.5, 1.2), 1.15, -12); put(y, fade(peak(band(speed(load("1133", 3, 1.3), 0.42), 150, 3500)), 0.3, 1.4), 1.2, -17); put(y, fade(warm(iron(3, 0.13, 50, 900), 2), 0.3, 1.5), 1.2, -11); return one(warm(room(y, 2.0, 1300, 0.22)[:secs(5)], 1.3), 0.004, 1.2)
def convoy():
    """Sledges over sand, hauled in short uneven pulls, so there is no beat for a worm to follow."""
    t = 18.0; n = secs(t + 2); r = R(72); g = np.zeros(n); at = 0.0
    while at < t + 2: d = r.uniform(0.7, 1.15); a = secs(at); k = min(secs(d), n - a); g[a:a + k] += np.interp(np.arange(k) / SR, [0, 0.18, d * 0.65, d], [0, 1, 0.6, 0]) * r.uniform(0.6, 1); at += d + r.choice([0.12, 0.3, 0.3, 0.75])
    g = smooth((0.3 + 0.7 * g)[:, None], 0.08); x = level(dust(t + 2, 721, 450, 7000, 0.1) * g, -25) + level(dust(t + 2, 722, 180, 900, 0.3) * g, -30) + level(slide(t + 2, 0.9, 130, 1500, 723, 0.3) * g ** 1.5, -36) + level(cloth(t + 2, 0.8, 724, 200, 3500) * (0.3 + 0.7 * np.roll(g, 9000, 0)), -37); return level(loop(x, 2), -27)
def dig_in():
    """Hands and boards in the sand, quickly, and cloth pulled over."""
    y = blank(4.6); r = R(73); at = 0.05
    for i in range(6): d = r.uniform(0.3, 0.42); put(y, shape(peak(dust(d + 0.25, 731 + i, 350, 7000, 0.07)), (0, 0), (0.07, 1), (d * 0.6, 0.7), (d, 0.15), (d + 0.25, 0)) * np.array([[1.1, 0.8]] if i % 2 else [[0.8, 1.1]]), at, -4 - r.uniform(0, 3)); put(y, drum(0.8, 60, 500)[:secs(0.2)] * env(secs(0.2), (0, 1), (0.2, 0)), at + 0.05, -17); at += d + r.uniform(0.08, 0.2)
    put(y, shape(peak(cloth(1.0, 0.65, 738, 120, 3500)), (0, 0), (0.25, 1), (1, 0)), at - 0.15, -6); put(y, shape(peak(dust(1.2, 739, 300, 3000)), (0, 0), (0.1, 1), (1.2, 0)), at + 0.45, -9); return one(y, 0.02, 0.6, -4)
def tent_air():
    """Under the sand while the storm goes over: everything far and dull, and a thin draught through the tube."""
    t = 22.0; n = secs(t + 3); s = level(gale(n, 0.45, 741, 26, 210) * swell(n, 74, 0.5, 0.25), -20) + level(rumble(n, 0.35, 742, 24, 110), -23); b = np.arange(n) / SR; g = (0.25 + 0.75 * (0.5 + 0.5 * np.sin(2 * np.pi * b / 5.0)) ** 2)[:, None]
    for i, f in enumerate((310, 935)): s += level(band(howl(n, "0155", 0.9, 743 + i, 150, 2600), f * 0.96, f * 1.04, 0.1) * g, -36 - 7 * i)
    s += level(cloth(t + 3, 0.5, 746, 100, 1200) * swell(n, 75, 0.05, 0.3) ** 2, -38) + level(dust(t + 3, 747, 1500, 6000) * swell(n, 76, 0.02, 0.3) ** 3, -47); return level(loop(s, 3), -25)
def folk_door():
    """A door of rock that has been opened for a thousand years, and is meant not to be heard."""
    y = blank(5.5); put(y, pebble(2, 0.4, 60, 1200), 0.05, -12); put(y, slide(2.9, 0.4, 50, 1300, 751, 0.9) * env(secs(2.9), (0, 0), (0.6, 0.8), (2.2, 1), (2.9, 0)), 0.2, 2); put(y, shape(peak(dust(3.2, 752, 600, 7000)), (0, 0), (0.6, 1), (3.2, 0)), 0.3, -16); put(y, drum(0.4, 30, 500), 3.0, -5); put(y, pebble(6, 0.3, 45, 900), 3.0, -9)
    a = howl(secs(2.6), "0155", 0.4, 753, 60, 600); put(y, level(a, -26) * env(len(a), (0, 0), (1, 1), (2.6, 0)), 2.7); return one(room(y, 3.4, 700, 0.4)[:secs(5.5)], 0.02, 1.6, -4)
def tower_call():
    """The spotters on the watch tower: two short calls on a horn, across the whole city."""
    h = load("0261", 0.9, 3.0); y = blank(5.0)
    for a, d, k, g in ((0.05, 0.5, 0.93, 0), (1.05, 1.2, 0.93, 0)): q = band(speed(h, k), 90, 2600)[:secs(d)]; put(y, level(q, -16) * env(len(q), (0, 0), (0.06, 1), (d - 0.18, 0.85), (d, 0)), a, g)
    return one(room(y, 3.0, 1200, 0.28, 0.06)[:secs(5)], 0.01, 1.8, -5)
def teeth():
    """The tooth of a worm lifted out of the sand: long, hard, almost glass."""
    y = blank(3.0); put(y, shape(peak(dust(1.6, 771, 600, 9000)), (0, 0), (0.3, 1), (0.85, 0.35), (1.3, 0)), 0, -14); put(y, fade(slide(0.6, 1.3, 400, 5000, 772, 0.2), 0.1, 0.2), 0.4, -13)
    for a, i, k, g in ((1.05, 3, 1.6, -7), (1.14, 6, 2.0, -11), (1.42, 8, 1.35, -10)): put(y, pebble(i, k, 500, 8000, 0.25), a, g); put(y, shape(iron(i, 1.7, 900, 8000, 0.8), (0, 1), (0.6, 0)), a, g - 9)
    return one(room(y, 1.6, 4000, 0.22)[:secs(3)], 0.02, 0.8, -5)
def lost():
    """A fall of sand. Nothing. Then one low note, far off."""
    y = blank(7.0); put(y, shape(peak(dust(1.6, 781, 250, 6000)), (0, 0), (0.05, 1), (0.4, 0.5), (1.6, 0)), 0, -6); put(y, drum(0.4, 30, 400), 0.03, -8); h = speed(load("0261", 0.5, 4.0), 0.33); h = band(h, 36, 420)[:secs(4.2)]; z = blank(4.8); put(z, level(h, -20) * env(len(h), (0, 0), (0.9, 1), (2.2, 0.7), (4.2, 0))); put(y, room(z, 5, 500, 0.9)[:secs(4.8)], 2.2); return one(y, 0.004, 2.0, -4)
ALL = [wells, hook, convoy, dig_in, tent_air, folk_door, tower_call, teeth, lost]

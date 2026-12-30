"""Building, and the menus: all of it stone, sand and dark metal."""
from first import *

def settle(y, at, k, gain, seed=1):
    """A slab comes to rest: a dull blow, stone on stone, a breath of sand."""
    put(y, drum(k, 28, 800), at, gain); put(y, pebble(seed, k * 0.75, 50, 1800), at + 0.008, gain - 6); put(y, pebble(seed + 5, k * 1.1, 120, 3000, 0.3), at + 0.03, gain - 13); put(y, shape(peak(dust(0.9, seed + 400, 500, 8000)), (0, 0), (0.03, 1), (0.25, 0.35), (0.9, 0)), at + 0.02, gain - 13)
def road():
    y = blank(2.2); put(y, fade(slide(0.75, 0.75, 110, 2600, 411), 0.08, 0.12), 0, 2); settle(y, 0.72, 0.6, -3, 2); put(y, fade(slide(0.35, 0.85, 130, 2600, 412), 0.05, 0.08), 0.95, 0); settle(y, 1.26, 0.7, -7, 4); return one(room(y, 0.9, 1300, 0.12)[:secs(2.2)], 0.01, 0.5)
def zone():
    y = blank(1.1); put(y, shape(peak(dust(1.0, 421, 900, 9000, 0.1)), (0, 0), (0.12, 0.7), (0.4, 1), (0.95, 0)), 0, -3); put(y, shape(peak(dust(1.0, 422, 250, 1200, 0.2)), (0, 0), (0.3, 1), (0.9, 0)), 0, -13); return one(y, 0.02, 0.2, -5)
def place():
    y = blank(3.0); settle(y, 0.04, 0.36, 0, 3); put(y, pebble(8, 0.22, 35, 700, 0.6), 0.05, -5); put(y, shape(peak(dust(2.6, 431, 400, 6000)), (0, 0), (0.08, 1), (0.7, 0.3), (2.6, 0)), 0.06, -15); return one(warm(room(y, 1.8, 700, 0.2)[:secs(3)], 1.2), 0.002, 1.0)
def rise():
    y = blank(6.0); g = env(secs(4.4), (0, 0), (0.5, 0.7), (3.8, 1), (4.3, 0.8), (4.4, 0)); put(y, slide(4.4, 0.3, 40, 900, 441, 1.2) * g, 0, -3); put(y, slide(4.4, 0.62, 200, 2600, 442, 0.4) * g, 0, -13); put(y, shape(peak(dust(5.6, 443, 400, 9000)), (0, 0), (0.6, 0.6), (3.5, 1), (4.4, 0.7), (5.6, 0)), 0.1, -13); put(y, rumble(secs(5), 0.35, 444, 24, 90) * env(secs(5), (0, 0), (1, 1), (4.2, 1), (5, 0)), 0, -6); settle(y, 4.36, 0.32, 3, 6); return one(warm(room(y, 1.8, 700, 0.18)[:secs(6)], 1.3), 0.1, 1.0)
def clear():
    y = blank(5.0); r = R(45); put(y, fade(slide(1.2, 0.36, 50, 1200, 451), 0.1, 0.5), 0, 0); put(y, drum(0.3, 24, 500), 0.55, -3)
    for i in range(22): put(y, pebble(i, r.uniform(0.3, 0.8), 70, 3500), 0.4 + 2.3 * r.random() ** 1.5, -8 - 9 * r.random())
    put(y, shape(peak(dust(4.4, 452, 350, 8000)), (0, 0), (0.6, 1), (1.6, 0.6), (4.4, 0)), 0.4, -6); return one(warm(room(y, 1.5, 700, 0.15)[:secs(5)], 1.2), 0.05, 1.2)
def refuge_place():
    """Heavy cloth drawn tight, a stake pushed into sand. Quiet: the worm listens."""
    y = blank(2.4); c = cloth(0.9, 0.7, 461, 150, 4000); put(y, shape(peak(c), (0, 0), (0.3, 0.5), (0.62, 1), (0.7, 0.1), (0.9, 0)), 0, -7); put(y, peak(speed(flaps()[3], 0.6)), 0.6, -7)
    for a, g in ((1.05, -5), (1.5, -7)): put(y, drum(0.85, 60, 900), a, g); put(y, shape(peak(dust(0.3, 462, 500, 6000)), (0, 1), (0.3, 0)), a, g - 9)
    return one(y, 0.02, 0.5, -5)
def refuse(): y = blank(0.8); put(y, drum(0.95, 70, 700)[:secs(0.25)] * env(secs(0.25), (0, 1), (0.08, 0.5), (0.25, 0)), 0, -3); put(y, shape(pebble(5, 0.5, 100, 1500, 0.25), (0, 1), (0.2, 0)), 0.003, -6); put(y, drum(0.88, 70, 600)[:secs(0.2)] * env(secs(0.2), (0, 1), (0.2, 0)), 0.13, -9); return one(y, 0.001, 0.2, -5)

def hover(): y = blank(0.25); put(y, shape(peak(dust(0.2, 471, 1500, 9000, 0.05)), (0, 0), (0.03, 1), (0.16, 0)), 0, -6); put(y, shape(pebble(2, 1.5, 700, 6000, 0.05), (0, 1), (0.05, 0)), 0.02, -13); return one(y, 0.002, 0.05, -16)
def tile(d, k, seed, thud): y = blank(d + 0.55); put(y, fade(slide(d, k, 140, 3200, seed, 0.25), 0.05, 0.07), 0, -1); put(y, drum(0.8, 60, 700)[:secs(0.4)] * env(secs(0.4), (0, 1), (0.4, 0)), d - 0.04, thud); put(y, shape(pebble(seed, 0.7, 150, 3000, 0.2), (0, 1), (0.2, 0)), d - 0.04, thud - 5); return one(room(y, 0.6, 1500, 0.12)[:len(y)], 0.01, 0.25, -8)
def open(): return tile(0.45, 0.95, 481, -13)
def close(): return tile(0.3, 0.8, 482, -5)
def tool(): y = blank(0.6); put(y, shape(iron(3, 1.5, 500, 6000, 0.4), (0, 1), (0.04, 0.35), (0.3, 0)), 0.02, -9); put(y, shape(pebble(7, 0.9, 200, 4000, 0.15), (0, 1), (0.15, 0)), 0, -5); return one(room(y, 0.4, 2500, 0.12)[:secs(0.6)], 0.001, 0.25, -9)
def pause(): y = blank(1.2); put(y, shape(pebble(3, 0.6, 120, 2500, 0.2), (0, 1), (0.2, 0)), 0, -4); t = np.arange(secs(0.8)) / SR; put(y, warp(np.tile(slide(1.2, 0.6, 60, 700, 491), (2, 1)), np.exp(-t / 0.35) + 0.05)[:secs(0.8)] * env(secs(0.8), (0, 1), (0.8, 0)), 0.0, -2); return one(room(y, 0.9, 900, 0.15)[:secs(1.2)], 0.001, 0.4, -9)
def warn():
    y = blank(4.0)
    for a, k, g in ((0, 0.46, 0), (0.62, 0.42, -1)): put(y, drum(k, 34, 900), a, g); put(y, drum(k * 0.6, 26, 200), a, -4 + g); put(y, pebble(4, 0.4, 80, 1200, 0.3), a, -15)
    return one(warm(room(y, 3.4, 800, 0.4)[:secs(4)], 1.2), 0.001, 1.8, -3)
def cargo(): y = blank(2.2); put(y, fade(slide(0.6, 0.6, 100, 1800, 501), 0.1, 0.1), 0, -5); put(y, iron(2, 0.55, 120, 2800, 0.5), 0.6, -6); settle(y, 0.62, 0.55, -4, 8); put(y, iron(6, 0.8, 250, 3500, 0.3), 0.98, -13); return one(room(y, 1.4, 1500, 0.18)[:secs(2.2)], 0.02, 0.6, -4)
ALL = [road, zone, place, rise, clear, refuge_place, refuse, hover, open, close, tool, pause, warn, cargo]

"""The worm, without a voice: only sand, stone and weight."""
from first import *

def worm_far():
    """More felt than heard. It comes and goes, so nobody is sure."""
    t = 20.0; n = secs(t + 3); g = swell(n, 31, 0.12, 0.3); x = level(rumble(n, 0.32, 601, 22, 85) * g, -18) + level(slide(t + 3, 0.2, 26, 130, 602, 2.0) * g, -21) + level(dust(t + 3, 603, 1500, 8000) * g ** 3, -47); return level(loop(warm(x, 1.4), 3), -22)
def worm_collapse():
    """The ground lets go and runs down into a hole."""
    y = blank(7.0); r = R(61); put(y, drum(0.22, 22, 300), 0.35, 0); put(y, rumble(secs(6), 0.3, 611, 22, 110) * env(secs(6), (0, 0), (0.5, 1), (2.5, 0.6), (6, 0)), 0.1, 5); put(y, shape(peak(dust(6.6, 612, 300, 9000, 0.12)), (0, 0), (0.45, 0.8), (1.6, 1), (3.5, 0.5), (6.6, 0)), 0.1, -4)
    d = secs(5); t = np.arange(d) / SR; put(y, level(warp(np.tile(slide(4, 0.45, 40, 900, 613, 1.0), (2, 1)), 1.0 - 0.13 * t)[:d], -16) * env(d, (0, 0), (0.6, 1), (5, 0)), 0.3, 0)
    put(y, shape(peak(band(speed(load("3177", 0.15, 1.6), 0.2), 28, 420)), (0, 0), (2, 0.8), (5, 1), (6.5, 0)), 0.8, -9)
    for i in range(14): put(y, pebble(i, r.uniform(0.25, 0.6), 60, 1500), 0.5 + 3.5 * r.random(), -15 - 7 * r.random())
    return one(warm(room(y, 2.0, 500, 0.2)[:secs(7)], 1.3), 0.05, 2.0)
def worm_sink():
    n = secs(9); t = np.arange(n) / SR; y = level(warp(np.tile(slide(6, 0.36, 28, 700, 621, 1.6), (2, 1)), 1.05 * np.exp(-t / 7))[:n], -16) * env(n, (0, 0), (0.6, 1), (4, 0.6), (7.5, 0)); y += rumble(n, 0.33, 622, 22, 90) * env(n, (0, 0), (0.6, 1.2), (4, 0.6), (7, 0)); put(y, shape(peak(dust(9, 623, 400, 9000, 0.14)), (0, 0), (0.7, 1), (3.5, 0.45), (6, 0.12), (8.8, 0)), 0, -9); put(y, drum(0.2, 22, 160), 5.4, -11); return one(warm(room(y, 2.4, 400, 0.2)[:n], 1.3), 0.2, 2.0)
def worm_call():
    """Far away, a whole dune hums. Real dunes do this: sliding sand that finds one low note."""
    n = secs(9); y = np.zeros((n, 2))
    for i, (f, g) in enumerate(((74, 0), (77.5, -3), (148, -13), (222, -22))):
        s = band(slide(9, 0.5, 40, 600, 631 + i, 1.0), f * 0.965, f * 1.035, 0.08); t = np.arange(n) / SR; y += level(warp(np.tile(s, (2, 1)), 1 + 0.05 * np.sin(np.pi * t / 9) - 0.012 * t)[:n], -18 + g)
    y *= env(n, (0, 0), (2.8, 1), (4.5, 0.85), (7.5, 0.1), (9, 0)); y += level(dust(9, 636, 300, 2500), -44) * env(n, (0, 0), (3, 1), (9, 0)); return one(room(y, 5, 500, 0.9)[:n], 0.3, 2.5, -4)
def sand_tremble():
    """Grains dancing on the ground, faster and faster."""
    n = secs(4.5); r = R(64); y = np.zeros((n, 2)); g = peak(dust(6, 641, 1200, 12000, 0.03)); at = 0.05
    while at < 4.2: k = secs(0.03); a = r.integers(0, len(g) - k); q = g[a:a + k] * np.exp(-np.arange(k) / SR / 0.007)[:, None] * r.uniform(0.35, 1); p = r.uniform(0.25, 0.75); put(y, q * np.array([[1 - p, p]]) * 2, at); at += r.uniform(0.6, 1.4) / np.interp(at, [0, 3, 4.2], [18, 42, 30])
    y *= env(n, (0, 0.1), (2.9, 1), (4.2, 0.1), (4.5, 0)); y = level(y, -26); y += level(rumble(n, 0.34, 642, 24, 95) * throb(n, 14, 0.5), -24) * env(n, (0, 0), (2.9, 1), (4.5, 0)); return one(y, 0.02, 0.4, -5)
def worm_ride():
    """On its back: the same weight as below, but in the open wind, with sand breaking over the rings."""
    t = 20.0; n = secs(t + 3); k = throb(n, 0.8, 0.45, 2); x = level(slide(t + 3, 0.34, 30, 500, 651, 1.4) * k, -19) + level(rumble(n, 0.42, 652, 24, 130), -21) + level(gale(n, 1.0, 653, 90, 7000) * swell(n, 33, 0.6, 0.3), -23) + level(dust(t + 3, 654, 600, 10000, 0.12) * throb(n, 0.8, 0.8, 3), -25) + level(slide(t + 3, 0.7, 180, 1800, 655, 0.4) * k ** 2, -29); return level(loop(warm(x, 1.5), 3), -18)
ALL = [worm_far, worm_collapse, worm_sink, worm_call, sand_tremble, worm_ride]

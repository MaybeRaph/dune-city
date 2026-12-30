"""Winds, storms and the air of places."""
from first import *

def wind_night():
    t = 26.0; n = secs(t + 3); x = level(gale(n, 0.45, 101, 35, 700), -34) * swell(n, 1, 0.45, 0.1); x += level(howl(n, "0155", 0.33, 102, 60, 500), -42) * swell(n, 2, 0.1, 0.1); x += level(dust(t + 3, 103, 3000, 10000, 0.25) * swell(n, 4, 0.02, 0.15) ** 2, -56); return level(loop(x, 3), -33)
def wind_rock():
    t = 20.0; n = secs(t + 2.5); x = level(howl(n, "0147", 0.42, 111, 90, 1300, 10) * swell(n, 6, 0.3, 0.2), -22) + level(howl(n, "0155", 0.55, 112, 70, 700) * swell(n, 7, 0.15, 0.15), -23); x = room(x, 2.2, 1200, 0.5)[:n]; x += level(gale(n, 0.7, 113, 40, 900), -32); return level(loop(x, 2.5), -25)
def sand_hiss():
    t = 15.0; n = secs(t + 2); x = level(dust(t + 2, 121, 1800, 12000, 0.14) * swell(n, 8, 0.25, 0.4), -24) + level(dust(t + 2, 122, 700, 3000, 0.3) * swell(n, 9, 0.3, 0.3), -34); return level(loop(x, 2), -31)
def dry_wind():
    t = 20.0; n = secs(t + 2.5); g = swell(n, 10, 0.4, 0.3); x = level(tilt(gale(n, 1.05, 131, 70, 9000), 1.0) * g, -20) + level(howl(n, "0147", 0.8, 132, 200, 3500, 20) * g ** 2, -28) + level(dust(t + 2.5, 133, 900, 11000, 0.12) * g ** 2, -25); return level(loop(x, 2.5), -23)
def planet():
    """High above everything: hardly more than a pressure in the ears."""
    t = 30.0; n = secs(t + 4); x = level(pad(n, (0.15, 0.1), 141, 26, 260), -20) * swell(n, 11, 0.55, 0.08) + level(band(speed(load("3224", 20, 12), 0.33)[:n], 28, 220), -27) + level(howl(n, "0155", 0.22, 142, 50, 420), -31) * swell(n, 12, 0.2, 0.1); return level(loop(room(x, 5, 500, 0.5)[:n], 4), -25)
def storm(n, seed):
    g = swell(n, seed, 0.45, 0.3); return level(gale(n, 0.72, seed, 35, 6000) * g, -17) + level(howl(n, "0155", 0.8, seed + 1, 150, 2600) * g ** 2, -25) + level(howl(n, "0147", 0.6, seed + 2, 200, 2200, 30) * swell(n, seed + 3, 0.1, 0.25), -28) + level(dust(n / SR, seed + 4, 700, 11000, 0.1) * (0.35 + 0.65 * g ** 2), -22) + level(rumble(n, 0.35, seed + 5, 24, 130), -20)
def storm_far():
    t = 24.0; n = secs(t + 3); x = level(gale(n, 0.3, 151, 24, 320) * swell(n, 13, 0.6, 0.12), -19) + level(rumble(n, 0.3, 152, 24, 110), -20) + level(slide(t + 3, 0.22, 30, 260, 153, 2.0) * swell(n, 14, 0.3, 0.2), -25) + level(dust(t + 3, 154, 250, 1500, 0.4), -39); return level(loop(warm(x, 1.3), 3), -21)
def storm_in(): t = 26.0; n = secs(t + 3); return level(loop(warm(storm(n, 161), 1.6), 3), -16)
def storm_arrive():
    """The wall comes in, strikes the stone, and does not stop."""
    n = secs(9); s = storm(n, 171); b = 3.2; low = band(s, 20, 420); g = env(n, (0, 0.05), (2.0, 0.25), (b, 0.8), (b + 0.12, 1), (5, 0.8), (7, 0.5), (9, 0)); o = env(n, (0, 0), (2.2, 0.15), (b, 1), (9, 1)); y = level(low * (1 - o) + s * o, -16) * g
    put(y, drum(0.24, 24, 420), b, -5); put(y, shape(peak(dust(3.0, 172, 500, 11000)), (0, 0), (0.04, 1), (0.6, 0.4), (3, 0)), b - 0.03, -10); r = R(17)
    for i in range(16): put(y, pebble(i, r.uniform(0.4, 1.0), 200, 6000, 0.3), b + 0.05 + 2.4 * r.random() ** 1.6, -17 - 8 * r.random())
    return one(warm(y, 1.4), 0.3, 2.5)
def storm_end():
    n = secs(9); s = storm(n, 181); o = env(n, (0, 1), (2.5, 0.5), (6, 0)); y = level(s * o + band(s, 30, 500) * (1 - o), -17) * env(n, (0, 0), (0.4, 1), (2.5, 0.5), (5, 0.12), (8, 0.02), (9, 0)); put(y, shape(peak(dust(7, 182, 1500, 11000, 0.1)), (0, 0), (1.5, 0.5), (3.5, 0.35), (6.8, 0)), 1.6, -21); return one(y, 0.3, 1.5, -3)

def ship_hall():
    t = 24.0; n = secs(t + 3); x = level(band(speed(load("3224", 50, 14), 0.5)[:n], 32, 420), -24) + level(howl(n, "0147", 0.3, 201, 60, 700, 5), -31); y = np.zeros((n, 2)); r = R(20)
    for at, i, k in ((3, 1, 0.3), (9.5, 4, 0.22), (17, 2, 0.35), (22, 6, 0.26)): put(y, iron(i, k, 90, 1500, 0.7), at, -12 - 4 * r.random())
    put(y, fade(slide(3.5, 0.34, 80, 900, 202), 1.2, 1.8), 12.0, -4); put(y, fade(slide(2.5, 0.42, 90, 1100, 203), 0.8, 1.4), 19.5, -8); x += level(room(y, 6.5, 1300, 1.2)[:n], -29); return level(loop(x, 3), -25)
def citadel():
    t = 28.0; n = secs(t + 4); x = level(pad(n, (0.24, 0.16), 211, 32, 330), -22) * swell(n, 21, 0.55, 0.1) + level(howl(n, "0155", 0.3, 212, 60, 600) * swell(n, 22, 0.25, 0.12), -28); return level(loop(room(x, 7, 700, 0.9)[:n], 4), -25)
def industry():
    """Thick walls, and behind them something heavy that never stops."""
    t = 20.0; n = secs(t + 2); p = speed(load("3404", 6, 16), 0.62)[:n]; x = level(calm(band(p, 45, 620), -28, 3), -22) + level(band(speed(load("2148", 40, 11), 0.45)[:n], 28, 380), -24); x = loop(x, 2); m = len(x); y = np.zeros((m, 2))
    for i in range(10): ring(y, drum(0.36 + 0.02 * (i % 3), 30, 420), i * 2.0, -9); ring(y, iron(i * 3 % 8, 0.4, 150, 1500, 0.4), i * 2.0 + 0.9 + 0.1 * (i % 2), -20)
    for i, at in enumerate((4.3, 11.7, 16.1)): ring(y, fade(slide(1.8, 0.4, 90, 900, 221 + i), 0.4, 0.8), at, -9)
    z = room(np.concatenate([y, y]), 2.0, 800, 0.6)[m:2 * m]; return level(x + level(z, -23), -23)
ALL = [wind_night, wind_rock, sand_hiss, dry_wind, planet, storm_far, storm_in, storm_arrive, storm_end, ship_hall, citadel, industry]

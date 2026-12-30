"""A short scene from the finished sounds, only to judge them together: a harvester at work, the scout passes, the worm comes."""
import sys; sys.dont_write_bytecode = True
from dsp import *
def out(n): return load(f"{HERE}/out/{n}.wav")
def long(x, t): k = int(np.ceil(secs(t) / len(x))); return np.tile(x, (k, 1))[:secs(t)]
T = 48.0; HIT = 31.2; y = blank(T); n = len(y)
y += long(out("wind_open"), T) * 10 ** (2 / 20) * env(n, (0, 0), (2, 1), (HIT - 2, 0.8), (HIT + 4, 0.45), (HIT + 9, 1), (T - 3, 1), (T, 0))
h = long(out("harvester"), HIT + 0.6); y[:len(h)] += h * 10 ** (-3 / 20) * env(len(h), (0, 0), (5, 1), (HIT - 1.4, 1), (HIT - 0.2, 0.35), (HIT + 0.05, 0.35), (HIT + 0.5, 0))
# the scout comes from the left, passes overhead and leaves to the right: nearer is louder and brighter, and its pitch falls as it goes by
s = long(out("scout"), 16); t = np.arange(secs(12)) / SR; x = (t - 6) * 34; d = np.sqrt(x ** 2 + 38 ** 2); v = 34 * x / d; f = warp(s, 1 - v / 343 * 1.6); t = t[:len(f)]; d = d[:len(f)]; x = x[:len(f)]; near = (38 / d)[:, None]; dull = band(f, 40, 600); f = dull * (1 - near) + f * near; p = np.clip(0.5 + x / 260, 0.06, 0.94)[:, None]
put(y, fade(f * near ** 1.2 * np.concatenate([np.cos(p * np.pi / 2), np.sin(p * np.pi / 2)], 1) * 1.41, 1.5, 1.5), 6.0, 1.0)
w = long(out("worm_near"), 19); w = w[:secs(HIT - 14.5)]; g = env(len(w), (0, 0), (5, 0.12), (11, 0.4), (HIT - 16.0, 1), (HIT - 14.9, 0.06), (HIT - 14.55, 0)); b = env(len(w), (0, 0), (8, 0.25), (HIT - 15, 1)); put(y, (band(w, 20, 140) * (1 - b) + w * b) * g, 14.5, -2.0)
put(y, out("danger"), 18.0, -9); th = band(out("thumper"), 30, 1200)
for i, a in enumerate((21.0, 23.4, 25.8, 28.2)): put(y, room(th, 1.2, 600, 0.04) * np.array([[0.75, 1.1]]), a, -3.5)
k = out("worm_strike"); put(y, k, HIT - 2.15, 3.0)
y *= env(n, (0, 0.55), (HIT - 0.3, 0.55), (HIT - 0.05, 1), (HIT + 5, 1), (HIT + 12, 0.7), (T, 0.7)); y = np.tanh(y * 1.05); save(f"{HERE}/out/scene.wav", fade(peak(y, -1), 0.5, 2)); print(facts(y)); print([round(20 * np.log10(rms(y[i:i + SR * 2]))) for i in range(0, n - SR, SR * 2)])

# ---- an evening in the refuge ----
T = 44.0; y = blank(T); n = len(y)
def at(name, a, g, pan=0.5, far=0.0):
    x = out(name); x = room(x, 2.5, 1200, far) if far else x; return put(y, x * np.array([[1 - pan, pan]]) * 2, a, g)
def bed(name, g, *pts, pan=0.5): global y; y += long(out(name), T) * 10 ** (g / 20) * env(n, *pts) * np.array([[1 - pan, pan]]) * 2
bed("refuge_air", 3, (0, 0), (3, 1), (T - 4, 1), (T, 0)); bed("hearth", 2, (0, 0), (2, 1), (33.4, 1), (34.2, 0.2), (T, 0), pan=0.38); bed("weave", -5, (0, 0), (3, 0), (8, 1), (33.3, 1), (33.6, 0), pan=0.72); bed("dew", -6, (0, 0), (5, 1), (T - 5, 1), (T, 0), pan=0.3)
at("folk_come", 13.0, 1, 0.65, 0.25); at("folk_door", 20.0, -15, 0.3, 0.5); at("trust", 24.0, -7)
at("sand_tremble", 31.0, -9); at("hush", 33.3, 3); bed("worm_far", 0, (0, 0), (30, 0), (37, 1), (40, 0.8), (T, 0)); at("worm_call", 35.0, -17, 0.6, 0.6)
save(f"{HERE}/out/scene_refuge.wav", fade(peak(np.tanh(y * 1.1), -2), 0.5, 2)); print(facts(y)); print([round(20 * np.log10(rms(y[i:i + SR * 2]))) for i in range(0, n - SR, SR * 2)])

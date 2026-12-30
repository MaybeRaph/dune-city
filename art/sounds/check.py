"""Checks every finished sound: does a loop join, does it clip, does it start late, is its end cut off."""
import sys; sys.dont_write_bytecode = True
import glob
from concurrent.futures import ProcessPoolExecutor
from dsp import *
LOOPS = set("wind_open harvester scout worm_near wind_night wind_rock sand_hiss dry_wind planet storm_far storm_in ship_hall citadel industry carrier freighter worm_far worm_ride wells convoy tent_air camp crowd market city_night refuge_air hearth craft dew walk_party walk_soft weave".split())
def look(p):
    n = os.path.basename(p)[:-4]; x = load(p); bad = []; top = 20 * np.log10(np.abs(x).max() + 1e-9)
    if top > -0.5: bad.append(f"too loud {top:.1f}")
    if n in LOOPS:
        m = band(np.concatenate([x[-SR:], x[:SR]]), 20, 20000); d = np.abs(np.diff(m, axis=0)).max(1); j = d[SR - 40:SR + 40].max() / np.percentile(d[SR // 2:-SR // 2], 99.9)
        if j > 1.4: bad.append(f"join {j:.2f}")
        a, b = 20 * np.log10(rms(x[:SR // 2])), 20 * np.log10(rms(x[-SR // 2:]))
        if abs(a - b) > 7: bad.append(f"ends {a:.0f} / {b:.0f} dB")
        e = np.array([rms(x[i:i + SR]) for i in range(0, len(x) - SR, SR // 2)]); return n, "loop", bad, f"join {j:.2f}, loudness moves {20 * np.log10(e.max() / e.min()):.1f} dB"
    e = np.abs(x).max(1); s = int(np.argmax(e > e.max() * 0.05)) / SR * 1000; t = 20 * np.log10(rms(x[-480:]) / rms(x))
    if s > 250: bad.append(f"starts after {s:.0f} ms")
    if t > -35: bad.append(f"end cut off ({t:.0f} dB)")
    return n, "", bad, f"starts {s:.0f} ms, end {t:.0f} dB"
if __name__ == "__main__":
    f = sorted(p for p in glob.glob(f"{HERE}/out/*.wav") if not os.path.basename(p).startswith("scene") and not p.endswith("_before.wav")); k = 0
    with ProcessPoolExecutor(3) as e:
        for n, l, bad, t in e.map(look, f): k += bool(bad); print(f"{n:14s} {l:4s} {t}{'   <-- ' + ', '.join(bad) if bad else ''}")
    print(len(f), "sounds,", k, "to look at")

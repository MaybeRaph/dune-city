"""Turns the finished sounds into Ogg files for the game (game/assets/sounds) and compares them with the originals. Run by Blender: blender -b --factory-startup -P pack.py"""
import sys, os; sys.dont_write_bytecode = True
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
import aud, glob
from dsp import *
TO = f"{H}/../../game/assets/sounds"; os.makedirs(TO, exist_ok=True); worst = 0; size = 0; k = 0
for p in sorted(glob.glob(f"{H}/out/*.wav")):
    n = os.path.basename(p)[:-4]
    if n.startswith("scene") or n.endswith("_before"): continue
    o = f"{TO}/{n}.ogg"; aud.Sound(p).write(o, 48000, 2, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 192000, 4096)
    a = load(p); b = np.array(aud.Sound(o).data()); m = min(len(a), len(b)); d = 20 * np.log10(rms(b[:m] - (a - 0)[:m]) / rms(a)); s = os.path.getsize(o); size += s; k += 1
    print(f"PACK {n:16s} {len(a):8d} {len(b) - len(a):+6d} samples, error {d:6.1f} dB, {s // 1024} KB")
print("PACK", k, "sounds,", round(size / 1e6, 1), "MB")

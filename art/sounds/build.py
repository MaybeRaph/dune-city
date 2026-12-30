"""Builds the game's sounds from the recordings in raw/ (BigSoundBank, CC0, by number): build.py [name ...]. PICS=folder also draws them."""
import sys; sys.dont_write_bytecode = True
import os, importlib, time
from multiprocessing import get_context
SETS = [s for s in ("first", "air", "machines", "stone", "worm", "life", "people") if os.path.exists(f"{os.path.dirname(os.path.abspath(__file__))}/{s}.py")]
FIRST = "wind_open harvester scout thumper worm_near worm_strike danger click click2 click3".split()
def names(s): m = importlib.import_module(s); return FIRST if s == "first" else [f.__name__ for f in m.ALL]
def make(job):
    s, n = job; from dsp import facts, save, png, spectro, HERE
    try: a = time.time(); x = getattr(importlib.import_module(s), n)(); save(f"{HERE}/out/{n}.wav", x)
    except Exception as e: import traceback; return f"{n:14s} FAILED {traceback.format_exc()[-400:]}"
    if os.environ.get("PICS"): png(f"{os.environ['PICS']}/{n}.png", spectro(x, 380, 120))
    return f"{n:14s} {facts(x)}  ({time.time() - a:.1f}s)"
if __name__ == "__main__":
    pick = sys.argv[1:]; jobs = [(s, n) for s in SETS for n in names(s) if not pick or n in pick or s in pick]
    with get_context("spawn").Pool(3) as p:
        for l in p.imap(make, jobs): print(l, flush=True)

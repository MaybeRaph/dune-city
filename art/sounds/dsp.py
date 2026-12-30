"""Small sound workshop: load, slow down, filter, layer, echo and level recordings. Only numpy (Blender's own Python has it)."""
import wave, struct, zlib, os
import numpy as np
SR = 48000
HERE = os.path.dirname(os.path.abspath(__file__))

def load(name, start=0.0, length=None, mono=False):
    """A recording as an array (samples, 2) at 48 kHz."""
    with wave.open(name if os.sep in str(name) else f"{HERE}/raw/{name}.wav") as w:
        n, c, b, r = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        a = int(start * r); m = n - a if length is None else min(int(length * r), n - a); w.setpos(a); d = w.readframes(m)
    if b == 3:
        x = np.frombuffer(d, np.uint8).reshape(-1, 3).astype(np.int32); x = ((x[:, 0] | x[:, 1] << 8 | x[:, 2] << 16) ^ 0x800000) - 0x800000; x = x / 8388608.0
    else: x = np.frombuffer(d, {2: np.int16, 4: np.int32}[b]) / float(1 << (8 * b - 1))
    x = x.reshape(-1, c)[:, :2]
    if c == 1: x = np.repeat(x, 2, 1)
    x = x - x.mean(0)
    if r != SR: x = speed(x, r / SR)
    return np.repeat(x.mean(1, keepdims=True), 2, 1) if mono else x

def secs(t): return int(round(t * SR))
def speed(x, k):
    """Play k times as fast. 0.25 is two octaves down and four times as long, like slowing a tape."""
    n = int(len(x) / k); t = np.arange(n) * k; i = np.clip(t.astype(int), 1, len(x) - 3); f = (t - i)[:, None]
    a, b, c, d = x[i - 1], x[i], x[i + 1], x[i + 2]
    y = b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))
    return band(y, 0, 0.47 * SR / max(k, 1.0)) if k > 1.0 else y
def warp(x, curve):
    """Play at a speed that changes: curve holds a speed for every sample that comes out."""
    t = np.cumsum(curve); t = t[t < len(x) - 3]; i = np.maximum(t.astype(int), 1); f = (t - i)[:, None]; return x[i] * (1 - f) + x[i + 1] * f
def band(x, lo=0.0, hi=1e9, soft=0.35):
    """Keep lo to hi Hz, with slopes soft octaves wide."""
    n = len(x); pad = min(n, SR // 2); m = 1 << int(np.ceil(np.log2(n + pad))); f = np.fft.rfftfreq(m, 1 / SR) + 1e-9; g = np.ones_like(f)
    if lo > 0: g *= 1 / np.sqrt(1 + (lo / f) ** (2 / soft * 1.4))
    if hi < SR / 2: g *= 1 / np.sqrt(1 + (f / hi) ** (2 / soft * 1.4))
    return np.fft.irfft(np.fft.rfft(x, m, 0) * g[:, None], m, 0)[:n]
def tilt(x, db, pivot=700.0):
    """Darker (minus) or brighter (plus), in dB an octave."""
    n = len(x); m = 1 << int(np.ceil(np.log2(n + 4096))); f = np.maximum(np.fft.rfftfreq(m, 1 / SR), 20.0); return np.fft.irfft(np.fft.rfft(x, m, 0) * (10 ** (db * np.log2(f / pivot) / 20))[:, None], m, 0)[:n]
def env(n, *pts):
    """A curve through (second, value) points."""
    t = np.arange(n) / SR; return np.interp(t, [p[0] for p in pts], [p[1] for p in pts])[:, None]
def fade(x, a=0.01, b=0.01):
    x = x.copy(); i, j = secs(a), secs(b)
    if i: x[:i] *= (np.sin(np.linspace(0, np.pi / 2, i)) ** 2)[:, None]
    if j: x[-j:] *= (np.cos(np.linspace(0, np.pi / 2, j)) ** 2)[:, None]
    return x
def rms(x): return float(np.sqrt((x ** 2).mean()) + 1e-12)
def level(x, db): return x * (10 ** (db / 20) / rms(x))
def peak(x, db=-1.0): return x * (10 ** (db / 20) / (np.abs(x).max() + 1e-12))
def smooth(x, t):
    k = max(secs(t), 1); c = np.cumsum(np.concatenate([np.zeros((k, x.shape[1])), x, np.repeat(x[-1:], k, 0)]), 0); return ((c[2 * k // 2 + k // 2:] - c[:-(2 * k // 2 + k // 2)]) / (k + k // 2))[:len(x)]
def calm(x, over=-18.0, ratio=3.0, t=0.03):
    """Hold back the loud moments."""
    e = np.sqrt(np.maximum(smooth((x ** 2).mean(1, keepdims=True), t), 1e-12)); d = np.maximum(20 * np.log10(e + 1e-9) - over, 0); return x[:len(e)] * 10 ** (-d * (1 - 1 / ratio) / 20)
def warm(x, k=1.5): return np.tanh(x * k) / np.tanh(k)
def even(x, t=0.4, most=12.0):
    """Even out slow changes in loudness, so a loop doesn't pump."""
    e = np.sqrt(np.maximum(smooth((x ** 2).mean(1, keepdims=True), t), 1e-12)); g = np.clip(rms(x) / e, 10 ** (-most / 20), 10 ** (most / 20)); return x[:len(g)] * g
def grains(x, n, size=0.35, seed=1, spread=0.0, dense=4):
    """A long texture of n samples from many overlapping pieces of a recording: no melody of the original stays."""
    r = np.random.default_rng(seed); k = secs(size); w = (np.hanning(k))[:, None]; y = np.zeros((n + 2 * k, 2)); hop = k // dense
    for a in range(0, n + k, hop):
        s = r.integers(0, max(len(x) - k * 2 - 8, 1)); v = 2 ** r.uniform(-spread, spread); p = np.arange(k) * v + s; i = p.astype(int); i = np.minimum(i, len(x) - 2); f = (p - i)[:, None]; g = x[i] * (1 - f) + x[i + 1] * f
        if r.random() < 0.5: g = g[:, ::-1]
        y[a:a + k] += g * w
    return y[k:k + n] / np.sqrt(dense / 2)
def room(x, long=2.0, dark=2500.0, wet=0.3, early=0.0, seed=7):
    """An echo made from decaying noise: long seconds, treble dying first. early: how late it starts."""
    r = np.random.default_rng(seed); n = secs(long); t = np.arange(n) / SR; h = r.standard_normal((n, 2)) * np.exp(-6.9 * t / long)[:, None]; k = np.exp(-3.0 * t / long)[:, None]; h = band(h, 60, dark) * k + band(h, 60, dark * 0.4) * (1 - k)
    h[:secs(0.004)] *= 0; e = secs(early); h = np.concatenate([np.zeros((e, 2)), h]); h /= np.sqrt((h ** 2).sum(0)); m = 1 << int(np.ceil(np.log2(len(x) + len(h)))); y = np.fft.irfft(np.fft.rfft(x, m, 0) * np.fft.rfft(h, m, 0), m, 0)[:len(x) + len(h)]
    y *= wet; y[:len(x)] += x; return y
def put(y, x, at=0.0, gain=0.0):
    """Lay x over y at a second, gain in dB."""
    a = secs(at); n = min(len(x), len(y) - a)
    if n > 0: y[a:a + n] += x[:n] * 10 ** (gain / 20)
    return y
def blank(t): return np.zeros((secs(t), 2))
def loop(x, t=1.5):
    """End flows into the beginning."""
    k = secs(t); a = np.linspace(0, np.pi / 2, k)[:, None]; y = x[:-k].copy(); y[:k] = x[:k] * np.sin(a) + x[-k:] * np.cos(a); return y
def wide(x, k): m = x.mean(1, keepdims=True); return m + (x - m) * k
def save(path, x, bits=16):
    x = np.clip(x, -1, 1); os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767 + np.random.default_rng(0).uniform(-0.5, 0.5, x.shape)).astype("<i2").tobytes())

# ---- pictures, because Claude can't hear ----
def spectro(x, w=700, h=200, top=16000.0, low=25.0, span=75.0):
    m = x.mean(1); n = 4096; hop = max((len(m) - n) // w, 1); m = np.pad(m, (0, max(0, n + hop * w - len(m)))); s = np.abs(np.fft.rfft(np.stack([m[i * hop:i * hop + n] for i in range(w)]) * np.hanning(n), axis=1)); f = np.geomspace(low, top, h); k = f * n / SR; i = k.astype(int); q = s[:, i] * (1 - (k - i)) + s[:, i + 1] * (k - i)
    d = np.clip((20 * np.log10(q + 1e-9) - 20 * np.log10(s.max() + 1e-9)) / span + 1, 0, 1).T[::-1]; e = np.abs(m[:len(x)]); c = np.array([e[int(a):int(a) + max(int(len(x) / w), 1)].max() if int(a) < len(e) else 0 for a in np.linspace(0, len(x), w, endpoint=False)]); p = np.zeros((50, w))
    for a in range(w): p[50 - int(c[a] * 49):, a] = 0.8
    g = np.concatenate([d, np.ones((1, w)), p]); return np.stack([np.clip(g * 2, 0, 1), np.clip(g * 1.6 - 0.4, 0, 1), np.clip(g * 3 - 2, 0, 1) + 0.25 * (g > 0) * (g < 0.5)], 2)
def png(path, img):
    a = (np.clip(img, 0, 1) * 255).astype(np.uint8); h, w, _ = a.shape; raw = b"".join(b"\0" + a[y].tobytes() for y in range(h)); c = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d)); open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + c(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + c(b"IDAT", zlib.compress(raw, 6)) + c(b"IEND", b""))
def facts(x):
    p = 20 * np.log10(np.abs(x).max() + 1e-9); m = x.mean(1); s = np.abs(np.fft.rfft(m[:SR * 20])) ** 2; f = np.fft.rfftfreq(len(m[:SR * 20]), 1 / SR); t = s.sum(); b = [s[(f >= a) & (f < c)].sum() / t * 100 for a, c in ((0, 60), (60, 250), (250, 1000), (1000, 4000), (4000, 24000))]
    return f"{len(x) / SR:6.2f}s peak {p:6.1f} rms {20 * np.log10(rms(x)):6.1f} | <60 {b[0]:3.0f}% 60-250 {b[1]:3.0f}% -1k {b[2]:3.0f}% -4k {b[3]:3.0f}% up {b[4]:3.0f}%"

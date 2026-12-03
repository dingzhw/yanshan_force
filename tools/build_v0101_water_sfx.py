"""Generate 5 distinct, physically motivated environmental SFX WAVs for v0.10.1:
  1) wade_step_shallow.wav  - Light ankle/shin stepping swish in shallow water (distinct from bullet impact!)
  2) wade_step_deep.wav     - Deeper knee-level wading water surge & trailing slosh
  3) water_enter_body.wav   - Full-body plunge/step into canal water (low splash wash + trailing drops)
  4) waterwheel_cascade.wav - Seamless 3.2s loop of wooden waterwheel scooping & pouring cascade
  5) foliage_rustle.wav     - Soft organic brushing through reeds, azaleas, rice stalks & ferns
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SFX_DIR = ROOT / "game" / "assets" / "sfx"
SR = 22050


def _write_wav(path: Path, samples: list[float], sr: int = SR):
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / max(peak, 1e-6)
    pcm = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * scale))
        pcm.extend(struct.pack("<h", int(round(v * 32767.0))))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(bytes(pcm))


def _one_pole_lp(buf: list[float], cutoff_hz: float, sr: int = SR) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(20.0, cutoff_hz))
    dt = 1.0 / sr
    a = dt / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    for i, x in enumerate(buf):
        y += a * (x - y)
        out[i] = y
    return out


def _one_pole_hp(buf: list[float], cutoff_hz: float, sr: int = SR) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(20.0, cutoff_hz))
    dt = 1.0 / sr
    a = rc / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    px = 0.0
    for i, x in enumerate(buf):
        y = a * (y + x - px)
        px = x
        out[i] = y
    return out


def _bp(buf: list[float], lo_hz: float, hi_hz: float) -> list[float]:
    return _one_pole_hp(_one_pole_lp(buf, hi_hz), lo_hz)


def _pink_noise(n: int, rng: random.Random) -> list[float]:
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    out = []
    for _ in range(n):
        w = rng.uniform(-1.0, 1.0)
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        out.append((b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.12)
        b6 = w * 0.115926
    return out


def build_wade_shallow(rng: random.Random) -> list[float]:
    n = int(SR * 0.36)
    pn = _pink_noise(n, rng)
    swish = _bp(pn, 280.0, 1450.0)
    sparkle = _bp(pn, 1400.0, 3200.0)
    out = []
    for i in range(n):
        t = i / SR
        # Two-part natural foot lift + soft placement slosh (NO sharp bullet plunk!)
        e1 = math.exp(-((t - 0.07) / 0.045) ** 2) * 0.72
        e2 = math.exp(-((t - 0.17) / 0.085) ** 2) * 1.00
        env = (e1 + e2) * min(1.0, t / 0.018) * max(0.0, 1.0 - max(0.0, t - 0.27) / 0.09)
        low_slosh = math.sin(2.0 * math.pi * (115.0 + 35.0 * math.sin(t * 28.0)) * t) * 0.14 * e2
        out.append((swish[i] * 1.35 + sparkle[i] * 0.28) * env + low_slosh)
    return out


def build_wade_deep(rng: random.Random) -> list[float]:
    n = int(SR * 0.52)
    pn = _pink_noise(n, rng)
    surge = _bp(pn, 130.0, 680.0)
    foam = _bp(pn, 650.0, 1900.0)
    out = []
    for i in range(n):
        t = i / SR
        # Warm chest/knee-deep pushing water wave + gentle trailing wake
        env_s = math.sin(min(1.0, t / 0.12) * math.pi * 0.5) * math.exp(-max(0.0, t - 0.11) * 5.2)
        env_f = math.exp(-((t - 0.22) / 0.11) ** 2) * 0.72
        swell = math.sin(2.0 * math.pi * (82.0 + 22.0 * math.sin(t * 16.0)) * t) * 0.22 * env_s
        out.append(surge[i] * 1.55 * env_s + foam[i] * 0.55 * env_f + swell)
    return out


def build_water_enter_body(rng: random.Random) -> list[float]:
    n = int(SR * 0.72)
    pn = _pink_noise(n, rng)
    plunge = _bp(pn, 95.0, 540.0)
    wash = _bp(pn, 480.0, 2200.0)
    drops = _bp(pn, 1800.0, 4200.0)
    out = []
    for i in range(n):
        t = i / SR
        e_plunge = min(1.0, t / 0.025) * math.exp(-t * 6.5)
        e_wash = min(1.0, max(0.0, t - 0.03) / 0.06) * math.exp(-max(0.0, t - 0.06) * 4.4)
        e_drops = math.exp(-((t - 0.34) / 0.16) ** 2) * (0.45 + 0.55 * abs(math.sin(t * 54.0)))
        sub = math.sin(2.0 * math.pi * (78.0 * math.exp(-t * 4.5) + 46.0) * t) * 0.32 * e_plunge
        out.append(plunge[i] * 1.55 * e_plunge + wash[i] * 1.15 * e_wash + drops[i] * 0.32 * e_drops + sub)
    return out


def build_waterwheel_cascade(rng: random.Random) -> list[float]:
    dur = 3.2
    n = int(SR * dur)
    pn = _pink_noise(n + int(SR * 0.4), rng)
    stream_lo = _bp(pn, 180.0, 920.0)
    pour_mid = _bp(pn, 850.0, 2900.0)
    spray_hi = _bp(pn, 2600.0, 5600.0)
    raw = []
    for i in range(n):
        t = i / SR
        # 4 rhythmic bucket-dump swells per 3.2s loop (exact integer cycles for seamless looping!)
        ph = 2.0 * math.pi * 4.0 * (t / dur)
        bucket_surge = 0.68 + 0.32 * (0.5 + 0.5 * math.sin(ph))
        chug = 0.82 + 0.18 * math.sin(2.0 * math.pi * 8.0 * (t / dur))
        raw.append(
            stream_lo[i] * 0.95 * chug
            + pour_mid[i] * 0.88 * bucket_surge
            + spray_hi[i] * 0.24 * bucket_surge
        )
    # Crossfade loop seam over 0.25s for click-free infinite loop
    xf = int(SR * 0.25)
    out = list(raw)
    for i in range(xf):
        a = i / float(xf)
        out[i] = raw[i] * a + raw[n - xf + i] * (1.0 - a)
    return out


def build_foliage_rustle(rng: random.Random) -> list[float]:
    n = int(SR * 0.38)
    pn = _pink_noise(n, rng)
    leaf_mid = _bp(pn, 950.0, 3800.0)
    leaf_hi = _bp(pn, 3200.0, 6800.0)
    out = []
    for i in range(n):
        t = i / SR
        e1 = math.exp(-((t - 0.09) / 0.055) ** 2) * 0.95
        e2 = math.exp(-((t - 0.21) / 0.080) ** 2) * 0.72
        env = (e1 + e2) * min(1.0, t / 0.020) * max(0.0, 1.0 - max(0.0, t - 0.30) / 0.08)
        out.append((leaf_mid[i] * 1.15 + leaf_hi[i] * 0.52) * env)
    return out


def main():
    rng = random.Random(2035101)
    files = {
        "wade_step_shallow.wav": build_wade_shallow(rng),
        "wade_step_deep.wav": build_wade_deep(rng),
        "water_enter_body.wav": build_water_enter_body(rng),
        "waterwheel_cascade.wav": build_waterwheel_cascade(rng),
        "foliage_rustle.wav": build_foliage_rustle(rng),
    }
    for fname, data in files.items():
        p = SFX_DIR / fname
        _write_wav(p, data)
        print(f"WROTE {p.name} ({p.stat().st_size} bytes, {len(data)/SR:.2f}s)")


if __name__ == "__main__":
    main()

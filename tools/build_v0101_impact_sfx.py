"""Generate 6 distinct, physically modeled per-material bullet impact SFX WAVs (44.1kHz 16-bit mono):
  1) impact_metal_drum.wav - Hollow steel fuel drum resonant clang & metallic punch
  2) impact_metal.wav      - Solid steel plate / iron ricochet ping & sharp spark snap
  3) impact_wood.wav       - Solid tree trunk / timber plank thwack + dry wood-splinter crackle
  4) impact_wall.wav       - Brick & plaster wall dull masonry thud + brittle crumbling plaster tail
  5) impact_stone.wav      - Hard granite / bluestone sharp flinty crack + mineral chip clink
  6) impact_dirt.wav       - Soft muffled soil / grass earth thump + granular dirt scatter
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "game" / "assets" / "sfx" / "weapons"
SR = 44100


def _write_wav(path: Path, samples: list[float], gain: float = 0.86) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = (32767.0 * gain) / max(peak, 1e-6)
    pcm = bytearray()
    for s in samples:
        v = max(-32767, min(32767, int(round(s * scale))))
        pcm.extend(struct.pack("<h", v))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(pcm))


def _lp(buf: list[float], hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(20.0, hz))
    dt = 1.0 / SR
    a = dt / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    for i, x in enumerate(buf):
        y += a * (x - y)
        out[i] = y
    return out


def _hp(buf: list[float], hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * max(20.0, hz))
    dt = 1.0 / SR
    a = rc / (rc + dt)
    out = [0.0] * len(buf)
    y = 0.0
    px = 0.0
    for i, x in enumerate(buf):
        y = a * (y + x - px)
        px = x
        out[i] = y
    return out


def _bp(buf: list[float], lo: float, hi: float) -> list[float]:
    return _hp(_lp(buf, hi), lo)


def _noise(n: int, rng: random.Random) -> list[float]:
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def _fade_out(buf: list[float], tail_sec: float = 0.04) -> list[float]:
    out = list(buf)
    fn = min(len(out), int(SR * tail_sec))
    for k in range(fn):
        t = 1.0 - (k / float(max(1, fn)))
        out[len(out) - fn + k] *= t * t
    return out


def build_impact_metal_drum(rng: random.Random) -> list[float]:
    """Hollow cylindrical steel barrel clang: crisp sheet-metal puncture + ringing hollow shell modes."""
    dur = 0.48
    n = int(SR * dur)
    nz = _noise(n, rng)
    snap = _bp(nz, 1800.0, 6800.0)
    # Inharmonic cylindrical drum modes (fundamental + shell overtones)
    modes = [
        (178.0, 0.62, 7.8),
        (294.0, 0.50, 9.2),
        (462.0, 0.42, 11.5),
        (718.0, 0.34, 14.0),
        (1135.0, 0.24, 19.0),
        (1890.0, 0.16, 26.0),
        (3120.0, 0.10, 38.0),
    ]
    out = []
    for i in range(n):
        t = i / float(SR)
        # Initial bullet punch into thin steel wall
        punch = math.sin(2.0 * math.pi * (340.0 * math.exp(-t * 28.0) + 110.0) * t) * math.exp(-t * 65.0) * 0.85
        punch += snap[i] * math.exp(-t * 140.0) * 0.90
        ring = 0.0
        for freq, amp, dec in modes:
            # Slight pitch drop on attack simulates metal flexure!
            f_inst = freq * (1.0 + 0.045 * math.exp(-t * 40.0))
            ring += math.sin(2.0 * math.pi * f_inst * t) * math.exp(-t * dec) * amp
        # Gentle resonant amplitude shimmer from asymmetric barrel seam
        shimmer = 0.86 + 0.14 * math.sin(2.0 * math.pi * 19.5 * t)
        out.append(math.tanh((punch + ring * shimmer) * 1.15))
    return _fade_out(out, 0.06)


def build_impact_metal_solid(rng: random.Random) -> list[float]:
    """Dense steel plate / iron bracket ping + short bright metallic ricochet sparkle."""
    dur = 0.36
    n = int(SR * dur)
    nz = _noise(n, rng)
    spark = _bp(nz, 3200.0, 9500.0)
    modes = [
        (1185.0, 0.56, 11.5),
        (2265.0, 0.44, 14.5),
        (3610.0, 0.32, 19.0),
        (5240.0, 0.20, 28.0),
    ]
    out = []
    for i in range(n):
        t = i / float(SR)
        hit = math.sin(2.0 * math.pi * 430.0 * t) * math.exp(-t * 115.0) * 0.72
        hit += spark[i] * math.exp(-t * 180.0) * 0.85
        ring = 0.0
        for freq, amp, dec in modes:
            ring += math.sin(2.0 * math.pi * freq * t) * math.exp(-t * dec) * amp
        # Subtle high ricochet whiz on first 90ms
        whiz = math.sin(2.0 * math.pi * (2800.0 - 950.0 * min(1.0, t / 0.12)) * t) * math.exp(-t * 32.0) * 0.14
        out.append(math.tanh((hit + ring + whiz) * 1.10))
    return _fade_out(out, 0.05)


def build_impact_wood(rng: random.Random) -> list[float]:
    """Solid tree trunk / timber plank impact: dry woody hollow knock + multi-splinter crack snaps."""
    dur = 0.28
    n = int(SR * dur)
    nz = _noise(n, rng)
    splinter_hi = _bp(nz, 1100.0, 4400.0)
    body_mid = _bp(nz, 220.0, 880.0)
    out = []
    for i in range(n):
        t = i / float(SR)
        # Warm woody knock resonance (pitch sweeps down slightly as fiber yields)
        f_wood = 235.0 * math.exp(-t * 22.0) + 122.0
        knock = (
            math.sin(2.0 * math.pi * f_wood * t) * 0.78
            + math.sin(2.0 * math.pi * (f_wood * 2.18) * t) * 0.34
            + math.sin(2.0 * math.pi * (f_wood * 3.45) * t) * 0.16
        ) * math.exp(-t * 34.0)
        # Distinct dry splinter cracks (initial bite + 2 trailing wood fiber snaps at 15ms & 34ms!)
        s1 = math.exp(-t * 165.0) * 1.05
        s2 = math.exp(-max(0.0, t - 0.015) * 190.0) * (0.68 if t >= 0.015 else 0.0)
        s3 = math.exp(-max(0.0, t - 0.036) * 160.0) * (0.42 if t >= 0.036 else 0.0)
        cracks = splinter_hi[i] * (s1 + s2 + s3)
        thump = body_mid[i] * math.exp(-t * 44.0) * 0.92
        out.append(math.tanh((knock + cracks + thump) * 1.12))
    return _fade_out(out, 0.04)


def build_impact_wall(rng: random.Random) -> list[float]:
    """Plaster/brick building wall: dense masonry thump + brittle plaster chip + dry falling mortar grit."""
    dur = 0.34
    n = int(SR * dur)
    nz = _noise(n, rng)
    plaster_crack = _bp(nz, 1500.0, 5600.0)
    brick_body = _bp(nz, 160.0, 950.0)
    grit_tail = _bp(nz, 2200.0, 6800.0)
    # 5 tiny falling plaster/brick pebble ticks in tail
    ticks = [(0.055, 0.36), (0.098, 0.28), (0.145, 0.22), (0.198, 0.16), (0.245, 0.11)]
    out = []
    for i in range(n):
        t = i / float(SR)
        # Heavy masonry wall core thump
        thud = math.sin(2.0 * math.pi * (168.0 * math.exp(-t * 25.0) + 82.0) * t) * math.exp(-t * 38.0) * 0.72
        body = brick_body[i] * math.exp(-t * 36.0) * 0.95
        chip = plaster_crack[i] * math.exp(-t * 110.0) * 0.88
        grit = 0.0
        for tk, amp in ticks:
            dt = t - tk
            if 0.0 <= dt < 0.025:
                grit += grit_tail[i] * math.exp(-dt * 210.0) * amp
        out.append(math.tanh((thud + body + chip + grit) * 1.10))
    return _fade_out(out, 0.05)


def build_impact_stone(rng: random.Random) -> list[float]:
    """Hard granite boulder / bluestone bridge: sharp flinty stone crack + crystalline mineral clink."""
    dur = 0.26
    n = int(SR * dur)
    nz = _noise(n, rng)
    flint = _bp(nz, 1900.0, 7800.0)
    rock = _bp(nz, 340.0, 1750.0)
    out = []
    for i in range(n):
        t = i / float(SR)
        # Sharp stony fracture crack
        crack = flint[i] * math.exp(-t * 135.0) * 1.15
        body = rock[i] * math.exp(-t * 58.0) * 0.82
        # Hard crystalline granite high-frequency clink (distinct from metal ring — shorter & drier!)
        clink = (
            math.sin(2.0 * math.pi * 2980.0 * t) * 0.34
            + math.sin(2.0 * math.pi * 4420.0 * t) * 0.24
            + math.sin(2.0 * math.pi * 1620.0 * t) * 0.22
        ) * math.exp(-t * 52.0)
        # Secondary tiny stone chip bounce at 42ms
        dt2 = t - 0.042
        bounce = (flint[i] * 0.38 + math.sin(2.0 * math.pi * 3560.0 * max(0.0, dt2)) * 0.16) * math.exp(-max(0.0, dt2) * 160.0) if dt2 >= 0.0 else 0.0
        out.append(math.tanh((crack + body + clink + bounce) * 1.12))
    return _fade_out(out, 0.04)


def build_impact_dirt(rng: random.Random) -> list[float]:
    """Soft earth / grass meadow / paddy mud bund: low muffled soil thump + soft dirt spray."""
    dur = 0.24
    n = int(SR * dur)
    nz = _noise(n, rng)
    earth_lo = _lp(nz, 520.0)
    soil_spray = _bp(nz, 420.0, 1450.0)
    out = []
    for i in range(n):
        t = i / float(SR)
        # Soft bassy earth absorption thump (NO sharp high-frequency crack!)
        sub = math.sin(2.0 * math.pi * (128.0 * math.exp(-t * 24.0) + 52.0) * t) * math.exp(-t * 32.0) * 0.85
        puff = earth_lo[i] * min(1.0, t / 0.008) * math.exp(-t * 24.0) * 1.35
        spray = soil_spray[i] * math.exp(-((t - 0.032) / 0.038) ** 2) * 0.48
        out.append(math.tanh((sub + puff + spray) * 1.05))
    return _fade_out(out, 0.04)


def main() -> None:
    rng = random.Random(2035102)
    jobs = {
        "impact_metal_drum.wav": build_impact_metal_drum(rng),
        "impact_metal.wav": build_impact_metal_solid(rng),
        "impact_wood.wav": build_impact_wood(rng),
        "impact_wall.wav": build_impact_wall(rng),
        "impact_stone.wav": build_impact_stone(rng),
        "impact_dirt.wav": build_impact_dirt(rng),
    }
    for fname, samples in jobs.items():
        p = OUT_DIR / fname
        _write_wav(p, samples)
        print(f"WROTE {p.name:24s} ({p.stat().st_size:6d} bytes, {len(samples)/SR:.2f}s)")


if __name__ == "__main__":
    main()

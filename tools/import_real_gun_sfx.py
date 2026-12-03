"""Master verified CC0/MIT real-recorded firearm SFX into lightweight 44.1kHz 16-bit mono WAVs
for Yanshan Force v0.10.0_dev4 (Gunsmith & Ballistics Overhaul).

Usage:
    python tools/import_real_gun_sfx.py --src-dir <raw_assets_archive>
"""
from __future__ import annotations

import argparse
import math
import os
import shutil
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "game" / "assets" / "sfx" / "weapons"
TARGET_SR = 44100


def read_wav_mono(path: Path) -> tuple[list[float], int]:
    with wave.open(str(path), "rb") as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        sr = wf.getframerate()
        n = wf.getnframes()
        raw = wf.readframes(n)
    if sw == 2:
        vals = struct.unpack(f"<{n * ch}h", raw)
        scale = 1.0 / 32768.0
    elif sw == 3:
        vals = []
        for i in range(0, len(raw), 3):
            b0, b1, b2 = raw[i], raw[i + 1], raw[i + 2]
            v = b0 | (b1 << 8) | (b2 << 16)
            if v & 0x800000:
                v -= 0x1000000
            vals.append(v)
        scale = 1.0 / 8388608.0
    elif sw == 1:
        vals = [b - 128 for b in raw]
        scale = 1.0 / 128.0
    else:
        raise ValueError(f"Unsupported sample width {sw} in {path}")

    mono = []
    if ch == 1:
        mono = [v * scale for v in vals]
    else:
        for i in range(0, len(vals), ch):
            mono.append(sum(vals[i : i + ch]) * (scale / ch))
    return mono, sr


def resample_linear(samples: list[float], src_sr: int, dst_sr: int = TARGET_SR) -> list[float]:
    if src_sr == dst_sr or not samples:
        return list(samples)
    ratio = src_sr / float(dst_sr)
    out_len = max(1, int(len(samples) / ratio))
    out = [0.0] * out_len
    last = len(samples) - 1
    for i in range(out_len):
        pos = i * ratio
        idx = int(pos)
        frac = pos - idx
        if idx >= last:
            out[i] = samples[last]
        else:
            out[i] = samples[idx] * (1.0 - frac) + samples[idx + 1] * frac
    return out


def trim_and_fade(
    samples: list[float],
    max_sec: float,
    thresh: float = 0.015,
    fade_out_sec: float = 0.08,
    pre_ms: float = 2.0,
) -> list[float]:
    peak = max((abs(s) for s in samples), default=1.0)
    if peak < 1e-6:
        return samples[: int(TARGET_SR * 0.1)]
    cut_thresh = peak * thresh
    start = 0
    for i, s in enumerate(samples):
        if abs(s) >= cut_thresh:
            start = max(0, i - int(TARGET_SR * pre_ms * 0.001))
            break
    end = min(len(samples), start + int(TARGET_SR * max_sec))
    clipped = list(samples[start:end])
    fade_n = min(len(clipped), int(TARGET_SR * fade_out_sec))
    for k in range(fade_n):
        t = 1.0 - (k / float(max(1, fade_n)))
        clipped[len(clipped) - fade_n + k] *= t * t
    return clipped


def lowpass_1pole(samples: list[float], cutoff_hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / TARGET_SR
    a = dt / (rc + dt)
    out = [0.0] * len(samples)
    prev = 0.0
    for i, s in enumerate(samples):
        prev = prev + a * (s - prev)
        out[i] = prev
    return out


def soft_compress(samples: list[float], drive: float = 1.35) -> list[float]:
    peak = max((abs(s) for s in samples), default=1.0)
    if peak < 1e-6:
        return samples
    inv = drive / peak
    return [math.tanh(s * inv) for s in samples]


def add_outdoor_tail(samples: list[float], tail_gain: float = 0.22, delay_ms: float = 34.0) -> list[float]:
    d1 = int(TARGET_SR * delay_ms * 0.001)
    d2 = int(TARGET_SR * delay_ms * 2.15 * 0.001)
    lp = lowpass_1pole(samples, 1150.0)
    total = len(samples) + d2
    out = [0.0] * total
    for i, s in enumerate(samples):
        out[i] += s
    for i, s in enumerate(lp):
        if i + d1 < total:
            out[i + d1] += s * tail_gain
        if i + d2 < total:
            out[i + d2] += s * (tail_gain * 0.55)
    return out


def write_wav_mono(path: Path, samples: list[float], gain: float = 0.88) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = (32767.0 * gain) / max(peak, 1e-6)
    frames = bytearray()
    for s in samples:
        v = max(-32767, min(32767, int(s * scale)))
        frames.extend(struct.pack("<h", v))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(TARGET_SR)
        wf.writeframes(bytes(frames))


def process_shot(src: Path, dst: Path, max_sec: float, drive: float, tail_gain: float, pitch_ratio: float = 1.0) -> None:
    mono, sr = read_wav_mono(src)
    mono = resample_linear(mono, int(sr * pitch_ratio), TARGET_SR)
    mono = trim_and_fade(mono, max_sec=max_sec, thresh=0.025, fade_out_sec=0.10)
    mono = soft_compress(mono, drive=drive)
    if tail_gain > 0.0:
        mono = add_outdoor_tail(mono, tail_gain=tail_gain)
    mono = trim_and_fade(mono, max_sec=max_sec + 0.14, thresh=0.002, fade_out_sec=0.12)
    write_wav_mono(dst, mono, gain=0.88)


def build_suppressed_from_real(src: Path, dst: Path, cutoff_hz: float, bolt_pitch: float = 1.0) -> None:
    mono, sr = read_wav_mono(src)
    mono = resample_linear(mono, sr, TARGET_SR)
    mono = trim_and_fade(mono, max_sec=0.22, thresh=0.025, fade_out_sec=0.06)
    # Real suppressed signature: tight low-passed subsonic thump + short high-frequency mechanical bolt clack!
    thump = lowpass_1pole(mono, cutoff_hz)
    out = [0.0] * int(TARGET_SR * 0.24)
    state = 42071
    for i in range(len(out)):
        t = i / float(TARGET_SR)
        s = thump[i] * 0.92 if i < len(thump) else 0.0
        # Gas hiss ("pffft")
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (state / 0x3FFFFFFF) - 1.0
        gas_env = math.exp(-t * 36.0) * (1.0 - math.exp(-t * 600.0))
        s += noise * gas_env * 0.26
        # Crisp mechanical bolt cycle snap at t = 0.018s & 0.052s
        for click_t, amp, f0 in [(0.014, 0.34, 2150.0 * bolt_pitch), (0.048, 0.22, 1680.0 * bolt_pitch)]:
            dt = t - click_t
            if 0.0 <= dt < 0.022:
                c_env = math.exp(-dt * 210.0)
                s += (math.sin(2.0 * math.pi * f0 * dt) + 0.5 * math.sin(2.0 * math.pi * f0 * 1.62 * dt)) * c_env * amp
        out[i] = s
    out = soft_compress(out, drive=1.25)
    write_wav_mono(dst, out, gain=0.78)


def synth_mechanical_clicks() -> None:
    # 1. Fire mode selector click
    n = int(TARGET_SR * 0.055)
    out = []
    for i in range(n):
        t = i / float(TARGET_SR)
        e1 = math.exp(-t * 280.0)
        e2 = math.exp(-max(0.0, t - 0.016) * 320.0) if t >= 0.016 else 0.0
        s = (math.sin(2 * math.pi * 2400 * t) + 0.4 * math.sin(2 * math.pi * 4100 * t)) * e1
        s += (math.sin(2 * math.pi * 3100 * t) * 0.85) * e2
        out.append(s)
    write_wav_mono(OUT_DIR / "fire_mode_click.wav", out, gain=0.58)

    # 2. Gunsmith rail clamp lock-in clack ("ka-chik!")
    n = int(TARGET_SR * 0.14)
    out = []
    state = 91823
    for i in range(n):
        t = i / float(TARGET_SR)
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (state / 0x3FFFFFFF) - 1.0
        s = 0.0
        if t < 0.045:
            e = math.exp(-t * 140.0)
            s += (0.55 * math.sin(2 * math.pi * 920 * t) + 0.45 * noise) * e
        if t >= 0.036:
            dt = t - 0.036
            e = math.exp(-dt * 185.0)
            s += (0.7 * math.sin(2 * math.pi * 1950 * dt) + 0.4 * math.sin(2 * math.pi * 3420 * dt) + 0.25 * noise) * e
        out.append(s)
    write_wav_mono(OUT_DIR / "attach_equip.wav", out, gain=0.68)

    # 3. Soft tactical hover tick
    n = int(TARGET_SR * 0.035)
    out = [math.sin(2 * math.pi * 1760 * (i / TARGET_SR)) * math.exp(-(i / TARGET_SR) * 240.0) for i in range(n)]
    write_wav_mono(OUT_DIR / "attach_hover.wav", out, gain=0.34)

    # 4. Shotgun shell insert click
    n = int(TARGET_SR * 0.12)
    out = []
    state = 77112
    for i in range(n):
        t = i / float(TARGET_SR)
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (state / 0x3FFFFFFF) - 1.0
        e_slide = math.exp(-t * 48.0) * 0.35
        e_snap = math.exp(-max(0.0, t - 0.055) * 200.0) if t >= 0.055 else 0.0
        s = noise * e_slide + (math.sin(2 * math.pi * 1480 * t) + 0.5 * math.sin(2 * math.pi * 2760 * t)) * e_snap
        out.append(s)
    write_wav_mono(OUT_DIR / "shotgun_shell_insert.wav", out, gain=0.62)

    # 5. Steel range plate / armor ping
    n = int(TARGET_SR * 0.34)
    out = []
    for i in range(n):
        t = i / float(TARGET_SR)
        e_hit = math.exp(-t * 95.0)
        e_ring = math.exp(-t * 10.5)
        s = (
            0.55 * math.sin(2 * math.pi * 1185 * t)
            + 0.42 * math.sin(2 * math.pi * 2240 * t)
            + 0.28 * math.sin(2 * math.pi * 3590 * t)
        ) * e_ring + math.sin(2 * math.pi * 410 * t) * e_hit * 0.65
        out.append(s)
    write_wav_mono(OUT_DIR / "impact_metal.wav", out, gain=0.72)

    # 6. Concrete/stone bullet impact thud
    n = int(TARGET_SR * 0.15)
    out = []
    state = 55109
    for i in range(n):
        t = i / float(TARGET_SR)
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (state / 0x3FFFFFFF) - 1.0
        s = (noise * 0.72 + math.sin(2 * math.pi * (240 - 110 * t / 0.15) * t) * 0.55) * math.exp(-t * 42.0)
        out.append(s)
    write_wav_mono(OUT_DIR / "impact_stone.wav", lowpass_1pole(out, 2600.0), gain=0.64)

    # 7. Canal water bullet splash
    n = int(TARGET_SR * 0.24)
    out = []
    state = 33891
    for i in range(n):
        t = i / float(TARGET_SR)
        state = (state * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (state / 0x3FFFFFFF) - 1.0
        env = math.exp(-t * 16.0) * (1.0 - math.exp(-t * 140.0))
        plop = math.sin(2 * math.pi * (380.0 + 460.0 * t) * t) * math.exp(-t * 45.0) * 0.45
        out.append(noise * env * 0.75 + plop)
    write_wav_mono(OUT_DIR / "impact_water.wav", lowpass_1pole(out, 3400.0), gain=0.62)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src-dir", default=os.environ.get("GUNSMITH_ASSET_DIR", "_external_assets/gunsmith_raw"))
    args = ap.parse_args()
    src_root = Path(args.src_dir).resolve()
    real_dir = src_root / "sfx_firearm_real_cc0"
    reload_dir = src_root / "sfx_reload_oga"
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    shot_jobs = [
        ("carbine_ar15_1.wav", "shot_carbine_1.wav", 0.42, 1.40, 0.22, 1.00),
        ("carbine_ar15_2.wav", "shot_carbine_2.wav", 0.42, 1.40, 0.22, 1.02),
        ("smg_m45_1.wav", "shot_smg_1.wav", 0.28, 1.35, 0.14, 1.06),
        ("smg_ppsh_1.wav", "shot_smg_2.wav", 0.28, 1.35, 0.14, 1.04),
        ("dmr_sks_1.wav", "shot_dmr_1.wav", 0.56, 1.52, 0.28, 0.94),
        ("dmr_tikka_1.wav", "shot_dmr_2.wav", 0.56, 1.52, 0.28, 0.96),
        ("shotgun_mossberg_1.wav", "shot_shotgun_1.wav", 0.62, 1.62, 0.30, 0.92),
        ("shotgun_mossberg_2.wav", "shot_shotgun_2.wav", 0.62, 1.62, 0.30, 0.95),
        ("pistol_1911_1.wav", "shot_pistol_1.wav", 0.32, 1.32, 0.15, 1.03),
        ("pistol_ppq_1.wav", "shot_pistol_2.wav", 0.32, 1.32, 0.15, 1.00),
    ]
    for src_name, dst_name, max_s, drv, tail, pitch in shot_jobs:
        sp = real_dir / src_name
        if not sp.exists():
            raise FileNotFoundError(f"Missing real firearm SFX: {sp}")
        process_shot(sp, OUT_DIR / dst_name, max_s, drv, tail, pitch)
        print(f"  [shot] {dst_name} <- {src_name}")

    # Real-based suppressed shots
    build_suppressed_from_real(real_dir / "subsonic_300blk_1.wav", OUT_DIR / "shot_suppressed_rifle.wav", 950.0, 1.00)
    build_suppressed_from_real(real_dir / "subsonic_300blk_2.wav", OUT_DIR / "shot_suppressed_smg.wav", 1250.0, 1.18)
    build_suppressed_from_real(real_dir / "pistol_ppq_2.wav", OUT_DIR / "shot_suppressed_pistol.wav", 1100.0, 1.25)
    print("  [suppressed] 3 caliber suppressed SFX mastered")

    # Real mechanical reload / pump WAVs from OpenGameArt CC0
    reload_jobs = [
        (reload_dir / "assaultriflereload1_0.wav", OUT_DIR / "reload_ar_full.wav", 1.75),
        (reload_dir / "gunreload1.wav", OUT_DIR / "reload_pistol_full.wav", 1.30),
        (reload_dir / "shotguncock_0.wav", OUT_DIR / "shotgun_pump.wav", 0.58),
    ]
    for sp, dp, max_s in reload_jobs:
        if sp.exists():
            mono, sr = read_wav_mono(sp)
            mono = resample_linear(mono, sr, TARGET_SR)
            mono = trim_and_fade(mono, max_sec=max_s, thresh=0.012, fade_out_sec=0.05)
            write_wav_mono(dp, mono, gain=0.78)
            print(f"  [reload] {dp.name} <- {sp.name}")

    # Copy verified MIT headshot feedback OGG if present
    hs_src = src_root / "models_fatal_contact_mit" / "headshot.ogg"
    if hs_src.exists():
        shutil.copy2(hs_src, OUT_DIR / "headshot_crunch.ogg")
        print("  [hit] headshot_crunch.ogg copied")

    synth_mechanical_clicks()
    print(f"DONE: Real firearm SFX bank ready in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

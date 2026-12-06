"""Master real CC0-1.0 OpenGameArt recorded audio stems + layered cinematic DSP into
44.1kHz 16-bit mono WAVs for Yanshan Force v0.10.2 Dragon Boss Overhaul.

Reads verified CC0 raw recordings from:
    <src_dir>/sfx_raw_cc0/
Writes 11 game-ready SFX WAVs into:
    game/assets/sfx/

Usage:
    python -X utf8 tools/build_v0102_dragon_sfx.py --src-dir "E:/03_资源/7-数模/INPUT-待分类/V0102_巨龙大修_CC0/sfx_raw_cc0"
"""
from __future__ import annotations

import argparse
import math
import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "game" / "assets" / "sfx"
SR = 44100


def load_audio_mono(path: Path) -> np.ndarray:
    """Decode any WAV/OGG/FLAC/MP3 to float32 mono array at 44.1kHz via ffmpeg."""
    cmd = [
        "ffmpeg", "-v", "error", "-i", str(path),
        "-ac", "1", "-ar", str(SR), "-f", "f32le", "pipe:1",
    ]
    res = subprocess.run(cmd, capture_output=True, check=True)
    arr = np.frombuffer(res.stdout, dtype=np.float32).copy()
    return arr


def pitch_shift_resample(x: np.ndarray, factor: float) -> np.ndarray:
    """Simple time/pitch scale: factor < 1.0 deepens pitch & lengthens sound."""
    n_out = max(16, int(len(x) / factor))
    xp = np.linspace(0.0, 1.0, len(x), endpoint=False)
    xq = np.linspace(0.0, 1.0, n_out, endpoint=False)
    return np.interp(xq, xp, x).astype(np.float32)


def butter_filter(x: np.ndarray, btype: str, cutoff, order: int = 3) -> np.ndarray:
    nyq = 0.5 * SR
    if isinstance(cutoff, (tuple, list)):
        wn = [max(0.001, min(0.99, c / nyq)) for c in cutoff]
    else:
        wn = max(0.001, min(0.99, cutoff / nyq))
    b, a = signal.butter(order, wn, btype=btype)
    return signal.lfilter(b, a, x).astype(np.float32)


def normalize(x: np.ndarray, peak: float = 0.92) -> np.ndarray:
    mx = float(np.max(np.abs(x))) if len(x) else 0.0
    if mx < 1e-6:
        return x
    return (x * (peak / mx)).astype(np.float32)


def soft_limit(x: np.ndarray, drive: float = 1.45, peak: float = 0.92) -> np.ndarray:
    x = normalize(x, 1.0)
    y = np.tanh(x * drive) / math.tanh(drive)
    return normalize(y.astype(np.float32), peak)


def fade_edges(x: np.ndarray, fade_in_s: float = 0.015, fade_out_s: float = 0.12) -> np.ndarray:
    y = x.copy()
    ni = min(len(y), int(fade_in_s * SR))
    no = min(len(y), int(fade_out_s * SR))
    if ni > 1:
        y[:ni] *= np.linspace(0.0, 1.0, ni, dtype=np.float32) ** 1.5
    if no > 1:
        y[-no:] *= np.linspace(1.0, 0.0, no, dtype=np.float32) ** 2.0
    return y


def add_valley_reverb(x: np.ndarray, wet: float = 0.24) -> np.ndarray:
    """Lightweight multi-tap canyon/harbor water echo tail."""
    taps = [(0.047, 0.36), (0.109, 0.28), (0.183, 0.21), (0.271, 0.14), (0.389, 0.09)]
    pad = int(0.45 * SR)
    y = np.zeros(len(x) + pad, dtype=np.float32)
    y[: len(x)] += x
    for dt_s, g in taps:
        d = int(dt_s * SR)
        echo = butter_filter(x, "low", 2600.0, 2) * (g * wet)
        y[d : d + len(echo)] += echo
    return y


def mix_layers(layers: list[tuple[np.ndarray, float, float]], total_sec: float) -> np.ndarray:
    """Mix list of (array, gain, offset_sec) into fixed-length mono buffer."""
    out = np.zeros(int(total_sec * SR), dtype=np.float32)
    for arr, gain, off_s in layers:
        st = max(0, int(off_s * SR))
        n = min(len(arr), len(out) - st)
        if n > 0:
            out[st : st + n] += arr[:n] * gain
    return out


def find_loudest_window(x: np.ndarray, win_sec: float, step_sec: float = 0.05) -> np.ndarray:
    wn = min(len(x), int(win_sec * SR))
    st = max(1, int(step_sec * SR))
    best_i = 0
    best_e = -1.0
    for i in range(0, max(1, len(x) - wn + 1), st):
        seg = x[i : i + wn]
        e = float(np.mean(seg * seg))
        if e > best_e:
            best_e = e
            best_i = i
    return x[best_i : best_i + wn].copy()


def find_sharpest_transient(x: np.ndarray, pre_sec: float, total_sec: float) -> np.ndarray:
    """Find sharpest high-energy onset (e.g., actual thunderbolt crack inside rain_thunder.ogg)."""
    hi = butter_filter(x, "high", 120.0, 2)
    hop = int(0.02 * SR)
    env = np.array([float(np.sqrt(np.mean(hi[i : i + hop] ** 2))) for i in range(0, len(hi) - hop, hop)])
    if len(env) < 10:
        return x[: int(total_sec * SR)].copy()
    # Look for biggest upward jump in RMS energy
    diff = np.diff(env, prepend=env[0])
    score = diff * 0.65 + env * 0.35
    peak_bin = int(np.argmax(score))
    start = max(0, peak_bin * hop - int(pre_sec * SR))
    end = min(len(x), start + int(total_sec * SR))
    return x[start:end].copy()


def write_wav(path: Path, samples: np.ndarray):
    path.parent.mkdir(parents=True, exist_ok=True)
    clipped = np.clip(samples, -1.0, 1.0)
    pcm = (clipped * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"  [WAV] {path.name:28s} {len(samples)/SR:4.2f}s  {path.stat().st_size//1024:>4d} KB", flush=True)


def synth_electric_crack(dur_s: float, seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(dur_s * SR)
    t = np.arange(n, dtype=np.float32) / SR
    noise = rng.standard_normal(n).astype(np.float32)
    # Multi-burst whip crackle (initial main strike + 2 leader re-strikes)
    env = np.exp(-t * 28.0) + 0.55 * np.exp(-((t - 0.055) / 0.018) ** 2) + 0.35 * np.exp(-((t - 0.13) / 0.024) ** 2)
    crack = butter_filter(noise * env, "band", (900.0, 8500.0), 2)
    # Sub-bass shockwave boom
    sub_freq = 92.0 * np.exp(-t * 3.8) + 34.0
    phase = 2.0 * math.pi * np.cumsum(sub_freq) / SR
    sub = np.sin(phase).astype(np.float32) * np.exp(-t * 2.1)
    return normalize(crack * 0.85 + sub * 0.72, 0.95)


def synth_crystal_harmonics(dur_s: float) -> np.ndarray:
    n = int(dur_s * SR)
    t = np.arange(n, dtype=np.float32) / SR
    out = np.zeros(n, dtype=np.float32)
    # Sparkling jade-crystal pentatonic bell overtones
    for f, amp, dec in [(1046.5, 0.35, 3.2), (1567.9, 0.32, 3.8), (2093.0, 0.28, 4.5), (2637.0, 0.22, 5.4), (3136.0, 0.18, 6.2), (4186.0, 0.12, 7.5)]:
        out += np.sin(2.0 * math.pi * f * t + 0.15 * np.sin(2.0 * math.pi * 6.5 * t)).astype(np.float32) * amp * np.exp(-t * dec)
    # Deep resonant shatter punch
    out += np.sin(2.0 * math.pi * (140.0 * np.exp(-t * 8.0) + 48.0) * t).astype(np.float32) * 0.45 * np.exp(-t * 4.5)
    return normalize(out, 0.9)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src-dir", required=True, help="Directory containing downloaded CC0 SFX stems")
    args = ap.parse_args()
    src = Path(args.src_dir)
    splashes = src / "water_splash_pack"

    print("Loading verified CC0 real-recorded audio stems...", flush=True)
    roar_raw = load_audio_mono(src / "monster_roar.wav")
    flap_raw = load_audio_mono(src / "dragonflap.wav")
    thunder_raw = load_audio_mono(src / "rain_thunder.ogg")
    wave1_raw = load_audio_mono(src / "wave_01.flac")
    wave2_raw = load_audio_mono(src / "wave_02.flac")
    glass_raw = load_audio_mono(src / "glass_breaking.wav")
    rock_raw = load_audio_mono(src / "rock_break.ogg")
    cave_raw = load_audio_mono(src / "cave_in.ogg")
    breath_raw = load_audio_mono(src / "fire_breath_raw.mp3")
    splash1_raw = load_audio_mono(splashes / "splash_01.ogg")
    splash5_raw = load_audio_mono(splashes / "splash_05.ogg")
    splash7_raw = load_audio_mono(splashes / "splash_07.ogg")
    loop_water_raw = load_audio_mono(splashes / "loop_water_01.ogg")

    print("\nMastering 11 cinematic v0.10.2 Dragon Boss SFX -> game/assets/sfx/ ...", flush=True)

    # 1. dragon_roar.wav — Monumental 22m Azure River Dragon Roar (dual pitch-shifted real monster roar + sub chest rumble + valley reverb)
    roar_core = find_loudest_window(roar_raw, 2.35)
    roar_deep = pitch_shift_resample(roar_core, 0.80)
    roar_mid = pitch_shift_resample(roar_core, 1.06)
    t_r = np.arange(int(2.9 * SR), dtype=np.float32) / SR
    sub_r = np.sin(2.0 * math.pi * (62.0 - 16.0 * np.clip(t_r / 2.5, 0, 1)) * t_r).astype(np.float32) * np.exp(-t_r * 0.95) * np.clip(t_r / 0.14, 0, 1)
    m_roar = mix_layers([
        (normalize(roar_deep), 0.78, 0.0),
        (normalize(butter_filter(roar_mid, "band", (260.0, 3800.0), 2)), 0.45, 0.05),
        (sub_r, 0.34, 0.02),
    ], 2.85)
    m_roar = fade_edges(soft_limit(add_valley_reverb(m_roar, 0.28), 1.45, 0.93), 0.02, 0.28)
    write_wav(OUT_DIR / "dragon_roar.wav", m_roar)

    # 2. water_eruption.wav — Massive Deep-Pool Water-Eruption Emergence & Geyser Detonation
    erupt_mix = mix_layers([
        (normalize(wave2_raw), 0.72, 0.0),
        (normalize(splash1_raw), 0.88, 0.02),
        (normalize(splash5_raw), 0.65, 0.26),
        (normalize(butter_filter(cave_raw, "low", 340.0, 2)), 0.75, 0.0),
    ], 2.65)
    erupt_mix = fade_edges(soft_limit(add_valley_reverb(erupt_mix, 0.20), 1.4, 0.92), 0.01, 0.25)
    write_wav(OUT_DIR / "water_eruption.wav", erupt_mix)

    # 3. tidal_wave.wav — Surging Curling Tsunami Crest Wall (real lossless ocean crash + whitecap spray + low hydro swell)
    t_w = np.arange(int(2.2 * SR), dtype=np.float32) / SR
    swell = np.sin(2.0 * math.pi * (58.0 + 18.0 * np.sin(2.0 * math.pi * 0.55 * t_w)) * t_w).astype(np.float32) * np.exp(-t_w * 1.1)
    wave_mix = mix_layers([
        (normalize(wave1_raw), 0.85, 0.0),
        (normalize(wave2_raw[: int(2.1 * SR)]), 0.62, 0.14),
        (normalize(butter_filter(splash7_raw, "high", 1100.0, 2)), 0.52, 0.06),
        (swell, 0.32, 0.0),
    ], 2.25)
    wave_mix = fade_edges(soft_limit(wave_mix, 1.35, 0.91), 0.02, 0.22)
    write_wav(OUT_DIR / "tidal_wave.wav", wave_mix)

    # 4. thunder_strike.wav — Crisp Real Sky-to-Ground Thunderbolt Crack + Rolling Storm Boom!
    th_clip = find_sharpest_transient(thunder_raw, 0.06, 2.35)
    crack = synth_electric_crack(1.25, seed=77)
    th_mix = mix_layers([
        (crack, 0.86, 0.0),
        (normalize(butter_filter(th_clip, "low", 4200.0, 2)), 0.90, 0.03),
    ], 2.45)
    th_mix = fade_edges(soft_limit(add_valley_reverb(th_mix, 0.22), 1.55, 0.94), 0.004, 0.32)
    write_wav(OUT_DIR / "thunder_strike.wav", th_mix)

    # 5. dragon_wing_beat.wav — Heavy Leathery Dragon Wing Downstroke Whoosh (real CC0 dragonflap.wav!)
    # Slice the strongest single powerful flap pulse (~0.82s) + low air-pressure thump
    flap_single = find_loudest_window(flap_raw, 0.76, 0.02)
    flap_deep = pitch_shift_resample(flap_single, 0.84)
    t_f = np.arange(len(flap_deep), dtype=np.float32) / SR
    air_thump = np.sin(2.0 * math.pi * (78.0 * np.exp(-t_f * 5.0) + 32.0) * t_f).astype(np.float32) * np.exp(-t_f * 6.5) * np.clip(t_f / 0.04, 0, 1)
    wing_mix = mix_layers([
        (normalize(flap_deep), 0.88, 0.0),
        (air_thump, 0.42, 0.03),
    ], min(0.95, len(flap_deep) / SR))
    wing_mix = fade_edges(soft_limit(wing_mix, 1.30, 0.90), 0.015, 0.14)
    write_wav(OUT_DIR / "dragon_wing_beat.wav", wing_mix)

    # 6. dragon_perch_land.wav — Heavy Dragon Claw Slam onto Carved Dragon Pillar Summit!
    land_mix = mix_layers([
        (normalize(rock_raw), 0.85, 0.02),
        (normalize(cave_raw[: int(1.35 * SR)]), 0.82, 0.0),
        (normalize(flap_single), 0.58, 0.0),
    ], 1.45)
    land_mix = fade_edges(soft_limit(add_valley_reverb(land_mix, 0.20), 1.45, 0.92), 0.005, 0.22)
    write_wav(OUT_DIR / "dragon_perch_land.wav", land_mix)

    # 7. dragon_takeoff.wav — Explosive Pillar Push-Off + Giant Wing Gust Burst!
    flap_heavy = pitch_shift_resample(flap_single, 0.76)
    takeoff_mix = mix_layers([
        (normalize(rock_raw), 0.65, 0.0),
        (normalize(flap_heavy), 0.92, 0.04),
        (normalize(flap_single), 0.70, 0.42),
    ], 1.35)
    takeoff_mix = fade_edges(soft_limit(takeoff_mix, 1.40, 0.92), 0.01, 0.18)
    write_wav(OUT_DIR / "dragon_takeoff.wav", takeoff_mix)

    # 8. dragon_breath_roar.wav — Pressurized Hydro-Lightning Dragon Breath Beam!
    br_core = find_loudest_window(breath_raw, 2.75)
    rng = np.random.default_rng(108)
    n_b = int(2.85 * SR)
    t_b = np.arange(n_b, dtype=np.float32) / SR
    arc_mod = (0.55 + 0.45 * np.sin(2.0 * math.pi * 110.0 * t_b)) * rng.standard_normal(n_b).astype(np.float32)
    arc_buzz = butter_filter(arc_mod, "band", (1400.0, 6200.0), 2)
    breath_mix = mix_layers([
        (normalize(pitch_shift_resample(br_core, 0.88)[:n_b]), 0.82, 0.0),
        (normalize(loop_water_raw[:n_b]), 0.55, 0.0),
        (normalize(arc_buzz), 0.34, 0.06),
        (normalize(roar_deep[: int(1.1 * SR)]), 0.38, 0.0),
    ], 2.85)
    breath_mix = fade_edges(soft_limit(breath_mix, 1.40, 0.91), 0.06, 0.26)
    write_wav(OUT_DIR / "dragon_breath_roar.wav", breath_mix)

    # 9. pillar_crystal_shatter.wav — Resonant Jade-Gold Pillar Crystal Shatter (Ender Crystal break!)
    crys_mix = mix_layers([
        (normalize(glass_raw), 0.88, 0.0),
        (synth_crystal_harmonics(1.45), 0.82, 0.0),
        (normalize(butter_filter(cave_raw[: int(0.8 * SR)], "low", 260.0, 2)), 0.48, 0.0),
    ], 1.50)
    crys_mix = fade_edges(soft_limit(add_valley_reverb(crys_mix, 0.25), 1.35, 0.93), 0.004, 0.24)
    write_wav(OUT_DIR / "pillar_crystal_shatter.wav", crys_mix)

    # 10. lightning_chain_arc.wav — Pillar-to-Pillar High-Voltage Tesla Chain Telegraph!
    n_a = int(1.30 * SR)
    t_a = np.arange(n_a, dtype=np.float32) / SR
    rng_a = np.random.default_rng(202)
    # Rising electric hum + intermittent crackling sparks
    f_hum = 120.0 + 180.0 * (t_a / 1.30) ** 1.4
    ph_a = 2.0 * math.pi * np.cumsum(f_hum) / SR
    hum = (np.sin(ph_a) * 0.5 + np.sin(2.0 * ph_a) * 0.32 + np.sin(3.0 * ph_a) * 0.18).astype(np.float32)
    sparks = butter_filter(rng_a.standard_normal(n_a).astype(np.float32), "band", (1800.0, 9000.0), 2)
    gate = (0.25 + 0.75 * (0.5 + 0.5 * np.sin(2.0 * math.pi * 24.0 * t_a)) ** 3) * (0.35 + 0.65 * (t_a / 1.30))
    arc_out = normalize((hum * 0.45 + normalize(sparks) * 0.75) * gate, 0.90)
    arc_out = fade_edges(soft_limit(arc_out, 1.35, 0.88), 0.04, 0.10)
    write_wav(OUT_DIR / "lightning_chain_arc.wav", arc_out)

    # 11. wave_dodge_whoosh.wav — Crisp Rewarding Feedback When Jumping Cleanly Over a Tsunami Crest!
    n_d = int(0.42 * SR)
    t_d = np.arange(n_d, dtype=np.float32) / SR
    rng_d = np.random.default_rng(303)
    whoosh = butter_filter(rng_d.standard_normal(n_d).astype(np.float32), "band", (650.0, 3200.0), 2) * np.sin(math.pi * t_d / 0.42) ** 1.5
    chime = (np.sin(2.0 * math.pi * 784.0 * t_d) * 0.5 + np.sin(2.0 * math.pi * 1174.66 * t_d) * 0.45) * np.exp(-t_d * 7.5)
    dodge_out = fade_edges(soft_limit(normalize(whoosh) * 0.55 + chime.astype(np.float32) * 0.65, 1.25, 0.85), 0.008, 0.08)
    write_wav(OUT_DIR / "wave_dodge_whoosh.wav", dodge_out)

    print("\nALL 11 v0.10.2 Dragon Boss SFX mastered cleanly!", flush=True)


if __name__ == "__main__":
    main()

"""Procedural 16-bit 44100 Hz WAV synthesizer for Orbit Fix Bot."""

import math
import os
import random
import struct
import wave

SR = 44100
TWO_PI = 2.0 * math.pi
MAX_PEAK = 0.890  # <= -1.0 dBFS


def db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def lin_to_db(lin: float) -> float:
    return 20.0 * math.log10(max(lin, 1e-12))


def tri_wave(phase: float) -> float:
    t = (phase / TWO_PI) % 1.0
    return 1.0 - 4.0 * abs(t - 0.5)


def saw_wave(phase: float) -> float:
    t = (phase / TWO_PI) % 1.0
    return 2.0 * t - 1.0


def biquad_process(samples: list[float], kind: str, freqs: list[float], q: float = 1.0) -> list[float]:
    x1 = x2 = y1 = y2 = 0.0
    out = [0.0] * len(samples)
    for i, x0 in enumerate(samples):
        fc = max(25.0, min(SR * 0.45, freqs[i]))
        w0 = TWO_PI * fc / SR
        cos_w0 = math.cos(w0)
        alpha = math.sin(w0) / (2.0 * max(0.2, q))
        if kind == "lowpass":
            b0 = (1.0 - cos_w0) * 0.5
            b1 = 1.0 - cos_w0
            b2 = (1.0 - cos_w0) * 0.5
        elif kind == "bandpass":
            b0 = alpha
            b1 = 0.0
            b2 = -alpha
        else:
            b0 = (1.0 + cos_w0) * 0.5
            b1 = -(1.0 + cos_w0)
            b2 = (1.0 + cos_w0) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cos_w0
        a2 = 1.0 - alpha

        y0 = (b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1 = x1, x0
        y2, y1 = y1, y0
        out[i] = y0
    return out


def adsr_env(n: int, a_ms: float, d_ms: float, s_lvl: float, r_ms: float) -> list[float]:
    a = max(1, int(SR * a_ms / 1000.0))
    d = max(0, int(SR * d_ms / 1000.0))
    r = max(1, int(SR * r_ms / 1000.0))
    if a + d + r > n:
        scale = n / float(a + d + r)
        a = max(1, int(a * scale))
        d = int(d * scale)
        r = max(1, n - a - d)
    s_len = max(0, n - a - d - r)
    env = [0.0] * n
    idx = 0
    for i in range(min(a, n)):
        env[idx] = i / float(a)
        idx += 1
    for i in range(min(d, n - idx)):
        t = i / float(max(1, d))
        env[idx] = 1.0 - (1.0 - s_lvl) * t
        idx += 1
    for _ in range(min(s_len, n - idx)):
        env[idx] = s_lvl
        idx += 1
    rem = n - idx
    for i in range(rem):
        t = i / float(max(1, rem))
        env[idx] = s_lvl * (1.0 - t)
        idx += 1
    if n > 0:
        env[-1] = 0.0
    return env


def normalize_peak(samples: list[float], target_db: float) -> list[float]:
    peak = max((abs(s) for s in samples), default=0.0)
    if peak < 1e-9:
        return samples
    target_lin = min(MAX_PEAK, db_to_lin(target_db))
    scale = target_lin / peak
    return [max(-MAX_PEAK, min(MAX_PEAK, s * scale)) for s in samples]


def write_wav(path: str, samples: list[float]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        pcm = bytearray()
        for s in samples:
            if not math.isfinite(s):
                raise ValueError(f"Non-finite sample in {path}")
            v = int(round(max(-1.0, min(1.0, s)) * 32767.0))
            pcm.extend(struct.pack("<h", v))
        wf.writeframes(bytes(pcm))


def synth_hover_hum(rng: random.Random) -> list[float]:
    dur_s = 2.0
    n = int(SR * dur_s)
    f0 = round(95.0 * dur_s) / dur_s
    f1 = round(190.0 * dur_s) / dur_s
    f_lfo = 2.0 / dur_s  # exact 2 cycles

    fade = int(SR * 0.20)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n + fade * 2)]
    flt = biquad_process(raw, "lowpass", [380.0] * len(raw), q=0.7)
    noise = [flt[i + fade] for i in range(n)]
    for i in range(fade):
        w = 0.5 * (1.0 - math.cos(math.pi * i / fade))
        noise[i] = noise[i] * w + flt[n + fade + i] * (1.0 - w)
    n_peak = max(abs(x) for x in noise) or 1.0
    noise = [x / n_peak for x in noise]

    out = [0.0] * n
    for i in range(n):
        t = i / SR
        lfo = 1.0 + 0.06 * math.sin(TWO_PI * f_lfo * t)
        hum = 0.65 * math.sin(TWO_PI * f0 * t) + 0.25 * tri_wave(TWO_PI * f1 * t)
        out[i] = (hum + 0.10 * noise[i]) * lfo
    return normalize_peak(out, -13.0)


def synth_cryo_charge_loop(rng: random.Random) -> list[float]:
    dur_s = 2.0
    n = int(SR * dur_s)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    n_freqs = [600.0 * ((2400.0 / 600.0) ** (i / max(1, n - 1))) for i in range(n)]
    hiss = biquad_process(raw, "bandpass", n_freqs, q=4.0)
    h_peak = max(abs(x) for x in hiss) or 1.0

    env = adsr_env(n, 40.0, 0.0, 0.85, 40.0)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR
        frac = i / max(1, n - 1)
        freq = 220.0 * ((660.0 / 220.0) ** frac)
        phase += TWO_PI * freq / SR
        trem = 1.0 - (0.18 * (0.5 - 0.5 * math.cos(TWO_PI * 12.0 * t)) if t >= 1.6 else 0.0)
        out[i] = (0.60 * tri_wave(phase) + 0.40 * (hiss[i] / h_peak)) * env[i] * trem
    return normalize_peak(out, -6.0)


def synth_cryo_complete() -> list[float]:
    n1 = int(SR * 0.11)
    n2 = int(SR * 0.31)
    e1 = adsr_env(n1, 5.0, 105.0, 0.0, 0.0)
    e2 = adsr_env(n2, 5.0, 200.0, 0.15, 105.0)
    out = []
    for i in range(n1):
        t = i / SR
        s = 0.80 * math.sin(TWO_PI * 783.99 * t) + 0.20 * math.sin(TWO_PI * 1567.98 * t)
        out.append(s * e1[i])
    for i in range(n2):
        t = i / SR
        s = 0.65 * math.sin(TWO_PI * 1174.66 * t) + 0.15 * math.sin(TWO_PI * 1178.66 * t) + 0.20 * math.sin(TWO_PI * 2349.32 * t)
        out.append(s * e2[i])
    return normalize_peak(out, -3.0)


def synth_extinguish_spray(rng: random.Random) -> list[float]:
    dur_s = 0.48
    n = int(SR * dur_s)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    n120 = int(SR * 0.12)
    freqs = []
    for i in range(n):
        if i < n120:
            freqs.append(3400.0 + (1400.0 - 3400.0) * (i / max(1, n120)))
        else:
            freqs.append(1400.0 + (420.0 - 1400.0) * ((i - n120) / max(1, n - n120)))
    spray = biquad_process(raw, "bandpass", freqs, q=1.4)
    s_peak = max(abs(x) for x in spray) or 1.0

    env = adsr_env(n, 12.0, 160.0, 0.45, 128.0)
    out = [0.0] * n
    phase = 0.0
    n220 = int(SR * 0.22)
    for i in range(n):
        frac = min(1.0, i / max(1, n220))
        f = 380.0 + (110.0 - 380.0) * frac
        phase += TWO_PI * f / SR
        tone = math.sin(phase) * (1.0 - frac * 0.8)
        out[i] = (0.75 * (spray[i] / s_peak) + 0.25 * tone) * env[i]
    return normalize_peak(out, -2.5)


def synth_arc_weld(rng: random.Random) -> list[float]:
    n_arc = int(SR * 0.34)
    n_chime = int(SR * 0.20)
    overlap = int(SR * 0.02)
    n_tot = n_arc + n_chime - overlap

    raw_n = [rng.uniform(-1.0, 1.0) * (1.0 if rng.random() > 0.25 else 0.2) for _ in range(n_arc)]
    n_freqs = [1800.0 + rng.uniform(0.0, 2400.0) for _ in range(n_arc)]
    crackle = biquad_process(raw_n, "highpass", [2200.0] * n_arc, q=1.0)
    c_peak = max(abs(x) for x in crackle) or 1.0

    e_arc = adsr_env(n_arc, 8.0, 120.0, 0.55, 72.0)
    arc = [0.0] * n_arc
    phase = 0.0
    for i in range(n_arc):
        t = i / SR
        mod = 1.0 + 0.35 * math.sin(TWO_PI * 38.0 * t)
        phase += TWO_PI * 160.0 / SR
        sq = 1.0 if math.sin(phase) >= 0.0 else -1.0
        arc_sig = 0.55 * (0.6 * sq + 0.4 * saw_wave(phase)) * mod + 0.45 * (crackle[i] / c_peak)
        arc[i] = arc_sig * e_arc[i]
    arc_flt = biquad_process(arc, "lowpass", [4800.0] * n_arc, q=0.7)

    e_chime = adsr_env(n_chime, 10.0, 110.0, 0.2, 80.0)
    chime = [0.0] * n_chime
    for i in range(n_chime):
        t = i / SR
        f = 523.25 if i < n_chime // 2 else 659.25
        chime[i] = (0.6 * tri_wave(TWO_PI * f * t) + 0.4 * math.sin(TWO_PI * f * t)) * e_chime[i]

    out = [0.0] * n_tot
    for i in range(n_arc):
        out[i] += arc_flt[i] * 0.85
    start2 = n_arc - overlap
    for i in range(n_chime):
        out[start2 + i] += chime[i] * 0.90
    return normalize_peak(out, -2.5)


def synth_invalid_warning() -> list[float]:
    def pulse(dur_ms: float, f0: float, f1: float) -> list[float]:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 6.0, 35.0, 0.4, 14.0)
        raw = [0.0] * n
        phase = 0.0
        for i in range(n):
            f = f0 + (f1 - f0) * (i / max(1, n - 1))
            phase += TWO_PI * f / SR
            sq = 1.0 if math.sin(phase) >= 0.0 else -1.0
            raw[i] = 0.60 * sq + 0.40 * math.sin(phase)
        flt = biquad_process(raw, "lowpass", [900.0] * n, q=0.8)
        return [flt[i] * env[i] for i in range(n)]

    gap = [0.0] * int(SR * 0.025)
    out = pulse(75.0, 240.0, 210.0) + gap + pulse(80.0, 190.0, 165.0)
    return normalize_peak(out, -5.0)


def synth_ui_click(rng: random.Random) -> list[float]:
    n = int(SR * 0.065)
    env = adsr_env(n, 2.0, 45.0, 0.0, 18.0)
    raw = [rng.uniform(-1.0, 1.0) if i < int(SR * 0.008) else 0.0 for i in range(n)]
    tap = biquad_process(raw, "bandpass", [3200.0] * n, q=1.5)
    t_peak = max(abs(x) for x in tap) or 1.0
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 1100.0 + (680.0 - 1100.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        out[i] = (0.75 * math.sin(phase) + 0.25 * (tap[i] / t_peak)) * env[i]
    return normalize_peak(out, -6.0)


def synth_win_jingle() -> list[float]:
    notes = [(523.25, 160.0, False), (659.25, 160.0, False), (783.99, 160.0, False), (1046.50, 970.0, True)]
    out = []
    for freq, dur_ms, vib in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 10.0, 350.0, 0.45, 310.0) if vib else adsr_env(n, 8.0, 90.0, 0.4, 62.0)
        phase = 0.0
        for i in range(n):
            t = i / SR
            f = freq * (1.0 + 0.006 * math.sin(TWO_PI * 5.0 * t)) if vib else freq
            phase += TWO_PI * f / SR
            s = 0.65 * tri_wave(phase) + 0.35 * math.sin(2.0 * phase)
            out.append(s * env[i])
    return normalize_peak(out, -2.0)


def synth_loss_jingle() -> list[float]:
    notes = [(349.23, 349.23, 240.0, False), (293.66, 293.66, 240.0, False), (246.94, 215.0, 620.0, True)]
    raw = []
    for f0, f1, dur_ms, last in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 15.0, 250.0, 0.35, 175.0) if last else adsr_env(n, 12.0, 120.0, 0.5, 108.0)
        phase = 0.0
        for i in range(n):
            f = f0 + (f1 - f0) * (i / max(1, n - 1))
            phase += TWO_PI * f / SR
            s = 0.70 * tri_wave(phase) + 0.30 * math.sin(phase)
            raw.append(s * env[i])
    flt = biquad_process(raw, "lowpass", [1200.0] * len(raw), q=0.7)
    return normalize_peak(flt, -3.0)


def verify_all(folder: str, files: list[tuple[str, bool]]) -> None:
    for fname, is_loop in files:
        fpath = os.path.join(folder, fname)
        with open(fpath, "rb") as f:
            hdr = f.read(12)
        if hdr[:4] != b"RIFF" or hdr[8:12] != b"WAVE":
            raise AssertionError(f"Invalid WAV header: {fname}")
        with wave.open(fpath, "rb") as wf:
            assert wf.getnchannels() == 1
            assert wf.getsampwidth() == 2
            assert wf.getframerate() == SR
            nframes = wf.getnframes()
            dur = nframes / float(SR)
            assert dur > 0.04
            raw = wf.readframes(nframes)
            vals = [v / 32767.0 for (v,) in struct.iter_unpack("<h", raw)]
            peak = max(abs(v) for v in vals)
            peak_db = lin_to_db(peak)
            assert peak_db <= -1.0, f"{fname}: peak {peak_db:.2f} dBFS > -1.0 dBFS"
            seam = abs(vals[0] - vals[-1])
            if is_loop:
                assert seam < 0.02, f"{fname}: loop seam {seam:.4f}"
            print(f"OK {fname:26s} dur={dur:.3f}s peak={peak_db:6.2f} dBFS seam={seam:.5f}")


def synth_powerup_pickup() -> list[float]:
    n = int(SR * 0.35)
    notes = [(523.25, 0.0), (659.25, 0.06), (783.99, 0.12), (1046.50, 0.18)]
    out = [0.0] * n
    for freq, st_s in notes:
        st = int(SR * st_s)
        dur = n - st
        env = adsr_env(dur, 5.0, 110.0, 0.25, 90.0)
        for i in range(dur):
            t = i / SR
            s = 0.55 * tri_wave(TWO_PI * freq * t) + 0.45 * math.sin(TWO_PI * freq * 2.0 * t)
            out[st + i] += s * env[i]
    return normalize_peak(out, -2.5)


def synth_combo_up() -> list[float]:
    n1 = int(SR * 0.09)
    n2 = int(SR * 0.15)
    e1 = adsr_env(n1, 3.0, 70.0, 0.1, 17.0)
    e2 = adsr_env(n2, 3.0, 90.0, 0.2, 57.0)
    out = []
    for i in range(n1):
        t = i / SR
        out.append((0.65 * math.sin(TWO_PI * 880.0 * t) + 0.35 * tri_wave(TWO_PI * 1318.51 * t)) * e1[i])
    for i in range(n2):
        t = i / SR
        out.append((0.65 * math.sin(TWO_PI * 1318.51 * t) + 0.35 * tri_wave(TWO_PI * 1760.0 * t)) * e2[i])
    return normalize_peak(out, -2.5)


def synth_meteor_warn() -> list[float]:
    def ping(dur_ms: float, freq: float) -> list[float]:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 4.0, 80.0, 0.2, 46.0)
        return [(0.75 * math.sin(TWO_PI * freq * (i / SR)) + 0.25 * tri_wave(TWO_PI * freq * 1.5 * (i / SR))) * env[i] for i in range(n)]

    gap = [0.0] * int(SR * 0.04)
    out = ping(130.0, 920.0) + gap + ping(150.0, 1140.0)
    return normalize_peak(out, -4.0)


def synth_meteor_impact(rng: random.Random) -> list[float]:
    n = int(SR * 0.45)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    rumble = biquad_process(raw, "lowpass", [320.0] * n, q=0.9)
    spark = biquad_process(raw, "highpass", [2600.0] * n, q=1.0)
    r_peak = max(abs(x) for x in rumble) or 1.0
    s_peak = max(abs(x) for x in spark) or 1.0

    e_thud = adsr_env(n, 3.0, 180.0, 0.15, 180.0)
    e_spark = adsr_env(n, 6.0, 90.0, 0.05, 80.0)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        frac = i / max(1, n - 1)
        f = 135.0 * ((42.0 / 135.0) ** min(1.0, frac * 1.6))
        phase += TWO_PI * f / SR
        thud = (0.65 * math.sin(phase) + 0.35 * (rumble[i] / r_peak)) * e_thud[i]
        zap = 0.28 * (spark[i] / s_peak) * e_spark[i]
        out[i] = thud + zap
    return normalize_peak(out, -2.0)


def synth_fire_spread(rng: random.Random) -> list[float]:
    n = int(SR * 0.35)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    freqs = [700.0 + (2800.0 - 700.0) * math.sin(math.pi * (i / max(1, n - 1))) for i in range(n)]
    flare = biquad_process(raw, "bandpass", freqs, q=1.8)
    f_peak = max(abs(x) for x in flare) or 1.0
    env = adsr_env(n, 12.0, 130.0, 0.35, 130.0)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 190.0 + (480.0 - 190.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        arc = 0.30 * saw_wave(phase) * (0.6 + 0.4 * math.sin(TWO_PI * 32.0 * (i / SR)))
        out[i] = (0.70 * (flare[i] / f_peak) + arc) * env[i]
    return normalize_peak(out, -3.0)


def synth_star_earn() -> list[float]:
    n = int(SR * 0.28)
    env = adsr_env(n, 4.0, 120.0, 0.22, 110.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        s = 0.60 * math.sin(TWO_PI * 1046.50 * t) + 0.25 * math.sin(TWO_PI * 1567.98 * t) + 0.15 * tri_wave(TWO_PI * 2093.00 * t)
        out[i] = s * env[i]
    return normalize_peak(out, -2.5)


def synth_urgent_tick() -> list[float]:
    n = int(SR * 0.12)
    env = adsr_env(n, 3.0, 55.0, 0.12, 42.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        s = 0.75 * math.sin(TWO_PI * 880.0 * t) + 0.25 * math.sin(TWO_PI * 1760.0 * t)
        out[i] = s * env[i]
    return normalize_peak(out, -6.5)


def main() -> None:
    out_dir = os.path.dirname(os.path.abspath(__file__))
    rng = random.Random(20261131)
    assets = [
        ("sfx_hover_hum.wav", synth_hover_hum(rng), True),
        ("sfx_cryo_charge_loop.wav", synth_cryo_charge_loop(rng), False),
        ("sfx_cryo_complete.wav", synth_cryo_complete(), False),
        ("sfx_extinguish_spray.wav", synth_extinguish_spray(rng), False),
        ("sfx_arc_weld.wav", synth_arc_weld(rng), False),
        ("sfx_invalid_warning.wav", synth_invalid_warning(), False),
        ("sfx_ui_click.wav", synth_ui_click(rng), False),
        ("sfx_win_jingle.wav", synth_win_jingle(), False),
        ("sfx_loss_jingle.wav", synth_loss_jingle(), False),
        ("sfx_powerup_pickup.wav", synth_powerup_pickup(), False),
        ("sfx_combo_up.wav", synth_combo_up(), False),
        ("sfx_meteor_warn.wav", synth_meteor_warn(), False),
        ("sfx_meteor_impact.wav", synth_meteor_impact(rng), False),
        ("sfx_fire_spread.wav", synth_fire_spread(rng), False),
        ("sfx_star_earn.wav", synth_star_earn(), False),
        ("sfx_urgent_tick.wav", synth_urgent_tick(), False),
    ]
    for fname, samples, _ in assets:
        write_wav(os.path.join(out_dir, fname), samples)
    verify_all(out_dir, [(f, lp) for f, _, lp in assets])


if __name__ == "__main__":
    main()

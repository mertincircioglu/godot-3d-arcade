"""Procedural 16-bit 44100 Hz WAV synthesizer for Lumen Garden."""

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


def synth_spirit_glide_loop(rng: random.Random) -> list[float]:
    dur_s = 2.5
    n = int(SR * dur_s)
    f0 = round(174.61 * dur_s) / dur_s
    f1 = round(261.63 * dur_s) / dur_s
    f_lfo = 2.0 / dur_s

    fade = int(SR * 0.25)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n + fade * 2)]
    flt = biquad_process(raw, "lowpass", [520.0] * len(raw), q=0.7)
    air = [flt[i + fade] for i in range(n)]
    for i in range(fade):
        w = 0.5 * (1.0 - math.cos(math.pi * i / fade))
        air[i] = air[i] * w + flt[n + fade + i] * (1.0 - w)
    a_peak = max(abs(x) for x in air) or 1.0
    air = [x / a_peak for x in air]

    out = [0.0] * n
    for i in range(n):
        t = i / SR
        lfo = 1.0 + 0.08 * math.sin(TWO_PI * f_lfo * t)
        hum = 0.60 * math.sin(TWO_PI * f0 * t) + 0.25 * math.sin(TWO_PI * f1 * t)
        out[i] = (hum + 0.15 * air[i]) * lfo
    return normalize_peak(out, -13.5)


def synth_mirror_rotate(rng: random.Random) -> list[float]:
    n = int(SR * 0.24)
    n_stone = int(SR * 0.11)
    raw = [rng.uniform(-1.0, 1.0) if i < n_stone else 0.0 for i in range(n)]
    s_freqs = [580.0 + (820.0 - 580.0) * min(1.0, i / max(1, n_stone)) for i in range(n)]
    stone = biquad_process(raw, "bandpass", s_freqs, q=2.5)
    s_peak = max(abs(x) for x in stone) or 1.0
    e_stone = adsr_env(n_stone, 5.0, 90.0, 0.0, 15.0)

    start_c = int(SR * 0.04)
    n_c = n - start_c
    e_c = adsr_env(n_c, 8.0, 120.0, 0.15, 112.0)

    out = [0.0] * n
    for i in range(n_stone):
        out[i] += 0.45 * (stone[i] / s_peak) * e_stone[i]
    for i in range(n_c):
        t = i / SR
        c = 0.5 * math.sin(TWO_PI * 1318.51 * t) + 0.5 * math.sin(TWO_PI * 1324.0 * t)
        out[start_c + i] += 0.55 * c * e_c[i]
    return normalize_peak(out, -3.0)


def synth_sluice_open(rng: random.Random) -> list[float]:
    n = int(SR * 0.46)
    n_thud = int(SR * 0.12)
    e_thud = adsr_env(n_thud, 3.0, 80.0, 0.0, 37.0)

    n_water = n - int(SR * 0.05)
    start_w = int(SR * 0.05)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n_water)]
    w_freqs = [950.0 + (2200.0 - 950.0) * (i / max(1, n_water - 1)) for i in range(n_water)]
    water = biquad_process(raw, "bandpass", w_freqs, q=1.5)
    w_peak = max(abs(x) for x in water) or 1.0
    e_w = adsr_env(n_water, 40.0, 140.0, 0.4, 160.0)

    out = [0.0] * n
    phase = 0.0
    for i in range(n_thud):
        frac = i / max(1, n_thud - 1)
        f = 130.0 + (75.0 - 130.0) * min(1.0, frac / 0.75)
        phase += TWO_PI * f / SR
        out[i] += 0.55 * tri_wave(phase) * e_thud[i]
    for i in range(n_water):
        t = i / SR
        lfo = 1.0 + 0.18 * math.sin(TWO_PI * 14.0 * t)
        out[start_w + i] += 0.55 * (water[i] / w_peak) * e_w[i] * lfo
    return normalize_peak(out, -2.5)


def synth_sluice_close(rng: random.Random) -> list[float]:
    n = int(SR * 0.26)
    env = adsr_env(n, 4.0, 120.0, 0.15, 96.0)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    n_freqs = [1100.0 + (380.0 - 1100.0) * (i / max(1, n - 1)) for i in range(n)]
    drain = biquad_process(raw, "bandpass", n_freqs, q=1.3)
    d_peak = max(abs(x) for x in drain) or 1.0

    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 115.0 + (62.0 - 115.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        thud = 0.5 * math.sin(phase) + 0.5 * tri_wave(phase)
        out[i] = (0.70 * thud + 0.30 * (drain[i] / d_peak)) * env[i]
    return normalize_peak(out, -3.5)


def synth_flower_bloom() -> list[float]:
    n = int(SR * 0.78)
    notes = [(698.46, 0.0), (880.00, 0.075), (1046.50, 0.150)]
    out = [0.0] * n
    for freq, start_s in notes:
        st = int(SR * start_s)
        dur = n - st
        env = adsr_env(dur, 10.0, 220.0, 0.35, 220.0)
        for i in range(dur):
            t = i / SR
            s = 0.55 * math.sin(TWO_PI * freq * t) + 0.45 * tri_wave(TWO_PI * freq * t)
            out[st + i] += s * env[i]
    return normalize_peak(out, -2.0)


def synth_invalid_warning() -> list[float]:
    def pulse(dur_ms: float, f0: float, f1: float) -> list[float]:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 6.0, 40.0, 0.3, 19.0)
        raw = [0.0] * n
        phase = 0.0
        for i in range(n):
            f = f0 + (f1 - f0) * (i / max(1, n - 1))
            phase += TWO_PI * f / SR
            sq = 1.0 if math.sin(phase) >= 0.0 else -1.0
            raw[i] = 0.65 * tri_wave(phase) + 0.35 * (0.5 * sq + 0.5 * math.sin(phase))
        flt = biquad_process(raw, "lowpass", [750.0] * n, q=0.8)
        return [flt[i] * env[i] for i in range(n)]

    gap = [0.0] * int(SR * 0.025)
    out = pulse(75.0, 280.0, 235.0) + gap + pulse(80.0, 210.0, 175.0)
    return normalize_peak(out, -5.5)


def synth_ui_click(rng: random.Random) -> list[float]:
    n = int(SR * 0.065)
    env = adsr_env(n, 2.0, 45.0, 0.0, 18.0)
    raw = [rng.uniform(-1.0, 1.0) if i < int(SR * 0.005) else 0.0 for i in range(n)]
    tap = biquad_process(raw, "bandpass", [2800.0] * n, q=1.5)
    t_peak = max(abs(x) for x in tap) or 1.0
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 960.0 + (620.0 - 960.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        out[i] = (0.85 * math.sin(phase) + 0.15 * (tap[i] / t_peak)) * env[i]
    return normalize_peak(out, -6.0)


def synth_win_jingle() -> list[float]:
    notes = [(349.23, 150.0, False), (440.00, 150.0, False), (523.25, 150.0, False), (587.33, 150.0, False), (698.46, 1000.0, True)]
    out = []
    for freq, dur_ms, final in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 12.0, 420.0, 0.4, 288.0) if final else adsr_env(n, 8.0, 90.0, 0.35, 52.0)
        for i in range(n):
            t = i / SR
            s = 0.60 * math.sin(TWO_PI * freq * t) + 0.40 * tri_wave(TWO_PI * freq * t)
            if final:
                s = 0.70 * s + 0.30 * math.sin(TWO_PI * 349.23 * t)
            out.append(s * env[i])
    return normalize_peak(out, -2.0)


def synth_loss_jingle() -> list[float]:
    notes = [(293.66, 293.66, 260.0, False), (233.08, 233.08, 260.0, False), (196.00, 174.61, 630.0, True)]
    raw = []
    for f0, f1, dur_ms, last in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 15.0, 260.0, 0.3, 185.0) if last else adsr_env(n, 12.0, 130.0, 0.45, 118.0)
        phase = 0.0
        for i in range(n):
            f = f0 + (f1 - f0) * (i / max(1, n - 1))
            phase += TWO_PI * f / SR
            s = 0.70 * tri_wave(phase) + 0.30 * math.sin(phase)
            raw.append(s * env[i])
    flt = biquad_process(raw, "lowpass", [1000.0] * len(raw), q=0.7)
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


def synth_pickup_bonus() -> list[float]:
    notes = [(783.99, 95.0), (1046.50, 95.0), (1318.51, 130.0)]
    out = []
    for freq, dur_ms in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 4.0, dur_ms * 0.65, 0.2, dur_ms * 0.25)
        for i in range(n):
            t = i / SR
            s = 0.65 * math.sin(TWO_PI * freq * t) + 0.25 * math.sin(TWO_PI * freq * 2.0 * t) + 0.10 * tri_wave(TWO_PI * freq * t)
            out.append(s * env[i])
    return normalize_peak(out, -2.5)


def synth_combo_chime() -> list[float]:
    n = int(SR * 0.42)
    notes = [(880.00, 0.0), (1046.50, 0.055), (1318.51, 0.110), (1567.98, 0.165)]
    out = [0.0] * n
    for freq, st_s in notes:
        st = int(SR * st_s)
        dur = n - st
        env = adsr_env(dur, 5.0, 140.0, 0.25, 110.0)
        for i in range(dur):
            t = i / SR
            s = 0.65 * math.sin(TWO_PI * freq * t) + 0.35 * tri_wave(TWO_PI * freq * t)
            out[st + i] += s * env[i]
    return normalize_peak(out, -2.0)


def synth_hint_chime(rng: random.Random) -> list[float]:
    n = int(SR * 0.36)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    air = biquad_process(raw, "bandpass", [1800.0] * n, q=3.5)
    a_peak = max(abs(x) for x in air) or 1.0
    env = adsr_env(n, 20.0, 160.0, 0.25, 140.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        harp = 0.55 * math.sin(TWO_PI * 698.46 * t) + 0.30 * math.sin(TWO_PI * 1046.50 * t)
        out[i] = (harp + 0.15 * (air[i] / a_peak)) * env[i]
    return normalize_peak(out, -4.5)


def synth_star_earn() -> list[float]:
    n = int(SR * 0.28)
    env = adsr_env(n, 4.0, 120.0, 0.22, 110.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        s = 0.60 * math.sin(TWO_PI * 1174.66 * t) + 0.25 * math.sin(TWO_PI * 1760.00 * t) + 0.15 * tri_wave(TWO_PI * 1174.66 * t)
        out[i] = s * env[i]
    return normalize_peak(out, -2.5)


def synth_cloud_block(rng: random.Random) -> list[float]:
    n = int(SR * 0.30)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    freqs = [720.0 + (240.0 - 720.0) * (i / max(1, n - 1)) for i in range(n)]
    wind = biquad_process(raw, "lowpass", freqs, q=1.1)
    w_peak = max(abs(x) for x in wind) or 1.0
    env = adsr_env(n, 35.0, 110.0, 0.35, 115.0)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 220.0 + (140.0 - 220.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        out[i] = (0.65 * (wind[i] / w_peak) + 0.35 * math.sin(phase)) * env[i]
    return normalize_peak(out, -6.0)


def synth_prism_filter() -> list[float]:
    n = int(SR * 0.34)
    env = adsr_env(n, 10.0, 140.0, 0.25, 140.0)
    out = [0.0] * n
    phase1 = phase2 = 0.0
    for i in range(n):
        frac = i / max(1, n - 1)
        f1 = 987.77 + (1479.98 - 987.77) * frac
        f2 = 1318.51 + (1975.53 - 1318.51) * frac
        phase1 += TWO_PI * f1 / SR
        phase2 += TWO_PI * f2 / SR
        out[i] = (0.55 * math.sin(phase1) + 0.45 * math.sin(phase2)) * env[i]
    return normalize_peak(out, -3.0)


def main() -> None:
    out_dir = os.path.dirname(os.path.abspath(__file__))
    rng = random.Random(20261132)
    assets = [
        ("sfx_spirit_glide_loop.wav", synth_spirit_glide_loop(rng), True),
        ("sfx_mirror_rotate.wav", synth_mirror_rotate(rng), False),
        ("sfx_sluice_open.wav", synth_sluice_open(rng), False),
        ("sfx_sluice_close.wav", synth_sluice_close(rng), False),
        ("sfx_flower_bloom.wav", synth_flower_bloom(), False),
        ("sfx_invalid_warning.wav", synth_invalid_warning(), False),
        ("sfx_ui_click.wav", synth_ui_click(rng), False),
        ("sfx_win_jingle.wav", synth_win_jingle(), False),
        ("sfx_loss_jingle.wav", synth_loss_jingle(), False),
        ("sfx_pickup_bonus.wav", synth_pickup_bonus(), False),
        ("sfx_combo_chime.wav", synth_combo_chime(), False),
        ("sfx_hint_chime.wav", synth_hint_chime(rng), False),
        ("sfx_star_earn.wav", synth_star_earn(), False),
        ("sfx_cloud_block.wav", synth_cloud_block(rng), False),
        ("sfx_prism_filter.wav", synth_prism_filter(), False),
    ]
    for fname, samples, _ in assets:
        write_wav(os.path.join(out_dir, fname), samples)
    verify_all(out_dir, [(f, lp) for f, _, lp in assets])


if __name__ == "__main__":
    main()

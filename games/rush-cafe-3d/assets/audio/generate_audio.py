"""Procedural 16-bit 44100 Hz WAV synthesizer for Rush Cafe 3D."""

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


def synth_barista_move_loop(rng: random.Random) -> list[float]:
    dur_s = 1.2
    n = int(SR * dur_s)
    f0 = round(110.0 * dur_s) / dur_s
    f1 = round(220.0 * dur_s) / dur_s
    f_lfo = 6.0 / dur_s  # exact 6 cycles (5 Hz)

    fade = int(SR * 0.15)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n + fade * 2)]
    flt = biquad_process(raw, "lowpass", [550.0] * len(raw), q=0.8)
    tex = [flt[i + fade] for i in range(n)]
    for i in range(fade):
        w = 0.5 * (1.0 - math.cos(math.pi * i / fade))
        tex[i] = tex[i] * w + flt[n + fade + i] * (1.0 - w)
    t_peak = max(abs(x) for x in tex) or 1.0
    tex = [x / t_peak for x in tex]

    out = [0.0] * n
    for i in range(n):
        t = i / SR
        pulse = 1.0 + 0.15 * math.sin(TWO_PI * f_lfo * t)
        hum = 0.55 * math.sin(TWO_PI * f0 * t) + 0.20 * tri_wave(TWO_PI * f1 * t)
        out[i] = (hum + 0.25 * tex[i] * pulse) * (0.9 + 0.1 * pulse)
    return normalize_peak(out, -13.0)


def synth_item_pickup(rng: random.Random) -> list[float]:
    n = int(SR * 0.145)
    n_pop = int(SR * 0.095)
    env = adsr_env(n, 4.0, 85.0, 0.15, 31.0)
    raw = [rng.uniform(-1.0, 1.0) if i < int(SR * 0.010) else 0.0 for i in range(n)]
    tap = biquad_process(raw, "bandpass", [2400.0] * n, q=1.4)
    t_peak = max(abs(x) for x in tap) or 1.0

    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        frac = min(1.0, i / max(1, n_pop))
        f = 310.0 + (680.0 - 310.0) * frac
        phase += TWO_PI * f / SR
        out[i] = (0.85 * math.sin(phase) + 0.15 * (tap[i] / t_peak)) * env[i]
    return normalize_peak(out, -3.0)


def synth_brew_loop(rng: random.Random) -> list[float]:
    dur_s = 2.0
    n = int(SR * dur_s)
    n1400 = int(SR * 1.4)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    n_freqs = []
    for i in range(n):
        if i < n1400:
            n_freqs.append(1200.0 + (2600.0 - 1200.0) * (i / max(1, n1400)))
        else:
            n_freqs.append(2600.0 + (3200.0 - 2600.0) * ((i - n1400) / max(1, n - n1400)))
    steam = biquad_process(raw, "bandpass", n_freqs, q=2.2)
    s_peak = max(abs(x) for x in steam) or 1.0

    env = adsr_env(n, 60.0, 0.0, 0.85, 80.0)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 85.0 + (105.0 - 85.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        pump = 0.6 * tri_wave(phase) + 0.4 * math.sin(2.0 * phase)
        out[i] = (0.70 * (steam[i] / s_peak) + 0.30 * pump) * env[i]
    return normalize_peak(out, -5.5)


def synth_brew_ready() -> list[float]:
    n = int(SR * 0.38)
    env = adsr_env(n, 2.0, 220.0, 0.15, 98.0)
    out = [0.0] * n
    f = 1396.91
    for i in range(n):
        t = i / SR
        s = (
            0.70 * math.sin(TWO_PI * f * t)
            + 0.20 * math.sin(TWO_PI * 2.0 * f * t)
            + 0.10 * math.sin(TWO_PI * 3.0 * f * t)
        )
        out[i] = s * env[i]
    return normalize_peak(out, -2.0)


def synth_serve_chime() -> list[float]:
    n1 = int(SR * 0.11)
    n2 = int(SR * 0.35)
    e1 = adsr_env(n1, 3.0, 107.0, 0.0, 0.0)
    e2 = adsr_env(n2, 3.0, 220.0, 0.2, 127.0)
    out = []
    for i in range(n1):
        t = i / SR
        out.append((0.65 * math.sin(TWO_PI * 1046.50 * t) + 0.35 * tri_wave(TWO_PI * 1046.50 * t)) * e1[i])
    for i in range(n2):
        t = i / SR
        out.append((0.65 * math.sin(TWO_PI * 1318.51 * t) + 0.35 * tri_wave(TWO_PI * 1318.51 * t)) * e2[i])
    return normalize_peak(out, -2.0)


def synth_serve_combo_chime() -> list[float]:
    notes = [(1046.50, 90.0, False), (1318.51, 90.0, False), (1567.98, 360.0, True)]
    out = []
    for freq, dur_ms, last in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 4.0, 230.0, 0.25, 126.0) if last else adsr_env(n, 3.0, 87.0, 0.0, 0.0)
        for i in range(n):
            t = i / SR
            out.append((0.70 * math.sin(TWO_PI * freq * t) + 0.30 * tri_wave(TWO_PI * freq * t)) * env[i])
    return normalize_peak(out, -1.8)


def synth_invalid_warning() -> list[float]:
    def pulse(dur_ms: float, f0: float, f1: float) -> list[float]:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 5.0, 40.0, 0.35, 15.0)
        raw = [0.0] * n
        phase = 0.0
        for i in range(n):
            f = f0 + (f1 - f0) * (i / max(1, n - 1))
            phase += TWO_PI * f / SR
            sq = 1.0 if math.sin(phase) >= 0.0 else -1.0
            raw[i] = 0.55 * sq + 0.45 * tri_wave(phase)
        flt = biquad_process(raw, "lowpass", [850.0] * n, q=0.8)
        return [flt[i] * env[i] for i in range(n)]

    gap = [0.0] * int(SR * 0.025)
    out = pulse(75.0, 220.0, 185.0) + gap + pulse(85.0, 175.0, 150.0)
    return normalize_peak(out, -5.0)


def synth_ui_click(rng: random.Random) -> list[float]:
    n = int(SR * 0.065)
    env = adsr_env(n, 2.0, 45.0, 0.0, 18.0)
    raw = [rng.uniform(-1.0, 1.0) if i < int(SR * 0.006) else 0.0 for i in range(n)]
    tap = biquad_process(raw, "bandpass", [3000.0] * n, q=1.5)
    t_peak = max(abs(x) for x in tap) or 1.0
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = 1050.0 + (660.0 - 1050.0) * (i / max(1, n - 1))
        phase += TWO_PI * f / SR
        out[i] = (0.80 * math.sin(phase) + 0.20 * (tap[i] / t_peak)) * env[i]
    return normalize_peak(out, -6.0)


def synth_win_jingle() -> list[float]:
    notes = [(523.25, 130.0, False), (659.25, 130.0, False), (783.99, 130.0, False), (880.00, 130.0, False), (1046.50, 930.0, True)]
    out = []
    for freq, dur_ms, vib in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 8.0, 360.0, 0.45, 282.0) if vib else adsr_env(n, 6.0, 80.0, 0.35, 44.0)
        phase = 0.0
        for i in range(n):
            t = i / SR
            f = freq * (1.0 + 0.006 * math.sin(TWO_PI * 5.0 * t)) if vib else freq
            phase += TWO_PI * f / SR
            s = 0.55 * tri_wave(phase) + 0.45 * math.sin(phase)
            out.append(s * env[i])
    return normalize_peak(out, -2.0)


def synth_loss_jingle() -> list[float]:
    notes = [(392.00, 392.00, 250.0, False), (329.63, 329.63, 250.0, False), (261.63, 233.08, 600.0, True)]
    raw = []
    for f0, f1, dur_ms, last in notes:
        n = int(SR * dur_ms / 1000.0)
        env = adsr_env(n, 15.0, 250.0, 0.3, 175.0) if last else adsr_env(n, 12.0, 120.0, 0.45, 118.0)
        phase = 0.0
        for i in range(n):
            f = f0 + (f1 - f0) * (i / max(1, n - 1))
            phase += TWO_PI * f / SR
            s = 0.70 * tri_wave(phase) + 0.30 * math.sin(phase)
            raw.append(s * env[i])
    flt = biquad_process(raw, "lowpass", [1150.0] * len(raw), q=0.7)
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


def main() -> None:
    out_dir = os.path.dirname(os.path.abspath(__file__))
    rng = random.Random(20261133)
    assets = [
        ("sfx_barista_move_loop.wav", synth_barista_move_loop(rng), True),
        ("sfx_item_pickup.wav", synth_item_pickup(rng), False),
        ("sfx_brew_loop.wav", synth_brew_loop(rng), False),
        ("sfx_brew_ready.wav", synth_brew_ready(), False),
        ("sfx_serve_chime.wav", synth_serve_chime(), False),
        ("sfx_serve_combo_chime.wav", synth_serve_combo_chime(), False),
        ("sfx_invalid_warning.wav", synth_invalid_warning(), False),
        ("sfx_ui_click.wav", synth_ui_click(rng), False),
        ("sfx_win_jingle.wav", synth_win_jingle(), False),
        ("sfx_loss_jingle.wav", synth_loss_jingle(), False),
    ]
    for fname, samples, _ in assets:
        write_wav(os.path.join(out_dir, fname), samples)
    verify_all(out_dir, [(f, lp) for f, _, lp in assets])


if __name__ == "__main__":
    main()

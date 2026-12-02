"""Synthesizes every Grub Shooter sound from scratch. Nothing sampled.
Run: python3 make_sfx.py OUT_DIR"""
import sys, os
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(7)
OUT = sys.argv[1]


def t_of(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, d=0.1, s=0.0, r=0.05, sl=None):
    """attack, decay to s, hold, release; n samples"""
    e = np.ones(n) * s
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    A = max(A, 1)
    e[:A] = np.linspace(0, 1, A)
    e[A:A + D] = np.linspace(1, s, len(e[A:A + D]))
    if R > 0:
        e[-R:] *= np.linspace(1, 0, len(e[-R:]))
    return e


def expdec(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def lp(x, f, order=2):
    return sosfilt(butter(order, min(f, SR / 2 - 100), 'low', fs=SR, output='sos'), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, 'high', fs=SR, output='sos'), x)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], 'band', fs=SR, output='sos'), x)


def noise(n):
    return rng.standard_normal(n)


def sweep_sine(f0, f1, d, curve=1.0):
    n = int(SR * d)
    k = np.linspace(0, 1, n) ** curve
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def save(name, x, peak=0.9):
    x = x - np.mean(x)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * peak
    # 5ms fade out to kill clicks
    f = min(len(x), int(0.005 * SR))
    x[-f:] *= np.linspace(1, 0, f)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))


# ------------------------------------------------------------ Guppy's voice
# A small creature voice: additive harmonics shaped by mouth formants, with a
# throaty flutter (the "growl") riding on top. Cute pitch, rough texture.

VOWELS = {
    "oo": [(320, 120, 1.0), (800, 150, 0.4), (2300, 250, 0.08)],
    "oh": [(500, 120, 1.0), (900, 150, 0.6), (2400, 250, 0.1)],
    "ah": [(800, 150, 1.0), (1250, 180, 0.7), (2600, 280, 0.2)],
    "eh": [(600, 130, 1.0), (1800, 200, 0.6), (2700, 280, 0.25)],
    "ee": [(330, 110, 1.0), (2300, 220, 0.5), (3000, 300, 0.3)],
    "rr": [(450, 140, 1.0), (1150, 160, 0.5), (1600, 200, 0.4)],
}


def formant_gain(f, forms):
    g = np.zeros_like(f)
    for fc, bw, amp in forms:
        g += amp / (1 + ((f - fc) / bw) ** 2)
    return g + 0.02


def voice(pitch_pts, vowel_pts, dur, growl=0.6, growl_hz=36.0, breath=0.08, jitter=0.012):
    """pitch_pts/vowel_pts: lists of (time_frac, value)."""
    n = int(SR * dur)
    tt = np.linspace(0, 1, n)
    f0 = np.interp(tt, [p[0] for p in pitch_pts], [p[1] for p in pitch_pts])
    # natural wobble
    wob = np.cumsum(rng.standard_normal(n)) / np.sqrt(n) * 30
    wob = lp(wob, 8) 
    f0 = f0 * (1 + jitter * wob / (np.std(wob) + 1e-9))
    f0 *= 1 + 0.015 * np.sin(2 * np.pi * 6 * t_of(dur))
    phase = 2 * np.pi * np.cumsum(f0) / SR
    # blend formants along the vowel path
    keys = [v[1] for v in vowel_pts]
    times = [v[0] for v in vowel_pts]
    out = np.zeros(n)
    kmax = int(7000 / f0.min())
    # per-vowel weight curves
    weights = []
    for i in range(len(keys)):
        w = np.zeros(len(keys))
        w[i] = 1
        weights.append(np.interp(tt, times, w))
    for k in range(1, kmax + 1):
        fk = k * f0
        g = np.zeros(n)
        for i, key in enumerate(keys):
            g += weights[i] * formant_gain(fk, VOWELS[key])
        g *= (fk < 9000)
        out += g * np.sin(k * phase) / k ** 0.35
    # growl: fluttery amplitude modulation + a subharmonic
    gm = growl_hz * (1 + 0.15 * np.sin(2 * np.pi * 3 * t_of(dur)))
    flutter = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(gm) / SR)) * 0.8 + 0.1
    flutter = lp(flutter, 400)
    out = out * (1 - growl + growl * flutter)
    out += growl * 0.35 * np.sin(phase / 2) * lp(np.abs(out), 50)
    # breath noise through the same mouth
    br = bp(noise(n), 900, 3500) * breath * np.max(np.abs(out))
    out += br
    # soft saturation for a bit of grit
    out = np.tanh(out / (np.max(np.abs(out)) + 1e-9) * (1.4 + growl))
    return out


def g_env(n, a=0.02, r=0.08):
    return env(n, a, 0.0, 1.0, r)


def guppy_sounds():
    # Fired: "rrrah!" rising, eager
    for i, (lo, hi) in enumerate([(300, 560), (330, 610), (280, 520)]):
        d = 0.32 + 0.03 * i
        x = voice([(0, lo), (0.55, hi), (1, hi * 0.9)], [(0, "rr"), (0.4, "oh"), (1, "ah")], d, growl=0.65)
        save(f"guppy_launch_{i}", x * g_env(len(x), 0.015, 0.09), 0.8)
    # Happy after a hit: trilly "brrip!"
    for i, base in enumerate([460, 520]):
        d = 0.3
        pts = [(0, base), (0.6, base * 1.05), (0.8, base * 1.4), (1, base * 1.55)]
        x = voice(pts, [(0, "rr"), (0.6, "eh"), (1, "ee")], d, growl=0.75, growl_hz=28)
        save(f"guppy_happy_{i}", x * g_env(len(x), 0.01, 0.06), 0.7)
    # Hurt / worried: falling grumble
    x = voice([(0, 440), (1, 250)], [(0, "eh"), (1, "oo")], 0.42, growl=0.7, growl_hz=30)
    save("guppy_hurt", x * g_env(len(x), 0.02, 0.15), 0.7)
    # Locked back in: tiny "mrrp"
    x = voice([(0, 380), (0.7, 470), (1, 520)], [(0, "oo"), (1, "eh")], 0.16, growl=0.55, growl_hz=40)
    save("guppy_lockin", x * g_env(len(x), 0.008, 0.05), 0.55)
    # Power move: big (for him) roar
    x = voice([(0, 210), (0.3, 400), (0.75, 360), (1, 280)], [(0, "rr"), (0.25, "ah"), (0.8, "ah"), (1, "oh")],
              0.75, growl=0.85, growl_hz=44, breath=0.15)
    save("guppy_power", x * g_env(len(x), 0.03, 0.25), 0.9)
    # Victory cheer
    x = voice([(0, 420), (0.35, 640), (0.5, 560), (0.85, 760), (1, 820)], [(0, "ah"), (0.5, "ee"), (1, "ee")],
              0.55, growl=0.5, growl_hz=30)
    save("guppy_cheer", x * g_env(len(x), 0.01, 0.12), 0.75)


# ------------------------------------------------------------ effects

def pings(n, count, f_lo, f_hi, spread, dec_lo=0.03, dec_hi=0.18):
    out = np.zeros(n)
    for _ in range(count):
        st = int(rng.uniform(0, spread) * SR)
        f = rng.uniform(f_lo, f_hi)
        d = rng.uniform(dec_lo, dec_hi)
        m = min(n - st, int(d * 6 * SR))
        if m <= 0:
            continue
        tt = np.arange(m) / SR
        tone = np.sin(2 * np.pi * f * tt) + 0.4 * np.sin(2 * np.pi * f * 2.76 * tt)
        out[st:st + m] += tone * np.exp(-tt / d) * rng.uniform(0.3, 1.0)
    return out


def launch():
    d = 0.4
    n = int(SR * d)
    thump = sweep_sine(150, 45, d, 0.4) * expdec(n, 0.07)
    click = hp(noise(n), 2000) * expdec(n, 0.004)
    tt = t_of(d)
    whoosh = noise(n)
    whoosh = bp(whoosh, 600, 2500) * np.exp(-((tt - 0.09) / 0.07) ** 2)
    pneu = bp(noise(n), 3000, 9000) * expdec(n, 0.03)
    save("launch", thump * 1.0 + click * 0.4 + whoosh * 0.5 + pneu * 0.25)


def hatch():
    d = 0.35
    n = int(SR * d)
    pop = lp(noise(n), 3000) * expdec(n, 0.008)
    crystal = pings(n, 5, 2200, 4800, 0.02, 0.05, 0.12)
    sub = np.sin(2 * np.pi * 220 * t_of(d)) * expdec(n, 0.03)
    save("hatch", pop * 0.7 + crystal * 0.6 + sub * 0.4, 0.7)


def shatter(name, d=0.55, count=26, boom=0.0, peak=0.85):
    n = int(SR * d)
    glass = pings(n, count, 1800, 7500, d * 0.35)
    hiss = hp(noise(n), 3000) * expdec(n, 0.06)
    crack = lp(noise(n), 2500) * expdec(n, 0.012)
    thud = sweep_sine(110, 40, d, 0.3) * expdec(n, 0.09)
    x = glass * 0.55 + hiss * 0.35 + crack * 0.8 + thud * (0.6 + boom)
    save(name, x, peak)


def rock_impact():
    d = 0.4
    n = int(SR * d)
    crunch = lp(noise(n), 1500) * expdec(n, 0.05)
    grit = np.zeros(n)
    for _ in range(40):
        st = int(rng.uniform(0, 0.18) * SR)
        m = int(0.006 * SR)
        grit[st:st + m] += lp(noise(m), 4000) * rng.uniform(0.2, 1)
    thud = sweep_sine(90, 35, d, 0.3) * expdec(n, 0.08)
    save("rock_impact", crunch + grit * 0.6 + thud * 0.9, 0.8)


def rock_launch():
    d = 0.35
    n = int(SR * d)
    thump = sweep_sine(110, 40, d, 0.4) * expdec(n, 0.06)
    rattle = bp(noise(n), 300, 1500) * expdec(n, 0.05)
    save("rock_launch", thump + rattle * 0.5, 0.65)


def player_hurt():
    d = 0.35
    n = int(SR * d)
    thud = sweep_sine(130, 50, d, 0.3) * expdec(n, 0.06)
    body = lp(noise(n), 700) * expdec(n, 0.05)
    ring = np.sin(2 * np.pi * 2900 * t_of(d)) * expdec(n, 0.1) * 0.08
    save("player_hurt", thud + body * 0.6 + ring, 0.8)


def raider_hit():
    d = 0.3
    n = int(SR * d)
    smack = lp(noise(n), 3500) * expdec(n, 0.015)
    thud = sweep_sine(160, 60, d, 0.3) * expdec(n, 0.05)
    tick = np.sin(2 * np.pi * 1600 * t_of(d)) * expdec(n, 0.02)
    save("raider_hit", smack + thud + tick * 0.3, 0.8)


def chime(notes, step, dur_each, name, bright=1.0, peak=0.7, tail=0.4):
    d = step * len(notes) + tail + dur_each
    n = int(SR * d)
    out = np.zeros(n)
    for i, f in enumerate(notes):
        st = int(i * step * SR)
        m = min(n - st, int((dur_each + tail) * SR))
        tt = np.arange(m) / SR
        tone = (np.sin(2 * np.pi * f * tt) + 0.5 * bright * np.sin(2 * np.pi * 2 * f * tt)
                + 0.25 * bright * np.sin(2 * np.pi * 3.01 * f * tt))
        out[st:st + m] += tone * np.exp(-tt / (dur_each * 0.6)) * np.minimum(tt / 0.004, 1)
    save(name, out, peak)


def power_ready():
    chime([523, 659, 784, 1047, 1568], 0.06, 0.35, "power_ready", 1.0, 0.6)


def lockin():
    d = 0.22
    n = int(SR * d)
    tt = t_of(d)
    metal = sum(np.sin(2 * np.pi * f * tt) * a for f, a in [(930, 1), (1420, 0.7), (2310, 0.5), (3870, 0.3)])
    metal *= expdec(n, 0.035)
    click = hp(noise(n), 3000) * expdec(n, 0.003)
    save("lockin", metal * 0.6 + click, 0.5)


def burst():
    d = 1.6
    n = int(SR * d)
    sub = sweep_sine(70, 28, d, 0.5) * expdec(n, 0.45)
    blast = noise(n)
    blast = lp(blast, 1800) * expdec(n, 0.18)
    glass = pings(n, 60, 1500, 8000, 0.6, 0.05, 0.3)
    swell = bp(noise(n), 400, 1200) * np.exp(-((tt := t_of(d)) - 0.05) ** 2 / 0.01)
    x = sub * 1.2 + blast * 0.9 + glass * 0.5 + swell * 0.3
    x = np.tanh(x * 1.6)
    save("burst", x, 0.95)


def alert():
    d = 0.55
    n = int(SR * d)
    tt = t_of(d)
    f = np.where((tt % 0.18) < 0.09, 660, 880)
    sq = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
    sq = lp(sq, 2400) * env(n, 0.005, 0.0, 1.0, 0.08) * (tt < 0.45)
    save("alert", sq, 0.35)


def victory():
    notes = [392, 523, 659, 784]
    d = 1.3
    n = int(SR * d)
    out = np.zeros(n)
    for i, f in enumerate(notes):
        st = int(i * 0.09 * SR)
        length = 0.5 if i == 3 else 0.12
        m = min(n - st, int((length + 0.5) * SR))
        tt = np.arange(m) / SR
        saw = 2 * ((f * tt) % 1) - 1 + 0.5 * (2 * ((f * 1.005 * tt) % 1) - 1)
        e = np.minimum(tt / 0.01, 1) * np.exp(-np.maximum(tt - length, 0) / 0.12)
        out[st:st + m] += lp(saw, 2200 + 800 * i) * e
    save("victory", out, 0.55)


def ui_tick():
    d = 0.06
    n = int(SR * d)
    x = np.sin(2 * np.pi * 1800 * t_of(d)) * expdec(n, 0.008) + hp(noise(n), 4000) * expdec(n, 0.002) * 0.3
    save("ui_tick", x, 0.3)


def raider_down():
    d = 0.7
    n = int(SR * d)
    thud = sweep_sine(80, 30, d, 0.4) * expdec(n, 0.12)
    clatter = pings(n, 12, 600, 2400, 0.3, 0.02, 0.07)
    dust = lp(noise(n), 900) * expdec(n, 0.15)
    save("raider_down", thud + clatter * 0.4 + dust * 0.5, 0.8)


os.makedirs(OUT, exist_ok=True)
guppy_sounds()
launch(); hatch(); rock_impact(); rock_launch(); player_hurt(); raider_hit()
shatter("shatter"); shatter("shatter_big", 0.9, 50, boom=0.6, peak=0.9)
power_ready(); lockin(); burst(); alert(); victory(); ui_tick(); raider_down()
print("\n".join(sorted(os.listdir(OUT))))

"""Music, ambience and footsteps for Grub Shooter, synthesized from scratch.
Run: python3 tools/make_music.py   (writes music/*.ogg and sfx/step_*.wav)

Tracks (all seamless loops):
  woods   exploring Ryder's woods: warm, curious, harp plucks + marimba hook
  home    Ryder's cabin: cozy electric piano, soft brushes
  lab     the lab under the shack: glassy arps, a ticking groove
  combat  Grub Grabber fights: driving bass, drums, synth stabs
  intro   the opening night: slow pads and a lonely bell
Ambience: amb_woods (cave wind, crickets, chirps), amb_home (crackle, room tone),
amb_lab (machine hum, bubbling).
"""
import os
import subprocess
import numpy as np
from scipy import signal

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUS = os.path.join(ROOT, "music")
SFX = os.path.join(ROOT, "sfx")
os.makedirs(MUS, exist_ok=True)
rng = np.random.default_rng(7)

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7,
        "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def hz(n):
    """'A4' -> 440.0"""
    name, octv = n[:-1], int(n[-1])
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octv + 1) - 69) / 12)


def t(sec):
    return np.arange(int(sec * SR)) / SR


def env(n, a, d, s, r, total):
    """ADSR envelope of length total seconds (note held for n seconds)."""
    N = int(total * SR)
    e = np.zeros(N)
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    H = max(int(n * SR), A + D)
    e[:A] = np.linspace(0, 1, A, endpoint=False) if A else 0
    e[A:A + D] = np.linspace(1, s, D, endpoint=False)
    e[A + D:H] = s
    end = min(H + R, N)
    e[H:end] = s * np.linspace(1, 0, end - H, endpoint=False)
    return e


def lp(x, fc, order=2):
    b, a = signal.butter(order, min(fc / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def hp(x, fc, order=2):
    b, a = signal.butter(order, min(fc / (SR / 2), 0.99), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


# ---------------------------------------------------------------- instruments
def pluck(f, dur, bright=0.5):
    """Karplus-Strong harp/guitar pluck."""
    N = int(dur * SR)
    p = max(int(SR / f), 2)
    buf = rng.uniform(-1, 1, p)
    buf = lp(buf, 2000 + bright * 6000, 1)
    out = np.zeros(N)
    decay = 0.996
    for i in range(N):
        out[i] = buf[i % p]
        buf[i % p] = decay * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out * 0.8


def mallet(f, dur):
    """Marimba-ish: fundamental plus a bright, fast-decaying 4x partial."""
    x = t(dur)
    return (np.sin(2 * np.pi * f * x) * np.exp(-x * 5.5) +
            0.35 * np.sin(2 * np.pi * f * 3.99 * x) * np.exp(-x * 18) +
            0.12 * np.sin(2 * np.pi * f * 9.9 * x) * np.exp(-x * 40)) * 0.6


def bell(f, dur):
    x = t(dur)
    return sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-x * d)
               for m, a, d in ((1, 1, 1.4), (2.76, 0.4, 2.5), (5.4, 0.2, 4), (8.9, 0.08, 7))) * 0.45


def epiano(f, dur, hold):
    """Rhodes-like FM tine with tremolo."""
    x = t(dur)
    mod = np.sin(2 * np.pi * f * x) * 1.2 * np.exp(-x * 3)
    tone = np.sin(2 * np.pi * f * x + mod) + 0.15 * np.sin(2 * np.pi * 2 * f * x)
    e = env(hold, 0.005, 0.6, 0.45, 0.5, dur)
    return tone * e * (1 + 0.12 * np.sin(2 * np.pi * 4.5 * x)) * 0.4


def pad(freqs, dur, hold, bright=1400, att=0.8):
    x = t(dur)
    s = np.zeros_like(x)
    for f in freqs:
        for det in (-0.12, 0.0, 0.11):
            ff = f * 2 ** (det / 12)
            s += signal.sawtooth(2 * np.pi * ff * x + rng.uniform(0, 6))
    s = lp(s, bright, 2) / (len(freqs) * 3)
    return s * env(hold, att, 0.5, 0.85, 1.2, dur) * 0.6


def bass(f, dur, hold, grit=0.0):
    x = t(dur)
    s = np.sin(2 * np.pi * f * x) + 0.3 * signal.sawtooth(2 * np.pi * f * x, 0.5)
    if grit:
        s += grit * signal.sawtooth(2 * np.pi * f * x)
        s = np.tanh(s * 1.6) * 0.8
    s = lp(s, 900 if not grit else 1600, 2)
    return s * env(hold, 0.005, 0.12, 0.8, 0.08, dur) * 0.32


def lead(f, dur, hold):
    x = t(dur)
    s = signal.square(2 * np.pi * f * x, 0.3) * 0.5 + signal.sawtooth(2 * np.pi * f * 1.005 * x) * 0.5
    s = lp(s, 3000, 2)
    return s * env(hold, 0.01, 0.15, 0.6, 0.15, dur) * 0.25


def kick(dur=0.4, punch=1.0):
    x = t(dur)
    f = 50 + 110 * np.exp(-x * 30)
    ph = 2 * np.pi * np.cumsum(f) / SR
    click = hp(rng.uniform(-1, 1, len(x)), 2500) * np.exp(-x * 200) * 0.25
    return (np.sin(ph) * np.exp(-x * 9) * 0.55 + click) * punch


def snare(dur=0.25):
    x = t(dur)
    n = bp(rng.uniform(-1, 1, len(x)), 1200, 8000) * np.exp(-x * 18)
    tone = np.sin(2 * np.pi * 190 * x) * np.exp(-x * 25)
    return (n * 0.8 + tone * 0.5) * 0.6


def hat(dur=0.06, open_=False):
    x = t(dur if not open_ else 0.25)
    n = hp(rng.uniform(-1, 1, len(x)), 7000) * np.exp(-x * (60 if not open_ else 14))
    return n * 0.25


def shaker(dur=0.09):
    x = t(dur)
    e = np.sin(np.pi * np.clip(x / dur, 0, 1)) ** 2
    return bp(rng.uniform(-1, 1, len(x)), 4000, 12000) * e * 0.18


def brush(dur=0.22):
    x = t(dur)
    return bp(rng.uniform(-1, 1, len(x)), 1500, 6000) * np.exp(-x * 9) * 0.2


# ---------------------------------------------------------------- mixing helpers
class Track:
    def __init__(self, bpm, bars, beats=4):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.length = bars * beats * self.beat
        self.N = int(self.length * SR)
        self.L = np.zeros(self.N + SR * 6)
        self.R = np.zeros(self.N + SR * 6)
        self.verb_send = np.zeros(self.N + SR * 6)

    def add(self, sig, at_beat, gain=1.0, pan=0.0, verb=0.25):
        i = int(at_beat * self.beat * SR)
        sig = sig * gain
        end = min(i + len(sig), len(self.L))
        seg = sig[:end - i]
        lg, rg = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        self.L[i:end] += seg * lg
        self.R[i:end] += seg * rg
        self.verb_send[i:end] += seg * verb

    def render(self, verb_time=2.4, verb_mix=0.35, warmth=12000):
        # simple stereo reverb: two decorrelated noise impulse responses
        n = int(verb_time * SR)
        x = np.arange(n) / SR
        irs = [lp(rng.uniform(-1, 1, n), 5000, 1) * np.exp(-x * 6.9 / verb_time) for _ in range(2)]
        wetL = signal.fftconvolve(self.verb_send, irs[0])[:len(self.L)]
        wetR = signal.fftconvolve(self.verb_send, irs[1])[:len(self.R)]
        L = self.L + wetL * verb_mix * 0.08
        R = self.R + wetR * verb_mix * 0.08
        # fold the tail back onto the start so the loop is seamless
        tailL, tailR = L[self.N:], R[self.N:]
        L, R = L[:self.N].copy(), R[:self.N].copy()
        k = min(len(tailL), self.N)
        L[:k] += tailL[:k]
        R[:k] += tailR[:k]
        L, R = lp(L, warmth, 1), lp(R, warmth, 1)
        # mix balance: trim the low end (bass and kick were swamping the melody),
        # and clear sub rumble
        L = hp(L - 0.55 * lp(L, 200, 2), 35, 2)
        R = hp(R - 0.55 * lp(R, 200, 2), 35, 2)
        st = np.stack([L, R], 1)
        st = np.tanh(st / np.max(np.abs(st)) * 1.15) * 0.85    # gentle glue
        return st


def save_ogg(name, st, q=5):
    wav = os.path.join("/tmp", name + ".wav")
    from scipy.io import wavfile
    wavfile.write(wav, SR, (st * 32767).astype(np.int16))
    out = os.path.join(MUS, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), out], check=True)
    print("MUSIC", name, round(len(st) / SR, 1), "s", os.path.getsize(out) // 1024, "KB")


def chord(names):
    return [hz(n) for n in names]


# ================================================================ WOODS
def woods():
    T = Track(96, 16)
    prog = [["D3", "F#3", "A3", "C#4", "E4"], ["B2", "D3", "F#3", "A3", "C#4"],
            ["G2", "B2", "D3", "F#3", "A3"], ["A2", "C#3", "E3", "G#3", "B3"]]
    for bar in range(16):
        ch = prog[bar % 4]
        b0 = bar * 4
        T.add(pad(chord(ch[1:4]), 4 * T.beat + 1.5, 4 * T.beat - 0.2, bright=1100), b0, 0.5, verb=0.5)
        # harp arpeggio in eighths, rising then falling
        arp = ch[1:] + ch[1:][::-1][1:-1]
        for k in range(8):
            n = arp[k % len(arp)]
            f = hz(n) * 2
            T.add(pluck(f, 1.2, 0.4), b0 + k * 0.5, 0.55, pan=-0.35 + 0.1 * (k % 3), verb=0.4)
        # bass
        T.add(bass(hz(ch[0]), 2.2 * T.beat, 1.8 * T.beat), b0, 0.9, verb=0.05)
        T.add(bass(hz(ch[0]), 1.2 * T.beat, 0.9 * T.beat), b0 + 2.5, 0.6, verb=0.05)
        # soft groove from bar 4
        if bar >= 4:
            T.add(kick(0.4, 0.6), b0, 0.6, verb=0.02)
            T.add(kick(0.4, 0.5), b0 + 2.5, 0.45, verb=0.02)
            for k in range(8):
                T.add(shaker(), b0 + k * 0.5 + 0.02, 0.9 if k % 2 else 0.6, pan=0.4, verb=0.1)
            T.add(snare(0.2), b0 + 1, 0.25, verb=0.3)
            T.add(snare(0.2), b0 + 3, 0.25, verb=0.3)
    # marimba hook (bars 8-15)
    hook = [("A4", 0, 1), ("F#4", 1, 0.5), ("E4", 1.5, 0.5), ("F#4", 2, 1), ("A4", 3, 0.5), ("B4", 3.5, 0.5),
            ("D5", 4, 1.5), ("C#5", 5.5, 0.5), ("B4", 6, 1), ("A4", 7, 1),
            ("G4", 8, 1), ("A4", 9, 0.5), ("B4", 9.5, 0.5), ("D5", 10, 1), ("C#5", 11, 1),
            ("B4", 12, 0.5), ("A4", 12.5, 0.5), ("F#4", 13, 1), ("E4", 14, 2)]
    for rep in (0, 1):
        for n, b, d in hook:
            T.add(mallet(hz(n), 1.5), 32 + rep * 16 + b, 0.9, pan=0.25, verb=0.45)
    return T.render(2.8, 0.45)


# ================================================================ HOME
def home():
    T = Track(78, 16)
    prog = [["F3", "A3", "C4", "E4"], ["A2", "C4", "E4", "G4"], ["D3", "F3", "A3", "C4"], ["Bb2", "D4", "F4", "A4"]]
    roots = ["F2", "A2", "D2", "C2"]
    for bar in range(16):
        ch = prog[bar % 4]
        b0 = bar * 4
        for k, off in enumerate((0, 1.5, 2.5)):
            T.add(sum(epiano(f, 2.4, 1.0 if k else 1.6) for f in chord(ch)), b0 + off, 0.45 if k == 0 else 0.3,
                  pan=-0.2, verb=0.35)
        T.add(bass(hz(roots[bar % 4]), 2.6 * T.beat, 2.2 * T.beat), b0, 0.8, verb=0.05)
        T.add(bass(hz(roots[bar % 4]) * 1.5, 1.4 * T.beat, 1.0 * T.beat), b0 + 2.5, 0.5, verb=0.05)
        if bar >= 2:
            T.add(kick(0.35, 0.45), b0, 0.5)
            T.add(brush(), b0 + 1, 0.9, verb=0.2)
            T.add(brush(), b0 + 3, 0.9, verb=0.2)
            for k in range(4):
                T.add(shaker(0.12), b0 + k + 0.5, 0.6, pan=0.35)
    mel = [("C5", 0, 1), ("A4", 1, 0.5), ("G4", 1.5, 0.5), ("A4", 2, 2), ("E5", 4, 1), ("D5", 5, 0.5), ("C5", 5.5, 0.5),
           ("D5", 6, 2), ("F5", 8, 1), ("E5", 9, 0.5), ("D5", 9.5, 0.5), ("C5", 10, 1.5), ("A4", 11.5, 0.5),
           ("Bb4", 12, 1), ("C5", 13, 1), ("A4", 14, 2)]
    for rep in (0, 1):
        for n, b, d in mel:
            T.add(bell(hz(n), 2.5), 32 + rep * 16 + b, 0.6, pan=0.3, verb=0.5)
    return T.render(2.2, 0.4, warmth=9000)


# ================================================================ LAB
def lab():
    T = Track(104, 16)
    prog = [["A3", "C4", "E4", "B4"], ["F3", "A3", "C4", "E4"], ["C3", "E3", "G3", "D4"], ["G3", "B3", "D4", "F#4"]]
    roots = ["A1", "F1", "C2", "G1"]
    for bar in range(16):
        ch = prog[bar % 4]
        b0 = bar * 4
        T.add(pad(chord(ch), 4 * T.beat + 1.2, 4 * T.beat - 0.2, bright=900, att=1.2), b0, 0.4, verb=0.5)
        for k in range(16):
            f = chord(ch)[(k * 3) % 4] * (2 if k % 4 < 2 else 4)
            x = t(0.25)
            blip = np.sin(2 * np.pi * f * x) * np.exp(-x * 26) * 0.5
            T.add(blip, b0 + k * 0.25, 0.35 if k % 4 == 0 else 0.22, pan=-0.5 + (k % 5) * 0.25, verb=0.35)
        T.add(bass(hz(roots[bar % 4]) * 2, 1.5 * T.beat, 1.2 * T.beat), b0, 0.7, verb=0.03)
        T.add(bass(hz(roots[bar % 4]) * 2, 0.8 * T.beat, 0.5 * T.beat), b0 + 1.75, 0.5, verb=0.03)
        if bar >= 4:
            T.add(kick(0.3, 0.55), b0, 0.55)
            T.add(kick(0.3, 0.45), b0 + 2.75, 0.4)
            for k in range(8):
                T.add(hat(), b0 + k * 0.5 + 0.25, 0.7, pan=0.3)
            T.add(snare(0.18), b0 + 2, 0.3, verb=0.25)
    return T.render(1.8, 0.35, warmth=11000)


# ================================================================ COMBAT
def combat():
    T = Track(138, 16)
    prog = ["E2", "C2", "G2", "D2"]
    chords_ = [["E4", "G4", "B4"], ["C4", "E4", "G4"], ["G4", "B4", "D5"], ["D4", "F#4", "A4"]]
    for bar in range(16):
        r = hz(prog[bar % 4])
        b0 = bar * 4
        for k in range(8):                                          # driving eighth bass
            f = r * (2 if k in (3, 7) else 1)
            T.add(bass(f, 0.5 * T.beat, 0.38 * T.beat, grit=0.6), b0 + k * 0.5, 0.75, verb=0.02)
        for k in range(4):
            T.add(kick(0.3, 1.0), b0 + k, 0.8, verb=0.02)
        T.add(snare(), b0 + 1, 0.7, verb=0.25)
        T.add(snare(), b0 + 3, 0.7, verb=0.25)
        for k in range(16):
            T.add(hat(0.05), b0 + k * 0.25, 0.8 if k % 2 else 0.5, pan=0.35)
        T.add(hat(0.2, True), b0 + 3.5, 0.6, pan=-0.3)
        # synth stabs on the off-beats
        for off in (0.5, 1.5, 2.75, 3.5):
            T.add(sum(lead(f, 0.35, 0.18) for f in chord(chords_[bar % 4])), b0 + off, 0.55, pan=-0.25, verb=0.25)
        T.add(pad(chord(chords_[bar % 4]), 4 * T.beat + 0.5, 4 * T.beat - 0.1, bright=2200, att=0.2), b0, 0.25, verb=0.3)
    riff = [("B4", 0, 0.5), ("E5", 0.5, 0.5), ("G5", 1, 0.5), ("F#5", 1.5, 0.5), ("E5", 2, 1), ("D5", 3, 0.5), ("B4", 3.5, 0.5),
            ("C5", 4, 0.5), ("E5", 4.5, 0.5), ("G5", 5, 1), ("A5", 6, 0.5), ("G5", 6.5, 0.5), ("E5", 7, 1)]
    for rep in range(4):
        if rep in (1, 3):
            for n, b, d in riff:
                T.add(lead(hz(n), d * T.beat + 0.2, d * T.beat * 0.9), rep * 16 + b, 1.1, pan=0.2, verb=0.3)
    return T.render(1.4, 0.3, warmth=14000)


# ================================================================ INTRO (night)
def intro():
    T = Track(64, 12)
    prog = [["B2", "D3", "F#3", "A3"], ["G2", "B2", "D3", "F#3"], ["D3", "F#3", "A3", "C#4"], ["A2", "C#3", "E3", "G3"]]
    for bar in range(12):
        b0 = bar * 4
        T.add(pad(chord(prog[bar % 4]), 4 * T.beat + 2.5, 4 * T.beat - 0.3, bright=800, att=2.0), b0, 0.55, verb=0.6)
    for n, b in [("F#5", 2), ("D5", 6), ("E5", 10), ("C#5", 14), ("B4", 18), ("A4", 22), ("F#5", 26), ("E5", 30),
                 ("D5", 34), ("C#5", 38), ("B4", 42)]:
        T.add(bell(hz(n), 4.0), b, 0.4, pan=0.2, verb=0.7)
    return T.render(4.0, 0.6, warmth=7000)


# ================================================================ AMBIENCE
def noise(sec):
    return rng.uniform(-1, 1, int(sec * SR))


def amb_woods(sec=40.0):
    x = t(sec)
    wind = lp(noise(sec), 500, 2) * (0.5 + 0.3 * np.sin(2 * np.pi * x / sec * 2) + 0.2 * np.sin(2 * np.pi * x / sec * 5)) * 1.2
    hum = np.sin(2 * np.pi * 110 * x) * 0.012 + np.sin(2 * np.pi * 165 * x) * 0.008
    L = wind + hum
    R = np.roll(wind, SR // 3) + hum
    # crickets: pulsed high trills
    for _ in range(26):
        st = rng.uniform(0, sec - 2)
        f = rng.uniform(3800, 5200)
        dur = rng.uniform(0.6, 1.6)
        xx = t(dur)
        tr = np.sin(2 * np.pi * f * xx) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 28 * xx))) * np.sin(np.pi * xx / dur) * 0.05
        i = int(st * SR)
        pan = rng.uniform(0, 1)
        L[i:i + len(tr)] += tr * pan
        R[i:i + len(tr)] += tr * (1 - pan)
    # little chirps (curious cave critters)
    for _ in range(12):
        st = rng.uniform(0, sec - 1)
        n = rng.integers(2, 5)
        pan = rng.uniform(0, 1)
        for k in range(n):
            xx = t(0.09)
            f0 = rng.uniform(1800, 3200)
            ch = np.sin(2 * np.pi * np.cumsum(f0 + 1400 * xx / 0.09) / SR) * np.sin(np.pi * xx / 0.09) * 0.08
            i = int((st + k * 0.13) * SR)
            L[i:i + len(ch)] += ch * pan
            R[i:i + len(ch)] += ch * (1 - pan)
    return _loop_st(L, R)


def amb_home(sec=30.0):
    x = t(sec)
    room = lp(noise(sec), 220, 2) * 0.25
    L, R = room.copy(), np.roll(room, 777)
    # wood stove crackle
    for _ in range(240):
        st = rng.uniform(0, sec - 0.1)
        xx = t(0.03)
        c = bp(rng.uniform(-1, 1, len(xx)), 1500, 7000) * np.exp(-xx * 160) * rng.uniform(0.05, 0.25)
        i = int(st * SR)
        L[i:i + len(c)] += c * 0.7
        R[i:i + len(c)] += c
    # a slow clock tick
    for k in range(int(sec)):
        xx = t(0.02)
        tk = bp(rng.uniform(-1, 1, len(xx)), 2000, 5000) * np.exp(-xx * 300) * 0.06
        i = int(k * SR)
        L[i:i + len(tk)] += tk
        R[i:i + len(tk)] += tk * 0.6
    return _loop_st(L, R)


def amb_lab(sec=30.0):
    x = t(sec)
    hum = (np.sin(2 * np.pi * 60 * x) * 0.06 + np.sin(2 * np.pi * 120 * x) * 0.03 + np.sin(2 * np.pi * 180 * x) * 0.012)
    hum *= 1 + 0.15 * np.sin(2 * np.pi * x * 0.25)
    air = lp(noise(sec), 900, 2) * 0.12
    L, R = hum + air, hum + np.roll(air, 999)
    # bubbles in the tanks
    for _ in range(120):
        st = rng.uniform(0, sec - 0.2)
        xx = t(0.06)
        f0 = rng.uniform(500, 1400)
        b = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.5 * xx / 0.06)) / SR) * np.exp(-xx * 50) * 0.07
        i = int(st * SR)
        pan = rng.uniform(0, 1)
        L[i:i + len(b)] += b * pan
        R[i:i + len(b)] += b * (1 - pan)
    return _loop_st(L, R)


def _loop_st(L, R, fade=1.0):
    """Crossfade the end into the start so the ambience loops seamlessly."""
    F = int(fade * SR)
    ramp = np.linspace(0, 1, F)
    for ch in (L, R):
        ch[:F] = ch[:F] * ramp + ch[-F:] * (1 - ramp)
    L, R = L[:-F], R[:-F]
    st = np.stack([L, R], 1)
    return st / np.max(np.abs(st)) * 0.7


# ================================================================ FOOTSTEPS
def steps():
    from scipy.io import wavfile
    for surf in ("grass", "wood", "stone"):
        for k in range(4):
            dur = 0.18
            xx = t(dur)
            if surf == "grass":
                s = bp(rng.uniform(-1, 1, len(xx)), 900, 6000) * np.exp(-xx * 22) * 0.5
                s += lp(rng.uniform(-1, 1, len(xx)), 300) * np.exp(-xx * 30) * 0.4
            elif surf == "wood":
                f = rng.uniform(120, 160)
                s = np.sin(2 * np.pi * f * xx) * np.exp(-xx * 35) * 0.8
                s += bp(rng.uniform(-1, 1, len(xx)), 800, 3000) * np.exp(-xx * 60) * 0.35
            else:
                s = bp(rng.uniform(-1, 1, len(xx)), 1500, 9000) * np.exp(-xx * 70) * 0.6
                s += np.sin(2 * np.pi * rng.uniform(90, 120) * xx) * np.exp(-xx * 40) * 0.4
            s = s / np.max(np.abs(s)) * 0.6
            wavfile.write(os.path.join(SFX, "step_%s_%d.wav" % (surf, k)), SR, (s * 32767).astype(np.int16))
    print("STEPS ok")


# ================================================================ OPENING (Dec 2026)
def piano(f, dur):
    """A soft felt piano: a few decaying partials, a quick hammer, slight detune."""
    x = t(dur)
    sig = np.zeros_like(x)
    for k, (a, dk) in enumerate([(1.0, 1.6), (0.45, 2.6), (0.22, 3.8), (0.1, 5.0), (0.05, 6.5)]):
        fk = f * (k + 1) * (1 + 0.0004 * k * k)
        sig += a * np.sin(2 * np.pi * fk * x) * np.exp(-x * dk * (0.6 + f / 900))
    sig += 0.3 * np.sin(2 * np.pi * f * 1.002 * x) * np.exp(-x * 1.4)
    ham = lp(rng.uniform(-1, 1, len(x)), 2500, 2) * np.exp(-x * 90) * 0.15
    a = np.minimum(x / 0.006, 1.0)
    return lp((sig + ham) * a * 0.35, 5200, 2)


def memory():
    """The home theme, slowed to a single piano: for the ten-year memories."""
    T = Track(62, 16)
    prog = [["F3", "A3", "C4", "E4"], ["A2", "C4", "E4", "G4"], ["D3", "F3", "A3", "C4"], ["Bb2", "D4", "F4", "A4"]]
    roots = ["F2", "A2", "D2", "Bb1"]
    for bar in range(16):
        ch = prog[bar % 4]
        b0 = bar * 4
        T.add(piano(hz(roots[bar % 4]), 5.0), b0, 0.6, pan=-0.15, verb=0.5)
        for k, n in enumerate(ch):
            T.add(piano(hz(n), 4.0), b0 + 0.5 + k * 0.5, 0.32, pan=-0.1 + 0.08 * k, verb=0.55)
    mel = [("C5", 0, 1), ("A4", 1, 0.5), ("G4", 1.5, 0.5), ("A4", 2, 2), ("E5", 4, 1), ("D5", 5, 0.5), ("C5", 5.5, 0.5),
           ("D5", 6, 2), ("F5", 8, 1), ("E5", 9, 0.5), ("D5", 9.5, 0.5), ("C5", 10, 1.5), ("A4", 11.5, 0.5),
           ("Bb4", 12, 1), ("C5", 13, 1), ("A4", 14, 2)]
    for start in (16, 48):
        for n, b, d in mel:
            T.add(piano(hz(n), 3.5), start + b, 0.55, pan=0.15, verb=0.6)
    return T.render(3.2, 0.55, warmth=8000)


def hunt():
    """The hunters: a low hum, a slow pulse, a cold shimmer. No melody."""
    T = Track(54, 8)
    n = T.N + SR * 6
    x = np.arange(n) / SR
    hum = (np.sin(2 * np.pi * 55 * x) * 0.5 + np.sin(2 * np.pi * 55.6 * x) * 0.4 + np.sin(2 * np.pi * 82.5 * x) * 0.18)
    hum *= 0.7 + 0.3 * np.sin(2 * np.pi * x / (T.length / 2))
    T.L[:n] += hum * 0.35
    T.R[:n] += hum * 0.35
    for bar in range(8):
        b0 = bar * 4
        T.add(kick(0.9, 0.3), b0, 0.5, verb=0.4)
        T.add(kick(0.7, 0.2), b0 + 0.7, 0.3, verb=0.4)
        # a high glassy cluster now and then
        if bar % 2 == 1:
            for k, nn in enumerate(["F#5", "G5", "C6"]):
                T.add(bell(hz(nn), 5.0), b0 + 1.5 + k * 0.15, 0.12, pan=-0.5 + k * 0.5, verb=0.9)
    return T.render(4.5, 0.6, warmth=5000)


def opening_sfx():
    from scipy.io import wavfile

    def w(name, s):
        s = s / np.max(np.abs(s)) * 0.8
        wavfile.write(os.path.join(SFX, name + ".wav"), SR, (s * 32767).astype(np.int16))

    # breathing through a mask: in, out
    xx = t(2.6)
    env_ = np.sin(np.clip(xx / 1.0, 0, 1) * np.pi) * (xx < 1.0) + np.sin(np.clip((xx - 1.2) / 1.3, 0, 1) * np.pi) * (xx >= 1.2) * 0.9
    br = bp(rng.uniform(-1, 1, len(xx)), 300, 1800, 2) * env_
    br += bp(rng.uniform(-1, 1, len(xx)), 2500, 4500, 2) * env_ * 0.25
    w("mask_breath", br)
    # Clip's chirp: a bright rising trill
    xx = t(0.42)
    f = 2200 + 1600 * np.sin(np.pi * xx / 0.42) + 220 * np.sin(2 * np.pi * 30 * xx)
    ch = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * xx / 0.42) ** 0.6
    w("clip_chirp", ch)
    # memory flash: soft white whoosh with a shimmer
    xx = t(1.6)
    wh = bp(rng.uniform(-1, 1, len(xx)), 600, 7000, 2) * np.sin(np.pi * np.clip(xx / 1.6, 0, 1)) ** 2 * 0.4
    for k, nn in enumerate(["A5", "E6", "C#6"]):
        wh += np.sin(2 * np.pi * hz(nn) * xx) * np.exp(-np.clip(xx - 0.5 - k * 0.07, 0, None) * 3) * (xx > 0.5 + k * 0.07) * 0.12
    w("memory_flash", wh)
    # lamp lit: a click and a soft whoomp
    xx = t(0.8)
    lmp = bp(rng.uniform(-1, 1, len(xx)), 2000, 8000) * np.exp(-xx * 120) * 0.6
    lmp += lp(rng.uniform(-1, 1, len(xx)), 500, 2) * np.exp(-((xx - 0.12) * 9) ** 2) * 0.8
    w("lamp_on", lmp)
    # Guppy's alarm: a tight low warble
    xx = t(0.7)
    f = 420 + 60 * np.sin(2 * np.pi * 14 * xx)
    al = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * xx / 0.7) * 0.7
    al += np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * np.sin(np.pi * xx / 0.7) * 0.2
    w("guppy_alarm", al)
    print("OPENING SFX ok")


if __name__ == "__main__":
    import sys
    want = sys.argv[1:] or ["woods", "home", "lab", "combat", "intro", "amb", "steps"]
    if "woods" in want: save_ogg("woods", woods())
    if "home" in want: save_ogg("home", home())
    if "lab" in want: save_ogg("lab", lab())
    if "combat" in want: save_ogg("combat", combat())
    if "intro" in want: save_ogg("intro", intro())
    if "amb" in want:
        save_ogg("amb_woods", amb_woods(), 3)
        save_ogg("amb_home", amb_home(), 3)
        save_ogg("amb_lab", amb_lab(), 3)
    if "steps" in want: steps()
    if "memory" in want: save_ogg("memory", memory())
    if "hunt" in want: save_ogg("hunt", hunt())
    if "opening" in want: opening_sfx()

"""Interface sounds for Grub Shooter's menus, pack and HUD. Synthesized, nothing sampled.
Run: python3 make_sfx_ui.py OUT_DIR   (OUT_DIR is usually ../../sfx)

The family: short metallic clicks and servo whirs, as if every menu were a
piece of Ryder's underground tech. Quiet by design; menus shouldn't shout.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "make_sfx.py")).read()
src = src[:src.index("os.makedirs(OUT, exist_ok=True)")]
g = {}
sys_argv = sys.argv
sys.argv = ["x", sys_argv[1] if len(sys_argv) > 1 else "/tmp/sfx_ui"]
exec(src, g)
sys.argv = sys_argv
np = g["np"]; SR = g["SR"]
t_of, expdec, hp, lp, bp, noise, save, sweep_sine = (g[k] for k in
        ("t_of", "expdec", "hp", "lp", "bp", "noise", "save", "sweep_sine"))


def click(d, f, tau, bright=0.3):
    n = int(SR * d)
    tt = t_of(d)
    body = sum(np.sin(2 * np.pi * f * m * tt) * a for m, a in [(1, 1), (1.51, 0.5), (2.37, 0.25)])
    return body * expdec(n, tau) + hp(noise(n), 4500) * expdec(n, 0.0015) * bright


def tone(f0, f1, d, tau):
    n = int(SR * d)
    return sweep_sine(f0, f1, d, 0.6) * expdec(n, tau) * np.minimum(t_of(d) / 0.003, 1)


def pad(x, d):
    n = int(SR * d)
    out = np.zeros(max(n, len(x)))
    out[:len(x)] = x
    return out


def at(base, x, t):
    s = int(t * SR)
    base[s:s + len(x)] += x[:len(base) - s]
    return base


def ui_hover():
    save("ui_hover", click(0.04, 2600, 0.004, 0.15), 0.16)


def ui_confirm():
    x = pad(np.zeros(1), 0.2)
    at(x, click(0.05, 1500, 0.006), 0.0)
    at(x, tone(1300, 1950, 0.09, 0.03) * 0.6, 0.03)
    save("ui_confirm", x, 0.32)


def ui_back():
    x = pad(np.zeros(1), 0.18)
    at(x, click(0.05, 1300, 0.006), 0.0)
    at(x, tone(1500, 950, 0.09, 0.03) * 0.5, 0.025)
    save("ui_back", x, 0.28)


def servo(d, f0, f1):
    n = int(SR * d)
    whir = sweep_sine(f0, f1, d, 0.8) * 0.35 + bp(noise(n), 600, 2400) * 0.4
    shape = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return whir * shape


def ui_open():
    x = pad(np.zeros(1), 0.32)
    at(x, servo(0.2, 220, 520), 0.0)
    at(x, click(0.08, 900, 0.012, 0.5), 0.19)
    save("ui_open", x, 0.3)


def ui_close():
    x = pad(np.zeros(1), 0.28)
    at(x, servo(0.16, 480, 200), 0.0)
    at(x, click(0.07, 700, 0.01, 0.4), 0.15)
    save("ui_close", x, 0.26)


def ui_tab():
    x = pad(np.zeros(1), 0.1)
    at(x, click(0.05, 1100, 0.005, 0.4), 0.0)
    at(x, click(0.05, 1650, 0.004, 0.2) * 0.6, 0.035)
    save("ui_tab", x, 0.24)


def ui_error():
    d = 0.24
    n = int(SR * d)
    tt = t_of(d)
    buzz = np.sign(np.sin(2 * np.pi * 150 * tt)) * ((tt % 0.11) < 0.07)
    save("ui_error", lp(buzz, 1400) * np.minimum((d - tt) / 0.02, 1), 0.22)


def ui_reward():
    g["chime"]([784, 988, 1175, 1568], 0.055, 0.25, "ui_reward", 0.8, 0.42, 0.35)


g["OUT"] = sys.argv[1] if len(sys.argv) > 1 else "/tmp/sfx_ui"
os.makedirs(g["OUT"], exist_ok=True)
for f in (ui_hover, ui_confirm, ui_back, ui_open, ui_close, ui_tab, ui_error, ui_reward):
    f()
print(sorted(x for x in os.listdir(g["OUT"]) if x.startswith("ui_")))

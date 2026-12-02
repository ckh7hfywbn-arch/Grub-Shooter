import sys, os, importlib.util
sys.argv = ["x", "/tmp/sfx_scratch"]
spec = importlib.util.spec_from_file_location("ms", "/home/claude/tools/sfxgen/make_sfx.py")
src = open("/home/claude/tools/sfxgen/make_sfx.py").read()
# only take the helper definitions, not the run-everything tail
src = src[:src.index("os.makedirs(OUT, exist_ok=True)")]
g = {}
exec(src, g)
np = g["np"]; SR = g["SR"]
OUT = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/grub-shooter/sfx"

def charge():
    d = 0.55
    n = int(SR * d)
    k = np.linspace(0, 1, n)
    whine = g["sweep_sine"](180, 1400, d, 1.8) * (0.25 + 0.75 * k ** 1.5)
    sub = g["sweep_sine"](55, 90, d) * 0.6 * k
    crackle = g["hp"](g["noise"](n), 3000) * (g["rng"].random(n) > 0.985) * 3.0 * k
    suck = g["bp"](g["noise"](n), 300, 2500) * k ** 2 * 0.5
    x = whine * 0.5 + sub + crackle * 0.4 + suck
    x *= np.minimum((n - np.arange(n)) / (0.01 * SR), 1)
    g["save"]("charge", x, 0.75)

def muzzle():
    d = 0.18
    n = int(SR * d)
    pop = g["sweep_sine"](420, 90, d, 0.5) * g["expdec"](n, 0.035)
    air = g["bp"](g["noise"](n), 800, 5000) * g["expdec"](n, 0.025)
    g["save"]("muzzle", pop + air * 0.6, 0.55)

def obsidian():
    d = 1.4
    n = int(SR * d)
    boom = g["sweep_sine"](90, 28, d, 0.35) * g["expdec"](n, 0.35)
    glass = g["pings"](n, 70, 1800, 6500, 0.5, 0.03, 0.25)
    rumble = g["lp"](g["noise"](n), 220) * g["expdec"](n, 0.5) * 1.2
    shimmer = g["sweep_sine"](2400, 900, d, 0.7) * g["expdec"](n, 0.4) * 0.15
    g["save"]("obsidian", boom * 1.2 + glass * 0.5 + rumble + shimmer, 0.95)

g["OUT"] = OUT
os.makedirs(OUT, exist_ok=True)
charge(); muzzle(); obsidian()
print(sorted(f for f in os.listdir(OUT) if f.split('.')[0] in ("charge","muzzle","obsidian")))

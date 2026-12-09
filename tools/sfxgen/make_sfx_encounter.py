import sys
src = open("/home/claude/grub-shooter/tools/make_sfx.py").read()
src = src[:src.index("os.makedirs(OUT, exist_ok=True)")]
sys.argv = ["x", "/home/claude/grub-shooter/sfx"]
g = {}
exec(src, g)
np = g["np"]; SR = g["SR"]; rng = np.random.default_rng(21)
noise=g["noise"]; lp=g["lp"]; hp=g["hp"]; bp=g["bp"]; expdec=g["expdec"]; sweep=g["sweep_sine"]; save=g["save"]; pings=g["pings"]; t_of=g["t_of"]

def metal_clank():
    d=0.6; n=int(SR*d)
    x=np.zeros(n)
    for f,a,tau in [(523,1,0.18),(1311,0.6,0.12),(2087,0.4,0.08),(3460,0.25,0.05),(887,0.5,0.15)]:
        x+=np.sin(2*np.pi*f*t_of(d))*a*expdec(n,tau)
    x+=hp(noise(n),2000)*expdec(n,0.01)*0.8
    save("metal_clank",x,0.6)

def cage_slam():
    d=0.8; n=int(SR*d)
    thud=sweep(140,50,d,0.5)*expdec(n,0.08)
    ring=np.zeros(n)
    for f,a in [(612,1),(1499,0.7),(2310,0.5),(3820,0.3)]:
        ring+=np.sin(2*np.pi*f*t_of(d)*(1+0.002*np.sin(2*np.pi*6*t_of(d))))*a*expdec(n,0.22)
    rattle=pings(n,10,900,3000,0.25,0.01,0.05)
    save("cage_slam",thud*1.2+ring*0.5+rattle*0.4+hp(noise(n),1500)*expdec(n,0.015),0.8)

def wild_squeak():
    d=0.55; n=int(SR*d); tt=t_of(d)
    f=1400+500*np.sin(2*np.pi*9*tt)+np.linspace(300,-200,n)
    ph=2*np.pi*np.cumsum(f)/SR
    x=(np.sin(ph)+0.3*np.sin(2*ph))*g["env"](n,0.02,0.1,0.8,0.15)
    x*=1+0.4*np.sin(2*np.pi*31*tt)
    save("wild_squeak",lp(x,5000),0.5)

def radio():
    d=1.6; n=int(SR*d); tt=t_of(d)
    hiss=bp(noise(n),900,3200)*0.35
    # chopped "voice": formant-ish buzz gated in syllables
    buzz=bp(np.sign(np.sin(2*np.pi*(120+20*np.sin(2*np.pi*3*tt))*tt)),500,2600)
    gate=(np.sin(2*np.pi*5.2*tt+np.sin(2*np.pi*1.3*tt)*2)>0.1).astype(float)
    gate=lp(gate,30)
    v=buzz*gate*np.clip((tt-0.2)*5,0,1)*np.clip((1.35-tt)*5,0,1)
    clicks=np.zeros(n); clicks[int(0.05*SR):int(0.06*SR)]=1; clicks[int(1.45*SR):int(1.46*SR)]=1
    x=hiss*np.clip(tt*20,0,1)*np.clip((d-tt)*20,0,1)+v*0.8+clicks
    save("radio",x,0.55)

def windup():
    d=0.6; n=int(SR*d); k=np.linspace(0,1,n)
    whine=sweep(300,1200,d,1.6)*(0.3+0.7*k)
    grit=bp(noise(n),400,1800)*k**2*0.6
    tick=(np.sin(2*np.pi*(8+22*k**2)*t_of(d))>0.95)*0.5
    save("windup",(whine*0.5+grit+tick*hp(noise(n),3000))*np.minimum((n-np.arange(n))/(0.01*SR),1),0.55)

def ko_impact():
    d=1.3; n=int(SR*d)
    boom=sweep(90,28,d,0.35)*expdec(n,0.3)
    crack=hp(noise(n),1200)*expdec(n,0.03)
    glass=pings(n,20,1500,5000,0.5,0.05,0.3)
    save("ko_impact",boom*1.4+crack*0.8+glass*0.35,0.95)

def branch_snap():
    d=0.35; n=int(SR*d)
    x=hp(noise(n),800)*expdec(n,0.012)
    x[int(0.04*SR):]+=hp(noise(n-int(0.04*SR)),600)*expdec(n-int(0.04*SR),0.02)*0.7
    x+=lp(noise(n),400)*expdec(n,0.06)*0.5
    save("branch_snap",x,0.7)

for f in [metal_clank,cage_slam,wild_squeak,radio,windup,ko_impact,branch_snap]: f()
print("ok")

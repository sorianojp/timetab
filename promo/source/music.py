import numpy as np, wave, sys, json
# "python music.py explain" follows timeline.json; without it, the 35-second version
TL=json.load(open('timeline.json')) if 'explain' in sys.argv else None
R=48000; D=TL['D'] if TL else 35.0;
if TL:
    from bisect import bisect_right
    X=[a[0] for a in TL['A']];Y=[a[1] for a in TL['A']];h=np.diff(X);d=np.diff(Y)/h;M=[d[0]]+[((2*h[i]+h[i-1])+(h[i]+2*h[i-1]))/((2*h[i]+h[i-1])/d[i-1]+(h[i]+2*h[i-1])/d[i]) for i in range(1,len(d))]+[d[-1]]
    def warp(t):
        i=min(max(bisect_right(X,t)-1,0),len(d)-1);u=min(1,(t-X[i])/h[i]);v=u*u;w=v*u;return (2*w-3*v+1)*Y[i]+(w-2*v+u)*h[i]*M[i]+(3*v-2*w)*Y[i+1]+(w-v)*h[i]*M[i+1]
    G=np.arange(0,D,.002);W=np.array([warp(t) for t in G]);at=lambda a:float(np.interp(a,W,G))
else: at=lambda a:a
N=int(R*D); rng=np.random.default_rng(7)
mus=np.zeros((N,2)); sfx=np.zeros((N,2))
def add(b,s,t,g=1,pan=0):
    i=int(t*R); s=s[:max(0,N-i)]; b[i:i+len(s),0]+=s*g*min(1,1-pan); b[i:i+len(s),1]+=s*g*min(1,1+pan)
T=lambda d:np.arange(int(d*R))/R
f=lambda m:440*2**((m-69)/12)
def env(t,a,k): return np.minimum(1,t/a)*np.exp(-t*k)
def mar(m,d=.7):           # soft marimba
    t=T(d);w=2*np.pi*f(m)*t; return (np.sin(w)*np.exp(-t*6)+.28*np.sin(4*w)*np.exp(-t*16)+.08*np.sin(9.2*w)*np.exp(-t*40))*np.minimum(1,t/.002)
def pad(m,d):
    t=T(d);e=np.minimum(1,t/.25)*np.minimum(1,(d-t)/.3)
    return sum(np.sin(2*np.pi*f(m)*c*t+p)/(h*h)*1. for h in(1,2,3) for c,p in((h*.998,0),(h*1.002,1)))*e*.3
def bass(m,d):
    t=T(d);w=2*np.pi*f(m)*t; return np.tanh(1.6*(np.sin(w)+.25*np.sin(2*w)))*np.minimum(1,t/.006)*np.minimum(1,np.maximum(0,(d-t)/.05))*np.exp(-t*1.8)
def kick(): t=T(.3); return np.sin(2*np.pi*(46*t+7.5*(1-np.exp(-t*32))/1.6))*np.exp(-t*13)
def lp(x,k):  # moving-average low pass, k samples
    c=np.cumsum(np.concatenate([[0],x,np.zeros(k)])); return ((c[k:]-c[:-k])/k)[:len(x)]
def noise(d): return rng.uniform(-1,1,int(d*R))
def hat(): x=noise(.06); x=x-lp(x,5); return x*np.exp(-T(.06)[:len(x)]*75)
def clap():
    x=noise(.2);x=lp(x,3)-lp(x,24);t=T(.2)[:len(x)]; return x*(np.exp(-t*26)+.6*np.exp(-((t-.012)**2)/2e-5)+.5*np.exp(-((t-.024)**2)/2e-5))
CH=[([60,64,67,71],36),([57,60,64,67],33),([53,57,60,64],29),([55,59,62,65],31)]
quiet=lambda t:at(19)<=t<at(23)
BARS=int((D-1.4)//2) if TL else 16
for b in range(BARS+1):
    t0=b*2.; n,bs=CH[b%4]
    if b==BARS: n,bs=[60,64,67,72],36
    lvl=.5 if t0<at(6) else 1
    for m in n:
        for part in range(2):
            tt=t0+part
            add(mus,pad(m,1.15),tt,.075*(1.3 if quiet(tt) else 1),(m%5-2)*.12)
    if b==BARS: break
    pat=[0,2,1,3,2,1,3,2, 0,3,1,2,3,1,2,3]
    for i in range(16 if lvl==1 else 8):
        tt=t0+i*(.125 if lvl==1 else .25)
        if quiet(tt): continue
        if lvl==1 and i%4==3 and b%2: continue
        add(mus,mar(n[pat[i%16]]+12),tt,.17*(1 if i%4==0 else .72)*(1 if lvl==1 else 1.05),.35*(-1)**i)
    for i in range(8):
        tt=t0+i*.25
        if quiet(tt) or tt<at(6): continue
        if i in(0,3,4,6): add(mus,bass(bs+(12 if i==6 else 0),.24),tt,.3)
        add(mus,hat(),tt+.125,.13,.2); 
        if i%2==0: add(mus,kick(),tt,.62)
        if i%4==2: add(mus,clap(),tt,.5)
for i,m in enumerate([72,76,79,84,88]): add(mus,mar(m,1.6),BARS*2+i*.11,.22,(i-2)*.2)
add(mus,bass(36,1.8),BARS*2,.3);add(mus,kick(),BARS*2,.7)
# duck under the kick
g=np.ones(N)
# ---- effects
_add=add
def add(b,s,t,g=1,pan=0): _add(b,s,at(t),g,pan)
def pop(p=1): t=T(.13); return np.sin(2*np.pi*(320*p*t+900*p*t*t*2))*env(t,.003,28)
def tick(p=1): t=T(.04); return np.sin(2*np.pi*1900*p*t)*env(t,.0008,130)
def tap(): t=T(.09); return (np.sin(2*np.pi*240*t)*np.exp(-t*60)+.6*np.sin(2*np.pi*1300*t)*np.exp(-t*170))*np.minimum(1,t/.0008)
def bell(m,d=1.1): t=T(d);w=2*np.pi*f(m)*t; return (np.sin(w)+.45*np.sin(2.76*w)*np.exp(-t*7)+.2*np.sin(5.4*w)*np.exp(-t*14))*env(t,.002,4.5)
def whoosh(d=.6):
    x=noise(d);t=T(d)[:len(x)];p=t/d; lo=lp(x,60);hi=lp(x,9)-lp(x,40); return (lo*2.2*(1-p)+hi*1.3*p)*np.sin(np.pi*p)**2
def thud(): t=T(.22); x=lp(noise(.22),30)*3; return (np.sin(2*np.pi*95*t)*.8+x[:len(t)])*env(t,.002,24)
add(sfx,whoosh(.4),0,.5);add(sfx,thud(),.3,.6)
for i in range(4): add(sfx,tick(.7+.1*(i%2)),2.2+i*.36,.3,(-1)**i*.4)
add(sfx,pop(),4.05,.55)
for i,m in enumerate([72,74,76,79,81,84]): add(sfx,mar(m,.5),4.7+i*.15,.4,(i-2.5)*.15)
add(sfx,bell(88,.6),5.45,.12)
for t in(6,11,15.5,19,23.5,27.5,30.5): add(sfx,whoosh(.65),t-.05,.55)
x=noise(.05);add(sfx,x*np.exp(-T(.05)*90),7.2,.45);add(sfx,x[::-1]*np.exp(-T(.05)*90),7.29,.35);add(sfx,tap(),7.2,.5)
for i,m in enumerate([76,81]): add(sfx,bell(m,.9),8.2+i*.1,.2)
for i in range(11): add(sfx,pop(1+.05*i),8.45+i*.09,.2,(-1)**i*.2)
add(sfx,tap(),10.75,.6)
add(sfx,pop(),11.8,.45)
for i in range(24): add(sfx,tick(1+.012*i),11.7+(i+1)*3.3/24,.16,(-1)**i*.3)
for i,m in enumerate([79,84]): add(sfx,bell(m,1),14.42+i*.1,.2)
add(sfx,whoosh(.8),16.3,.3);add(sfx,pop(.8),17.4,.5)
def ring(d):
    t=T(d); c=np.floor(t/.062).astype(int)%2; e=np.minimum(1,t/.004)*np.minimum(1,np.maximum(0,(d-t)/.03)); a=np.exp(-(t%.062)*16)
    return np.where(c==0,np.sin(2*np.pi*1318.5*t)+.35*np.sin(2*np.pi*2637*t),np.sin(2*np.pi*1046.5*t)+.35*np.sin(2*np.pi*2093*t))*e*a
def buzz(d): t=T(d); return np.tanh(2*np.sin(2*np.pi*88*t))*np.minimum(1,t/.01)*np.minimum(1,np.maximum(0,(d-t)/.03))
for t in([19.5,20.5,21.5,22.5] if not TL else [TL['R0']+k for k in range(20) if TL['R0']+k<TL['off']-.05]):
    e=round(min(.62,(22.7 if not TL else TL['off'])-t),6); _add(sfx,ring(e),t,.34);_add(sfx,buzz(e),t,.1)
add(sfx,tap(),22.7,.8)
add(sfx,tap(),24.75,.6);add(sfx,whoosh(.5),24.9,.35)
for i,t in enumerate((25.4,26.15,26.75)): add(sfx,pop(1+.15*i),t,.5,-.2)
for i in range(6): add(sfx,pop(.9+.08*i),28.08+i*.2,.3,(-1)**i*.35)
add(sfx,whoosh(.7),29.45,.4);add(sfx,mar(48,.8),29.55,.4)
add(sfx,pop(.9),30.9,.55);add(sfx,pop(1.2),32.35,.45)
# small room for the music
wet=mus.copy()
for d,k in((.031,.18),(.047,.15),(.083,.1),(.127,.07)):
    n=int(d*R); wet[n:]+=mus[:-n,::-1]*k
o=wet+sfx*.62
fade=np.minimum(1,(D-np.arange(N)/R)/1.0)[:,None]; o*=fade; o*=.7/np.abs(o).max()
w=wave.open('rawx.wav' if TL else 'raw.wav','wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(R);w.writeframes((o*32767).astype('<i2').tobytes());w.close()

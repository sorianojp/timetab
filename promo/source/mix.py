# lays voice/NN.wav over raw.wav at the times in lines.json, and lowers the music while someone speaks
import json,subprocess,numpy as np,wave,sys
R=48000
VD='voice'
def load(p,ch):
    b=subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac',str(ch),'-ar',str(R),'-'],capture_output=True,check=True).stdout
    return np.frombuffer(b,'<f4').reshape(-1,ch).astype(float)
EX=True
m=load('rawx.wav' if EX else 'raw.wav',2); N=len(m); v=np.zeros(N); on=np.zeros(N); bad=0
for i,(txt,a,b,*_) in enumerate(json.load(open('ex_lines.json' if EX else 'lines.json',encoding='utf8'))):
    x=load(f'{VD}/{i:02d}.wav',1)[:,0]; e=np.abs(x)>np.abs(x).max()*.02; k=np.flatnonzero(e); x=x[max(0,k[0]-480):k[-1]+2400]
    act=x[np.abs(x)>np.abs(x).max()*.1]; x=x*(.16/np.sqrt((act**2).mean()))
    d=len(x)/R; fit=a+d<=b; bad+=not fit; print(f'{i:2d} {a:5.2f}-{a+d:5.2f} (limit {b:5.2f}) {"ok" if fit else "TOO LONG"}  {txt}')
    s=int(a*R); v[s:s+len(x)]+=x[:N-s]; on[max(0,s-4000):s+len(x)]=1
if EX: # stay low through short pauses
    e=np.flatnonzero(np.diff(on));[on.__setitem__(slice(a,b+1),1) for a,b in zip(e[1::2],e[2::2]) if b-a<.8*R]
w=int((.35 if EX else .18)*R); c=np.cumsum(np.r_[0,on,np.zeros(w)]); g=(c[w:]-c[:-w])[:N]/w
duck=10**(-9*g/20); o=m*duck[:,None]+np.tanh(v*1.3)[:,None]/1.3*1.15
o*=.7/np.abs(o).max(); f=wave.open('rawxv.wav' if EX else 'rawv.wav','wb');f.setnchannels(2);f.setsampwidth(2);f.setframerate(R);f.writeframes((o*32767).astype('<i2').tobytes());f.close()
def db(x): return 10*np.log10((x**2).mean()+1e-12)
print('voice above music while speaking: %.1f dB'%(db(v[on>0]*1.15)-db((m*duck[:,None]).mean(1)[on>0])))
sys.exit(1 if bad else 0)

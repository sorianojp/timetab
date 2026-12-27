# times each spoken line, and stretches the 35-second animation so every scene waits for its explanation
import json,subprocess,numpy as np
L=[l[0] for l in json.load(open('script.json',encoding='utf8'))]
def dur(i):
    x=np.abs(np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'voice/{i:02d}.wav','-f','f32le','-ac','1','-ar','48000','-'],capture_output=True,check=True).stdout,'<f4'));k=np.flatnonzero(x>.02*x.max());return (k[-1]+2400-max(0,k[0]-480))/48000
d=[dur(i) for i in range(14)]; s=[0]*14; A=[(0,0)]
def at(T,a): assert T>A[-1][0] and a>A[-1][1],(T,a,A[-1]); A.append((round(T,3),a))
g=.22; end=lambda i:s[i]+d[i]
s[0]=.35; at(.9,.9); at(end(0),1.75)
s[1]=end(0)+g; at(s[1]+.05,2.0); at(end(1),3.85)
s[2]=end(1)+g; at(s[2],4.1); at(s[2]+.65,4.75); at(end(2)+.05,5.65)
s[3]=end(2)+.35; at(s[3]+.35,6.5); at(end(3)-.25,7.2); at(end(3)+.3,7.8)
s[4]=end(3)+.3; at(s[4]+.4,8.25); at(s[4]+2.4,9.5); at(s[4]+3.9,10.3); at(end(4)-.05,10.75); at(end(4)+.2,11.0)
s[5]=end(4)+.55; at(s[5]+.35,11.75); at(end(5),13.95)
s[6]=end(5)+g; at(s[6]+.35,14.45); at(end(6)-.05,15.3); at(end(6)+.15,15.5)
s[7]=end(6)+.5; at(s[7]+.25,16.1); at(s[7]+1.5,17.3); at(s[7]+2.4,18.1); at(end(7),18.8); at(end(7)+.2,19.0)
R0=end(7)+.7; at(R0,19.5)
s[8]=R0+.75; at(s[8]+.4,20.2); at(end(8),20.9)
s[9]=end(8)+g; at(s[9]+.05,21.2); at(end(9)-.1,22.1); at(end(9)+.3,22.7); at(end(9)+1.05,23.45)
s[10]=end(9)+1.35; at(s[10]+.3,24.05); at(s[10]+1.3,24.9); at(s[10]+2.6,26.0); at(end(10)-.1,27.1); at(end(10)+.2,27.5)
s[11]=end(10)+.45; at(s[11]+.2,27.95); at(end(11),29.2)
s[12]=end(11)+g; at(s[12]+.7,29.45); at(s[12]+1.4,30.05); at(end(12),30.4); at(end(12)+.15,30.5)
s[13]=end(12)+.75; at(s[13]+.1,31.2); at(s[13]+2.2,33.3)
D=round(np.ceil((end(13)+2.0)*2)/2,2); at(D,35)
json.dump(dict(A=A,D=D,R0=R0,off=end(9)+.3),open('timeline.json','w'))
open('timeline.js','w').write('window.TL='+open('timeline.json').read())
json.dump([[t,round(s[i],3),round(s[i+1] if i<13 else D-.5,3)] for i,t in enumerate(L)],open('ex_lines.json','w',encoding='utf8'),indent=0)
print('length',D);[print(f'{s[i]:6.2f}-{end(i):6.2f} {t}') for i,t in enumerate(L)]
sp=[(A[i+1][1]-A[i][1])/(A[i+1][0]-A[i][0]) for i in range(len(A)-1)];print('speed',min(sp),max(sp))

for i,v in enumerate(sp):
  if v>1.7: print('fast',A[i],A[i+1],round(v,2))

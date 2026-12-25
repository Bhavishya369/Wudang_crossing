"""Original pentatonic piece (guzheng, dizi, drone), rendered as a seamless loop."""
import numpy as np, subprocess, wave
from scipy.signal import lfilter, fftconvolve, butter
SR=44100; BPM=56; BEAT=60/BPM; BARS=24; N=int(BARS*4*BEAT*SR)
rng=np.random.default_rng(7)
mix=np.zeros((N,2))
def add(sig,t,pan=0.0,g=1.0):
    i=int(t*SR)%N; idx=(np.arange(len(sig))+i)%N   # wrap tails: seamless loop
    np.add.at(mix[:,0],idx,sig*g*np.sqrt((1-pan)/2)); np.add.at(mix[:,1],idx,sig*g*np.sqrt((1+pan)/2))
def hz(m): return 440*2**((m-69)/12)
def zheng(m,dur=3.5):
    """Plucked string (Karplus-Strong), resampled so each note is exactly in tune."""
    f=hz(m); n=int(dur*SR); P=int(SR/f-0.5)
    ratio=f/(SR/(P+0.5))                 # integer delay line is slightly sharp: read slower
    L=int(n*ratio)+2
    x=np.zeros(L); burst=rng.uniform(-1,1,P); burst=lfilter([0.55],[1,-0.45],burst); x[:P]=burst-burst.mean()
    g=0.996 if m<62 else 0.994
    a=np.zeros(P+2); a[0]=1; a[P]=-g*0.5; a[P+1]=-g*0.5
    y=np.interp(np.arange(n)*ratio,np.arange(L),lfilter([1],a,x))
    y*=np.exp(-np.arange(n)/SR*0.7); y[-2000:]*=np.linspace(1,0,2000)
    return y/(np.abs(y).max()+1e-9)
def dizi(m,dur,prev=None):
    n=int(dur*SR); t=np.arange(n)/SR
    f=np.full(n,hz(m))
    if prev: g=int(0.09*SR); f[:g]=np.linspace(hz(prev),hz(m),g)
    f*=1+0.006*np.sin(2*np.pi*5.2*t)*np.clip((t-0.35)/0.5,0,1)
    ph=2*np.pi*np.cumsum(f)/SR
    y=np.sin(ph)+0.28*np.sin(2*ph)+0.12*np.sin(3*ph)+0.04*np.sin(4*ph)
    b,a=butter(2,[hz(m)*0.9/(SR/2),min(hz(m)*3/(SR/2),0.9)],"bandpass")
    y+=lfilter(b,a,rng.normal(0,1,n))*0.22
    env=np.minimum(1,t/0.22)*np.minimum(1,(dur-t)/0.35)
    return y*env*(0.85+0.15*np.sin(np.pi*t/dur))
# D gong pentatonic
D3,A3,B3,D4,E4,Fs4,A4,B4,D5,E5,Fs5,A5=50,57,59,62,64,66,69,71,74,76,78,81
roots=[50,47,52,45, 50,47,45,50]
bar=4*BEAT
for k in range(BARS):
    r=roots[k%8]
    # drone pad
    n=int((bar+1.5)*SR); t=np.arange(n)/SR
    pad=sum(np.sin(2*np.pi*hz(r+i)*(1+d)*t) for i in (0,7,12) for d in (-0.0015,0.0017))
    pad*=np.minimum(1,t/1.5)*np.minimum(1,(bar+1.5-t)/1.5)
    add(pad,k*bar,0,0.011)
    pattern=[r,r+7,r+12,r+19] if k%2==0 else [r,r+12,r+7,r+12]
    for i,m in enumerate(pattern):
        add(zheng(m),k*bar+i*BEAT+rng.uniform(0,0.02),-0.35,0.13 if i==0 else 0.085)
    if k%8==7:   # glissando
        for i,m in enumerate([D4,E4,Fs4,A4,B4,D5,E5,Fs5,A5]):
            add(zheng(m,2.5),k*bar+2*BEAT+i*0.085,0.3,0.075)
    elif k%4 in (1,3):
        for i,m in enumerate([A4,B4,D5] if k%4==1 else [Fs5,E5,D5]):
            add(zheng(m,2.5),k*bar+(2+i*0.5)*BEAT,0.35,0.07)
phr=[[(A4,2),(B4,1),(D5,3),(E5,1),(D5,1)],[(B4,2),(A4,1),(Fs4,3),(None,2)],
     [(Fs4,1),(A4,1),(B4,2),(A4,1),(Fs4,1),(E4,2)],[(D4,4),(None,4)],
     [(D5,2),(E5,1),(Fs5,3),(E5,1),(D5,1)],[(E5,2),(D5,1),(B4,3),(None,2)],
     [(A4,1),(B4,1),(D5,2),(B4,1),(A4,1),(Fs4,2)],[(E4,1),(Fs4,1),(D4,4),(None,2)]]
for start,ids in [(4,[0,1,2,3]),(12,[4,5,6,7]),(20,[0,1])]:
    t=start*bar; prev=None
    for p in ids:
        for m,b in phr[p]:
            if m: add(dizi(m,b*BEAT*1.04,prev),t,0.18,0.075)
            prev=m; t+=b*BEAT
# hall reverb, circular so the loop joins cleanly
ir_n=int(2.8*SR); t=np.arange(ir_n)/SR
wet=np.zeros_like(mix)
for c in range(2):
    ir=rng.normal(0,1,ir_n)*np.exp(-t*2.4); ir=lfilter([0.3],[1,-0.7],ir); ir[:int(0.02*SR)]=0; ir/=np.sqrt((ir**2).sum())
    full=fftconvolve(mix[:,c],ir); wet[:,c]=full[:N]; wet[:len(full)-N,c]+=full[N:]
out=mix*0.8+wet*0.45
out*=0.8/np.abs(out).max()
# pitch check: strongest partial of three test notes, in cents from target
for m in (50,69,81):
    y=zheng(m,2.0); sp=np.abs(np.fft.rfft(y*np.hanning(len(y)),1<<20)); fq=np.fft.rfftfreq(1<<20,1/SR)
    band=(fq>hz(m)*0.9)&(fq<hz(m)*1.1); print("note",m,"cents off",round(1200*np.log2(fq[band][sp[band].argmax()]/hz(m)),1))
with wave.open("/tmp/m.wav","wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out*32767).astype(np.int16).tobytes())
subprocess.run(["ffmpeg","-y","-loglevel","error","-i","/tmp/m.wav","-c:a","libvorbis","-q:a","5","assets/audio/wudang_mist.ogg"],check=True)
print(N/SR,"s rms",np.sqrt((out**2).mean()))

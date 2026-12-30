"""Builds the attack sounds (swing1-4, hit1-4) by layering the recordings in sources/.

Style and layers: docs/sound-style.md. Needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/attack/build_attack_sounds.py
Each layer is (sound, start in seconds, level in dB). Lower speed makes a recording lower and longer.
"""
import sys,os,wave,numpy as np
SR=44100;HERE=os.path.dirname(os.path.abspath(__file__));SRC=HERE+"/sources/";OUT=HERE+"/"
def load(n):
    w=wave.open(SRC+n+".wav");return np.frombuffer(w.readframes(-1),'<i2')/32768.
def level(x,n=1764):
    return np.sqrt(np.convolve(x**2,np.ones(n)/n,'same').max())+1e-9
def speed(x,s): # slower is lower and longer, like a bigger blade
    if s>1:x=band(x,1,20000/s,.25) # what would pass the top of the range folds back as noise
    return np.interp(np.arange(0,len(x)-1,s),np.arange(len(x)),x)
def band(x,lo,hi,soft=.5): # gentle band, in octaves of slope
    n=len(x)+4096;f=np.fft.rfftfreq(n,1/SR)+1e-3
    g=1/(1+(lo/f)**(2/soft))/(1+(f/hi)**(2/soft));return np.fft.irfft(np.fft.rfft(x,n)*np.sqrt(g),n)[:len(x)]
def shape(x,a,h,r): # fade in, hold, exponential release, seconds
    t=np.arange(len(x))/SR;return x*np.where(t<a,np.sin(np.minimum(t/a,1)*np.pi/2)**2,1)*np.exp(-np.maximum(t-a-h,0)/r)
def cut(n,at,length,s=1.0,pre=0.0):
    x=load(n);e=np.sqrt(np.convolve(x**2,np.ones(441)/441,'same'));p=e.argmax()/SR
    st=max(0,int((p+at-pre)*SR)); return speed(x[st:st+int(length*s*SR)],s)
def air(rng,dur,lo,hi,rough=.5): # moving air: noise whose loudness flutters
    n=int(dur*SR);x=band(rng.normal(size=n),lo,hi)
    m=np.interp(np.arange(n),np.arange(0,n+900,900),rng.uniform(1-rough,1+rough,len(np.arange(0,n+900,900))));return x*m
def mix(dur,layers,room,rng,low=1.0):
    out=np.zeros(int(dur*SR))
    for x,at,db in layers:
        i=int(at*SR);x=x[:len(out)-i];out[i:i+len(x)]+=x/level(x)*10**(db/20)
    n=int(.55*SR);ir=band(rng.normal(size=n),180,5200)*np.exp(-np.arange(n)/SR/.13);ir[:int(.012*SR)]=0;ir/=np.sqrt((ir**2).sum())
    N=len(out)+n;wet=np.fft.irfft(np.fft.rfft(out,N)*np.fft.rfft(ir,N),N)[:len(out)]
    out=out+wet*10**(room/20);out=band(out,85,16500,.4)
    f=int(.12*SR);out[-f:]*=np.cos(np.linspace(0,np.pi/2,f))**2;out[:40]*=np.linspace(0,1,40)
    p=np.abs(out);k=np.percentile(p[p>0],99.7)*1.25;out=np.where(np.abs(out)>k,np.sign(out)*(k+(1-np.exp(-(np.abs(out)-k)/k))*k*.5),out) # soft limit on stray peaks only
    return out/np.abs(out).max()*.89
def save(n,x):
    with wave.open(OUT+n+".wav","wb") as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes())
SN="starninjas-sword-"
def swing(i,steel,steel2,sw,s,big=1.0):
    r=np.random.default_rng(i);d=.62*big+(.12 if big>1 else 0)
    return mix(d,[
        (shape(air(r,d,110,380),.07,.05*big,.10*big),0,-7),           # weight: low rough air
        (shape(air(r,d,800,2600,.6),.055,.02,.055*big),0,-5),          # form: the whoosh, ahead of the steel
        (shape(speed(load(sw),1.4),.02,1,1),.02,-9),                  # form: a recorded swish in it
        (shape(cut(steel,0,.42*big,s,.09),.075,.05,.075*big),.0,-2), # core: steel through air
        (shape(cut(steel2,0,.45*big,s*1.12,.05),.05,.04,.10*big),.06,-7), # motion: a second, later and higher edge
        (shape(band(cut("sword-thermos-hit-01",.05,.6*big,s),3500,12000),.05,.05,.16*big),.09,-17), # blade ring
        ],-13,r)
def hit(i,splat,towel,punch,steel,s,big=1.0):
    r=np.random.default_rng(100+i);d=.7*big+.05;low=1 if big==1 else .85
    return mix(d,[
        (shape(cut(splat,0,.5*big,1.35*low,.03),.006,.09,.10*big),0,0),     # form: the wet cut opening
        (shape(cut(towel,0,.4,1.35*low,.02),.004,.05,.08*big),.0,-2),         # contact: wet weight on a body
        (shape(band(cut(punch,0,.45*big,1.4*low,.012),110,900),.012,.05,.10*big),0,-6), # weight: a body blow, with its hard edge taken off
        (shape(cut(steel,0,.35*big,s,.03),.010,.04,.07*big),.0,-4),         # core: steel biting
        (shape(cut("squish_06",0,.5,1.3*low,.03),.03,.06,.10*big),.09,-8),   # debris: wet drag as the blade leaves
        (shape(band(cut("sword-knife-clash-12",.02,.8*big,s*.95),3800,13000),.02,.03,.15*big),.015,-17), # ring
        (shape(air(r,d,110,360),.012,.06*big,.13*big),0,-13),                # tail: low air
        ]+([(shape(cut("impactsplat01",0,.6,1.15,.02),.02,.10,.12),.06,-4)] if big>1 else []),-12,r) # the finisher opens twice
if __name__=="__main__":
    swings=((SN+"9",SN+"10","swish-9",1.55),(SN+"7",SN+"9","swish-7",1.68),(SN+"10",SN+"5","swish-9",1.45),(SN+"9",SN+"8","swish-7",1.32,1.35))
    hits=(("impactsplat01","wet-towel-17","hit12",SN+"3",1.6),("impactsplat08","wet-towel-15","hit15",SN+"7",1.7),("impactsplat01","wet-towel-08","hit11",SN+"10",1.5),("impactsplat08","wet-towel-36","hit19",SN+"8",1.4,1.45))
    for i,a in enumerate(swings,1):save(f"swing{i}",swing(i,*a))
    for i,a in enumerate(hits,1):save(f"hit{i}",hit(i,*a))

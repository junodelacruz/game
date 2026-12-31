"""Builds the stun sound options (stun1, stun2, stun3): a long low impact with a very faint sparkle (issue #173).

The impacts are CC0 recordings in ../attack/sources and ../dodge/sources played slower. Each ting of the sparkle is one
ringing tone of a CC0 recording (a metal bottle and two swords), filtered out of the ring's tail and played at another
speed. No tone is generated. Sources and licences are in docs/assets.md. Style: docs/sound-style.md. Uses the helpers
of build_attack_sounds.py, and needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/stun/build_stun_sounds.py
1 is a solid hit that rings out, 2 is the longest and darkest, 3 is shorter with more bite.
"""
import os,sys,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.dont_write_bytecode=True;sys.path.insert(0,HERE+"/../attack")
import build_attack_sounds as base
from build_attack_sounds import load,speed,band,shape,cut,mix,level,save,SR
base.OUT=HERE+"/";ATTACK=base.SRC;DODGE=HERE+"/../dodge/sources/"
def dodge(n,*a):
    base.SRC=DODGE;x=cut(n,*a);base.SRC=ATTACK;return x
# (recording, the tone in Hz, how long after its loudest moment the clean ring starts)
BOTTLE=("sword-thermos-hit-01",2012,.12);BOTTLE_HIGH=("sword-thermos-hit-01",3708,.1)
BLADE=("starninjas-sword-10",5648,.12);BLADE_HIGH=("starninjas-sword-10",7735,.1);BLADE_LOW=("starninjas-sword-10",5248,.12)
def tone(source):
    n,hz,after=source;x=load(n);start=np.abs(x).argmax()+int(after*SR);x=x[start:start+int(.9*SR)]
    X=np.fft.rfft(x,len(x)*2);f=np.fft.rfftfreq(len(x)*2,1/SR)
    return np.fft.irfft(X*np.exp(-((f-hz)/35.)**4))[:len(x)]
def ting(source,note,ring): # one ting at note Hz, dying away over about ring seconds
    x=speed(tone(source),note/source[1])
    t=np.arange(len(x))/SR
    x=x*np.minimum(t/.004,1)*np.exp(-t/ring)
    x[-441:]*=np.linspace(1,0,441)
    return x/np.abs(x).max()
def sparkle(dur,tings,seed): # each ting is (source, note, start, level in dB, ring)
    r=np.random.default_rng(500+seed)
    return mix(dur,[(ting(s,note,ring),at,db) for s,note,at,db,ring in tings],-9,r)

# Notes of a major pentatonic scale, so that any of them sound well together
C,D,E,G,A,C2,D2,E2,G2,A2=2093,2349,2637,3136,3520,4186,4699,5274,6272,7040

def shimmer(): # the sparkle that goes under every impact: a slow run that circles
    notes=((BOTTLE,G),(BOTTLE_HIGH,C2),(BLADE_LOW,D2),(BLADE,E2))
    tings=[(s,note,i*.085,-i*1.1,.14) for i,(s,note) in enumerate(notes*3) if i<10]
    tings+=[(BLADE_HIGH,G2,.04+i*.17,-12-i*1.5,.1) for i in range(5)]
    return sparkle(1.1,tings,2)
def low(x,lo,hi,hold,release): # a slowed blow, kept above what small speakers lose
    return shape(band(x,lo,hi,.35),.004,hold,release)
def stun(dur,layers,faint,seed): # faint is the sparkle's level under the impact, in dB
    r=np.random.default_rng(400+seed)
    out=mix(dur,layers,-9,r)
    s=shimmer()[:len(out)];out[:len(s)]+=s/np.abs(s).max()*.89*10**(faint/20)
    f=int(.2*SR);out[-f:]*=np.cos(np.linspace(0,np.pi/2,f))**2
    return out/np.abs(out).max()*.89

def stun1():
    return stun(1.3,[
        (low(dodge("thwack-08",0,.65,.5,.008),75,320,.1,.28),0,0),      # core: the low impact, drawn out
        (low(cut("hit19",0,.55,.55,.008),110,600,.08,.22),0,-3),        # body: what laptop speakers carry
        (low(dodge("thwack-02",0,.2,.6,.006),150,1100,.02,.06),0,-9),   # contact: the edge of the blow
    ],-22,1)
def stun2():
    return stun(1.5,[
        (low(dodge("thwack-08",0,.7,.3,.008),75,280,.3,.55),0,0),
        (low(cut("hit11",0,.8,.32,.01),90,500,.25,.5),.006,-2),
        (low(cut("hit19",0,.7,.28,.01),90,420,.35,.55),.1,-4),          # a second, later swell that lengthens it
    ],-22,2)
def stun3():
    return stun(1.0,[
        (low(cut("hit19",0,.45,.65,.008),90,500,.07,.17),0,0),
        (low(dodge("thwack-08",0,.45,.65,.008),75,350,.06,.18),0,-3),
        (low(cut("hit12",0,.3,.6,.006),160,1600,.02,.07),0,-8),
    ],-23,3)

if __name__=="__main__":
    for n,x in (("stun1",stun1()),("stun2",stun2()),("stun3",stun3())): save(n,x)

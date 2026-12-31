"""Builds the stun sound options (stun1, stun2, stun3): a sparkle of small high tings (issue #173).

Each ting is one ringing tone of a CC0 recording in ../attack/sources (a metal bottle and two swords, listed in
docs/assets.md), filtered out of the ring's tail and played at another speed. No tone is generated. Style:
docs/sound-style.md. Uses the helpers of build_attack_sounds.py, and needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/stun/build_stun_sounds.py
1 is a quick rising twinkle, 2 a slower shimmer that circles like the stars, 3 a soft, airy cluster.
"""
import os,sys,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.dont_write_bytecode=True;sys.path.insert(0,HERE+"/../attack")
import build_attack_sounds as base
from build_attack_sounds import load,speed,band,mix,save,SR
base.OUT=HERE+"/"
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

def stun1():
    return sparkle(.8,[
        (BOTTLE,E,0,0,.12),(BOTTLE_HIGH,A,.055,-1,.11),(BLADE_LOW,C2,.11,-2,.11),(BLADE,E2,.165,-2,.12),
        (BLADE_HIGH,A2,.22,-3,.2),(BLADE,E2,.34,-10,.12),(BLADE_HIGH,A2,.43,-14,.12),
    ],1)
def stun2():
    notes=((BOTTLE,G),(BOTTLE_HIGH,C2),(BLADE_LOW,D2),(BLADE,E2))
    tings=[(s,note,i*.085,-i*1.1,.14) for i,(s,note) in enumerate(notes*3) if i<10]
    tings+=[(BLADE_HIGH,G2,.04+i*.17,-12-i*1.5,.1) for i in range(5)] # the shimmer on top
    return sparkle(1.1,tings,2)
def stun3():
    return sparkle(.95,[
        (BOTTLE,C,0,0,.25),(BOTTLE_HIGH,G,.012,-3,.22),(BOTTLE_HIGH,D2,.09,-5,.18),(BLADE,G2,.14,-9,.14),
        (BLADE_LOW,E2,.23,-7,.18),(BLADE_HIGH,A2,.31,-12,.14),(BOTTLE_HIGH,C2,.4,-11,.2),
    ],3)

if __name__=="__main__":
    for n,x in (("stun1",stun1()),("stun2",stun2()),("stun3",stun3())): save(n,x)

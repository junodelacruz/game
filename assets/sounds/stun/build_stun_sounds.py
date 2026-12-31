"""Builds the stun sound options (stun1, stun2, stun3): a low thump, then a whoosh (issue #173).

Layered from the CC0 recordings in ../attack/sources and ../dodge/sources, with no generated tones or noise but the
room they share. Their sources and licences are in docs/assets.md. Style: docs/sound-style.md. Uses the helpers of
build_attack_sounds.py, and needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/stun/build_stun_sounds.py
1 is a tight thump and a short swish, 2 is deeper and longer, 3 is softer with more air.
"""
import os,sys,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.dont_write_bytecode=True;sys.path.insert(0,HERE+"/../attack")
import build_attack_sounds as base
from build_attack_sounds import load,speed,band,shape,cut,mix,level,save,SR
base.OUT=HERE+"/";ATTACK=base.SRC;DODGE=HERE+"/../dodge/sources/"
def dodge(n,*a):
    base.SRC=DODGE;x=cut(n,*a);base.SRC=ATTACK;return x
def rustle(at,length,s): # a stretch of the cloth recording, without its rumble
    base.SRC=DODGE;x=load("rustling");base.SRC=ATTACK
    x=speed(x[int(at*SR):int((at+length*s)*SR)],s);return band(x,250,2600,.35)
def thump(x,hi,hold,release): # the low part of a blow, slowed
    return shape(band(x,45,hi,.35),.004,hold,release)
def stun(dur,thumps,air,s):
    r=np.random.default_rng(400+s)
    body=np.zeros(int(dur*SR)) # mixed here, because mix() cuts off what a thump is made of
    for x,at,db in thumps:
        i=int(at*SR);x=x[:len(body)-i];body[i:i+len(x)]+=x/level(x)*10**(db/20)
    whoosh=mix(dur,air,-13,r)
    out=body/np.abs(body).max()+whoosh*10**(-5/20)*np.abs(whoosh).max()**-1
    f=int(.12*SR);out[-f:]*=np.cos(np.linspace(0,np.pi/2,f))**2;out[:40]*=np.linspace(0,1,40)
    return out/np.abs(out).max()*.89
def swish(n,s,a,h,r): return shape(speed(load(n),s),a,h,r)

def stun1():
    return stun(.75,[
        (thump(dodge("thwack-08",0,.3,.8,.006),220,.04,.07),0,0),        # core: the thump
        (thump(cut("hit19",0,.3,.75,.008),300,.02,.05),0,-5),            # contact: the body of the blow
    ],[
        (swish("swish-7",.55,.12,.04,.09),.07,0),                        # form: the whoosh
        (shape(rustle(.4,.5,.9),.14,.05,.11),.09,-9),                    # air: cloth moving
    ],1)
def stun2():
    return stun(1.0,[
        (thump(dodge("thwack-08",0,.45,.62,.008),170,.07,.11),0,0),
        (thump(cut("hit11",0,.4,.6,.01),240,.03,.08),.004,-6),
    ],[
        (swish("swish-9",.42,.2,.05,.13),.09,0),
        (swish("swish-7",.36,.22,.05,.16),.15,-7),                       # motion: a lower second pass
        (shape(rustle(1.3,.7,.75),.22,.06,.16),.1,-10),
    ],2)
def stun3():
    return stun(.9,[
        (thump(cut("hit19",0,.35,.65,.01),200,.04,.08),0,0),
        (thump(dodge("thwack-02",0,.2,.6,.006),280,.02,.05),.002,-7),
    ],[
        (swish("swish-9",.5,.16,.04,.11),.1,-1),
        (shape(rustle(2.1,.65,.85),.18,.08,.14),.08,-4),
        (shape(band(cut("starninjas-sword-5",0,.5,.4,.12),350,1800,.4),.18,.05,.12),.1,-13), # edge: a faint rush
    ],3)

if __name__=="__main__":
    for n,x in (("stun1",stun1()),("stun2",stun2()),("stun3",stun3())): save(n,x)

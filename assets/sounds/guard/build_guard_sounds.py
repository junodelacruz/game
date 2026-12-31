"""Builds the guard sounds (block1-3, parry1-3) by layering the CC0 recordings in ../attack/sources and
../dodge/sources. Their sources and licences are in docs/assets.md.

Style: docs/sound-style.md. Uses the helpers of build_attack_sounds.py, and needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/guard/build_guard_sounds.py
A block is a short, heavy clack of steel that stops the blade. A parry is brighter and longer: a sharper bite, the
other blade sliding off and more ring.
"""
import os,sys,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE+"/../attack")
import build_attack_sounds as base
from build_attack_sounds import load,speed,band,shape,cut,air,mix,SR
base.OUT=HERE+"/";ATTACK=base.SRC;DODGE=HERE+"/../dodge/sources/"
def dodge(n,*a):
    base.SRC=DODGE;x=cut(n,*a);base.SRC=ATTACK;return x
SN="starninjas-sword-"
def block(i,steel,body,thud,s):
    r=np.random.default_rng(200+i)
    return mix(.42,[
        (shape(band(cut(steel,0,.22,s,.006),300,6500),.004,.02,.045),0,0),                              # core: the edges meet
        (shape(band(cut("sword-thermos-hit-01",0,.3,s*.85,.004),500,6000),.003,.02,.05),0,0),  # form: the dull clack
        (shape(band(cut(body,0,.2,s*.9,.008),300,6000),.005,.02,.035),.008,-7),                          # contact: the second edge
        (shape(band(dodge(thud,0,.25,1.3,.006),110,900),.004,.03,.05),0,-2),              # weight: the blow stopped
        (shape(air(r,.42,110,380),.008,.03,.07),0,-13),                                   # tail: low air
        ],-15,r)
def parry(i,bite,slide,ring,s):
    r=np.random.default_rng(300+i)
    return mix(.85,[
        (shape(band(cut(bite,0,.3,s,.005),600,8500),.003,.03,.08),0,0),                                 # core: a sharp bite
        (shape(band(cut("sword-knife-clash-12",0,.3,s*1.05,.004),600,8000),.003,.02,.08),.004,-2),       # form: steel on steel
        (shape(band(cut(slide,0,.45,s*1.15,.05),800,9000),.05,.06,.12),.035,-4),                         # motion: the blade thrown off
        (shape(band(cut("sword-thermos-hit-01",.03,.7,ring),1800,7000),.015,.08,.22),.01,-6), # tail: ring
        (shape(band(dodge("thwack-02",0,.2,1.3,.006),110,900),.004,.02,.04),0,-6) ,       # weight
        (shape(air(r,.85,900,3000,.6),.03,.04,.09),.04,-14),                              # debris: air of the flick
        ],-12,r)
if __name__=="__main__":
    blocks=((SN+"3",SN+"7","thwack-02",1.35),(SN+"7",SN+"8","thwack-04",1.5),(SN+"8",SN+"3","thwack-08",1.25))
    parries=((SN+"10",SN+"9",1.5),(SN+"3",SN+"5",1.65),(SN+"7",SN+"10",1.4))
    for i,a in enumerate(blocks,1):base.save(f"block{i}",block(i,*a))
    for i,(b,sl,s) in enumerate(parries,1):base.save(f"parry{i}",parry(i,b,sl,(1.3,1.45,1.2)[i-1],s))

"""Draft finisher sounds (issue #167), NOT APPROVED: the blade running through (finisher_hit) and coming out
(finisher_pull). CC0 recordings already in ../attack/sources and ../dodge/sources; see docs/assets.md. Style:
docs/sound-style.md. Needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/finisher/build_finisher_sounds.py
"""
import os,sys,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.dont_write_bytecode=True;sys.path.insert(0,HERE+"/../attack")
import build_attack_sounds as base
from build_attack_sounds import shape,cut,mix,save,air,band
base.OUT=HERE+"/";ATTACK=base.SRC;DODGE=HERE+"/../dodge/sources/"
def dodge(n,*a):
    base.SRC=DODGE;x=cut(n,*a);base.SRC=ATTACK;return x
SN="starninjas-sword-"

def hit(): # heavier and longer than the combo finisher's hit, with a held tail
    r=np.random.default_rng(601)
    return mix(1.1,[
        (shape(cut("impactsplat01",0,.7,1.15,.03),.006,.12,.16),0,0),                   # form: the wet cut opening
        (shape(cut(SN+"10",0,.4,1.4,.03),.010,.04,.08),0,-4),                           # core: steel biting
        (shape(band(dodge("thwack-08",0,.6,.9,.008),90,600),.005,.08,.18),0,-4),        # weight
        (shape(cut("wet-towel-08",0,.4,1.35,.02),.004,.05,.08),0,-3),                   # contact
        (shape(cut("squish_06",0,.6,1.1,.03),.03,.10,.14),.11,-7),                      # debris: it sinks further
        (shape(band(cut("sword-knife-clash-12",.02,.9,1.4),3800,13000),.02,.03,.18),.015,-18), # ring
        (shape(air(r,1.1,100,320),.012,.08,.22),0,-12),                                 # tail
        # the pierce's low oomf: body blows slowed right down, kept where laptop speakers still carry them
        (shape(band(dodge("thwack-02",0,.9,.55,.012),80,260),.012,.10,.20),0,4),
        (shape(band(dodge("thwack-04",0,.9,.45,.012),70,180),.030,.12,.26),.02,1),
        ],-12,r)
def pull(): # the blade out, then flicked clean
    r=np.random.default_rng(602)
    return mix(.8,[
        (shape(cut("squish_06",0,.45,1.45,.03),.02,.08,.07),0,0),                       # form: wet drag
        (shape(band(cut(SN+"7",0,.3,1.6,.08),1500,14000),.05,.03,.06),.02,-8),          # core: steel sliding
        (shape(base.speed(base.load("swish-7"),1.5),.02,1,1),.2,-3),                    # motion: the flick
        (shape(air(r,.5,900,2800,.6),.05,.02,.06),.2,-10),
        (shape(cut("impactsplat08",0,.25,1.6,.02),.003,.02,.05),.3,-12),                # debris: drops
        ],-13,r)

if __name__=="__main__":
    save("finisher_hit",hit());save("finisher_pull",pull()*.6)

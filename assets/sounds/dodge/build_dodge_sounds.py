"""Builds the roll sound options (roll_a, roll_b, roll_c) by layering the recordings in sources/.

Style: docs/sound-style.md. The layer tools are the attack sounds'. Needs numpy, which Blender's own Python has:
  "C:/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" assets/sounds/dodge/build_dodge_sounds.py
The times follow the roll's clip: push off at 0 s, the shoulder meets the ground at 0.17 s, the feet land at 0.34 s.
"""
import os,sys,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.dont_write_bytecode=True;sys.path.insert(0,HERE+"/../attack")
import build_attack_sounds as A
A.SRC=HERE+"/sources/";A.OUT=HERE+"/"
from build_attack_sounds import load,speed,band,shape,cut,air,mix,save

def step(n,s): return speed(load(n),s)
def rustle(at,length,s): # a stretch of the cloth recording, faded in and out
    x=load("rustling")[int(at*44100):int((at+length*s)*44100)]
    return shape(speed(x,s),.06,length*.4,length*.22)
def thud(n,s,hi): return shape(band(cut(n,0,.16,s,.008),90,hi),.008,.02,.045)

def cloth(): # mostly fabric, the ground hardly heard
    r=np.random.default_rng(201)
    return mix(.62,[(step("step-cloth-1",1.3),0,-6),(rustle(.4,.42,1.35),.03,0),(shape(air(r,.62,500,2400,.6),.1,.06,.08),.02,-10),
        (thud("thwack-02",1.3,1400),.165,-12),(step("step-cloth-3",1.4),.335,-5),(thud("thwack-02",1.5,1100),.34,-14)],-13,r)
def leather(): # heavier: leather creak and two clear thuds
    r=np.random.default_rng(202)
    return mix(.64,[(step("step-leather-1",1.25),0,-3),(rustle(1.3,.36,1.3),.04,-5),(step("step-leather-4",1.35),.14,-6),
        (thud("thwack-04",1.3,1800),.165,-3),(shape(air(r,.64,110,380),.04,.05,.09),.15,-12),
        (step("step-leather-2",1.3),.33,-3),(thud("thwack-08",1.35,1500),.34,-4)],-13,r)
def quick(): # light and crisp: a sweep of air and two soft taps
    r=np.random.default_rng(203)
    return mix(.56,[(step("step-cloth-2",1.55),0,-5),(shape(air(r,.56,800,3200,.6),.12,.05,.07),.02,-3),(rustle(2.1,.3,1.6),.07,-4),
        (thud("thwack-02",1.6,2200),.165,-9),(step("step-leather-2",1.6),.335,-6),(step("step-cloth-4",1.6),.355,-8)],-14,r)

if __name__=="__main__":
    for n,x in (("roll_a",cloth()),("roll_b",leather()),("roll_c",quick())): save(n,x)

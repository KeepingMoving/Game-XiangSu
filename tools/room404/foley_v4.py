"""Deterministic non-musical room effects for the isolated 0.4 game."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from legacy_paths import stage
import argparse
import wave
import numpy as np
from scipy.signal import resample_poly

OUT = None
SR = 24000
rng = np.random.default_rng(404)

def make(name, seconds, events):
    audio = np.zeros(round(SR * seconds))
    for start, length, hz, decay, noise, gain, sweep in events:
        i = round(start*SR)
        t = np.arange(min(len(audio)-i, round(length*SR)))/SR
        n = rng.standard_normal(len(t))
        noiseband = np.convolve(n, np.full(6, 1/6), "same")
        friction = np.sin(2*np.pi*(hz*t + sweep*t*t/2)+noiseband*noise*.65)
        signal = (friction + noise*(noiseband if hz<500 else n*.26))
        audio[i:i+len(t)] += gain*signal*np.exp(-t*decay)*np.minimum(1,t*1800)*np.minimum(1,(length-t)*100)
    audio = np.tanh(audio)
    audio *= .75/max(np.abs(audio).max(),.01)
    # Friction in the old keyboard and debris clips can exceed full scale
    # between samples when resampled by the device.
    reconstructed = float(np.max(np.abs(resample_poly(audio, 4, 1))))
    if reconstructed > 10**(-1/20):
        audio *= .82/reconstructed
    with wave.open(str(OUT/(name+".wav")),"wb") as f:
        f.setparams((1,2,SR,0,"NONE","none"))
        f.writeframes(np.int16(audio*32767).tobytes())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    OUT = stage(parser.parse_args().output)
    make("heavy",1.78,[(i,.5,95,10,1.3,k,-60) for i,k in [(0,.74),(.6,.87),(1.26,1.0)]])
    make("electric",1.5,[(0,1.45,104,1.7,.53,.37,5)]+[(i*.105,.067,1950,43,4,.4,210) for i in range(14)])
    make("freeze",.77,[(0,.7,87,1.1,1.3,.44,-7)]+[(i*.048,.024,311,13,1.2,.4,-400) for i in range(13)])
    make("creak",1.15,[(0,1.1,231,1.8,1.4,.55,186),(.33,.7,508,2.7,1.1,.34,-470),(.91,.21,97,16,2,.67,0)])
    make("printer",.95,[(i*.07,.064,390,14,4,.31,2000) for i in range(13)])
    make("typing",1.64,[(i*.05+rng.uniform(0,.034),.045,rng.uniform(350,950),80,2.8,rng.uniform(.25,.73),-4900) for i in range(31)])
    make("twins",1.8,[(i*.072,.26,1348+105*(i%2),17,.38,.36,0) for i in range(18)])
    make("collapse",1.95,[(0,1.88,62,1.9,3.4,.64,-22)]+[(rng.uniform(0,1.6),.18,rng.uniform(90,380),28,3.7,.64,-350) for _ in range(45)])

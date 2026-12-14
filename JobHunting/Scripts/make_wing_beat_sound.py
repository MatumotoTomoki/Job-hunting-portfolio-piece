# The wings' small beat sound (the user, 2026-12-14: "a small wing sound with each beat"): S_WingBeat.wav, made from
# S_WingFlap.wav (the bought basa): its loudest third of a second, swelling in and dying away, so it is a light "fasa" and
# not the basa again. The first version was low-passed at 1.9 kHz and drowned in the wind (S_WingGlide: 0.2 to 3 kHz, hardly
# anything above 4), so now the rustle over the wind is brought out, the thump under it thinned, and the whole evened out. setup_wings_beat_sound.py brings it in. Run with Blender's python:
#   "C:\Program Files\Blender Foundation\Blender 5.2\5.2\python\bin\python.exe" make_wing_beat_sound.py
import os
import wave

import numpy as np

SOUNDS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "SourceArt", "Sounds")
LENGTH, CUTOFF, SWELL, PEAK = 0.34, 9000.0, 0.05, 0.85
RUSTLE, THUMP = 2.6, 350.0                 # how much the part over 2.5 kHz is raised; below THUMP it thins out

with wave.open(os.path.join(SOUNDS, "S_WingFlap.wav"), "rb") as f:
    rate = f.getframerate()
    s = np.frombuffer(f.readframes(f.getnframes()), np.int16).astype(float) / 32768.0
power = np.convolve(s * s, np.ones(int(0.12 * rate)) / int(0.12 * rate), "same")
print("loudness every 0.1 s:", np.round(np.sqrt(power[:: rate // 10]), 3))
middle = int(np.argmax(power))
n = int(LENGTH * rate)
start = max(0, min(len(s) - n, middle - int(0.10 * rate)))
part = np.fft.rfft(s, len(s) * 2)
hz = np.fft.rfftfreq(len(s) * 2, 1.0 / rate)
part = np.fft.irfft(part / (1.0 + (hz / CUTOFF) ** 4) * (1.0 + (RUSTLE - 1.0) / (1.0 + (2500.0 / np.maximum(hz, 1.0)) ** 2)) * (hz / (hz + THUMP)))[start:start + n]
t = np.arange(n) / rate
part = part * np.sin(0.5 * np.pi * np.clip(t / SWELL, 0, 1)) ** 2 * np.cos(0.5 * np.pi * np.clip((t - SWELL) / (LENGTH - SWELL), 0, 1)) ** 1.5
part = np.tanh(2.5 * part / np.abs(part).max())         # its single peaks rounded, so it can be louder as a whole
part *= PEAK / np.abs(part).max()
with wave.open(os.path.join(SOUNDS, "S_WingBeat.wav"), "wb") as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(rate)
    f.writeframes((part * 32767.0).astype(np.int16).tobytes())
print("S_WingBeat.wav", round(n / rate, 2), "s from", round(start / rate, 2), "s; loudness", round(float(np.sqrt((part ** 2).mean())), 3))
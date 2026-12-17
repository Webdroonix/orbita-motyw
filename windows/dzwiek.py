#!/usr/bin/env python3
"""Orbita – dźwięk powitania (miękki, kosmiczny akord ~2,4 s). Tylko biblioteka standardowa."""
import math, struct, sys, wave
R = 44100
D = 2.6
n = int(R * D)
nuty = [(0.00, 329.63), (0.16, 493.88), (0.32, 659.25), (0.48, 987.77)]  # E4 B4 E5 B5
out = []
for i in range(n):
    t = i / R
    s = 0.0
    for start, f in nuty:
        if t < start:
            continue
        u = t - start
        env = (1 - math.exp(-u * 60)) * math.exp(-u * 1.9)
        s += env * (math.sin(2 * math.pi * f * u) + 0.35 * math.sin(2 * math.pi * 2 * f * u + 0.3) + 0.12 * math.sin(2 * math.pi * 3.01 * f * u))
    # delikatny „błysk” gwiazdy
    s += 0.18 * math.exp(-t * 7) * math.sin(2 * math.pi * 1975.5 * t) * (1 - math.exp(-t * 80))
    fade = min(1.0, (D - t) / 0.4)
    out.append(s * 0.22 * fade)
m = max(abs(x) for x in out) or 1
with wave.open(sys.argv[1] if len(sys.argv) > 1 else 'orbita-start.wav', 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes(b''.join(struct.pack('<h', int(x / m * 0.8 * 32767)) for x in out))

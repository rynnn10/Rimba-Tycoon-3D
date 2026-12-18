# Update terakhir: Jumat, 18/12/2026 22:20 WIB
"""Musik World Boss buatan sendiri (nada disintesis, tanpa sampel). Jalankan dari folder ini: python buat_musik.py"""
import math, os, random, struct, subprocess, wave

RATE, BPM = 22050, 140
STEP = 60 / BPM / 2  # satu per delapan
BARS = 16
song = [0.0] * int(RATE * STEP * 8 * BARS)
random.seed(7)


def add(at, length, gain, f):
    start = int(at * RATE)
    for i in range(int(length * RATE)):
        t = i / RATE
        song[(start + i) % len(song)] += gain * f(t) * min(1.0, t * 200) * max(0.0, 1.0 - t / length)


def note(semi):  # 0 = A2
    return 110.0 * 2 ** (semi / 12)


def saw(freq):
    return lambda t: 2 * ((t * freq) % 1.0) - 1


def square(freq):
    return lambda t: 0.6 if (t * freq) % 1.0 < 0.5 else -0.6


def drum(t):  # nada turun cepat
    return math.sin(2 * math.pi * (95 * t - 160 * t * t))


roots = [0, 0, -4, -2, 0, 0, -4, -5]  # Am Am F G Am Am F E
lead = [12, 15, 19, 15, 17, 15, 14, 12]
for bar in range(BARS):
    root = roots[bar % 8]
    for n in range(8):
        at = (bar * 8 + n) * STEP
        add(at, STEP * 0.9, 0.22, saw(note(root if n % 4 != 3 else root + 12) / 2))
        if n % 4 == 0:
            add(at, 0.22, 0.55, drum)
        if n % 4 == 2:
            add(at, 0.14, 0.2, lambda t: random.uniform(-1, 1))
        add(at, 0.03, 0.06, lambda t: random.uniform(-1, 1))
        if bar >= 4:  # melodi masuk sesudah pembuka
            add(at, STEP * 0.8, 0.1, square(note(root + lead[(n + bar) % 8])))

peak = max(abs(v) for v in song)
with wave.open("boss.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(v / peak * 26000)) for v in song))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "boss.wav", "-c:a", "libvorbis", "-q:a", "3", "boss.ogg"], check=True)
os.remove("boss.wav")

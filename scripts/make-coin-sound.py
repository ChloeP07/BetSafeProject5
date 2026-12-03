"""Writes assets/sounds/coins.wav: a run of coin clinks made from sine waves.

Made in code so the app ships no third-party audio. Run from the repository
root with: python3 scripts/make-coin-sound.py
"""
import math
import struct
import wave

RATE = 22050
LENGTH = 1.6
# (start in seconds, loudness) for each clink, quicker at first then trailing off.
CLINKS = [(0.00, 1.0), (0.09, .8), (0.16, .9), (0.27, .7), (0.33, .85), (0.45, .65),
          (0.52, .75), (0.66, .6), (0.74, .55), (0.88, .5), (1.02, .4), (1.15, .3)]
# Bright partials (Hz, loudness) that make the metallic ring.
PARTIALS = [(2093, 1.0), (3136, .6), (4699, .35), (6272, .2)]


def main():
    frames = int(RATE * LENGTH)
    buf = [0.0] * frames
    for k, (start, amp) in enumerate(CLINKS):
        shift = 1 + 0.04 * ((k * 7) % 5 - 2)  # each coin rings a little differently
        first = int(start * RATE)
        for i in range(int(0.35 * RATE)):
            t = i / RATE
            envelope = math.exp(-t * 14) * (1 - math.exp(-t * 900))
            value = sum(a * math.sin(2 * math.pi * f * shift * t) for f, a in PARTIALS)
            if first + i < frames:
                buf[first + i] += amp * envelope * value
    peak = max(abs(x) for x in buf)
    with wave.open('assets/sounds/coins.wav', 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b''.join(struct.pack('<h', int(x / peak * 0.7 * 32767)) for x in buf))


if __name__ == '__main__':
    main()

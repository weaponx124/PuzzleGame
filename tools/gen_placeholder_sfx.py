#!/usr/bin/env python3
"""Synthesize placeholder sound effects into audio/sfx/*.wav (stdlib only).

These are stand-ins so every interaction has audible feedback during playtests.
Replace any file with a real recording of the same name; nothing else needs to change.
"""
import math
import os
import random
import struct
import wave

RATE = 44100
NOTES = [523.25, 587.33, 659.26, 783.99, 880.0, 1046.5]
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx")


def env(t, attack, decay):
    return min(1.0, t / attack) * math.exp(-t / decay) if attack > 0 else math.exp(-t / decay)


def render(dur, fn):
    return [fn(i / RATE) for i in range(int(dur * RATE))]


def noise():
    return random.uniform(-1, 1)


def lowpass(samples, a):
    out, y = [], 0.0
    for x in samples:
        y += a * (x - y)
        out.append(y)
    return out


def tone(f, t):
    return math.sin(2 * math.pi * f * t)


def click(pitch=3200, decay=0.004, body=900, gain=0.8):
    return render(0.06, lambda t: gain * env(t, 0.0003, decay) * (0.6 * noise() + 0.4 * tone(pitch, t))
                  + 0.3 * gain * env(t, 0.0005, decay * 4) * tone(body, t))


def thunk(f=110, decay=0.06, dur=0.3, gain=0.9):
    n = lowpass([noise() for _ in range(int(dur * RATE))], 0.08)
    return [gain * env(i / RATE, 0.001, decay) * (0.7 * tone(f * (1 - 0.3 * i / len(n)), i / RATE) + 0.6 * n[i])
            for i in range(len(n))]


def slide(dur=0.35, gain=0.5):
    n = lowpass([noise() for _ in range(int(dur * RATE))], 0.05)
    return [gain * n[i] * math.sin(math.pi * i / len(n)) * (0.6 + 0.4 * tone(23, i / RATE)) for i in range(len(n))]


def chime(freqs, dur=1.2, decay=0.35, gain=0.35):
    return render(dur, lambda t: gain * env(t, 0.002, decay) * sum(tone(f, t) / (k + 1) for k, f in enumerate(freqs)))


def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        out += p + [0.0] * int(gap * RATE)
    return out


def mix(a, b):
    n = max(len(a), len(b))
    a = a + [0.0] * (n - len(a))
    b = b + [0.0] * (n - len(b))
    return [x + y for x, y in zip(a, b)]


def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.9 / peak if peak > 0.9 else 1.0
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * scale)) * 32767)) for s in samples))


def main():
    random.seed(7)
    os.makedirs(OUT, exist_ok=True)
    save("tick", click(4200, 0.002, 1500, 0.5))
    save("button", seq(click(2600, 0.003, 700), click(2000, 0.003, 600, 0.5), gap=0.07))
    save("lever", mix(thunk(90, 0.08), click(1500, 0.006, 400)))
    save("latch", seq(click(3000, 0.003, 900), click(3500, 0.004, 1200), gap=0.04))
    save("slide", slide())
    save("socket", mix(thunk(160, 0.04, 0.2, 0.6), click(2400, 0.005, 800)))
    save("pickup", seq(chime([660, 1320], 0.12, 0.05, 0.3), chime([880, 1760], 0.2, 0.08, 0.3)))
    save("give", seq(chime([523, 1046], 0.12, 0.05, 0.3), chime([784, 1568], 0.25, 0.1, 0.3)))
    save("drop", thunk(140, 0.05, 0.25, 0.7))
    save("deny", render(0.25, lambda t: 0.3 * env(t, 0.005, 0.08) * (tone(120, t) + 0.5 * tone(127, t))))
    save("locked", seq(thunk(200, 0.02, 0.1, 0.6), thunk(190, 0.02, 0.1, 0.5), gap=0.05))
    save("unlock", seq(click(2200, 0.005, 700), chime([587, 880, 1175], 1.0, 0.3, 0.3), gap=0.05))
    save("reveal", mix(slide(0.6, 0.4), chime([392, 587], 1.0, 0.4, 0.2)))
    save("door", mix(thunk(70, 0.3, 1.2, 0.8), slide(1.5, 0.3)))
    save("ping", seq(chime([1175, 2350], 0.1, 0.04, 0.3), chime([1568, 3136], 0.35, 0.12, 0.3)))
    save("combine", seq(click(1800, 0.004, 500), slide(0.2, 0.3), mix(thunk(220, 0.03, 0.15, 0.5), click(3000, 0.004, 1000)), gap=0.02))
    save("loot", seq(chime([784, 1568], 0.08, 0.04, 0.3), chime([988, 1976], 0.08, 0.04, 0.3),
                     chime([1319, 2637, 3951], 0.7, 0.25, 0.3)))
    save("buzz", render(0.35, lambda t: 0.25 * env(t, 0.005, 0.15) * (1 if tone(90, t) > 0 else -1)))
    save("hum", render(0.8, lambda t: 0.2 * env(t, 0.05, 0.4) * (tone(110, t) + 0.5 * tone(220, t) + 0.25 * tone(331, t))))
    # Six notes of a pentatonic scale (C D E G A C): music-box bells and organ pipes.
    for i, f in enumerate(NOTES):
        save("note_%d" % i, chime([f, f * 2.0, f * 4.01], 1.4, 0.45, 0.35))
        g = f / 2.0
        save("organ_%d" % i, render(1.1, lambda t, g=g: 0.22 * min(1.0, t / 0.04) * min(1.0, (1.1 - t) / 0.25)
                                     * (tone(g, t) + 0.6 * tone(g * 2, t) + 0.35 * tone(g * 3, t) + 0.2 * tone(g * 4, t))))

    # Greenhouse: stepping stones, pipes, water, briars.
    save("plate", mix(thunk(70, 0.09, 0.4, 0.9), click(900, 0.01, 200, 0.4)))
    save("pipe_turn", seq(click(1400, 0.006, 350, 0.7), mix(thunk(240, 0.03, 0.15, 0.4), click(2600, 0.004, 900, 0.4)),
                          gap=0.05))
    gurgle = lowpass([noise() for _ in range(int(2.2 * RATE))], 0.12)
    save("water_flow", [0.5 * gurgle[i] * min(1.0, i / (0.3 * RATE)) * min(1.0, (len(gurgle) - i) / (0.6 * RATE))
                        * (0.65 + 0.35 * tone(5.5, i / RATE) * tone(1.3, i / RATE)) for i in range(len(gurgle))])
    drain = lowpass([noise() for _ in range(int(3.0 * RATE))], 0.06)
    save("drain", [0.55 * drain[i] * min(1.0, i / (0.2 * RATE)) * (1 - i / len(drain)) ** 1.5
                   * (0.5 + 0.5 * abs(tone(3 + 6 * i / len(drain), i / RATE))) for i in range(len(drain))])
    save("snip", seq(click(5200, 0.002, 1800, 0.7), slide(0.12, 0.3), click(4800, 0.002, 1600, 0.6), gap=0.01))

    # Study: pulling a book, a clock striking the hour, a magic lantern catching light.
    save("book", seq(slide(0.18, 0.35), thunk(180, 0.03, 0.15, 0.6), gap=0.0))
    save("clock_chime", seq(*[chime([523, 1046, 1569], 1.0, 0.5, 0.3) for _ in range(3)], gap=0.35))
    save("lamp_on", mix(slide(0.5, 0.25), render(0.9, lambda t: 0.18 * env(t, 0.15, 0.5) * (tone(220, t) + 0.4 * tone(330, t)))))

    # Music room: harp strings, the piano's jewel keys, and the inventor's gramophone record.
    harp = [261.63, 329.63, 392.0, 440.0, 523.25]
    for i, f in enumerate(harp):
        save("harp_%d" % i, render(1.8, lambda t, f=f: 0.32 * env(t, 0.002, 0.55)
                                    * (tone(f, t) + 0.5 * tone(f * 2, t) * math.exp(-t * 3) + 0.25 * tone(f * 3, t) * math.exp(-t * 6))))
    for i, f in enumerate(NOTES):
        g = f / 2.0
        save("piano_%d" % i, render(1.5, lambda t, g=g: 0.3 * env(t, 0.003, 0.45)
                                     * (tone(g, t) + 0.45 * tone(g * 2.002, t) + 0.2 * tone(g * 3.01, t) * math.exp(-t * 4))))
    crackle = [0.04 * noise() + (0.25 * noise() if random.random() < 0.0015 else 0.0) for _ in range(int(9.0 * RATE))]
    crackle = lowpass(crackle, 0.35)
    phrase = [2, 4, 0, 3]  # keep in step with the harp's tune in tools/gen_music_room.py

    def record(t):
        v = crackle[min(len(crackle) - 1, int(t * RATE))]
        if 1.2 < t < 4.4:  # muffled speech: a wavering, syllabic murmur
            s_ = t - 1.2
            syll = max(0.0, math.sin(s_ * 2 * math.pi * 3.1)) ** 2 * (0.6 + 0.4 * math.sin(s_ * 1.7))
            f0 = 140 + 25 * math.sin(s_ * 2.3) + 15 * math.sin(s_ * 7.1)
            v += 0.16 * syll * (tone(f0, t) + 0.6 * tone(f0 * 2, t) + 0.3 * tone(f0 * 3, t))
        for k, n in enumerate(phrase):  # then he hums the harp's phrase
            t0 = 5.0 + k * 0.8
            if t0 <= t < t0 + 0.75:
                u = t - t0
                f = harp[n] / 2.0 * (1 + 0.006 * math.sin(u * 30))
                v += 0.22 * min(1.0, u / 0.06) * min(1.0, (0.75 - u) / 0.12) * (tone(f, t) + 0.35 * tone(f * 2, t))
        return v
    save("gramophone", render(9.0, record))

    # The Study's telephone, its voices, the cuckoo, the vent screws, and the "solved!" fanfare.
    def ring(t):
        on = (t % 1.0) < 0.75 and (t % 0.05) < 0.03  # a bell hammered 20 times a second
        return 0.35 * env(t % 0.05, 0.001, 0.02) * (tone(1180, t) + 0.6 * tone(1560, t)) if on else 0.0
    save("phone_ring", render(1.8, ring))
    save("phone_pickup", seq(thunk(220, 0.03, 0.12, 0.6), click(1800, 0.004, 500, 0.5), gap=0.04))
    save("phone_hangup", seq(click(1600, 0.004, 500, 0.6), thunk(160, 0.05, 0.2, 0.8), gap=0.02))
    save("dial_return", seq(*[click(3600, 0.0015, 1400, 0.35) for _ in range(6)], gap=0.035))
    babble()
    def cuckoo(t):
        a = 0.3 * env(t, 0.005, 0.12) * (tone(740, t) + 0.3 * tone(1480, t)) if t < 0.22 else 0.0
        u = t - 0.28
        b = 0.3 * env(u, 0.005, 0.16) * (tone(587, u) + 0.3 * tone(1174, u)) if u >= 0 else 0.0
        return a + b
    save("cuckoo", render(0.7, cuckoo))
    save("screw_turn", seq(*[click(5200 - 300 * k, 0.002, 2200, 0.3) for k in range(5)], gap=0.05))
    save("screw_out", seq(click(5000, 0.002, 2000, 0.4), thunk(900, 0.02, 0.1, 0.4), gap=0.05))
    save("vent_drop", seq(thunk(140, 0.08, 0.4, 0.9), click(1200, 0.01, 400, 0.4), gap=0.06))
    save("spot_found", chime([1318.5, 1975.5], 0.6, 0.18, 0.4))
    arp = [523.25, 659.26, 783.99, 1046.5]
    save("solved", mix(seq(*[chime([f, f * 2], 0.16, 0.12, 0.35) for f in arp]),
                       [0.0] * int(0.48 * RATE) + chime([1046.5, 1318.5, 1567.98], 1.4, 0.5, 0.3)))

    # The clockwork mouse: winding her key, tiny feet in the walls, a squeak, a mousetrap, a puff of soot.
    save("mouse_wind", seq(*[click(2600 + 200 * (k % 2), 0.002, 900, 0.45) for k in range(8)], gap=0.07))
    save("mouse_skitter", seq(*[click(6000 - 500 * k, 0.0012, 2500, 0.18) for k in range(3)], gap=0.025))
    save("mouse_squeak", render(0.22, lambda t: 0.28 * env(t, 0.01, 0.08)
                                * tone(2400 + 900 * math.sin(t * 40) * (1 - t * 3), t)))
    save("mouse_trap", seq(click(4500, 0.003, 1500, 0.9), thunk(300, 0.04, 0.2, 0.7), gap=0.0))
    soot = lowpass([noise() for _ in range(int(0.9 * RATE))], 0.1)
    save("mouse_poof", [0.6 * soot[i] * env(i / RATE, 0.01, 0.25) for i in range(len(soot))])

    # The courtyard: a garden gnome grinding round on its stone plinth.
    grind = lowpass([noise() for _ in range(int(0.3 * RATE))], 0.2)
    save("swivel", [0.5 * grind[i] * math.sin(math.pi * i / len(grind)) * (0.6 + 0.4 * tone(31, i / RATE))
                    for i in range(len(grind))])

    # The parlour: musical glasses (an octave above the organ's pipes) and water poured into one.
    for i, f in enumerate(NOTES):
        save("glass_%d" % i, render(2.2, lambda t, f=f: 0.3 * env(t, 0.004, 0.9)
                                     * (tone(f, t) * (1 + 0.08 * math.sin(t * 31)) + 0.18 * tone(f * 2.76, t) * math.exp(-t * 5))))
    trickle = lowpass([noise() for _ in range(int(0.35 * RATE))], 0.18)
    save("pour", [0.45 * trickle[i] * math.sin(math.pi * i / len(trickle)) * (0.55 + 0.45 * abs(tone(14, i / RATE)))
                  for i in range(len(trickle))])

    # The dining hall: a telegraph sounder (a short and a long clack) and the bell engine's four
    # bells (hand bells a fifth apart, bright strike and a long ring).
    save("telegraph_dot", seq(click(1800, 0.003, 700, 0.7), render(0.1, lambda t: 0.25 * env(t, 0.002, 0.03) * tone(900, t))))
    save("telegraph_dash", seq(click(1800, 0.003, 700, 0.7), render(0.34, lambda t: 0.22 * env(t, 0.002, 0.25) * tone(900, t))))
    for i, f in enumerate([659.26, 783.99, 987.77, 1318.5]):
        save("bell_%d" % i, render(2.4, lambda t, f=f: 0.32 * env(t, 0.002, 0.8)
                                    * (tone(f, t) + 0.5 * tone(f * 2.4, t) * math.exp(-t * 3) + 0.3 * tone(f * 3.9, t) * math.exp(-t * 6))))


def babble():
    """Voice syllables for the telephone: a soft, rounded murmur (a few harmonics through two
    vowel formants, eased in and out), like someone talking in the next room."""
    vowels = [(730, 1090), (270, 2290), (300, 870), (530, 1840), (570, 840), (440, 1020), (660, 1720), (390, 1990)]
    dur = 0.16
    for i, (f1, f2) in enumerate(vowels):
        def syl(t, f1=f1, f2=f2):
            f0 = 140 * (1 + 0.06 * math.sin(t * 18))
            src = sum(tone(f0 * h, t) / (h * h) for h in range(1, 6))
            shaped = src + 0.12 * tone(f1, t) + 0.05 * tone(f2, t)
            return 0.2 * math.sin(math.pi * t / dur) ** 2 * shaped
        save("babble_%d" % i, render(dur, syl))


if __name__ == "__main__":
    main()

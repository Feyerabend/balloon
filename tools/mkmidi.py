#!/usr/bin/env python3
"""Make the MIDI files the tests read: a tune in the public domain (the
first eight bars of Beethoven's Ode to Joy), written out twice.

  ode.mid         exactly as written: format 0, 480 ticks to a quarter,
                  120 beats a minute, every note on time.
  ode-hands.mid   for two hands: the tune, and below it the left hand's
                  chords (C and G, or G and D), a bar each, the last
                  bar two halves; exactly, format 0.
  ode-played.txt  the notes of ode-played.mid, a line each: key,
                  velocity, start and length in milliseconds, the times
                  worked out here through the tempos, for the tests to
                  compare with what Balloon reads.
  ode-played.mid  as if played: format 1 (a track for the tempo, one for
                  the notes), 96 ticks to a quarter, starts, lengths and
                  velocities made uneven by a fixed seed, running status,
                  notes ended by a note on of velocity 0, and the tempo
                  slowing for the last two bars.

The files are the same at every run. Usage: mkmidi.py DIR
"""

import math
import os
import random
import struct
import sys

# The tune: (MIDI key, length in quarters).
ODE = [(64, 1), (64, 1), (65, 1), (67, 1), (67, 1), (65, 1), (64, 1), (62, 1),
       (60, 1), (60, 1), (62, 1), (64, 1), (64, 1.5), (62, 0.5), (62, 2),
       (64, 1), (64, 1), (65, 1), (67, 1), (67, 1), (65, 1), (64, 1), (62, 1),
       (60, 1), (60, 1), (62, 1), (64, 1), (62, 1.5), (60, 0.5), (60, 2)]


def varlen(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append(0x80 | (n & 0x7F))
        n >>= 7
    return bytes(reversed(out))


def track(events):
    """events: (tick, bytes), sorted; the bytes include their status, or
    leave it out for running status. Answers an MTrk chunk."""
    body = b""
    now = 0
    for tick, data in events:
        body += varlen(tick - now) + data
        now = tick
    body += varlen(0) + b"\xff\x2f\x00"
    return b"MTrk" + struct.pack(">I", len(body)) + body


def tempo(microseconds):
    return b"\xff\x51\x03" + microseconds.to_bytes(3, "big")


def exact():
    division = 480
    events = [(0, b"\xff\x03\x0aOde to Joy"), (0, tempo(500000)), (0, b"\xff\x58\x04\x04\x02\x18\x08")]
    notes = []
    t = 0
    for key, quarters in ODE:
        length = int(quarters * division)
        notes.append((t, bytes([0x90, key, 80])))
        notes.append((t + length * 9 // 10, bytes([0x80, key, 64])))
        t += length
    events += sorted(notes, key=lambda e: (e[0], e[1][0] != 0x80))
    head = b"MThd" + struct.pack(">IHHH", 6, 0, 1, division)
    return head + track(events)


# The left hand: (bass, fifth above, bars long), the harmony of each bar.
LEFT = [(48, 1), (43, 1), (48, 1), (43, 1), (48, 1), (43, 1), (48, 1), (43, 0.5), (48, 0.5)]


def hands():
    division = 480
    events = [(0, b"\xff\x03\x0cOde, 2 hands"), (0, tempo(500000))]
    notes = []
    t = 0
    for key, quarters in ODE:
        length = int(quarters * division)
        notes.append((t, bytes([0x90, key, 80])))
        notes.append((t + length * 9 // 10, bytes([0x80, key, 64])))
        t += length
    t = 0
    for bass, bars in LEFT:
        length = int(bars * 4 * division)
        for key in (bass, bass + 7):
            notes.append((t, bytes([0x90, key, 60])))
            notes.append((t + length * 9 // 10, bytes([0x80, key, 64])))
        t += length
    events += sorted(notes, key=lambda e: (e[0], e[1][0] != 0x80, e[1][1]))
    head = b"MThd" + struct.pack(">IHHH", 6, 0, 1, division)
    return head + track(events)


def played():
    division = 96
    rng = random.Random(1983)
    # The last two bars (from quarter 24) slower: 100 beats a minute.
    tempos = [(0, tempo(500000)), (24 * division, tempo(600000))]
    played = []
    t = 0
    for key, quarters in ODE:
        length = int(quarters * division)
        on = max(0, t + rng.randint(-6, 6))
        played.append((key, on, max(8, int(length * rng.uniform(0.75, 0.95))), rng.randint(56, 100)))
        t += length
    notes = []
    for i, (key, on, length, velocity) in enumerate(played):
        # A note ends before the next begins, so that a key repeated is
        # let go between.
        off = on + length if i + 1 == len(played) else min(on + length, played[i + 1][1] - 1)
        notes.append((on, 1, key, velocity))
        notes.append((off, 0, key, 0))
    notes.sort(key=lambda e: (e[0], e[1]))
    global PLAYED
    PLAYED = []
    for i, (key, on, length, velocity) in enumerate(played):
        off = on + length if i + 1 == len(played) else min(on + length, played[i + 1][1] - 1)
        start, stop = milliseconds(on, division), milliseconds(off, division)
        PLAYED.append(f"{key} {velocity} {start} {max(1, stop - start)}")
    events = []
    for tick, _, key, velocity in notes:
        # Note on throughout: one status, then running status; a note
        # ends with velocity 0.
        data = bytes([key, velocity])
        events.append((tick, (b"" if events else b"\x90") + data))
    head = b"MThd" + struct.pack(">IHHH", 6, 1, 2, division)
    return head + track(tempos) + track(events)


def milliseconds(tick, division):
    """The time of tick in ode-played.mid, rounded as Balloon rounds."""
    from fractions import Fraction
    change = 24 * division
    if tick <= change:
        ms = Fraction(tick * 500000, division * 1000)
    else:
        ms = Fraction(change * 500000, division * 1000) + Fraction((tick - change) * 600000, division * 1000)
    return math.floor(ms + Fraction(1, 2))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, data in (("ode.mid", exact()), ("ode-played.mid", played()), ("ode-hands.mid", hands())):
        with open(os.path.join(out, name), "wb") as f:
            f.write(data)
    with open(os.path.join(out, "ode-played.txt"), "w") as f:
        f.write("".join(line + "\n" for line in PLAYED))


if __name__ == "__main__":
    main()

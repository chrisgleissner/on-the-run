#!/usr/bin/env python3
"""Turn the SIDSource scores in music/ into data for player.asm.

Usage: music.py OUTPUT_DIR SCORE...
Writes instruments.asm, which all songs share, and one song-NAME.bin per score. A song is stored as
one list of bars per voice; equal bars are stored once. A section of the score intros plays once in front of
the song of the same name. The score jingles becomes jingles.asm: one song whose sections play one at a time.
Needs PyYAML.
"""
import re, sys
from pathlib import Path
import yaml

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "dim": (0, 3, 6), "sus2": (0, 2, 7), "sus4": (0, 5, 7), "6": (4, 9, 7, 0), "m6": (9, 3, 7, 0),
          "7": (4, 10, 7, 0), "maj7": (4, 11, 7, 0), "m7": (3, 10, 7, 0), "dim7": (0, 3, 6, 9), "m7b5": (0, 3, 6, 10), "5": (0, 7, 12), "add9": (0, 4, 7, 14),
          "maj": (0, 0, 7, 7, 16, 16), "min": (0, 0, 7, 7, 15, 15)}
# maj and min are the open voicings of "" and m: root, fifth and tenth, two ticks each, for long notes.
# A chord starts with the tones that colour it, because a short note may end before the last one.
WAVES = {"tri": 0x10, "saw": 0x20, "pulse": 0x40, "noise": 0x80, "tri+pulse": 0x50, "saw+pulse": 0x60, "tri+saw": 0x30}
REST, HOLD, LAST_NOTE, GLIDE, TIE, END = 0x61, 0x60, 0x5f, 0xd0, 0xd1, 0xff
FIRST_DRUM = 0x70
FIRST_PITCH = 12
HIGHEST_LOW = 71   # An order list reaches bars up to this pitch and three semitones more.
HATS = ("hat", "open")
SHORT_DRUM = 2   # Ticks of a drum in front of a note on the same row.


def pitch(name):
    """Return the semitone number of a note such as F#3, with C0 as zero."""
    found = re.fullmatch(r"([A-G])([#b]?)(\d)", name)
    if not found:
        raise SystemExit(f"bad note {name}")
    letter, sign, octave = found.groups()
    return NAMES[letter] + {"#": 1, "b": -1, "": 0}[sign] + 12 * int(octave)


class Bank:
    """Instruments, drums and chords shared by all songs."""

    def __init__(self):
        self.instruments, self.drums, self.chords = [], [], []
        self.waves, self.tables, self.sources = [(0, 0)], {}, {}   # Step 0 marks a drum without a note.

    def table(self, steps, loop, after=False):
        """Store wave steps as (control, note) pairs and return where they start."""
        rows = []
        starts = []
        for step in steps:
            starts.append(len(rows))
            wave = WAVES[step.get("wave", "pulse")] | (4 if step.get("ring") else 0) | (2 if step.get("sync") else 0) | (0 if step.get("gate") is False else 1)
            note = step.get("note", "+0")
            value = 0x7f if note == "chord" else 64 + int(note) if re.match(r"[+-]", str(note)) else 0x80 | pitch(note)
            rows += [(wave, value)] * step.get("frames", 1)
        key = (tuple(rows), loop, after)
        if key not in self.tables:
            start = len(self.waves)
            self.tables[key] = start
            self.waves += rows
            self.waves.append((0, 0) if after else (0, start + (starts[loop] if loop is not None else len(rows) - 1)))
        return self.tables[key]

    def instrument(self, name, data):
        if name in self.sources:
            if self.sources[name] != data:
                raise SystemExit(f"instrument {name} differs between scores")
            return [i[0] for i in self.instruments].index(name)
        self.sources[name] = data
        wave = data.get("waveform", "pulse")
        steps = [dict(s, wave=s.get("wave", wave)) for s in data.get("wavetable", [{"note": "+0"}])]
        start = self.table(steps, data.get("loop"))
        a, d, s, r = data["adsr"]
        pulse = data.get("pulsetable", {"steps": [{"set": data.get("pulse_width", .5)}]})["steps"]
        width = round(pulse[0]["set"] * 256)
        speed = round(pulse[1]["add"] / 16) if len(pulse) > 1 else 0
        filt = data.get("filtertable", [{"cutoff": 2047}])
        cutoff = filt[0]["cutoff"] >> 3
        fall = -filt[1]["add"] / 8 if len(filt) > 1 else 0
        floor = cutoff - fall * filt[1]["frames"] if fall else cutoff
        vib = data.get("vibrato", {}).get("delay", 0)
        self.instruments.append((name, a << 4 | d, s << 4 | r, start, max(0x18, min(width, 0x7f)), speed & 255, cutoff, round(fall), round(floor), vib))
        return len(self.instruments) - 1

    def drum(self, name, data):
        """Return two tables for a drum: alone, and as the attack of a note."""
        if name not in self.sources:
            self.sources[name] = data
            a, d, s, r = data["adsr"]
            short, left = [], SHORT_DRUM
            for step in data["wavetable"]:
                if left: short.append(dict(step, frames=min(left, step.get("frames", 1)))); left -= short[-1]["frames"]
            self.drums.append((name, a << 4 | d, self.table(data["wavetable"], None, True), self.table(short, None, True)))
        return [d[0] for d in self.drums].index(name)

    def chord(self, name):
        if name not in self.chords:
            self.chords.append(name)
        return self.chords.index(name)

    def write(self, path, largest):
        out = ["; Printed by art/music.py from the scores in music/.", f"songBufferSize          = {largest}"]
        fields = ["Attack", "Sustain", "Waves", "Pulse", "PulseSpeed", "Cutoff", "Fall", "Floor", "Vibrato"]
        line = lambda label, values: out.append(f"{label:<23} .byte " + ",".join(map(str, values)))
        out.append("; " + " ".join(i[0] for i in self.instruments))
        for k, field in enumerate(fields):
            line("instrument" + field, [i[k + 1] for i in self.instruments])
        out.append("; " + " ".join(d[0] for d in self.drums))
        line("drumAttack", [d[1] for d in self.drums]); line("drumWaves", [d[2] for d in self.drums]); line("drumShortWaves", [d[3] for d in self.drums])
        tones, starts = [], []
        for name in self.chords:
            starts.append(len(tones)); tones += CHORDS[name] + (0x80,)
        line("chordStart", starts); line("chordTones", tones)
        for label, k in (("waveTable", 0), ("noteTable", 1)):
            values = [w[k] for w in self.waves]
            for i in range(0, len(values), 16):
                line(label if not i else "", values[i:i + 16])
        if max(len(self.instruments), len(self.drums), len(self.chords)) > 16 or len(self.waves) > 256:
            raise SystemExit("too many instruments, drums, chords or wave steps")
        Path(path).write_text("\n".join(out) + "\n")


def slurs(text):
    """Split a pattern into bars and mark every note inside a slur, except its first, with ^."""
    bars, inside = [[]], 0
    for token in text.split():
        if token == "|": bars.append([])
        elif token == "(": inside = 1
        elif token == ")": inside = 0
        elif token in "-~" or not inside: bars[-1].append(token)
        else:
            bars[-1].append(token if inside == 1 else "^" + token); inside = 2
    return bars


def bar_bytes(tokens, default, score, bank, name=None):
    """Encode one bar from its lowest note on and return that note too. Lengths, instrument and chord stay until they change."""
    low = min([pitch(re.split("[@:]", t.split("&")[-1].lstrip("^/"))[0]) for t in tokens if t not in "-~" and t not in score["kit"]] or [0])
    low = min(low, HIGHEST_LOW)
    kit, out, rows, inst, chord = score["kit"], [], 1, default, None
    chord_out = None
    i = 0
    plain = name or default
    while i < len(tokens):
        n = 1
        while i + n < len(tokens) and tokens[i + n] == ("-" if tokens[i] == "-" else "~"):
            n += 1
        token = tokens[i]; i += n
        slurred = token.startswith("^"); token = token.lstrip("^")
        if n != rows:
            out.append(0x80 + n - 1); rows = n
        if token == "-": out.append(REST); continue
        if token == "~": out.append(HOLD); continue
        if token in kit:
            out.append(FIRST_DRUM + bank.drum(kit[token], score["instruments"][kit[token]])); continue
        name = plain
        if "@" in token: token, name = token.split("@")
        want = None
        if "&" in token:
            hit, token = token.split("&")
            if kit[hit] in HATS: raise SystemExit(f"{hit}&{token}: a hat in front of a note makes it late, give the hat its own row")
            want = 0xc0 + bank.drum(kit[hit], score["instruments"][kit[hit]])
        glide = token.startswith("/"); token = token.lstrip("/")
        if ":" in token:
            token, quality = token.split(":"); quality = bank.chord(quality)
            if quality != chord: out.append(0xb0 + quality); chord = quality
        if name != inst:
            out.append(0xa0 + bank.instrument(name, score["instruments"][name])); inst = name
        if want is not None: out.append(want)
        if glide: out.append(GLIDE)
        if slurred: out.append(TIE)
        out.append(pitch(token) - low + 1)
    return bytes(out + [END]), low


def convert(path, bank, intros=None):
    score = yaml.safe_load(open(path))
    ticks = score["tempo"]["frames"]; rows = score.get("rows", 16)
    ticks = (ticks * 2)[:2]
    if ticks[0] != ticks[1] or not 5 <= ticks[0] <= 12: raise SystemExit(f"{path}: every row needs the same length, 5 to 12 frames")
    meter = str(score.get("meter", "4/4")); num, den = map(int, meter.split("/")); rows = num * 16 // den
    bars, index, orders, starts, intro = [], {}, [[], [], []], [], 0
    voices = {v["id"]: v for v in score["voices"]}

    def add(entry, score, own):
        """Add a section, whose bars count in its own meter."""
        num, den = map(int, str(entry.get("meter", meter)).split("/")); rows = num * 16 // den
        for v in (1, 2, 3):
            voice = {x["id"]: x for x in score["voices"]}[v]; first = voices[v]["instrument"]
            bank.instrument(first, own["instruments"][first])
            sequence = []
            for part in str(entry["layers"].get(f"v{v}", "-")).split():
                name, _, count = part.partition("*")
                text = " ".join(["-"] * rows) if name == "-" else voice["patterns"][name]["groove"]
                sequence += slurs(text) * int(count or 1)
            for b in range(entry["bars"]):
                tokens = sequence[b % len(sequence)]
                if len(tokens) != rows: raise SystemExit(f"{path} {entry['section']} voice {v} bar {b + 1}: {len(tokens)} rows")
                data, low = bar_bytes(tokens, first, score, bank, first if v == 1 else voice["instrument"])
                if data not in index: index[data] = len(bars); bars.append(data)
                orders[v - 1].append((index[data], low - 1 + entry.get("transpose", 0) if low else None))
        return rows * entry["bars"] * ticks[0]

    for entry in intros["timeline"] if intros else []:
        if path.name.split(".")[0] == entry["section"]:
            intro = add(entry, dict(intros, instruments={**intros["instruments"], **score["instruments"]}), score)
            if intro > 255: raise SystemExit(f"{path}: an intro has at most 255 frames")
    loop_bar = len(orders[0])
    for entry in score["timeline"]:
        if entry["section"] == score.get("loop_to"): loop_bar = len(orders[0])
        starts.append(len(orders[0])); add(entry, score, score)
    if len(bars) > 191: raise SystemExit(f"{path}: {len(bars)} bars, at most 191")
    resonance = score["instruments"][voices[1]["instrument"]]["filtertable"][0]["resonance"]
    return dict(name=score["title"], ticks=ticks, loop=loop_bar, starts=starts, intro=intro, orders=orders, bars=bars, seconds=len(orders[0]) * rows * sum(ticks) / 2 / 50.12,
                voices=[bank.instrument(voices[v]["instrument"], score["instruments"][voices[v]["instrument"]]) for v in (1, 2, 3)],
                filter=resonance << 4 | sum(1 << (c - 1) for c in score["sids"][0]["filter"]["route"]))


def order_list(order, loop, starts):
    """Return the bytes of a list and the place of every bar in starts.

    The bytes are bar numbers, $c0-$fe for a new pitch of the bars, and $ff with the place to go on from."""
    out, key, back, places = [], None, 0, []
    for i, (bar, low) in enumerate(order):
        if i == loop:
            back, key = len(out), None
        if i in starts:
            places.append(len(out)); key = None
        if low is not None and low != key:
            if not 0 <= low - FIRST_PITCH < 63: raise SystemExit(f"bar {i + 1} lies too low or high: {low}")
            out.append(0xc0 + low - FIRST_PITCH); key = low
        out.append(bar)
    if len(out) > 253: raise SystemExit("order list too long")
    return bytes(out + [0xff, back]), places


HEADER = 18
LOW_BARS = 96   # Bytes of the jingles that lie below the stack.


def pack(song, base):
    """Lay a song out for the address where it plays: header, bar addresses, order lists, bars.

    The header ends with the address of the bar addresses, the length of the intro in frames, and for each
    voice the place in its order list in front of the song proper."""
    lists = HEADER + 2 * len(song["bars"]); order_at, entries = [], []
    body = b""
    for o in song["orders"]:
        order, places = order_list(o, song["loop"], song["starts"][:1])
        order_at.append(base + lists + len(body)); entries.append(places[0] - 1 & 255); body += order
    at = base + lists + len(body); addresses = b""; data = b""
    for b in song["bars"]:
        addresses += (at + len(data)).to_bytes(2, "little"); data += b
    head = bytes([*song["ticks"], song["filter"], *song["voices"]])
    head += bytes(a & 255 for a in order_at) + bytes(a >> 8 for a in order_at)
    head += (base + HEADER).to_bytes(2, "little") + bytes([song["intro"], *entries])
    assert len(head) == HEADER
    return head + addresses + body + data


def write_jingles(song, out_dir):
    """Write the jingles as one song for the assembler, and where each of them starts in the order lists.

    jingles.asm is part of the program. setup.asm copies jingle-tables.asm and jingle-bars.asm to free memory."""
    def write(name, rows):
        lines = [f"{label:<15} {kind} {','.join(map(str, values))}" for label, kind, values in rows]
        (out_dir / name).write_text("\n".join(["; Printed by art/music.py from music/jingles.sidsource.yaml.", *lines]) + "\n")

    lists = [order_list(o, 0, song["starts"]) for o in song["orders"]]
    write("jingle-tables.asm", [("jingleBars", ".word", [f"jingleBar{i}" for i in range(len(song["bars"]))])]
          + [(f"jingleList{v}", ".byte", order) for v, (order, _) in enumerate(lists)])
    low, rest, left = [], [], LOW_BARS
    for i, b in enumerate(song["bars"]):
        fits = len(b) <= left
        left -= len(b) * fits
        (low if fits else rest).append((f"jingleBar{i}", ".byte", b))
    write("jingle-bars.asm", low)
    write("jingles.asm", [("jingleHeader", ".byte", [*song["ticks"], song["filter"], *song["voices"]]),
                          ("", ".byte", [f"{half}jingleList{v}" for half in "<>" for v in range(3)]), ("", ".word", ["jingleBars"]),
                          *[(f"jinglePlaces{v}", ".byte", [p - 1 & 255 for p in places]) for v, (_, places) in enumerate(lists)], *rest])


if __name__ == "__main__":
    out, scores = Path(sys.argv[1]), sys.argv[2:]
    bank = Bank()
    base = int(scores[0].split("=")[1], 0) if scores[0].startswith("base=") else 0x1000
    scores = [s for s in scores if not s.startswith("base=")]
    special = {Path(s).name.split(".")[0]: Path(s) for s in scores}
    intros = yaml.safe_load(special.pop("intros").read_text()) if "intros" in special else None
    largest = 0
    for name, path in special.items():
        song = convert(path, bank, intros)
        if name == "jingles": write_jingles(song, out); continue
        data = pack(song, base); largest = max(largest, len(data))
        (out / f"song-{name}.bin").write_bytes(data)
        print(f"{song['name']}: {len(song['orders'][0])} bars, {song['seconds']:.0f} s, {len(song['bars'])} different bars, {len(data)} bytes", file=sys.stderr)
    bank.write(out / "instruments.asm", largest)
    print(len(bank.instruments), "instruments", len(bank.drums), "drums", len(bank.chords), "chords", len(bank.waves), "wave steps", file=sys.stderr)

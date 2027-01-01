#!/usr/bin/env python3
"""Record the 1991 original with two simulated players at the joysticks.

The original has no computer player. A pilot reads the positions of both serpents from memory and
moves both joysticks once per frame; it writes nothing to the game. Every round is recorded in a run
of its own, because the pause between two rounds has no steady frame rhythm. The labels come from
64tass --vice-labels -l LABELS original-2k/ontherun.asm.
"""

import argparse
import os
import random
import re
import struct
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import record

MONITOR_GET_MEMORY = 0x01
LEADER_TRAIL, FOLLOWER_TRAIL = 0xC800, 0xC900
LEADER_INDEX, TIMER = 0x9E, 0x9F
UP, DOWN, LEFT, RIGHT, FIRE = 1, 2, 4, 8, 16
PLAYER_OFFSET = 96                             # The lower view lies this many lines further down.
FIELD = (30, 335, 62, 121)                     # Left, right, top and bottom of the upper view.
SEE_LATE = 10                                  # Frames until the pursuer reacts.


def read_labels(path):
    """Read labels, with the innermost name of a scoped label standing for the whole."""
    return {name: int(address, 16) for address, name in
            re.findall(r"^al ([0-9a-f]+) \.(?:[\w.:]*[.:])?(\w+)$", Path(path).read_text(), re.MULTILINE)}


def peek(monitor, address, length):
    """Read bytes without side effects."""
    reply = monitor.ask(MONITOR_GET_MEMORY, struct.pack("<BHHBH", 0, address, address + length - 1, 0, 0))
    return reply[2:]


def next_stop(monitor):
    """Run to the next checkpoint and return its address."""
    monitor.send(record.MONITOR_RESUME)
    while True:
        kind, _, _, data = monitor.read_reply()
        if kind == record.MONITOR_STOPPED:
            return struct.unpack("<H", data[:2])[0]


def set_stick(monitor, port, bits):
    """Move one joystick. Port counts from zero."""
    monitor.ask(record.MONITOR_SET_JOYSTICK, struct.pack("<HH", port, 0xFF ^ bits))


def heading(position, target, slack):
    """Return the joystick bits that lead from one place to another."""
    (x, y), (goal_x, goal_y) = position, target
    return ((UP if goal_y < y - slack else DOWN if goal_y > y + slack else 0) |
            (LEFT if goal_x < x - slack else RIGHT if goal_x > x + slack else 0))


class Pilot:
    """Two players: one runs from place to place, the other follows what it saw a moment ago."""

    def __init__(self, seed):
        """Start with an empty memory and a random course."""
        self.random = random.Random(seed)
        self.seen = []
        self.goal = None
        self.sprint = 0

    def steer(self, runner, chaser):
        """Return the sticks of runner and chaser."""
        self.seen.append(runner)
        left, right, top, bottom = FIELD
        gap = abs(runner[0] - chaser[0]) + abs(runner[1] - chaser[1])
        if self.goal is None or not heading(runner, self.goal, 4) or self.random.random() < 0.012:
            places = [(self.random.randint(left, right), self.random.randint(top, bottom)) for _ in range(6)]
            self.goal = max(places, key=lambda place: abs(place[0] - chaser[0]) + 2 * abs(place[1] - chaser[1])
                            - 0.5 * abs(place[0] - runner[0]))
        late = self.seen[max(0, len(self.seen) - SEE_LATE)]
        if self.sprint:
            self.sprint -= 1
        elif gap > 45 and self.random.random() < 0.06:
            self.sprint = self.random.randint(15, 40)
        return heading(runner, self.goal, 4), heading(chaser, late, 2) | (FIRE if self.sprint else 0)


def record_round(program, labels, wanted, seed, folder):
    """Play up to the wanted round and film it. Return the picture of the title and the film."""
    port = 7600 + os.getpid() % 500 + wanted
    wave, film, movie = (Path(folder) / f"round{wanted}.{end}" for end in ("wav", "mkv", "mp4"))
    vice = record.launch_vice(program, wave, port, 1, ["-controlport1device", record.VICE_LINE_SIMULATION])
    monitor = record.connect_monitor(port)
    for name in ("pollFireButton", "configureRound", "upperRasterPass"):
        monitor.ask(record.MONITOR_SET_CHECKPOINT, struct.pack("<HHBBBB", labels[name], labels[name], 1, 1, 4, 0))
    tables = record.colour_tables(monitor)
    pilot, encoder, frames, current, title = Pilot(seed), None, 0, 0, None

    def picture():
        width, height, pixels = record.capture_picture(monitor)
        return width, height, b"".join(pixels.translate(table) for table in tables)

    set_stick(monitor, 0, 0)
    set_stick(monitor, 1, 0)
    while True:
        place = next_stop(monitor)
        if place == labels["pollFireButton"]:
            title = title or picture()
            set_stick(monitor, peek(monitor, LEADER_INDEX, 1)[0], FIRE)
            continue
        if place == labels["configureRound"]:
            current += 1
            set_stick(monitor, 0, 0)
            set_stick(monitor, 1, 0)
            pilot = Pilot(seed + current)
            continue
        tens, ones = peek(monitor, TIMER, 2)
        if current == wanted and frames and not tens and not ones:
            break
        upper, lower = peek(monitor, LEADER_TRAIL, 3), peek(monitor, FOLLOWER_TRAIL, 3)
        runner = (upper[0] + 256 * bool(upper[2]), upper[1])
        chaser = (lower[0] + 256 * bool(lower[2]), lower[1] - PLAYER_OFFSET)
        runner_stick, chaser_stick = pilot.steer(runner, chaser)
        runner_port = 1 - peek(monitor, labels["readJoystick1"] + 1, 1)[0]
        set_stick(monitor, runner_port, runner_stick)
        set_stick(monitor, 1 - runner_port, chaser_stick)
        if current == wanted:
            width, height, planes = picture()
            encoder = encoder or record.start_video_encoder(film, width, height)
            encoder.stdin.write(planes)
            frames += 1
    monitor.send(record.MONITOR_QUIT)
    vice.wait(20)
    encoder.stdin.close()
    encoder.wait()
    record.encode_recording(film, wave, str(movie), frames)
    print(f"round {wanted}: {frames} frames")
    return title, movie


def main():
    """Film the rounds side by side and join them behind the title."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("program")
    parser.add_argument("labels")
    parser.add_argument("output")
    parser.add_argument("--rounds", type=int, default=2)
    parser.add_argument("--seed", type=int, default=1991)
    args = parser.parse_args()
    labels = read_labels(args.labels)
    with tempfile.TemporaryDirectory() as folder, ThreadPoolExecutor() as pool:
        films = list(pool.map(lambda number: record_round(args.program, labels, number, args.seed, folder),
                              range(1, args.rounds + 1)))
        (width, height, planes), _ = films[0]
        opening = Path(folder) / "title.mp4"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "gbrp", "-s",
                        f"{width}x{height}", "-r", "1", "-i", "-", "-f", "lavfi", "-i", "anullsrc=r=48000:cl=mono",
                        "-t", "2.5", "-r", str(record.PAL_FRAMES_PER_SECOND), "-vf", "tpad=stop=-1:stop_mode=clone,"
                        "scale=iw*3:ih*3:flags=neighbor", "-pix_fmt", "yuv420p", str(opening)], input=planes, check=True)
        parts = [opening] + [movie for _, movie in films]
        inputs = [word for part in parts for word in ("-i", str(part))]
        joined = "".join(f"[{number}:v][{number}:a]" for number in range(len(parts)))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex",
                        f"{joined}concat=n={len(parts)}:v=1:a=1[v][a]", "-map", "[v]", "-map", "[a]", "-crf", "24",
                        "-pix_fmt", "yuv420p", args.output], check=True)
    print(args.output, os.path.getsize(args.output), "bytes")


if __name__ == "__main__":
    main()

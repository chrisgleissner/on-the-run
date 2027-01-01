#!/usr/bin/env python3
"""Record PAL gameplay to MP4 or capture lossless audio to WAV.

By default both sides are computer-controlled. Use --scene to hold a
separation or trigger a single pickup or tag. SID model 1 is an 8580.
The recording requires x64sc, xvfb-run and ffmpeg.
"""

import argparse
import os
import re
import socket
import struct
import subprocess
import tempfile
import time
from pathlib import Path

PAL_FRAMES_PER_SECOND = 985248 / (312 * 63)
DEFAULT_FRAME_COUNTS = (150, 4700)
SHOWCASE_RIVAL = 2
DEMO_START_LEAD = 25
JOY_PORT = 1  # Control port 2, counted from zero.
VICE_LINE_SIMULATION = "37"  # The only device the monitor can drive. Its lines are active low.
MONITOR_SET_JOYSTICK = 0xA2
JOY_FIRE = 16
ENABLE_SECOND_COMPUTER_DELAY = 3
CIA_TIME_OF_DAY = 0xDC08
LONGEST_TICK = 12  # Fields. The clock only tells every sixth.

MONITOR_GET_MEMORY = 0x01
MONITOR_SET_MEMORY = 0x02
MONITOR_SET_CHECKPOINT = 0x12
MONITOR_SET_REGISTERS = 0x32
MONITOR_CAPTURE = 0x84
MONITOR_PALETTE = 0x91
MONITOR_RESUME = 0xAA
MONITOR_QUIT = 0xBB
MONITOR_STOPPED = 0x62


class ViceMonitor:
    """Send commands and read matching replies on VICE's binary monitor socket."""

    def __init__(self, connection):
        """Keep the socket and initialize the command sequence number."""
        self.connection = connection
        self.request_id = 0

    def send(self, command, body=b""):
        """Write a command packet and return its request ID."""
        self.request_id += 1
        header = struct.pack("<BBIIB", 2, 2, len(body), self.request_id, command)
        self.connection.sendall(header + body)
        return self.request_id

    def read_exactly(self, length):
        """Read a complete packet fragment, which TCP may split across reads."""
        data = bytearray(length)
        remaining = memoryview(data)
        while remaining:
            received = self.connection.recv_into(remaining)
            if not received:
                raise SystemExit("VICE closed the connection")
            remaining = remaining[received:]
        return bytes(data)

    def read_reply(self):
        """Read one response or asynchronous event and its payload."""
        header = self.read_exactly(12)
        _, _, size, kind, error, request_id = struct.unpack("<BBIBBI", header)
        return kind, error, request_id, self.read_exactly(size)

    def ask(self, command, body=b""):
        """Wait for the response to a command, skipping unrelated monitor events."""
        wanted_id = self.send(command, body)
        while True:
            _, error, request_id, data = self.read_reply()
            if request_id == wanted_id:
                if error:
                    raise SystemExit(f"command {command:#x}: error {error}")
                return data

    def poke_byte(self, address, value):
        """Write one byte in the main CPU address space."""
        memory_range = struct.pack("<BHHBH", 0, address, address, 0, 0)
        self.ask(MONITOR_SET_MEMORY, memory_range + bytes([value]))

    def set_program_counter(self, address):
        """Put the entry address in the main CPU's program counter register."""
        self.ask(MONITOR_SET_REGISTERS, struct.pack("<BHBBH", 0, 1, 3, 3, address))

    def resume_until_stop(self):
        """Run VICE until the next execution checkpoint stops it. Return the program counter."""
        self.send(MONITOR_RESUME)
        while True:
            kind, _, _, data = self.read_reply()
            if kind == MONITOR_STOPPED:
                return struct.unpack_from("<H", data)[0]

def read_labels(path):
    """Read the symbols. A scoped label keeps the name of its parent in front."""
    return {
        name: int(address, 16)
        for address, name in re.findall(r"^al ([0-9a-f]+) \.([\w:]+)$", Path(path).read_text(), re.MULTILINE)
    }


def launch_vice(program, wave_path, port, sid_model, extra=()):
    """Start PAL VICE with WAV capture and the game on autostart."""
    command = [
        "xvfb-run",
        "-a",
        "x64sc",
        "-default",
        "-pal",
        "-binarymonitor",
        "-binarymonitoraddress",
        f"ip4://127.0.0.1:{port}",
        "-controlport2device",
        VICE_LINE_SIMULATION,
        "-sidmodel",
        str(sid_model),
        "-sounddev",
        "wav",
        "-soundarg",
        str(wave_path),
        "-autostartprgmode",
        "1",
        "-autostart",
        os.path.abspath(program),
        *extra,
    ]
    return subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def connect_monitor(port):
    """Wait for VICE to start its local monitor server."""
    for _ in range(100):
        try:
            connection = socket.create_connection(("127.0.0.1", port))
            break
        except OSError:
            time.sleep(0.2)
    connection.settimeout(60)
    return ViceMonitor(connection)


def colour_tables(monitor):
    """Build translation tables for green, blue and red palette planes."""
    palette_reply = monitor.ask(MONITOR_PALETTE, b"\1")
    colours = [palette_reply[3 + 4 * index : 6 + 4 * index] for index in range(16)]
    return tuple(bytes(colour[channel] for colour in colours) + bytes(240) for channel in (1, 2, 0))


def capture_picture(monitor):
    """Read the indexed screenshot and crop it with a margin around the field."""
    capture = monitor.ask(MONITOR_CAPTURE, b"\1\0")
    _, width, height, left, top, inner_width, inner_height = struct.unpack("<IHHHHHH", capture[:16])
    left -= 16
    top -= 12
    picture_width = inner_width + 32
    picture_height = inner_height + 24
    pixels = capture[len(capture) - width * height :]
    cropped_rows = []
    for row in range(picture_height):
        start = (top + row) * width + left
        cropped_rows.append(pixels[start : start + picture_width])
    return picture_width, picture_height, b"".join(cropped_rows)


def start_video_encoder(path, width, height):
    """Start ffmpeg to store the unscaled planar RGB frames losslessly."""
    command = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-f",
        "rawvideo",
        "-pix_fmt",
        "gbrp",
        "-s",
        f"{width}x{height}",
        "-r",
        str(PAL_FRAMES_PER_SECOND),
        "-i",
        "-",
        "-c:v",
        "ffv1",
        str(path),
    ]
    return subprocess.Popen(command, stdin=subprocess.PIPE)


def set_sound_scene(monitor, labels, scene, tick):
    """Hold two player-controlled heads in place and trigger an actual pickup or tag."""
    extended = "roundIndex" in labels
    y = 20 if extended else 68

    def write(name, *values):
        for offset, value in enumerate(values):
            monitor.poke_byte(labels[name] + offset, value)

    if tick == 0:
        write("computerControlled", 0, 0)
        write("headStart", 0)
        write("playerX", 22, {"medium": 82, "touching": 22}.get(scene, 152))
        if scene == "touching":
            write("tagArmed", 0)
        write("playerY", y, y)
        if extended:
            write("goldPositionX", 144, 148)
            write("goldPositionY", y + 20, y + 20)
        else:
            write("goldX", 148)
            write("goldY", y + 20)
    if tick >= 0 and scene == "touching" and extended:
        write("headStart", 100)  # The lead silences the bonus ticks of a close chase, so only the hum sounds.
    if tick >= 0 and extended:
        # No star and no ghost: their sounds would drown the hum in the recording.
        write("starTime", 255)
        write("ghostRest", 255)
    if tick == 300 and scene == "gold":
        if extended:
            write("goldPositionX", 22)
            write("goldPositionY", y)
        else:
            write("goldX", 22)
            write("goldY", y)
    if tick == 300 and scene == "tag":
        write("playerX", 22, 22)
    if tick == 301 and scene == "tag":
        write("playerX", 22, 152)


def time_of_day(monitor):
    """Return the time of the first CIA's clock in PAL fields. It counts emulated time without a program."""
    tenths, seconds, minutes, _ = monitor.ask(
        MONITOR_GET_MEMORY, struct.pack("<BHHBH", 0, CIA_TIME_OF_DAY, CIA_TIME_OF_DAY + 3, 0, 0))[2:6]
    decimal = lambda value: 10 * (value >> 4) + (value & 15)
    total = 600 * decimal(minutes & 127) + 10 * decimal(seconds & 127) + (tenths & 15)
    # The clock expects a mains of 60 hertz, unless the program chose 50, so a tenth lasts six ticks of 50 hertz.
    return total * 6 * PAL_FRAMES_PER_SECOND / 50


def capture_frames(monitor, labels, video_path, title_frames, game_frames, scene=None):
    """Advance one checkpoint per picture and switch from title to demo on cue."""
    sync_address = labels["main"]
    checkpoint = struct.pack("<HHBBBB", sync_address, sync_address, 1, 1, 4, 0)
    monitor.ask(MONITOR_SET_CHECKPOINT, checkpoint)
    # In a match an interrupt at the bottom of every field tells how long a tick takes.
    bottom = labels.get("kernalRasterIrq:_bottom") if video_path else None
    if bottom:
        monitor.ask(MONITOR_SET_CHECKPOINT, struct.pack("<HHBBBB", bottom, bottom, 1, 1, 4, 0))
    tables = colour_tables(monitor) if video_path else None
    encoder = None
    monitor.ask(MONITOR_SET_JOYSTICK, struct.pack("<HH", JOY_PORT, 0xFF))
    started = time.time()
    clock_start = previous = 0
    written = 0
    for frame in range(title_frames + game_frames):
        bottoms = 0
        while monitor.resume_until_stop() == bottom:
            bottoms += 1
            if bottoms > 1 and encoder is not None:
                encoder.stdin.write(b"".join(capture_picture(monitor)[2].translate(table) for table in tables))
                written += 1
        if "rival" in labels and frame == title_frames - DEMO_START_LEAD:
            monitor.poke_byte(labels["rival"], SHOWCASE_RIVAL)
        # Press fire on port 2 to start the match, then let go.
        if frame == title_frames:
            monitor.ask(MONITOR_SET_JOYSTICK, struct.pack("<HH", JOY_PORT, 0xFF ^ JOY_FIRE))
        if frame == title_frames + ENABLE_SECOND_COMPUTER_DELAY:
            monitor.ask(MONITOR_SET_JOYSTICK, struct.pack("<HH", JOY_PORT, 0xFF))
            monitor.poke_byte(labels["computerControlled"], 1)
        if scene:
            set_sound_scene(monitor, labels, scene, frame - title_frames - 100)
        if tables is None:
            continue
        width, height, pixels = capture_picture(monitor)
        if encoder is None:
            print("picture", width, height)
            encoder = start_video_encoder(video_path, width, height)
            monitor.poke_byte(CIA_TIME_OF_DAY, 0)  # Writing the tenths starts the clock.
            clock_start = previous = time_of_day(monitor)
        planes = b"".join(pixels.translate(table) for table in tables)
        # A change of screen takes many fields without a tick. Repeat the picture so that the sound fits.
        fields = time_of_day(monitor)
        copies = 1
        if fields - previous > LONGEST_TICK:
            copies = max(1, round(fields - clock_start - written))
        previous = fields
        written += copies
        for _ in range(copies):
            encoder.stdin.write(planes)
    frames_per_second = (title_frames + game_frames) / (time.time() - started)
    print(f"{frames_per_second:.0f} frames per second")
    if encoder is not None:
        encoder.stdin.close()
        if encoder.wait():
            raise SystemExit("frame encoding failed")
    return written


def encode_recording(video_path, wave_path, output, frames, gain_db=0):
    """Scale the video and pair it with the last matching seconds of WAV audio."""
    seconds = frames / PAL_FRAMES_PER_SECOND
    command = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-i",
        str(video_path),
        "-sseof",
        f"-{seconds}",
        "-i",
        str(wave_path),
        "-vf",
        "scale=iw*3:ih*3:flags=neighbor",
        "-c:v",
        "libx264",
        "-crf",
        "24",
        "-preset",
        "veryfast",
        "-tune",
        "animation",
        "-threads",
        "4",
        "-pix_fmt",
        "yuv420p",
        "-af",
        f"volume={gain_db}dB",
        "-c:a",
        "aac",
        "-b:a",
        "128k",
        "-movflags",
        "+faststart",
        "-t",
        str(seconds),
        output,
    ]
    subprocess.run(command, check=True)


def main():
    """Read command-line arguments, capture a game and write the final movie."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("program")
    parser.add_argument("labels")
    parser.add_argument("output")
    parser.add_argument("title_frames", type=int, nargs="?", default=DEFAULT_FRAME_COUNTS[0])
    parser.add_argument("game_frames", type=int, nargs="?", default=DEFAULT_FRAME_COUNTS[1])
    parser.add_argument("--scene", choices=("far", "medium", "touching", "gold", "tag"),
                        help="record a controlled sound fixture")
    parser.add_argument("--sid-model", type=int, choices=(0, 1), default=1,
                        help="0 for 6581 or 1 for 8580 (default)")
    parser.add_argument("--video-gain-db", type=float, default=0,
                        help="fixed preview gain for MP4; WAV measurements retain SID levels")
    args = parser.parse_args()
    title_frames, game_frames = args.title_frames, args.game_frames
    labels = read_labels(args.labels)

    with tempfile.TemporaryDirectory() as directory:
        wave_path = Path(directory) / "sound.wav"
        audio_only = Path(args.output).suffix.lower() == ".wav"
        video_path = None if audio_only else Path(directory) / "film.mkv"
        port = 6502 + os.getpid() % 1000
        vice = launch_vice(args.program, wave_path, port, args.sid_model)
        monitor = connect_monitor(port)
        written = capture_frames(monitor, labels, video_path, title_frames, game_frames, args.scene)
        monitor.send(MONITOR_QUIT)
        vice.wait(20)
        frames = written or title_frames + game_frames
        if audio_only:
            seconds = frames / PAL_FRAMES_PER_SECOND
            subprocess.run(
                ["ffmpeg", "-y", "-loglevel", "error", "-sseof", f"-{seconds}",
                 "-i", str(wave_path), "-t", str(seconds), args.output],
                check=True,
            )
        else:
            encode_recording(video_path, wave_path, args.output, frames, args.video_gain_db)
    print(args.output, os.path.getsize(args.output), "bytes")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Records a game with VICE, frame by frame, with sound: record.py game.prg game.lbl out.mp4 [title frames] [game frames]
The computer plays both sides. Needs x64sc, xvfb-run and ffmpeg."""
import os, re, socket, struct, subprocess, sys, tempfile, time

prg, lbl, out = sys.argv[1:4]
TITLE, GAME = (int(v) for v in (sys.argv[4:6] or (150, 4700)))
label = {m[2]: int(m[1], 16) for m in re.finditer(r'al (\w+) \.(\w+)', open(lbl).read())}
FPS = 985248 / (312 * 63)
sock_id = 0


def send(s, cmd, body=b''):
    global sock_id
    sock_id += 1
    s.sendall(struct.pack('<BBIIB', 2, 2, len(body), sock_id, cmd) + body)
    return sock_id


def read(s, n):
    data = bytearray(n)
    view = memoryview(data)
    while n:
        k = s.recv_into(view[len(view) - n:])
        if not k:
            raise SystemExit('VICE closed the connection')
        n -= k
    return bytes(data)


def reply(s):
    _, _, size, kind, error, rid = struct.unpack('<BBIBBI', read(s, 12))
    return kind, error, rid, read(s, size)


def ask(s, cmd, body=b''):
    rid = send(s, cmd, body)
    while True:
        kind, error, r, data = reply(s)
        if r == rid:
            if error:
                raise SystemExit(f'command {cmd:#x}: error {error}')
            return data


def poke(s, a, v):
    ask(s, 0x02, struct.pack('<BHHBH', 0, a, a, 0, 0) + bytes([v]))


def resume_until_stop(s):
    send(s, 0xaa)
    while reply(s)[0] != 0x62:
        pass


with tempfile.TemporaryDirectory() as tmp:
    wav, port = f'{tmp}/sound.wav', 6502 + os.getpid() % 1000
    vice = subprocess.Popen(['xvfb-run', '-a', 'x64sc', '-default', '-pal', '-binarymonitor', '-binarymonitoraddress', f'ip4://127.0.0.1:{port}',
                             '-sounddev', 'wav', '-soundarg', wav, '-autostartprgmode', '1', '-autostart', os.path.abspath(prg)],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(100):
        try:
            s = socket.create_connection(('127.0.0.1', port)); break
        except OSError:
            time.sleep(.2)
    s.settimeout(60)
    ask(s, 0x12, struct.pack('<HHBBBB', label['sync'], label['sync'], 1, 1, 4, 0))    # stop there once per frame
    data = ask(s, 0x91, b'\1')                                                        # palette
    pal = [data[3 + 4 * i:6 + 4 * i] for i in range(16)]
    table = [bytes(p[c] for p in pal) + bytes(240) for c in range(3)]
    film, began = None, time.time()
    for f in range(TITLE + GAME):
        resume_until_stop(s)
        if f == TITLE - 25:
            poke(s, label['mode'], 2)
        if f == TITLE:                                                                # continue at the start of a game
            ask(s, 0x32, struct.pack('<BHBBH', 0, 1, 3, 3, label['begin']))
        if f == TITLE + 3:
            poke(s, label['cpu'], 1)
        d = ask(s, 0x84, b'\1\0')
        head, w, h, x, y, iw, ih = struct.unpack('<IHHHHHH', d[:16])
        x, y, iw, ih = x - 16, y - 12, iw + 32, ih + 24                               # with some border
        pix = d[len(d) - w * h:]
        rows = b''.join(pix[(y + r) * w + x:(y + r) * w + x + iw] for r in range(ih))
        if film is None:
            print('picture', iw, ih)
            film = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'gbrp', '-s', f'{iw}x{ih}', '-r', str(FPS), '-i', '-',
                                     '-c:v', 'ffv1', f'{tmp}/film.mkv'], stdin=subprocess.PIPE)
        film.stdin.write(rows.translate(table[1]) + rows.translate(table[2]) + rows.translate(table[0]))
    print(f'{(TITLE + GAME) / (time.time() - began):.0f} frames per second')
    film.stdin.close(); film.wait()
    send(s, 0xbb); vice.wait(20)
    seconds = (TITLE + GAME) / FPS                                                    # the sound ends with the last frame
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'{tmp}/film.mkv', '-sseof', f'-{seconds}', '-i', wav, '-vf',
                    'scale=iw*3:ih*3:flags=neighbor', '-c:v', 'libx264', '-crf', '24', '-preset', 'veryfast', '-tune', 'animation', '-threads', '4', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '128k',
                    '-movflags', '+faststart', '-t', str(seconds), out], check=True)
print(out, os.path.getsize(out), 'bytes')

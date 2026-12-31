// The dusk behind the title must stand still. Every frame of a full cycle of the animation is compared
// pixel by pixel: each line of the glow must show its one background colour from edge to edge, and the
// water may only move while the beam is in the border.
//
//   node tools/bridge.mjs --both tests/flicker.js
const LEFT = 24;
const TOP = LABELS.glowTop ?? CONST.glowTop;
const LINES = CONST.glowLines;
const FRAMES = typeof COUNT === "undefined" ? 260 : COUNT;
run(900, () => peek(ZP.videoFrame) > 2);
run(70);
const glow = bytes(LABELS.glowColour, LINES);
// Background pixels: bit pairs 00 of the bitmap. Colours of the picture play no part.
const isBackground = (x, line) => {
    const y = line - 51;
    const cell = 0xa000 + 320 * (y >> 3) + (x & ~7) + (y & 7);
    return ((peek(cell) >> (6 - (x & 6))) & 3) === 0;
};
const places = [];
for (let line = TOP; line < TOP + LINES; line++) {
    for (let x = 0; x < 320; x += 4) if (isBackground(x, line)) places.push([x + LEFT, line]);
}
// Tongues, eyelids and the sparkle cover some places from time to time. The game may already have moved
// them when a frame ends, so their whole rectangles are left out. Every line has places elsewhere.
const faces = [0, 1, 2, 3].map((i) => [peek(LABELS.faceX + i) + 256 * (peek(LABELS.faceHigh + i) > 0),
    peek(LABELS.faceY + i)]);
const covered = (x, line) => faces.some(([sx, sy]) => x >= sx - 1 && x <= sx + 24 && line >= sy && line <= sy + 21);
let badFrames = 0;
let badPlaces = 0;
const badLines = {};
for (let i = 0; i < FRAMES; i++) {
    run(1);
    let bad = 0;
    for (const [x, line] of places) {
        if (pixel(x, line) !== glow[line - TOP] && !covered(x, line)) {
            bad++;
            badLines[line] = (badLines[line] ?? 0) + 1;
        }
    }
    badPlaces += bad;
    badFrames += bad > 0;
    if (bad && badFrames < 3) shot("flicker");
}
// The timer has to start at the same cycle on every way into the title, whatever the moment.
const starts = new Set();
let start = 0;
for (let a = LABELS.lockTimer; a < LABELS.lockTimer + 90; a++) {
    if (peek(a) === 0xa9 && peek(a + 1) === 0x11 && peek(a + 2) === 0x8d) start = a + 2;
}
at(start, (registers) => { starts.add(registers.cycle); });
const stop = () => {
    poke(0xdc01, 0x7f);
    poke(0xdc03, 0x80);
    run(4);
    poke(0xdc03, 0);
    run(4);
};
let entries = 0;
for (let i = 0; i < 7; i++) {
    joy2("fire");
    run(4);
    joy2("");
    run(400, () => peek(ZP.state) === 1);
    run(90 + 7 * i);
    if (peek(ZP.state) === 1) entries++;
    stop();
    stop();
    run(400, () => peek(ZP.state) === 0);
    run(80);
}
const steady = start > 0 && entries === 7 && starts.size === 1;
log((steady ? "ok " : "FAIL ") + `the timer starts at cycle ${[...starts]} in ${entries} entries`);
log("places per frame", places.length, "wrong lines", JSON.stringify(badLines));
log((badFrames ? "FAIL " : "ok ") + `flicker in ${badFrames} of ${FRAMES} frames, ${badPlaces} wrong places`);

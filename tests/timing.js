// Measure how long each tick of two computers takes, and that no video frame is ever lost.
// The title starts the demonstration by itself. The test only skips the pages before it and
// chooses the level: LEVEL 0 to 4. ARENA 0 to 19 puts any arena on that level.
//
//   node tools/bridge.mjs --set ARENA=0..19 tests/timing.js
const rounds = 1;
const histogram = [];
const slow = [];
let worst = 0;
let lost = 0;
let shots = 0;
for (let round = 0; round < rounds; round++) {
    run(900, () => peek(ZP.videoFrame) > 2);      // The game first looks for a saved career.
    run(30);
    poke(LABELS.demoLevel, typeof LEVEL === "undefined" ? 4 : LEVEL);
    poke(LABELS.page, 4);
    poke(LABELS.touring, 1);
    poke(LABELS.idleTime, 195);
    if (typeof ARENA !== "undefined") {
        const record = bytes(LABELS.allLayouts + 64 * ARENA, 64);
        const level = peek(LABELS.demoLevel);
        at(LABELS.buildWallMap, () => {
            poke(LABELS.layoutRows + 22 * level, record.slice(0, 22));
            poke(LABELS.wallPatterns + 32 * level, record.slice(22, 54));
            poke(LABELS.wallColour + 2 * level, record.slice(54, 56));
            poke(LABELS.layoutNames + 8 * level, record.slice(56));
            return false;
        });
    }
    run(100, () => peek(ZP.demo) === 1);
    if (!peek(ZP.demo)) throw new Error("no demonstration started");
    const height = peek(ZP.videoStandard) ? 312 : 263;
    at(MAIN, (registers) => {
        const used = (registers.line - 249 + height) % height;
        histogram[used >> 4] = (histogram[used >> 4] ?? 0) + 1;
        if (used > worst) {
            worst = used;
            slow.push(`${used} lines at level ${peek(ZP.levelIndex) + 1} pause ${peek(ZP.levelPause)} lengths ${peek(ZP.visibleLength)}/${peek(ZP.visibleLength + 1)}`);
        }
        return false;
    });
    let video = peek(ZP.videoFrame);
    const started = frame;
    run(1700, () => {
        const next = peek(ZP.videoFrame);
        // Setting up a match, drawing a banner and returning to the title may take longer: nothing moves then.
        const building = peek(ZP.openingLevel) || peek(ZP.levelPause) >= CONST.pauseFrames - 1 || frame < started + 20;
        if (next !== ((video + 1) & 255) && peek(ZP.demo) && !building) {
            lost++;
            log(`lost at level ${peek(ZP.levelIndex) + 1} pause ${peek(ZP.levelPause)} catch ${peek(LABELS.catchTime)} lead ${peek(ZP.headStart)}`);
        }
        video = next;
        if (frame % 400 === 0 && shots++ < 6) shot("round" + round);
        return peek(ZP.demo) === 0;
    });
    at(MAIN);
}
log("ticks by sixteen lines", histogram.map((count) => count ?? 0).join(" "));
slow.slice(-5).forEach((text) => log(text));
log((lost ? "FAIL " : "ok ") + `lost frames ${lost}, slowest tick ${worst} of ${peek(ZP.videoStandard) ? 312 : 263} lines`);

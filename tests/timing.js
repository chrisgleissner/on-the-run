// Measure how long each tick of two computers takes, that PAL loses at most 4 video frames in a run of 1700 and
// that NTSC keeps at least 0.81 ticks per video frame. Every lost frame is logged.
// A tick that ends a few lines late starts the next one before the beam reaches the field: that loses no frame.
// The title starts the demonstration by itself. The test only skips the pages before it and
// chooses the rival: LEVEL 0 to 4 plays rival 3 to 7. ARENA 0 to 39 puts any arena under every round.
//
//   node tools/bridge.mjs --set ARENA=0..39 tests/timing.js
const rounds = 1;
const histogram = [];
const slow = [];
let worst = 0;
let lost = 0;
let playFrames = 0;
let playTicks = 0;
let shots = 0;
for (let round = 0; round < rounds; round++) {
    run(900, () => peek(ZP.videoFrame) > 2);      // The game first looks for a saved career.
    run(30);
    poke(LABELS.demoLevel, typeof LEVEL === "undefined" ? 4 : LEVEL);
    poke(LABELS.page, 4);
    poke(LABELS.touring, 1);
    poke(LABELS.idleTime, 195);
    if (typeof ARENA !== "undefined") {
        at(LABELS.prepareLevel, () => {
            poke(LABELS.arena, ARENA);
            return false;
        });
    }
    run(100, () => peek(ZP.demo) === 1);
    if (!peek(ZP.demo)) throw new Error("no demonstration started");
    const height = peek(ZP.videoStandard) ? 312 : 263;
    at(MAIN, (registers) => {
        // The interrupt at line 241 has come, and the line of the next tick has passed: this one ran into the next frame.
        const late = peek(LABELS.framesPassed) && !(registers.line >= 241 && registers.line < 249);
        const used = (registers.line - 249 + height) % height + (late ? height : 0);
        histogram[used >> 4] = (histogram[used >> 4] ?? 0) + 1;
        if (used > worst) {
            worst = used;
            slow.push(`${used} lines in arena ${peek(LABELS.arena)} pause ${peek(ZP.levelPause)} lengths ${peek(ZP.visibleLength)}/${peek(ZP.visibleLength + 1)}`);
        }
        return false;
    });
    let video = peek(ZP.videoFrame);
    let tick = peek(ZP.frame);
    let debt = lost;
    const debts = [lost];
    const started = frame;
    run(1700, () => {
        const next = peek(ZP.videoFrame);
        // Setting up a match, drawing a banner and returning to the title may take longer: nothing moves then.
        const pause = peek(ZP.levelPause);
        const building = peek(ZP.openingLevel) || pause >= CONST.demoPauseFrames - 1 ||
            pause === 1 || pause === 2 ||  // Both bodies are drawn while the field is black.
            (!pause && peek(ZP.headStart) === CONST.openingHeadStart) ||  // The field is lit, then play begins.
            frame < started + 20;
        if (peek(ZP.demo) && !building) {
            playFrames++;
            playTicks += (peek(ZP.frame) - tick) & 255;
        }
        tick = peek(ZP.frame);
        // A late start counts its frame after the end of this one, and a later frame makes up for it. What the
        // game has not made up for within eight frames is lost.
        if (peek(ZP.demo) && !building) debt += 1 - ((next - video) & 255);
        debts.push(debt);
        if (debts.length > 8) debts.shift();
        if (peek(ZP.videoStandard) && Math.min(...debts) > lost) {
            lost = Math.min(...debts);
            log(`lost in arena ${peek(LABELS.arena)} pause ${peek(ZP.levelPause)} catch ${peek(LABELS.catchTime)} lead ${peek(ZP.headStart)}`);
        }
        video = next;
        if (frame % 400 === 0 && shots++ < 6) shot("round" + round);
        return peek(ZP.demo) === 0;
    });
    at(MAIN);
}
log("ticks by sixteen lines", histogram.map((count) => count ?? 0).join(" "));
slow.slice(-5).forEach((text) => log(text));
const rate = playTicks / playFrames;
const slowRun = peek(ZP.videoStandard) ? lost > 4 : !(rate >= 0.81);
log((slowRun ? "FAIL " : "ok ") + `lost frames ${lost} (PAL limit 4), ${rate.toFixed(3)} ticks per video frame (NTSC limit 0.81), ` +
    `slowest tick ${worst} of ${peek(ZP.videoStandard) ? 312 : 263} lines`);

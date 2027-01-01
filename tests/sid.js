// node tools/bridge.mjs [--prg build/ontherun-new-2k.prg] tests/sid.js
// Observe actual master-volume stores, including those in the old player, since
// SID write-only registers cannot be tested by reading $d418 back.
// Stop at the first pass of the game loop: the extended title appears after a disk attempt.
at(MAIN, () => true);
run(1500);
const get = (name) => peek(LABELS[name]);
const set = (name, value) => poke(LABELS[name], value);
let volumeWrites = 0;
for (let pc = LABELS.updatePad; pc < LABELS.sidInitialValues; pc++) {
    if (bytes(pc, 3).join() === "141,24,212") {
        at(pc, () => { volumeWrites++; return false; });
    }
}
const check = (condition, message) => { if (!condition) throw new Error(message); };
const step = (distance) => {
    const before = get("padPhase");
    call(LABELS.updatePad, {a: distance});
    check(volumeWrites === 0, "hum and effects must not switch master volume");
    check(Math.abs(get("padPhase") - before) <= 1, "hum must fade without a jump");
    check(peek(LABELS.sidInitialValues + 4) === 65 &&
        peek(LABELS.sidInitialValues + 11) === 65, "effects must leave both hum gates on");
};
if (LABELS.musicOn !== undefined) set("musicOn", 0);
set("padPhase", 0);
if (LABELS.effectHold !== undefined) set("effectHold", 0);
for (let tick = 0; tick < 110; tick++) step(0);
const loudest = typeof CONST.approachRange === "number" ? CONST.approachRange : 100;
check(get("padPhase") === loudest, "near hum must reach its target");
for (let tick = 0; tick < 110; tick++) step(255);
check(get("padPhase") === 0, "far hum must fade to zero width");
for (const distance of [255, 60, 0]) {
    for (let tick = 0; tick < 110; tick++) step(distance);
    if (LABELS.strike !== undefined) {
        for (const frequency of [[0xcd, 0x22], [0x1c, 0x1a], [0x6b, 0x11]]) {
            call(LABELS.strike, {a: frequency[0], y: frequency[1]});
            for (let tick = 0; tick < 60; tick++) step(distance);
            check(get("effectHold") === 0, "effect must finish");
        }
    } else {
        for (const effect of [CONST.clockEffect, CONST.goldEffect, CONST.tagEffect]) {
            call(LABELS.startEffect, {a: effect});
            for (let tick = 0; tick < 130; tick++) {
                call(LABELS.continueEffect, {});
                step(distance);
            }
            check(get("effectWait") === 0, "effect must finish");
        }
    }
}
check(volumeWrites === 0, "gold, tag and hum must never switch master volume: " + volumeWrites);
check((peek(LABELS.sidInitialValues + 24) & 15) === 15, "master volume must stay at 15");
log("ALL OK: steady master volume and hum gates through gold/tag endings; smooth near/far fades");

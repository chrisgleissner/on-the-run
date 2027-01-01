// Win a match, enter initials, save, switch the computer off and on, and expect everything back.
//
//   node tools/bridge.mjs --disk '{"files":[]}' tests/career.js
//   node tools/bridge.mjs --disk '{"files":[]}' --set EXPECT=false --set DRIVE='"off"' tests/career.js
//   node tools/bridge.mjs --set EXPECT=false --disk '"write protected"' tests/career.js
//
// Scores and the clock are written to memory to end the match at once. Menus, initials, saving and
// loading run through the joystick and the emulated drive. DELAY shifts the save against the raster.
const expected = typeof EXPECT === "undefined" ? true : EXPECT;
// DRIVE = "off" switches the drive off just before the save.
const drive = typeof DRIVE === "undefined" ? null : DRIVE;
const delay = typeof DELAY === "undefined" ? 0 : DELAY;
const check = (condition, message) => { if (!condition) throw new Error("FAIL " + message); };
const press = (keys) => { joy2(keys); run(4); joy2(""); run(4); };
const career = () => bytes(LABELS.career, CONST.careerSize - 1).join(" ");
const text = (address, length) => bytes(address, length)
    .map((code) => String.fromCharCode(code < 32 ? code + 64 : code)).join("");

// Finish the current match with these packed decimal thousands: the last turn of the tenth round, or
// the last life.
function finish(mine, theirs) {
    run(400, () => peek(ZP.state) === 1 && !peek(ZP.openingLevel) && !peek(ZP.levelPause));
    poke(ZP.scoreHundreds, [mine, theirs]);
    poke(ZP.score, [0, 0]);
    if (peek(ZP.mode)) {
        poke(ZP.roundIndex, CONST.roundsForTwo - 1);
        poke(ZP.turn, 1);
    } else {
        poke(ZP.lives, 0);
    }
    poke(LABELS.catchTime, 1);
    check(run(200, () => peek(ZP.state) === 2), "the match must end");
    run(130);
}
const entry = (table, place) => LABELS.hall + table * CONST.hallSize + place * CONST.hallEntrySize;
const points = (address) => bytes(address + CONST.hallScore, 2).join();

run(500 + delay);
check(peek(ZP.state) === 0, "the title must appear");
const fresh = career();
check(peek(LABELS.lastRival) === 0 && peek(ZP.rival) === 0, "the first rival must wait at first");
// Two people both reach their table.
poke(ZP.choice, 1);
press("fire");
check(peek(ZP.state) === 1 && peek(ZP.mode) === 1, "two people must play");
finish(0x90, 0x80);
for (let player = 0; player < 2; player++) {
    press("up");
    for (let letter = player; letter >= 0; letter--) press("up");
    press("fire");
    press("fire");
    press("fire");
}
check(!peek(LABELS.entering), "both must be asked and done");
check(points(entry(1, 0)) === "144,0" && points(entry(1, 1)) === "128,0", "both scores must be in the table of two");
const names = [text(entry(1, 0), 3), text(entry(1, 1), 3)];
check(names[0] !== names[1], "each has its own initials " + names);
press("up");
check(run(1200, () => peek(ZP.state) === 0), "the title must return after the first save");
run(50);
const first = career();
// Then one person against the second rival.
poke(ZP.choice, 0);
press("right");
check(peek(ZP.rival) === 1, "the second rival must be chosen");
press("fire");
check(peek(ZP.state) === 1 && peek(ZP.mode) === 0, "the computer must play");
finish(0x75, 0x01);
press("up");
press("fire");
press("down");
press("fire");
press("fire");
check(peek(LABELS.lastRival) === 1, "the rival must be remembered");
const place = LABELS.hall + peek(LABELS.entryOffset);
check(place === entry(0, 0) && points(place) === "117,0", "the entry must head the table of one");
const typed = text(place, 3);
check(peek(place + CONST.hallRound) === 3, "the entry must name the round reached");
shot("result");
run(delay * 3 % 7);
if (drive) disk(drive);
press("down");
const start = frame;
check(run(1200, () => peek(ZP.state) === 0), "the title must return after saving");
log("back at the title after", frame - start, "frames");
run(100);
const saved = career();
check(peek(LABELS.unsaved) === 0 === expected, "only a finished save clears the mark");
if (drive) disk("on");
reset();
run(700);
shot("restarted");
if (expected) check(career() === saved, "the career must survive the power switch");
else if (drive) check(career() === first, "the last entry cannot have been saved");
else check(career() === fresh, "a failed save must leave the defaults");
log("ALL OK");

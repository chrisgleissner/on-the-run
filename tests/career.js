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

// Finish the current match with these packed decimal scores.
function finish(mine, theirs) {
    run(200, () => peek(ZP.state) === 1 && !peek(ZP.openingLevel));
    poke(ZP.scoreHundreds, [mine >> 8, theirs >> 8]);
    poke(ZP.score, [mine & 255, theirs & 255]);
    poke(ZP.levelIndex, 4);
    poke(ZP.nextLevel, 4);
    poke(ZP.levelElapsed, 53);
    check(run(200, () => peek(ZP.state) === 2), "the match must end");
    run(130);
}

run(500 + delay);
check(peek(ZP.state) === 0, "the title must appear");
const fresh = career();
check(peek(LABELS.unlocked) === 0, "only the first rival may be open");
press("right");
press("fire");
check(peek(ZP.state) === 0, "a locked rival must not play");
press("left");
press("fire");
check(peek(ZP.state) === 1, "the first rival must play");
finish(0x300, 0x100);
// 600 + 2 * 200 = 1000, a point or two more while the match ends, and three times the points earn three stars.
const rating = bytes(LABELS.rating, 2).map((byte) => byte.toString(16).padStart(2, "0")).join("");
check(Math.abs(Number(rating) - 1000) <= 6, "wrong rating " + rating);
check(peek(LABELS.careerStars) === 3, "three stars expected");
check(peek(LABELS.unlocked) === 1 && peek(ZP.rival) === 1, "the next rival must open");
press("up");
press("fire");
press("down");
press("fire");
press("fire");
const place = LABELS.hall + peek(LABELS.entryOffset);
check(text(place, 3) === "ZNU", "wrong initials " + text(place, 3));
check(peek(place + CONST.hallRival) === 0, "the entry must name the rival of this match");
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
else check(career() === fresh, "a failed save must leave the defaults");
log("ALL OK");

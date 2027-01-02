// A save that stopped before its last step leaves only "OTR NEW" on the disk. The next start must
// rename it and load it. The file holds a career with the fourth rival chosen and a new best score.
// With OLD=true the disk holds the file of an earlier version, which must be ignored without harm: the
// game starts with its defaults, and the next save replaces it.
//
//   node tools/bridge.mjs --both --disk '{"files":[{"name":"OTR NEW","type":"seq","hex":"4f545203030e0517070011010305050008130904035007160903025006030901017005100c01010004120f0d00600312010d003002010305050010130904040010160903030010030901025010100c01020010120f0d01501012010d010010021513005010a4"}]}' tests/recover.js
//   node tools/bridge.mjs --both --set OLD=true --disk '{"files":[{"name":"OTR SCORES","type":"seq","hex":"4f545202030e0517070011010305050008130904035007160903025006030901017005100c01010004120f0d00600312010d003002010305050010130904040010160903030010030901025010100c01020010120f0d01501012010d01001002151300501093"}]}' tests/recover.js
const old = typeof OLD === "undefined" ? false : OLD;
const check = (condition, message) => { if (!condition) throw new Error("FAIL " + message); };
const press = (keys) => { joy2(keys); run(4); joy2(""); run(4); };
const career = () => bytes(LABELS.career, CONST.careerSize - 1).join();
const best = () => String.fromCharCode(...bytes(LABELS.hall, 3).map((code) => code + 64)) + "/" +
    bytes(LABELS.hall + CONST.hallScore, 3).join();
// An interrupt before the title's code is unpacked would run whatever lies there, so none may be allowed
// from the first look at the file on.
let open = 0;
at(LABELS.checksum, () => { open += !(cpu().flags & 4); });
at(LABELS.showTitle, () => { open += !(cpu().flags & 4); });
run(700);
at(LABELS.checksum, null);
at(LABELS.showTitle, null);
check(!open, "no interrupt may run before the title is ready: " + open);
check(peek(ZP.state) === 0, "the title must appear");
if (old) {
    check(career() === bytes(LABELS.careerDefaults, CONST.careerSize - 1).join(), "the old file must leave the defaults");
    check(peek(ZP.rival) === 0 && peek(LABELS.loadDevice) >= 8, "saving must stay possible");
    // Play, lose, enter initials and leave: the new file takes the place of the old one.
    if (peek(LABELS.page)) press("fire");  // The idle title has turned to another page.
    press("fire");
    run(400, () => peek(ZP.state) === 1 && !peek(ZP.levelPause) && !peek(ZP.openingLevel));
    poke(ZP.scoreHundreds, 0x09);
    poke(ZP.lives, 0);
    poke(LABELS.catchTime, 1);
    check(run(200, () => peek(ZP.state) === 2), "the match must end");
    run(130);
    press("fire");
    press("fire");
    press("fire");
    check(!peek(LABELS.entering), "the initials must be taken");
    press("up");
    check(run(1500, () => peek(ZP.state) === 0), "the title must return after saving");
    run(100);
    check(peek(LABELS.unsaved) === 0, "the new career must be saved over the old file");
    const saved = career();
    reset();
    run(700);
    check(career() === saved, "the new career must survive the power switch");
    log("ALL OK: the file of the version before is ignored and replaced");
} else {
    check(peek(LABELS.lastRival) === 3 && peek(ZP.rival) === 3 && best() === "NEW/7,0,17",
        "the unfinished save was not recovered: " + peek(LABELS.lastRival) + " " + best());
    log("ALL OK: the career of the unfinished save is back");
}

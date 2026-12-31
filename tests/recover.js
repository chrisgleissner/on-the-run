// A save that stopped before its last step leaves only "OTR NEW" on the disk. The next start must
// rename it and load it. The file holds a career with the fourth rival open and 3, 2 and 1 stars.
//
//   node tools/bridge.mjs --both --disk '{"files":[{"name":"OTR NEW","type":"seq","hex":"4f54520103030201000000000001030516000602000250130904145004025502251609031300030270021003090111500202850195100c0110000103000180120f0d0850010255022512010d0700000270021002151305500002200260e0"}]}' tests/recover.js
const check = (condition, message) => { if (!condition) throw new Error("FAIL " + message); };
run(700);
check(peek(ZP.state) === 0, "the title must appear");
const lastRival = peek(LABELS.lastRival);
const stars = [0, 1, 2, 3].map((rival) => peek(LABELS.careerStars + rival)).join();
check(lastRival === 3 && stars === "3,2,1,0", "the unfinished save was not recovered: " + lastRival + " / " + stars);
log("ALL OK: the career of the unfinished save is back");

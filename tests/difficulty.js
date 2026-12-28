// Focused steering regression: every difficulty must pursue and sprint sooner.
// prepare.py supplies the extended labels; use C64 Bridge run_js.
const get = (name, player = 0) => peek(LABELS[name] + player);
const set = (name, value, player = 0) => poke(LABELS[name] + player, value);
run(150);
at(MAIN, () => true);
run(1);
at(MAIN, null);
joy2("fire");
run(5);
joy2("");
run(110);
at(MAIN, () => true);
run(1);
for (const mode of [0, 1, 2]) {
    set("mode", mode);
    set("chaser", 1);
    set("headStart", 0);
    set("playerX", 40);
    set("playerX", 72, 1);
    set("playerY", 18);
    set("playerY", 18, 1);
    set("sprintEnergy", 48, 1);
    set("activePlayer", 1);
    set("plannedChaser", 1, 1);
    let idle = 0;
    for (let tick = 0; tick < 64; tick++) {
        set("frame", tick);
        // Easy can choose all four strategies; a head pursuit isolates cadence.
        set("computerStyle", 0, 1);
        set("styleTime", 100, 1);
        const result = call(LABELS.chooseComputerStick, {x: 1});
        const stick = result.a;
        if (!stick) { idle++; continue; }
        if (!(stick & 4) || !(stick & 16)) {
            throw new Error("mode " + mode + " must sprint towards a clear head at range 32: " + stick);
        }
    }
    if (idle !== (mode === 0 ? 8 : 0)) throw new Error("unexpected deliberate pauses in mode " + mode + ": " + idle);
    if (mode) {
        for (let seed = 1; seed <= 16; seed++) {
            set("randomSeed", seed);
            set("styleTime", 0, 1);
            call(LABELS.chooseComputerStick, {x: 1});
            if (get("computerStyle", 1) > 1) throw new Error("medium/hard must choose pursuit rather than detours");
        }
    }
    log("mode " + mode + ": active pursuit and early sprint, " + idle + " pauses in 64 decisions");
}
log("ALL OK");

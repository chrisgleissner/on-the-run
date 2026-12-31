// The computer players follow the tables of rivals.asm: reaction delay, deliberate pauses, sprint and
// escape distances and the mix of plans. The expected values are read from those tables, so tuning
// needs no change here. The planner is called directly on prepared positions.
//
//   node tools/bridge.mjs tests/difficulty.js
const get = (name, player = 0) => peek(ZP[name] + player);
const set = (name, value, player = 0) => poke(ZP[name] + player, value);
const table = (name, rival) => peek(LABELS[name] + rival);
let bad = 0;
const failures = [];
const ok = (name, condition, detail = "") => {
    if (!condition) {
        bad++;
        failures.push(name + " [" + detail + "]");
    }
    log((condition ? "ok   " : "FAIL ") + name + (detail === "" ? "" : " [" + detail + "]"));
};
const rivals = CONST.rivalCount;
// The generator of random.asm.
const nextRandom = (seed) => (seed & 0x80 ? ((seed << 1) ^ 0x1d) & 255 : (seed << 1) & 255);

at(MAIN, () => true);
run(1500);
joy2("fire");
run(10);
joy2("");
run(150);
if (peek(ZP.state) !== 1) throw new Error("no match started");
run(1);

// Player 2 is the computer at height 14, where every layout is open, facing a person who stands still.
const scene = (rival, chaser, distance) => {
    set("rival", rival);
    set("mode", 0);
    set("chaser", chaser);
    set("headStart", 0);
    set("levelPause", 0);
    set("playerX", 40);
    set("playerX", 40 + distance, 1);
    set("playerY", 14);
    set("playerY", 14, 1);
    set("computerControlled", 0);
    set("computerControlled", 1, 1);
    set("sprintEnergy", 48, 1);
    set("motionIdle", 255);
    set("activePlayer", 1);
    set("plannedChaser", chaser, 1);
    set("computerStyle", 0, 1);
    set("styleTime", 100, 1);
    set("reactionFrames", 100, 1);
    set("waypointNode", 255, 1);
    set("goldPositionX", 0);
    set("goldPositionX", 0, 1);
    set("goldPositionX", 0, 2);
    set("starTime", 0);
};
const think = () => call(LABELS.chooseComputerStick, { x: 1 }).a;
const phase = peek(LABELS.computerPhase + 1);
const resting = (rival, tick) =>
    ((tick + phase) & 255 & table("hesitateMask", rival)) < table("hesitateGap", rival);
// A tick on which every rival acts.
const activeTick = (rival) => [...Array(64).keys()].find((tick) => !resting(rival, tick));

for (let rival = 0; rival < rivals; rival++) {
    const name = "rival " + rival + ": ";

    // Reaction delay, for the chaser and the runner.
    for (const [role, chaser, list] of [["chaser", 1, "reaction"], ["runner", 0, "fleeDelay"]]) {
        scene(rival, chaser, 30);
        set("reactionFrames", 0, 1);
        set("queueReadIndex", 0, 1);
        set("queueWriteIndex", 0, 1);
        think();
        ok(name + "as " + role + " waits " + table(list, rival) + " ticks before a new goal",
            get("reactionFrames", 1) === table(list, rival), get("reactionFrames", 1));
    }

    // Deliberate pauses: the stick is idle exactly on the resting ticks.
    const wrong = [];
    for (let tick = 0; tick < 64; tick++) {
        scene(rival, 1, 30);
        set("frame", tick);
        if ((think() === 0) !== resting(rival, tick)) wrong.push(tick);
    }
    ok(name + "rests on its own ticks", !wrong.length, "differs on " + wrong.slice(0, 8).join());

    // Sprint only when the heads are closer than the table says.
    const near = table("sprintNear", rival);
    for (const [distance, fire] of [[near - 1, true], [near, false]]) {
        scene(rival, 1, distance);
        set("frame", activeTick(rival));
        const stick = think();
        ok(name + (fire ? "sprints" : "walks") + " at distance " + distance,
            Boolean(stick & 4) && Boolean(stick & 16) === fire, stick);
    }

    // A runner steps away tile by tile when the chaser is closer than the table says.
    const close = table("escapeNear", rival);
    for (const [distance, escapes] of [[close - 1, true], [close, false]]) {
        scene(rival, 0, distance);
        set("frame", activeTick(rival));
        set("publishedGoal", 0, 1);
        let calls = 0;
        at(LABELS.escapeStep, () => {
            calls++;
            return false;
        });
        think();
        at(LABELS.escapeStep);
        ok(name + (escapes ? "escapes" : "follows its route") + " at distance " + distance,
            (calls > 0) === escapes, calls);
    }

    // Every new plan is one of the four pairs of bits in the table, chosen by the generator.
    for (const [role, chaser, list] of [["chaser", 1, "chasePlans"], ["runner", 0, "runPlans"]]) {
        const plans = table(list, rival);
        const different = [];
        for (let seed = 1; seed < 256; seed += 7) {
            scene(rival, chaser, 30);
            set("styleTime", 0, 1);
            set("randomSeed", seed);
            think();
            const expected = (plans >> (2 * (nextRandom(nextRandom(seed)) & 3))) & 3;
            if (get("computerStyle", 1) !== expected) different.push(seed + ":" + get("computerStyle", 1));
        }
        ok(name + "as " + role + " mixes its plans as " + list + " says", !different.length,
            different.slice(0, 8).join());
    }
}
failures.slice(0, 30).forEach((failure) => log("FAIL " + failure));
log(bad ? "FAILED " + bad : "ALL OK");

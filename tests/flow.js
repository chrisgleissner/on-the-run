// Runs in C64 Bridge through tools/bridge.mjs: pause, quit and the demonstration match.
// Joystick and keys drive the game. Pokes only shorten the clock and place the heads.
let bad = 0;
const failures = [];
const videoRun = run;
// Count and log one assertion.
function ok(name, condition, detail = "") {
    if (!condition) {
        bad++;
        failures.push(name + " [" + detail + "]");
    }
    log((condition ? "ok   " : "FAIL ") + name + (detail === "" ? "" : " [" + detail + "]"));
}

// Front-end dependent helpers. Re-point these when screens, modes or the title change.
const get = (name, player = 0) => peek(ZP[name] + player);
const set = (name, value, player = 0) => poke(ZP[name] + player, value);
const screenRow = (y) =>
    bytes(0x400 + 40 * y, 40)
        .map((v) => String.fromCharCode(v < 32 ? v + 64 : v))
        .join("");
const hudNotice = () => screenRow(24).slice(17, 22);
// The level marks of the centre: passed levels, the running one and those to come.
const levelMarks = () => bytes(0x400 + 24 * 40 + 17, 5).join();
const marksOf = (level) => [0, 1, 2, 3, 4].map((mark) =>
    mark < level ? CONST.dotGlyph : mark === level ? CONST.starFullGlyph : 46).join();
// The menu entry and the opponent it stands for.
const choice = () => [get("choice"), get("mode"), get("rival")].join();
// Start a match from the title with the current choice.
const startByFire = () => {
    joy2("fire");
    step(1);
    joy2("");
};
const chooseTwoPlayers = () => {
    set("choice", 1);
    step(2);
};
// Move the menu to another entry than the default.
const chooseAnother = () => {
    joy2("down");
    step(2);
    joy2("");
    step(2);
};

// Goes on by game ticks and stops at the start of the game loop.
function step(count, afterEach) {
    for (let done = 0; done < count; done++) {
        const before = peek(ZP.frame);
        for (let tries = 0; peek(ZP.frame) === before || cpu().pc !== MAIN; tries++) {
            if (tries === 300) {  // Changes of screen take many frames.
                throw new Error("the game loop stopped at " + JSON.stringify(cpu()));
            }
            videoRun(5);
        }
        if (afterEach && afterEach(done)) {
            return done + 1;
        }
    }
    return 0;
}

// The keys share port B with joystick 1: pull the row line of one key low, as a pressed key does.
// The emulated joystick 1 drives all eight lines, so it must stay idle around key checks.
const RUN_STOP = 0x80;
const KEY_Q = 0x40;
const hold = (key) => {
    poke(0xdc01, 0xff ^ key);
    poke(0xdc03, key);
};
const lift = () => poke(0xdc03, 0);
const tap = (key) => {
    hold(key);
    step(2);
    lift();
    step(2);
};
const release = () => {
    joy1("");
    joy2("");
};

// Everything that must stand still while the match is halted.
const snapshot = () => {
    const zero = ["chaser", "playerX", "playerY", "trailHead", "trailTail", "visibleLength", "serpentLength",
        "sprintEnergy", "movementFraction", "headStart", "framesToSecond", "levelElapsed", "survivalFrames",
        "score", "scoreHundreds", "levelPause", "levelIndex", "clearIndex", "paintLine", "starTime",
        "starSearch", "goldPositionX", "goldPositionY", "tagNotice", "cutCount", "breathDebt"];
    const values = {};
    for (const name of zero) {
        values[name] = bytes(ZP[name], 3).slice(0, name.startsWith("goldPosition") ? 3 :
            ["playerX", "playerY", "trailHead", "trailTail", "visibleLength", "serpentLength", "sprintEnergy",
                "movementFraction", "survivalFrames", "score", "scoreHundreds", "breathDebt"].includes(name) ? 2 : 1).join();
    }
    for (const name of ["ghostRest", "ghostX", "ghostY", "ghostFraction", "ghostFreeze"]) {
        values[name] = peek(LABELS[name]);
    }
    values.field = bytes(0xa000, 8000).join();
    return values;
};
const differences = (before, after) => Object.keys(before).filter((name) => before[name] !== after[name]);

at(MAIN, () => true);
videoRun(1500);  // The title appears after an attempt to read the disk.
// PART "halt" or "demo" keeps a run on both standards within one request.
const part = typeof PART === "undefined" ? "all" : PART;
if (part === "all" || part === "halt") {
    checkPause();
    checkBannerPause();
    checkQuit();
    checkCatch();
}
if (part === "all" || part === "demo") checkDemo();
failures.slice(0, 40).forEach((failure) => log("FAIL " + failure));
log(bad ? "FAILED " + bad : "ALL OK");

function checkPause() {
    startByFire();
    // The opening build can be halted as well.
    step(5);
    tap(RUN_STOP);
    ok("RUN/STOP halts the opening build", get("paused") === 1 && get("openingLevel") === 1);
    let before = snapshot();
    step(60);
    ok("a halted opening build does not advance", !differences(before, snapshot()).length,
        differences(before, snapshot()).join());
    tap(RUN_STOP);
    step(60);
    ok("the opening build resumes", get("paused") === 0 && get("levelPause") === 0 && get("openingLevel") === 0);

    // Heads close enough to hum, a star alive, the ghost layout and the stick held.
    set("headStart", 0);
    set("levelIndex", 2);
    set("nextLevel", 2);
    set("playerX", 40);
    set("playerY", 14);
    set("playerX", 125, 1);
    set("playerY", 14, 1);
    set("starTime", 100);
    set("goldPositionX", 120, 2);
    set("goldPositionY", 80, 2);
    step(40);
    ok("the hum sounds before the pause", peek(LABELS.padLevel) > 0, peek(LABELS.padLevel));
    joy2("left fire");
    hold(RUN_STOP);
    step(1);
    ok("RUN/STOP pauses the match", get("paused") === 1);
    before = snapshot();
    step(100);
    ok("a held RUN/STOP does not toggle again", get("paused") === 1);
    lift();
    step(100);
    ok("nothing moves and the clock is halted while paused", !differences(before, snapshot()).length,
        differences(before, snapshot()).join());
    ok("the game loop keeps running while paused", get("state") === 1);
    ok("the hum target is silent while paused", peek(LABELS.padLevel) === 0, peek(LABELS.padLevel));
    ok("the HUD says PAUSE", hudNotice() === "PAUSE", hudNotice());
    release();
    const x = get("playerX");
    tap(RUN_STOP);
    ok("a second press resumes", get("paused") === 0);
    ok("the hum returns", peek(LABELS.padLevel) > 0);
    ok("the HUD shows the level again", levelMarks() === marksOf(2), levelMarks());
    joy2("left");
    step(20);
    release();
    ok("the match moves again", get("playerX") < x && differences(before, snapshot()).includes("starTime"),
        [x, get("playerX"), get("chaser")]);
}

function checkBannerPause() {
    set("levelElapsed", CONST.levelSeconds - 1);
    set("framesToSecond", 1);
    step(1);
    ok("the level ends behind a banner", get("levelPause") === CONST.bonusPauseFrames, get("levelPause"));
    step(10);
    tap(RUN_STOP);
    const before = snapshot();
    const pause = get("levelPause");
    step(150);
    ok("a halted banner does not count down", get("paused") === 1 && get("levelPause") === pause &&
        pause > 0 && !differences(before, snapshot()).length, differences(before, snapshot()).join());
    tap(RUN_STOP);
    ok("the banner resumes", get("paused") === 0 && get("levelPause") < pause);
    step(CONST.bonusPauseFrames);
    ok("play follows the banner", get("levelPause") === 0 && get("levelIndex") === 3, get("levelIndex"));
}

function checkQuit() {
    hold(KEY_Q);
    step(4);
    ok("Q does nothing while the match runs", get("state") === 1 && get("paused") === 0);
    // Q held from before the pause is not a new press.
    tap_stop_while_holding_q();
    ok("a Q held into the pause does not quit", get("state") === 1 && get("paused") === 1);
    lift();
    step(2);
    hold(KEY_Q);
    step(2);
    lift();
    step(2);
    ok("Q quits a paused match to the title", get("state") === 0 && get("paused") === 0 &&
        peek(0xd017) === 0 && peek(0xd01d) === 0, [get("state"), get("paused"), peek(0xd017)]);
    startByFire();
    step(60);
    const x = get("playerX");
    joy2("right");
    step(10);
    release();
    ok("the next match starts unpaused", get("state") === 1 && get("paused") === 0 && get("playerX") > x);
    tap(RUN_STOP);
    tap(KEY_Q);
    ok("a second match can be quit too", get("state") === 0);
}

// Put the heads side by side, player 2 about to catch.
function touchHeads() {
    set("levelElapsed", 1);
    set("headStart", 0);
    set("tagArmed", 1);
    set("chaser", 1);
    set("playerX", 60);
    set("playerY", 14);
    set("playerX", 65, 1);
    set("playerY", 14, 1);
    step(1);
    step(10);
}

// Pause and quit while a catch is celebrated.
function checkCatch() {
    chooseTwoPlayers();
    startByFire();
    step(60);
    touchHeads();
    const left = peek(LABELS.catchTime);
    ok("a catch is being celebrated", left > 0 && left < CONST.catchTicks, left);
    tap(RUN_STOP);
    const paused = peek(LABELS.catchTime);
    step(100);
    ok("pause holds the celebration", get("paused") === 1 && peek(LABELS.catchTime) === paused && paused > 0,
        [paused, peek(LABELS.catchTime)]);
    ok("the letters stay up while paused", peek(0xd017) === 0xf0 && (peek(0xd015) & 0xf0) === 0xf0,
        [peek(0xd015), peek(0xd017)]);
    tap(RUN_STOP);
    ok("it resumes", get("paused") === 0 && peek(LABELS.catchTime) < paused);
    step(CONST.catchTicks);
    ok("and ends", peek(LABELS.catchTime) === 0 && peek(0xd017) === 0);
    touchHeads();
    set("chaser", 1);
    tap(RUN_STOP);
    tap(KEY_Q);
    ok("Q quits during a celebration", get("state") === 0, get("state"));
    step(3);
    ok("the title has single-size sprites and a dark border", peek(0xd017) === 0 && peek(0xd01d) === 0 &&
        (peek(0xd020) & 15) === 0, [peek(0xd017), peek(0xd01d), peek(0xd020) & 15]);
    startByFire();
    step(60);
    ok("the next match has no celebration left over", peek(LABELS.catchTime) === 0 && peek(0xd017) === 0 &&
        get("state") === 1, peek(LABELS.catchTime));
    tap(RUN_STOP);
    tap(KEY_Q);
    set("choice", 0);
}

// Press RUN/STOP while Q stays down.
function tap_stop_while_holding_q() {
    poke(0xdc01, 0xff ^ (KEY_Q | RUN_STOP));
    poke(0xdc03, KEY_Q | RUN_STOP);
    step(2);
    hold(KEY_Q);
    step(2);
}

// Wait on the title until the demonstration starts. Returns the ticks waited, 0 if none came.
function awaitDemo() {
    return step(3000, () => get("state") === 1 && get("demo") === 1);
}

function checkDemo() {
    const original = choice();
    chooseAnother();
    const chosen = choice();
    ok("a menu entry other than the default is chosen", chosen !== original, chosen);
    const layouts = [];
    const exits = [["fire", joy2], ["left", joy1], ["up", joy2]];
    for (const [keys, joystick] of exits) {
        ok("the idle title starts a demonstration", awaitDemo() > 0);
        layouts.push(get("levelIndex"));
        ok("both sides of the demonstration are computers",
            get("computerControlled") === 1 && get("computerControlled", 1) === 1);
        step(80);
        const before = [get("playerX"), get("playerY"), get("playerX", 1), get("playerY", 1)].join();
        ok("the HUD says DEMO", hudNotice() === "DEMO ", hudNotice());
        step(120);
        ok("the demonstration plays itself",
            [get("playerX"), get("playerY"), get("playerX", 1), get("playerY", 1)].join() !== before);
        tap(RUN_STOP);
        ok("RUN/STOP does not pause a demonstration", get("paused") === 0 && get("state") === 1);
        joystick(keys);
        step(1);
        ok("new input ends the demonstration: " + keys, get("state") === 0 && get("demo") === 0 &&
            choice() === chosen, [get("state"), choice()]);
        step(30);
        ok("the input that ended it does nothing more: " + keys, get("state") === 0 && choice() === chosen,
            [get("state"), choice()]);
        release();
        step(2);
    }
    ok("every demonstration shows another layout", new Set(layouts).size === layouts.length, layouts.join());

    ok("the demonstration starts again", awaitDemo() > 0);
    const ticks = step(CONST.demoTicks + 100, () => get("state") !== 1);
    ok("an untouched demonstration ends on time", ticks === CONST.demoTicks + 1, ticks);
    ok("the title and the chosen entry return", get("state") === 0 && get("demo") === 0 && choice() === chosen,
        [get("state"), choice()]);

    startByFire();
    step(60);
    ok("a match after the demonstration has its human player", get("state") === 1 && get("demo") === 0 &&
        get("computerControlled") === 0);

    at(MAIN, null);
    videoRun(1);
    const frame = get("frame");
    const videoFrame = get("videoFrame");
    videoRun(300);
    const game = (get("frame") - frame + 256) & 255;
    const video = (get("videoFrame") - videoFrame + 256) & 255;
    ok("300 video frames advance the right number of ticks",
        video === 44 && game === (get("videoStandard") ? 44 : 250), [game, video].join("/"));
}

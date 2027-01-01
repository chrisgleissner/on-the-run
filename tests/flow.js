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
// The centre of the lower row against the computer: a heart for every life.
const hearts = () => bytes(0x400 + 24 * 40 + 17, 5).join();
const heartsOf = (lives) => [32, ...[0, 1, 2].map((x) => (x < lives ? CONST.heartGlyph : CONST.dotGlyph)), 32].join();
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
// A halted match goes on with fire and ends with another RUN/STOP.
const resume = () => {
    step(2);  // A stick released just now has to be seen first.
    joy2("fire");
    step(1);
    joy2("");
    step(2);
};
const quit = () => {
    tap(RUN_STOP);
    tap(RUN_STOP);
};
const release = () => {
    joy1("");
    joy2("");
};

// Everything that must stand still while the match is halted.
const snapshot = () => {
    const zero = ["chaser", "playerX", "playerY", "trailHead", "trailTail", "visibleLength", "serpentLength",
        "sprintEnergy", "movementFraction", "headStart", "framesToSecond", "levelElapsed", "turn", "lives",
        "score", "scoreHundreds", "levelPause", "roundIndex", "clearIndex", "paintLine", "starTime",
        "starSearch", "goldPositionX", "goldPositionY", "cutCount", "breathDebt"];
    const values = {};
    for (const name of zero) {
        values[name] = bytes(ZP[name], 3).slice(0, name.startsWith("goldPosition") ? 3 :
            ["playerX", "playerY", "trailHead", "trailTail", "visibleLength", "serpentLength", "sprintEnergy",
                "movementFraction", "score", "scoreHundreds", "breathDebt"].includes(name) ? 2 : 1).join();
    }
    for (const name of ["ghostRest", "ghostX", "ghostY", "ghostFraction", "ghostFreeze", "revealColumn", "catchTime"]) {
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
    checkRoundPause();
    checkSkip();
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
    resume();
    step(CONST.pauseFrames + 25);
    ok("the opening build resumes", get("paused") === 0 && get("levelPause") === 0 && get("openingLevel") === 0);

    const musicOn = peek(LABELS.musicOn);
    poke(LABELS.musicOn, 0);
    // Heads close enough to hum, a star alive, a haunted round and the stick held.
    step(30);
    set("headStart", 0);
    set("danger", 2);
    set("playerX", 40);
    set("playerY", 14);
    set("playerX", 85, 1);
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
    ok("the lowest row says how to go on and how to quit",
        screenRow(24).trim() === "PAUSED  FIRE: PLAY ON  RUN/STOP: QUIT", screenRow(24));
    release();
    const x = get("playerX");
    resume();
    ok("fire resumes", get("paused") === 0);
    ok("the hum returns", peek(LABELS.padLevel) > 0);
    ok("the HUD shows the lives again", hearts() === heartsOf(3), hearts());
    joy2("left");
    step(20);
    release();
    ok("the match moves again", get("playerX") < x && differences(before, snapshot()).includes("starTime"),
        [x, get("playerX"), get("chaser")]);
    poke(LABELS.musicOn, musicOn);
}

function checkRoundPause() {
    set("turn", 1);
    poke(LABELS.catchTime, 1);
    step(1);
    ok("the next round opens behind a banner", get("levelPause") === CONST.pauseFrames, get("levelPause"));
    step(10);
    tap(RUN_STOP);
    const before = snapshot();
    const pause = get("levelPause");
    step(150);
    ok("a halted banner does not count down", get("paused") === 1 && get("levelPause") === pause &&
        pause > 0 && !differences(before, snapshot()).length, differences(before, snapshot()).join());
    resume();
    ok("the banner resumes", get("paused") === 0 && get("levelPause") < pause);
    step(pause + 10, () => get("levelPause") === 0);
    step(5);
    tap(RUN_STOP);
    const column = peek(LABELS.revealColumn);
    step(50);
    ok("the reveal of the arena can be halted too", get("paused") === 1 && column > 0 && column < 20 &&
        peek(LABELS.revealColumn) === column, [column, peek(LABELS.revealColumn)]);
    resume();
    step(30);
    ok("play follows the banner", get("levelPause") === 0 && peek(LABELS.revealColumn) === 20 &&
        get("roundIndex") === 1, [get("levelPause"), peek(LABELS.revealColumn), get("roundIndex")]);
}

// The screen before a round stays for five seconds, and a new press of fire ends it early.
function checkSkip() {
    const open = (held) => {
        joy2(held ? "fire" : "");
        step(2);
        set("turn", 1);
        poke(LABELS.catchTime, 1);
        step(2);
    };
    open(false);
    ok("the screen before a round is set to five seconds", CONST.pauseFrames === 250 &&
        get("levelPause") > 245, get("levelPause"));
    ok("it stays without a key", step(260, () => get("levelPause") === 0) > 240);
    step(30);
    open(true);
    ok("fire that is still held from the turn before does not skip it", step(80, () => get("levelPause") < 150) === 0,
        get("levelPause"));
    joy2("");
    step(2);
    joy2("fire");
    const ticks = step(100, () => get("levelPause") === 0);
    joy2("");
    ok("a new press skips it", ticks > 0 && ticks < 40, ticks);
    step(30);
    // The raster interrupt that shows the field also plays the song.
    let notes = 0;
    let last = "";
    const song = () => bytes(LABELS.frequencyLow, 3).join();
    step(40, () => {
        notes += song() !== last;
        last = song();
    });
    ok("the music plays on after the change of round", notes > 5, notes);
}

function checkQuit() {
    tap(RUN_STOP);
    ok("the first RUN/STOP only halts", get("state") === 1 && get("paused") === 1);
    tap(RUN_STOP);
    ok("the second one quits to the title", get("state") === 0 && get("paused") === 0 &&
        peek(0xd017) === 0 && peek(0xd01d) === 0, [get("state"), get("paused"), peek(0xd017)]);
    startByFire();
    step(CONST.pauseFrames + 75);  // The chaser has to wait at first.
    const x = get("playerX");
    joy2("right");
    step(10);
    release();
    ok("the next match starts unpaused", get("state") === 1 && get("paused") === 0 && get("playerX") > x);
    quit();
    ok("a second match can be quit too", get("state") === 0);
}

// Put the heads side by side, player 2 about to catch.
function touchHeads() {
    set("levelElapsed", 1);
    set("turn", 0);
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
    step(CONST.pauseFrames + 25);
    touchHeads();
    const left = peek(LABELS.catchTime);
    ok("a catch is being celebrated", left > 0 && left < CONST.celebrationTicks, left);
    tap(RUN_STOP);
    const paused = peek(LABELS.catchTime);
    step(100);
    ok("pause holds the celebration", get("paused") === 1 && peek(LABELS.catchTime) === paused && paused > 0,
        [paused, peek(LABELS.catchTime)]);
    ok("the letters stay up while paused", peek(0xd017) === 0xf0 && (peek(0xd015) & 0xf0) === 0xf0,
        [peek(0xd015), peek(0xd017)]);
    resume();
    ok("it resumes", get("paused") === 0 && peek(LABELS.catchTime) < paused);
    step(CONST.celebrationTicks);
    ok("and ends", peek(LABELS.catchTime) === 0 && peek(0xd017) === 0);
    touchHeads();
    set("chaser", 1);
    quit();
    ok("RUN/STOP quits during a celebration", get("state") === 0, get("state"));
    step(3);
    ok("the title has single-size sprites and a dark border", peek(0xd017) === 0 && peek(0xd01d) === 0 &&
        (peek(0xd020) & 15) === 0, [peek(0xd017), peek(0xd01d), peek(0xd020) & 15]);
    startByFire();
    step(60);
    ok("the next match has no celebration left over", peek(LABELS.catchTime) === 0 && peek(0xd017) === 0 &&
        get("state") === 1, peek(LABELS.catchTime));
    quit();
    set("choice", 0);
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
        layouts.push(peek(LABELS.arena));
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
    ok("every demonstration shows another arena", new Set(layouts).size === layouts.length, layouts.join());

    ok("the demonstration starts again", awaitDemo() > 0);
    const ticks = step(CONST.demoTicks + 100, () => get("state") !== 1);
    ok("an untouched demonstration ends on time", ticks === CONST.demoTicks + 1, ticks);
    ok("the title and the chosen entry return", get("state") === 0 && get("demo") === 0 && choice() === chosen,
        [get("state"), choice()]);

    startByFire();
    step(60);
    ok("a match after the demonstration has its human player", get("state") === 1 && get("demo") === 0 &&
        get("computerControlled") === 0);

    // The tick that draws both bodies behind the black field takes four frames, so count from the first move.
    step(400, () => get("levelPause") === 0 && peek(LABELS.revealColumn) === 20);
    step(2);
    at(MAIN, null);
    videoRun(1);
    const frame = get("frame");
    const videoFrame = get("videoFrame");
    videoRun(300);
    const game = (get("frame") - frame + 256) & 255;
    const video = (get("videoFrame") - videoFrame + 256) & 255;
    // PAL: 300 ticks in 300 frames, or one fewer after a tick that took two. NTSC: five in six on average, at least 0.81 per frame.
    ok("300 video frames advance the right number of ticks",
        get("videoStandard") ? video >= 43 && video <= 44 && game === video : game >= 243 && game <= 251, [game, video].join("/"));
}

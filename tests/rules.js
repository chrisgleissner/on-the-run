// Runs in C64 Bridge with the labels loaded by prepare.py.
const extended = "levelIndex" in ZP;
let bad = 0;
const videoRun = run;
// Count and log one rule assertion.
function ok(name, condition, detail = "") {
    if (!condition) {
        bad++;
    }
    log((condition ? "ok   " : "FAIL ") + name + (detail === "" ? "" : " [" + detail + "]"));
}

if (extended) {
    extendedRules();
} else {
    rules2k();
}
log(bad ? "FAILED " + bad : "ALL OK");

function rules2k() {
    const get = (name, player = 0) => peek(ZP[name] + player);
    const set = (name, value, player = 0) => poke(ZP[name] + player, value);
    const run = runGameFrames;
    const row = (y) =>
        bytes(0x400 + 40 * y, 40)
            .map((value) => String.fromCharCode(value < 32 ? value + 64 : value))
            .join("");
    const score = (player) => Number(row(player ? 24 : 0).slice(10, 13));
    const start = (twoPlayers) => {
        const joystick = twoPlayers ? joy1 : joy2;
        joystick("fire");
        run(3);
        joystick("");
    };
    const heads = (x0, y0, x1, y1) => {
        poke(ZP.playerX, [x0, x1]);
        poke(ZP.playerY, [y0, y1]);
    };
    const chaser = () => get("chaser");
    const trail = () => bytes(ZP.trailHead, 2).join(",");
    const parkGold = () => {
        set("goldX", 148);
        set("goldY", 62);
    };
    const clearDelay = () => {
        set("headStart", 0);
        set("framesToSecond", 250);
        parkGold();
    };

    videoRun(150);
    at(MAIN, () => true);
    run(1);
    ok("title presents a running two-computer demo", get("state") === 0 && get("computerControlled") === 1 &&
        get("computerControlled", 1) === 1 && get("trailHead") > 0);
    ok("path pointers are page aligned", get("trailXPointer") === 0 && get("trailYPointer") === 0);
    start(true);
    ok("port 1 starts two-player tag", get("state") === 1 && get("computerControlled", 1) === 0);
    ok("opening lead and roles are visible", get("headStart") > 0 &&
        row(0).includes("RUNNER") && row(24).includes("CHASER") && row(12).includes("LEVEL 1"));

    const goldCell = 0xd800 + 40 * ((get("goldY") - 44) >> 3) + ((get("goldX") - 8) >> 2);
    ok("gold is yellow in both views", (peek(goldCell) & 15) === 7 &&
        (peek(goldCell + 12 * 40) & 15) === 7);

    clearDelay();
    checkPadResponse(68);
    clearDelay();
    heads(30, 74, 90, 114);
    joy2("right fire");
    joy1("right");
    run(32);
    joy1("");
    joy2("");
    ok("both heads step equally and fire gives no speed boost", get("playerX") === 54 && get("playerX", 1) === 114);
    heads(30, 70, 110, 120);
    joy2("down");
    joy1("up left");
    run(8);
    joy1("");
    joy2("");
    ok("vertical and diagonal inputs also move one two-pixel step per tick",
        get("playerY") === 82 && get("playerX", 1) === 107 && get("playerY", 1) === 114);
    ok("each view uses four serpent sprites and one opponent marker", (peek(0xd015) & 0xff) === 31);

    // Put the chaser's head on a visible runner body sample, well away from the runner's head.
    heads(45, 70, 75, 70);
    const body = (get("trailHead") - 6) & 255;
    poke(0xc000 + body, 75);
    poke(0xc200 + body, 70);
    const oldTrail = trail();
    const oldScores = [score(0), score(1)].join(",");
    set("survivalFrames", 0);
    run(8);
    ok("body contact is harmless", chaser() === 1 && trail() === oldTrail &&
        [score(0), score(1)].join(",") === oldScores);

    // Check both sides of the round head silhouette's horizontal contact boundary.
    heads(51, 72, 61, 72);
    run(1);
    ok("heads with a gap do not tag", chaser() === 1);
    heads(51, 72, 60, 72);
    run(1);
    ok("touching heads tag at once and preserve both trails", chaser() === 0 && trail() === oldTrail);
    ok("TAG and swapped roles appear together", row(12).includes("TAG") &&
        row(0).includes("CHASER") && row(24).includes("RUNNER"));
    const leadTime = get("headStart");
    joy1("right");
    joy2("left");
    run(8);
    joy1("");
    joy2("");
    ok("only the new runner can move during the lead",
        leadTime === 175 && get("playerX") === 51 && get("playerX", 1) === 66,
        [leadTime, get("playerX"), get("playerX", 1)].join("/"));
    heads(51, 72, 51, 72);
    run(leadTime);
    ok("the lead expires and clears TAG", get("headStart") === 0 && !row(12).includes("TAG"));
    heads(51, 72, 70, 72);
    run(1);
    heads(51, 72, 51, 72);
    run(1);
    ok("fresh head contact after the lead can tag", chaser() === 1);
    run(80);
    ok("continuous head overlap cannot ping-pong after the lead", chaser() === 1);

    clearDelay();
    heads(40, 66, 140, 120);
    set("survivalFrames", 0);
    set("survivalFrames", 0, 1);
    set("goldX", 140);
    set("goldY", 120);
    const before = [score(0), score(1)];
    run(7);
    ok("gold pays exactly five to a chaser as well as a runner", score(1) === before[1] + 5);
    run(44);
    ok("one second running pays one point to the runner only",
        score(0) === before[0] + 1 && score(1) === before[1] + 5,
        [before, score(0), score(1), get("survivalFrames"), chaser()].join("/"));
    set("goldX", 40);
    set("goldY", 66);
    run(6);
    ok("gold pays five to the runner", score(0) === before[0] + 6, [before, score(0), score(1)].join("/"));

    const layout = () => row(6).split("").map((c) => c.charCodeAt(0) === 0xa0 ? "#" : ".").join("");
    const layouts = [layout()];
    const wallCheck = () => {
        clearDelay();
        const left = get("wallLeft");
        joy2("down");
        for (const blockedX of [left + 8, left + 72]) {
            heads(blockedX, 78, 145, 120);
            run(4);
            ok("barrier blocks the head at x=" + blockedX, get("playerY") === 78);
        }
        for (const safeX of [left - 1, left + 48, left + 98]) {
            heads(safeX, 78, safeX < 80 ? 150 : 20, 120);
            run(24);
            ok("open passage at x=" + safeX, get("playerY") >= 108);
        }
        joy2("");
    };
    wallCheck();
    for (const seconds of ["01", "01"]) {
        poke(0x5e6, [...seconds].map((digit) => digit.charCodeAt(0)));
        set("framesToSecond", 1);
        run(1);
        layouts.push(layout());
        ok("each new level starts at 90", row(12).includes("TIME 90"));
        wallCheck();
    }
    ok("all three layouts draw two separate barriers",
        new Set(layouts).size === 3 && layouts.every((wall) => /^\.+#{6}\.{10}#{6}\.+$/.test(wall)) &&
        row(12).includes("LEVEL 3"));
    ok("the screen uses tag vocabulary", !Array.from({ length: 25 }, (_, y) => row(y)).join("").match(/HUNT|PREY/));

    // Settle the last survival point together with any final gold award.
    const finish = (first, second) => {
        set("layoutIndex", 2);
        clearDelay();
        heads(40, 66, 140, 120);
        set("chaser", 1);
        set("survivalFrames", 49);
        poke(0x40a, [48, 48, 48 + first]);
        poke(0x7ca, [48, 48, 48 + second]);
        poke(0x5e6, [48, 49]);
        set("framesToSecond", 1);
        run(1);
    };
    let soundUpdatedAfterExpiry = false;
    at(LABELS.updateSound, () => {
        soundUpdatedAfterExpiry ||= get("state") === 2;
        return false;
    });
    finish(4, 2);
    at(LABELS.updateSound, null);
    ok("the proximity hum is not restarted after match expiry", !soundUpdatedAfterExpiry);
    ok("first player wins and the final second counts", get("state") === 2 &&
        row(12).includes("PLAYER 1 WINS") && score(0) === 5);
    joy2("fire");
    run(150);
    ok("fire cannot skip the winner", get("state") === 2);
    joy2("");
    run(26);
    start(false);
    ok("port 2 starts human versus computer", get("state") === 1 && get("computerControlled", 1) === 1);
    set("computerControlled", 0, 1);
    finish(1, 4);
    ok("second player wins", row(12).includes("PLAYER 2 WINS"), row(12));
    run(176);
    start(true);
    finish(3, 4);
    ok("equal scores show a draw", row(12).includes("DRAW"));

    at(MAIN, null);
    videoRun(1);
    const beforeTick = get("frame");
    videoRun(300);
    const logicalTicks = (get("frame") - beforeTick + 256) & 255;
    ok("PAL and NTSC advance at 50 logical ticks per nominal second",
        logicalTicks === (peek(0x02a6) ? 44 : 250), logicalTicks);
}

// Goes on by game frames instead of video frames and always stops at the start of the game loop.
// There all values of the last frame are complete, on PAL and on NTSC.
function runGameFrames(count, afterEach) {
    for (let done = 0; done < count; done++) {
        const before = peek(ZP.frame);
        for (let tries = 0; peek(ZP.frame) === before || cpu().pc !== MAIN; tries++) {
            if (tries === 8) {
                throw new Error("the game loop stopped at " + JSON.stringify(cpu()));
            }
            videoRun(5);
        }
        if (afterEach && afterEach(done)) {
            return true;
        }
    }
}

// The approach tone is absent far away and grows with every step nearer.
function checkPadResponse(y) {
    const atDistance = (distance) => {
        poke(ZP.playerX, [22, 22 + distance]);
        poke(ZP.playerY, [y, y]);
        runGameFrames(2);
        return peek(LABELS.padLevel);
    };
    const levels = [130, 80, 40, 12, 130].map(atDistance);
    ok("approach tone is silent far away and grows as the heads close",
        levels[0] === 0 && levels[1] > 0 && levels[2] > levels[1] && levels[3] > levels[2] &&
        levels[4] === 0, levels.join("/"));
}

function extendedRules() {
    const run = runGameFrames;
    const set = (name, value, player = 0) => poke(ZP[name] + player, value);
    const get = (name, player = 0) => peek(ZP[name] + player);
    const minY = 9;
    const maxY = 90;
    const score = (p) =>
        100 * get("scoreHundreds", p) + 10 * (get("score", p) >> 4) + (get("score", p) & 15);
    // Read a head’s logical field coordinates.
    const position = (p) => [get("playerX", p), get("playerY", p)];
    // Decode an extended character screen row.
    const row = (y) =>
        bytes(0x400 + 40 * y, 40)
            .map((v) => String.fromCharCode(v < 32 ? v + 64 : v))
            .join("");
    // Locate the byte containing a multicolour pixel pair.
    const bitmapAddress = (x, y) => 0xa000 + 320 * (y >> 2) + 8 * (x >> 2) + 2 * (y & 3);
    // Read the two-bit colour of a logical pixel.
    const bitmap = (x, y) => (peek(bitmapAddress(x, y)) >> (6 - 2 * (x & 3))) & 3;
    // Read the padded wall tile map.
    const wallMap = () => bytes(0xc100, 240);
    // Check the four boundary corners of a head against the wall map.
    const fits = (walls, x, y) =>
        x >= 4 &&
        x <= 156 &&
        y >= minY &&
        y <= maxY &&
        [y - 4, y + 3].every((edge) =>
            [x - 3, x + 3].every((side) => !walls[20 * ((edge - 4) >> 3) + (side >> 3)]),
        );
    // List the logical pixel pairs covered by a trail sample.
    const footprint = ([x, y]) => [
        [x - 1, y - 1],
        [x, y - 1],
        [x - 2, y],
        [x - 1, y],
        [x, y],
        [x + 1, y],
        [x - 1, y + 1],
        [x, y + 1],
    ];
    // Read the live ring samples from newest to oldest.
    const liveTrail = (p) => {
        const count = get("visibleLength", p);
        const head = get("trailHead", p);
        const xs = bytes(0xc000 + 128 * p, 128);
        const ys = bytes(0x8000 + 128 * p, 128);
        return Array.from({ length: count }, (_, i) => [
            xs[(head - i) & 127],
            ys[(head - i) & 127],
        ]);
    };
    // Rebuild the displayed field from the live rings, pending cuts and walls.
    const checkField = (sample) => {
        const masks = [new Uint8Array(16000), new Uint8Array(16000)];
        const walls = wallMap();
        let invalid;
        for (let p = 0; p < 2; p++) {
            const trail = liveTrail(p);
            if (get("cutCount") && get("cutPlayer") === p) {
                for (let i = 0; i < get("cutCount"); i++) {
                    const index = p * 128 + ((get("cutTail") + i) & 127);
                    trail.push([peek(0xc000 + index), peek(0x8000 + index)]);
                }
            }
            for (const [x, y] of trail) {
                if (x < 4 || x > 156 || y < minY || y > maxY) {
                    invalid = `player ${p + 1} segment at ${x},${y}`;
                    continue;
                }
                for (const [sx, sy] of footprint([x, y])) {
                    masks[p][160 * sy + sx] = 1;
                }
            }
        }
        const picture = bytes(0xa000, 8000);
        let mismatch;
        for (let y = 0; y < 100 && !mismatch; y++) {
            for (let x = 0; x < 160; x++) {
                const a = masks[0][160 * y + x];
                const b = masks[1][160 * y + x];
                const wall = y >= 4 && y < 92 && walls[20 * ((y - 4) >> 3) + (x >> 3)];
                const expected = wall ? 3 : a && b ? 1 + ((x ^ y) & 1) : a ? 1 : b ? 2 : 0;
                const address = bitmapAddress(x, y) - 0xa000;
                const shift = 6 - 2 * (x & 3);
                const actual = (picture[address] >> shift) & 3;
                if (actual !== expected || ((picture[address + 1] >> shift) & 3) !== expected) {
                    mismatch = `pixel ${x},${y} expected ${expected}, found ${actual}`;
                    break;
                }
            }
        }
        ok("field matches live segments " + sample, !invalid && !mismatch, [invalid, mismatch].filter(Boolean).join("; "));
        const graphics = bytes(0x8800, 256);
        const spriteY = bytes(0xd000, 12);
        const sprites = peek(0xd015);
        const spriteIntrusions = [0, 0, 2, 1, 1, 3].some((image, slot) =>
            (sprites & (1 << slot)) && Array.from({ length: 21 }, (_, line) => {
                const raster = spriteY[2 * slot + 1] + 1 + line;
                const offset = image * 64 + line * 3;
                return (raster < 59 || raster >= 243) && graphics.slice(offset, offset + 3).some(Boolean);
            }).some(Boolean),
        );
        const status = bytes(0x400, 40);
        const bottom = bytes(0x7c0, 40);
        ok(
            "field leaves interface rows intact " + sample,
            !spriteIntrusions &&
                status.join() === bytes(0xc00, 40).join() &&
                bottom.join() === bytes(0xfc0, 40).join() &&
                bottom.slice(0, 6).join() === sprintBar(0).join() &&
                bottom.slice(34).join() === sprintBar(1).join() &&
                row(24).slice(16, 23) === "LEVEL " + (get("levelIndex") + 1) &&
                row(24).slice(28, 31) === (get("tagNotice") ? "TAG" : "   "),
        );
    };
    const sprintBar = (player) => Array.from({ length: 6 }, (_, cell) =>
        get("sprintEnergy", player) >= 8 * (cell + 1) ? 28 : 32);
    const checkRoleSpacing = (sample) => {
        const status = row(0);
        const role = status.indexOf("CHASER");
        ok("spaces on both sides of CHASER " + sample, role > 0 &&
            status[role - 1] === " " && status[role + 6] === " ", status);
    };
    // Find the row of per-owner stamp coverage counts.
    const coverageRow = (p, y) => {
        const name = p ? "purple" : "green";
        return peek(LABELS[name + "Low"] + y) + 256 * peek(LABELS[name + "High"] + y);
    };
    // A fixture sets both representations. Movement and bites after setup use
    // the normal game loop, so the field and ring must stay in agreement.
    const fixture = (heads, trails, lengths = trails.map((trail) => trail.length)) => {
        for (let p = 0; p < 2; p++) {
            for (let y = minY - 1; y <= maxY + 1; y++) {
                poke(coverageRow(p, y), new Uint8Array(160));
            }
        }
        const picture = new Uint8Array(8000);
        const walls = wallMap();
        for (let y = 4; y < 92; y += 4) {
            for (let x = 0; x < 160; x += 4) {
                if (walls[20 * ((y - 4) >> 3) + (x >> 3)]) {
                    const address = bitmapAddress(x, y) - 0xa000;
                    picture.fill(255, address, address + 8);
                }
            }
        }
        const masks = [new Uint8Array(160 * 100), new Uint8Array(160 * 100)];
        for (let p = 0; p < 2; p++) {
            const trail = trails[p];
            set("playerX", heads[p][0], p);
            set("playerY", heads[p][1], p);
            set("trailHead", ((trail.length - 1) & 127) | (128 * p), p);
            set("trailTail", 128 * p, p);
            set("visibleLength", trail.length, p);
            set("serpentLength", lengths[p], p);
            set("trailDistance", 0, p);
            set("movementFraction", 0, p);
            set("diagonalPhase", 0, p);
            set("sprintEnergy", 48, p);
            set("breathDebt", 0, p);
            poke(
                0xc000 + 128 * p,
                trail
                    .slice()
                    .reverse()
                    .map((point) => point[0]),
            );
            poke(
                0x8000 + 128 * p,
                trail
                    .slice()
                    .reverse()
                    .map((point) => point[1]),
            );
            for (const segment of trail) {
                for (const [x, y] of footprint(segment)) {
                    masks[p][160 * y + x]++;
                }
            }
            for (let y = minY - 1; y <= maxY + 1; y++) {
                const counts = masks[p].subarray(160 * y, 160 * (y + 1));
                if (counts.some(Boolean)) {
                    poke(coverageRow(p, y), counts);
                }
            }
        }
        for (let y = minY - 1; y <= maxY + 1; y++) {
            for (let x = 0; x < 160; x++) {
                const a = masks[0][160 * y + x];
                const b = masks[1][160 * y + x];
                if (!a && !b) {
                    continue;
                }
                const value = a && b ? 1 + ((x ^ y) & 1) : a ? 1 : 2;
                const address = bitmapAddress(x, y) - 0xa000;
                const shift = 6 - 2 * (x & 3);
                picture[address] |= value << shift;
                picture[address + 1] |= value << shift;
            }
        }
        poke(0xa000, picture);
        quiet();
    };
    // Remove pauses, scheduled transitions and nearby gold from a fixture.
    const quiet = () => {
        for (const name of ["headStart", "tagNotice", "levelPause", "cutCount", "cutTail"]) {
            set(name, 0);
        }
        set("tagArmed", 1);
        set("nextLevel", get("levelIndex"));
        set("goldPositionX", 144);
        set("goldPositionY", 84);
        set("goldPositionX", 145, 1);
        set("goldPositionY", 14, 1);
    };
    // Advance to the expiry of the current match.
    const end = () => {
        set("levelIndex", 4);
        set("levelElapsed", 53);
        set("framesToSecond", 1);
        run(2);
    };
    const start = (mode = 3) => {
        if (get("state") === 1) {
            end();
        }
        if (get("state") === 2) run(176);
        set("mode", mode);
        joy2("fire");
        run(1);
        joy2("");
        run(52);
    };
    const repeat = (n, point) => Array.from({ length: n }, () => point);
    const runnerTrail = Array.from({ length: 8 }, (_, i) => [74 - i * 3, 33]);
    // Place a chaser near the runner’s known trail for a contact probe.
    const contactFixture = (x, y, length = 8) => {
        set("chaser", 1);
        fixture(
            [
                [74, 33],
                [x, y],
            ],
            [runnerTrail, repeat(length, [133, 67])],
            [8, length],
        );
    };

    // Read VIC multicolour and individual sprite colours.
    const colours = () =>
        bytes(0xd025, 7)
            .map((value) => value & 15)
            .join();

    // The complete suite can exceed a bridge request's time limit. Each group
    // starts from the same title fixture and can also run on its own.
    const group = typeof RULE_GROUP === "undefined" ? "all" : RULE_GROUP;
    if (!["all", "core", "layouts", "timing", "computer", "ghost"].includes(group)) {
        throw new Error("unknown rule group: " + group);
    }
    const selected = (name) => group === "all" || group === name;
    const playerColours = checkTitleAndStart();
    if (selected("core")) {
        checkGoldAndSurvival();
        checkBitesAndTags(playerColours);
        checkOverlappingTrails();
        checkPace();
        checkSprintRules();
        start();
        quiet();
        checkPadResponse(20);
    }
    if (selected("layouts")) checkLevelLayouts();
    if (selected("timing")) checkFrameTiming();
    if (selected("computer")) checkComputerDifficulty();
    if (selected("core") || selected("ghost")) checkGhost();
    if (selected("core")) checkMatchResults();

    function checkGhost() {
        start();
        let lastPhase = 0;
        for (let level = 1; level <= 4; level++) {
            set("levelElapsed", 53);
            set("framesToSecond", 1);
            run(52);
            ok("clock advances to layout " + (level + 1),
                get("levelIndex") === level && get("levelElapsed") === 1);
            ok("ghost visibility on layout " + (level + 1),
                peek(0xd015) === (level < 2 ? 31 : 63));
            if (level < 2) continue;
            set("headStart", 0);
            run(50);
            const phase = peek(LABELS.ghostPhase);
            ok("patrol accelerates on layout " + (level + 1), phase > lastPhase, phase);
            lastPhase = phase;
        }
        for (const player of [0, 1]) {
            const other = 1 - player;
            const heads = [[145, 18], [145, 18]];
            heads[player] = [16, 50];
            fixture(heads, heads.map((head) => repeat(8, head)));
            for (const [name, value] of [["ghostPhase", 0], ["ghostFraction", 0], ["ghostX", 16], ["ghostY", 50]]) {
                poke(LABELS[name], value);
            }
            const frozenStick = player === 0 ? joy2 : joy1;
            const freeStick = player === 0 ? joy1 : joy2;
            const remaining = () => peek(LABELS.ghostFreeze + player);
            run(1);
            ok("ghost drains and freezes only the touching head " + player,
                get("sprintEnergy", player) === 24 && get("sprintEnergy", other) === 48 &&
                remaining() === 50 && peek(LABELS.ghostFreeze + other) === 0);
            set("movementFraction", 255, player);
            frozenStick("right fire");
            freeStick("left");
            run(3);
            freeStick("");
            ok("continuous contact drains and freezes just once",
                remaining() === 47 && get("sprintEnergy", player) === 24);
            ok("the other serpent can move", position(other)[0] < 145);
            run(46);
            ok("still frozen after 49 game ticks", remaining() === 1 && position(player).join() === "16,50");
            run(1);
            ok("movement is blocked for all 50 game ticks",
                remaining() === 0 && position(player).join() === "16,50" && get("sprintEnergy", player) === 24);
            run(1);
            frozenStick("");
            ok("movement resumes on the next game tick", position(player).join() === "17,50");
        }
    }

    // Check the title, menu, sprite setup and status row.
    function checkTitleAndStart() {
        videoRun(150);
        at(MAIN, () => true);
        ok("title is still and has no sprites", get("state") === 0 && peek(0xd015) === 0);
        ok("title explains sprint and the cost of long tails",
            row(21).trim() === "LONG TAILS TIRE SOONER" && row(22).trim() === "FIRE: SPRINT");
        joy2("down");
        run(2);
        joy2("");
        run(2);
        ok("menu changes selection", get("mode") === 1);
        start();
        ok(
            "two players, each with eight segments and two gold sprites",
            !get("computerControlled", 1) &&
                get("visibleLength") === 8 &&
                get("visibleLength", 1) === 8 &&
                peek(0xd015) === 31,
        );
        ok(
            "bitmap sprite pointers address both heads, the ring and both gold pieces",
            bytes(0x87f8, 5).join() === "32,32,34,33,33",
        );
        const playerColours = colours();
        ok(
            "black and white shared with green, purple, red and yellow",
            playerColours === "0,1,5,4,10,7,7",
            playerColours,
        );
        ok(
            "initial chaser is marked on the name row",
            row(0).slice(21, 27) === "CHASER" && (peek(0xd815) & 15) === 10,
        );
        checkRoleSpacing("in the two-player opening");
        checkField("at the first level start");
        start(2);
        set("computerControlled", 1);
        checkRoleSpacing("in the one-player opening");
        checkField("at the computer match start");
        for (let sample = 1; sample <= 4; sample++) {
            run(100);
            checkField("during the computer match " + sample);
        }
        start();
        joy2("left");
        joy1("right");
        run(160);
        joy2("up");
        joy1("down");
        run(210);
        joy2("");
        joy1("");
        ok("serpents reach opposite field edges", position(0).join() === "4," + minY &&
            position(1).join() === "156," + maxY, [position(0), position(1)].join("/"));
        checkField("at opposite field edges");
        set("chaser", 0);
        run(2);
        checkField("with the chaser at the top edge");
        checkRoleSpacing("with player one chasing");
        start(2);
        set("chaser", 0);
        run(2);
        checkRoleSpacing("with the computer fleeing");
        start();
        return playerColours;
    }

    // Check gold growth, score awards and survival scoring.
    function checkGoldAndSurvival() {
        const beforeGold = score(0);
        set("goldPositionX", get("playerX"));
        set("goldPositionY", get("playerY"));
        run(1);
        ok(
            "gold pays five and grants four segments",
            score(0) === beforeGold + 5 && get("serpentLength") === 12,
        );
        joy2("right");
        run(35);
        joy2("");
        ok("gold growth appears at the tail as the runner moves", get("visibleLength") === 12);
        set("serpentLength", 63, 1);
        const cappedGold = score(1);
        set("goldPositionX", get("playerX", 1));
        set("goldPositionY", get("playerY", 1));
        run(1);
        ok(
            "chaser's gold caps the length and pays in full",
            get("serpentLength", 1) === 64 && score(1) === cappedGold + 5,
        );
        set("goldPositionX", get("playerX", 1));
        set("goldPositionY", get("playerY", 1));
        run(1);
        ok(
            "gold still pays at the limit",
            get("serpentLength", 1) === 64 && score(1) === cappedGold + 10,
        );
        set("survivalFrames", 49);
        const beforeSecond = score(0);
        run(1);
        ok("one point per accumulated runner second", score(0) === beforeSecond + 1);
    }

    // Exercise exact pixel contact, severing and the tag pause.
    function checkBitesAndTags(playerColours) {
        for (let age = 0; age < 8; age++) {
            contactFixture(74 - age * 3, 27);
            set("playerX", 92);
            run(1);
            ok(
                "gap beside segment " + (age + 1) + " does not trigger a bite or tag",
                get("chaser") === 1 && !get("tagNotice") && get("visibleLength") === 8,
            );
        }
        for (const [age, x, y, chaserLength] of [
            [7, 53, 29, 8],
            [4, 62, 29, 8],
            [2, 68, 29, 8],
            [4, 62, 29, 62],
        ]) {
            contactFixture(x, y, chaserLength);
            const before = score(1);
            run(1);
            ok(
                "bite at age " + age + " with chaser length " + chaserLength,
                !get("tagNotice") &&
                    get("chaser") === 1 &&
                    get("serpentLength") === age &&
                    get("visibleLength") === age &&
                    get("serpentLength", 1) === Math.min(64, chaserLength + 8 - age) &&
                    score(1) - before === 8 - age,
                [get("visibleLength"), get("serpentLength", 1), score(1) - before].join("/"),
            );
            checkField("during bite cleanup at age " + age);
            run(10);
            ok("the cut leaves no pixels at the old tail", bitmap(53, 33) === 0);
            checkField("after bite cleanup at age " + age);
        }
        const longTrail = Array.from({ length: 16 }, (_, i) => [74 - i * 3, 33]);
        fixture(
            [
                [74, 33],
                [68, 29],
            ],
            [longTrail, repeat(8, [133, 67])],
            [16, 48],
        );
        const largeBiteScore = score(1);
        run(1);
        ok(
            "a large bite caps the points and transfers all 14 segments",
            get("visibleLength") === 2 &&
                get("serpentLength", 1) === 62 &&
                score(1) - largeBiteScore === 8,
        );
        contactFixture(69, 33, 36);
        run(1);
        ok(
            "head touch takes precedence over body contact and keeps both lengths",
            get("chaser") === 0 &&
                get("tagNotice") === 1 && get("headStart") === 175 &&
                get("serpentLength") === 8 &&
                get("serpentLength", 1) === 36 &&
                get("visibleLength") === 8,
        );
        ok("TAG appears beside LEVEL and the field stays visible",
            row(24).includes("LEVEL 1") && row(24).includes("TAG") && bitmap(53, 33) === 1);
        checkField("during the tag lead");
        const time = row(0).slice(20, 22);
        const before = position(0).join();
        joy2("up");
        joy1("down");
        run(49);
        ok("only the new runner can move during the long lead",
            position(0).join() === before && position(1)[1] > 33 && get("headStart") === 126);
        ok(
            "identity follows the player and the time keeps its space beside the role",
            colours() === playerColours &&
                row(0).slice(13, 19) === "CHASER" &&
                (peek(0xd80d) & 15) === 10 &&
                (peek(0xd800) & 15) === 5 &&
                (peek(0xd81c) & 15) === 4 &&
                /^\d{2}$/.test(time) &&
                /^\d{2}$/.test(row(0).slice(20, 22)),
        );
        joy1("");
        run(126);
        ok("TAG clears after a 175-tick lead", !get("headStart") && !row(24).includes("TAG") &&
            position(0).join() === before);
        run(5);
        ok("chaser can move after the lead", position(0)[1] < 33);
        joy1("");
        joy2("");
    }

    // Exercise reversal, shared pixels and cleanup between matches.
    function checkOverlappingTrails() {
        fixture(
            [
                [44, 18],
                [94, 18],
            ],
            [repeat(8, [47, 18]), repeat(8, [43, 18])],
        );
        set("chaser", 1);
        joy2("right");
        joy1("right");
        run(16);
        const forward = [position(0), position(1)];
        joy2("left");
        joy1("left");
        run(16);
        joy2("");
        joy1("");
        ok(
            "both can reverse at once, cross themselves and let the runner cross the chaser's body",
            forward.every((point, p) => position(p)[0] < point[0]) &&
                get("serpentLength") === 8 &&
                get("serpentLength", 1) === 8 &&
                get("chaser") === 1,
        );
        fixture(
            [
                [43, 18],
                [110, 18],
            ],
            [
                [
                    [43, 18],
                    [40, 18],
                    [43, 18],
                ],
                [
                    [112, 18],
                    [112, 18],
                ],
            ],
        );
        joy2("right");
        run(8);
        joy2("");
        ok("an older overlapping stamp can be erased without a hole", bitmap(43, 18) === 1);
        fixture(
            [
                [43, 18],
                [93, 18],
            ],
            [
                [
                    [43, 18],
                    [41, 18],
                    [44, 18],
                ],
                [
                    [44, 18],
                    [43, 18],
                    [40, 18],
                ],
            ],
        );
        run(1);
        ok(
            "both colours and all shared-cell segments remain represented",
            [0, 1].every((p) =>
                liveTrail(p).every((segment) =>
                    footprint(segment).some(([x, y]) => bitmap(x, y) === p + 1),
                ),
            ),
        );
        start();
        ok(
            "a new match clears old stamps and starts at eight",
            bitmap(43, 18) === 0 && get("visibleLength") === 8 && get("visibleLength", 1) === 8,
        );
    }

    // The same two rest phases apply to every length, axis and role.
    function checkPace() {
        for (const length of [8, 36, 64]) {
            fixture([[24, 18], [84, 18]], [repeat(8, [24, 18]), repeat(8, [84, 18])], [length, length]);
            set("chaser", 1);
            joy2("right");
            joy1("right");
            run(32);
            joy2("");
            joy1("");
            ok("both roles rest on two ticks in eight at length " + length,
                position(0).join() === "48,18" && position(1).join() === "108,18");
            joy2("right down");
            joy1("left down");
            run(8);
            joy2("");
            joy1("");
            ok("diagonals split six ticks between axes at length " + length,
                position(0).join() === "51,21" && position(1).join() === "105,21");
        }
    }

    function checkSprintRules() {
        for (const [length, expectedTicks] of [[8, 48], [36, 32], [64, 24]]) {
            fixture([[24, 18], [88, 18]], [repeat(8, [24, 18]), repeat(8, [88, 18])], [length, length]);
            set("chaser", 1);
            joy2("right fire");
            joy1("right fire");
            let duration = 0;
            run(49, () => {
                duration++;
                return !get("sprintEnergy") && !get("sprintEnergy", 1);
            });
            const steps = Math.floor(expectedTicks * 208 / 256);
            ok("both roles sprint at the original rate and tire at length " + length,
                duration === expectedTicks && get("playerX") - 24 === steps &&
                get("playerX", 1) - 88 === steps, duration);
            checkField("with empty bars at length " + length);
            run(8);
            ok("holding FIRE with no breath falls back to the rest ticks",
                get("playerX") - 24 === steps + 6 && get("playerX", 1) - 88 === steps + 6 &&
                !get("sprintEnergy") && !get("sprintEnergy", 1));
            const before = [position(0), position(1)].join();
            joy2("fire");
            joy1("");
            run(32);
            ok("resting recharges one unit per four ticks even with FIRE held",
                get("sprintEnergy") === 8 && get("sprintEnergy", 1) === 8 &&
                before === [position(0), position(1)].join());
            checkField("with recharging bars at length " + length);
            joy2("");
        }

        fixture([[24, 18], [88, 18]], [repeat(8, [24, 18]), repeat(8, [88, 18])]);
        joy2("right down fire");
        joy1("right down fire");
        run(16);
        ok("diagonal sprint keeps the original cadence on both axes",
            position(0).join() === "33,27" && position(1).join() === "97,27" &&
            get("sprintEnergy") === 32 && get("sprintEnergy", 1) === 32);
        joy2("");
        joy1("");
    }

    // Check wall layouts, connectivity, gold access and computer pursuit.
    function checkLevelLayouts() {
        const neighbors = ([x, y]) => [
            [x - 1, y],
            [x + 1, y],
            [x, y - 1],
            [x, y + 1],
        ];
        let seed = 71;
        const keys = [
            "up",
            "down",
            "left",
            "right",
            "up left fire",
            "down right fire",
            "up right",
            "down left",
            "left fire",
            "right fire",
            "",
        ];
        // Pick a repeatable joystick input.
        const randomKey = () => {
            seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
            return keys[(seed >>> 16) % keys.length];
        };
        for (let level = 0; level < 5; level++) {
            start();
            if (level) {
                set("serpentLength", 64);
                set("serpentLength", 64, 1);
                set("nextLevel", level);
                run(1);
                ok(
                    "level " + (level + 1) + " opens with 50 stopped frames",
                    get("levelPause") === 50,
                );
                const top = [0, 7, 7, 5, 7][level];
                ok(
                    "level banner has a gap and the new numeral",
                    bytes(0xc00 + 10 * 40 + 26, 3).every((v) => v === 32) &&
                        [0, 1, 2].every(
                            (i) => peek(0xc00 + 10 * 40 + 29 + i) === ((top >> i) & 1 ? 160 : 32),
                        ),
                );
                run(50);
                ok(
                    "relocation keeps the length in reserve",
                    get("serpentLength") === 64 &&
                        get("serpentLength", 1) === 64 &&
                        get("visibleLength") === 2 &&
                        get("visibleLength", 1) === 2,
                );
            }
            checkField("at level " + (level + 1) + " start");
            const walls = wallMap();
            const todo = [position(0)];
            const seen = new Set([todo[0].join()]);
            let exits = true;
            for (let i = 0; i < todo.length; i++) {
                const next = neighbors(todo[i]).filter(([x, y]) => fits(walls, x, y));
                exits = exits && next.length >= 2;
                for (const point of next) {
                    if (!seen.has(point.join())) {
                        seen.add(point.join());
                        todo.push(point);
                    }
                }
            }
            let free = 0;
            for (let y = minY; y <= maxY; y++) {
                for (let x = 4; x <= 156; x++) {
                    if (fits(walls, x, y)) {
                        free++;
                    }
                }
            }
            ok(
                "two ways out of every connected free place in level " + (level + 1),
                exits && seen.size === free,
            );
            const gold = [0, 1].map((p) => [get("goldPositionX", p), get("goldPositionY", p)]);
            ok(
                "two reachable, widely separated gold pieces in level " + (level + 1),
                gold.every((point) => seen.has(point.join())) &&
                    Math.abs(gold[0][0] - gold[1][0]) + Math.abs(gold[0][1] - gold[1][1]) >= 58,
                gold.join("/"),
            );
            if (level === 0) {
                fixture(
                    [
                        [62, 39],
                        [62, 52],
                    ],
                    [repeat(8, [30, 18]), repeat(8, [128, 18])],
                );
                joy2("down");
                joy1("up");
                run(75);
                ok(
                    "solid wall separates heads and prevents tags",
                    get("chaser") === 1 && get("playerY") < 44 && get("playerY", 1) >= 52,
                );
                joy2("down right");
                joy1("");
                run(15);
                joy2("");
                ok(
                    "the blocked player can slide on the other axis",
                    get("playerX") > 62 && get("playerY") < 44,
                );
            }
            const trail = (p) =>
                Array.from({ length: 64 }, (_, i) => [
                    p ? 90 + (i % 15) * 3 : 9 + (i % 15) * 3,
                    10 + Math.floor(i / 15) * 3,
                ]);
            fixture(
                [
                    [36, 18],
                    [113, 18],
                ],
                [trail(0), trail(1)],
            );
            set("headStart", 0);
            set("levelElapsed", 1);
            set("framesToSecond", 50);
            let safe = true;
            let samples = 0;
            run(3000, () => {
                if (samples++ % 11 === 0) {
                    joy2(randomKey());
                    joy1(randomKey());
                }
                if (get("levelElapsed") === 52) {
                    set("levelElapsed", 1);
                }
                // Keep the moving serpents far enough apart that the wall test
                // can exercise both full rings without a cut reducing the load.
                if (get("playerX") > 70) {
                    joy2("left fire");
                }
                if (get("playerX", 1) < 90) {
                    joy1("right fire");
                }
                for (let p = 0; p < 2; p++) {
                    const trail = liveTrail(p);
                    safe =
                        safe &&
                        trail.length === 64 &&
                        fits(walls, ...position(p)) &&
                        trail.every((segment) =>
                            footprint(segment).every(
                                ([x, y]) => !walls[20 * ((y - 4) >> 3) + (x >> 3)],
                            ),
                        );
                    if (samples % 11 === 0) {
                        safe =
                            safe &&
                            trail.every((segment) =>
                                footprint(segment).some(([x, y]) => bitmap(x, y) === p + 1),
                            );
                    }
                }
            });
            joy1("");
            joy2("");
            ok(
                "full-length bodies and heads stay clear of walls for 60 s in level " + (level + 1),
                safe,
            );
            const chaseHeads =
                level === 0
                    ? [
                          [62, 30],
                          [62, 62],
                      ]
                    : [
                          [84, 18],
                          [84, 80],
                      ];
            fixture(chaseHeads, [repeat(8, [28, 18]), repeat(8, [120, 80])]);
            set("chaser", 1);
            set("mode", 1);
            set("computerControlled", 1, 1);
            let chase = 0;
            run(850, () => {
                chase++;
                if (get("levelElapsed") === 52) {
                    set("levelElapsed", 1);
                }
                return get("chaser") === 0;
            });
            ok(
                "computer reaches a stationary player in level " + (level + 1),
                get("chaser") === 0,
                chase + " frames",
            );
            end();
        }
    }

    // Measure raster workload and video-to-game cadence.
    function checkFrameTiming() {
        start(2);
        const stressTrail = (p) =>
            Array.from({ length: 64 }, (_, i) => [
                p ? 91 + (i % 16) * 3 : 9 + (i % 16) * 3,
                10 + Math.floor(i / 16) * 3,
            ]);
        fixture(
            [
                [39, 18],
                [116, 18],
            ],
            [stressTrail(0), stressTrail(1)],
        );
        set("computerControlled", 1);
        set("chaser", 1);
        const lineCycles = get("videoStandard") ? 63 : 65;
        const frameLines = get("videoStandard") ? 312 : 263;
        const rasterLines = new Set();
        let peak = 0;
        let qualifying = 0;
        let peakStage = 0;
        let startedFull = false;
        at(LABELS.gameFrame, () => {
            startedFull = get("visibleLength") === 64 && get("visibleLength", 1) === 64;
            return false;
        });
        at(LABELS.kernalRasterIrq, (registers) => {
            rasterLines.add(registers.line);
            return false;
        });
        at(LABELS.videoComplete, (registers) => {
            if (startedFull) {
                startedFull = false;
                qualifying++;
                const cycles =
                    ((registers.line - 249 + frameLines) % frameLines) * lineCycles +
                    registers.cycle;
                if (cycles > peak) {
                    peak = cycles;
                    peakStage = get("levelIndex");
                }
            }
            return false;
        });
        for (let level = 0; level < 5; level++) {
            if (level) {
                set("nextLevel", level);
                run(51);
            }
            fixture(
                [
                    [39, 18],
                    [116, 18],
                ],
                [stressTrail(0), stressTrail(1)],
            );
            run(320, () => {
                // Refill between roles if the stress case was cut.
                if (get("visibleLength") < 64 || get("visibleLength", 1) < 64) {
                    fixture(
                        [
                            [39, 18],
                            [116, 18],
                        ],
                        [stressTrail(0), stressTrail(1)],
                    );
                }
            });
        }
        at(LABELS.videoComplete, null);
        at(LABELS.gameFrame, null);
        at(LABELS.kernalRasterIrq, null);
        ok(
            "both full-length computers fit in the measured raster budget",
            qualifying >= 1500 && peak < lineCycles * frameLines && rasterLines.size >= 2,
            peak +
                " cycles, " +
                qualifying +
                " frames, level " +
                (peakStage + 1) +
                ", raster " +
                [...rasterLines].join("/"),
        );
        end();

        start(2);
        fixture(
            [
                [39, 18],
                [116, 18],
            ],
            [stressTrail(0), stressTrail(1)],
        );
        set("computerControlled", 1);
        at(MAIN, null);
        videoRun(1);
        for (let sample = 0; sample < 4; sample++) {
            const previous = get("frame");
            const previousVideo = get("videoFrame");
            videoRun(300);
            const game = (get("frame") - previous + 256) & 255;
            const video = (get("videoFrame") - previousVideo + 256) & 255;
            ok(
                "active 300-video-frame cadence, sample " + (sample + 1),
                video === 44 && game === (get("videoStandard") ? 44 : 250),
                [game, video].join("/"),
            );
        }
        at(MAIN, () => true);
        run(1);
        end();
    }

    // Compare full matches and short chases in all three difficulties.
    function checkComputerDifficulty() {
        const roleSeries = [];
        for (let mode = 0; mode < 3; mode++) {
            set("randomSeed", 0xa7);
            start(mode);
            set("computerControlled", 1);
            const levels = new Set();
            const sprintRoles = new Set();
            let hunter = get("chaser");
            let frames = 0;
            let last = 0;
            const times = [];
            run(13550, () => {
                frames++;
                levels.add(get("levelIndex"));
                for (let player = 0; player < 2; player++) {
                    const stick = get("computerStick", player);
                    if ((stick & 16) && (stick & 15) && get("sprintEnergy", player) < 48) {
                        sprintRoles.add(player === get("chaser") ? "chaser" : "runner");
                    }
                }
                if (get("chaser") !== hunter) {
                    times.push((frames - last) / 50);
                    last = frames;
                    hunter = get("chaser");
                }
                return get("state") !== 1;
            });
            roleSeries.push(times.join());
            ok("computer sprints as chaser and runner in mode " + mode, sprintRoles.size === 2,
                [...sprintRoles].join("/"));
            ok(
                "270-second match includes all five levels in mode " + mode,
                levels.size === 5 && frames >= 13495 && frames <= 13500,
                frames,
            );
            // Two heads that stick together re-tag every few seconds.
            const sorted = [...times].sort((a, b) => a - b);
            ok(
                "roles do not ping-pong in mode " + mode,
                sorted[Math.floor(sorted.length / 2)] >= 4,
                "median " + sorted[Math.floor(sorted.length / 2)] + " s",
            );
            log(
                "mode " +
                    mode +
                    " completed roles " +
                    times.join(", ") +
                    " s, last partial " +
                    ((frames - last) / 50).toFixed(2) +
                    " s",
            );
        }
        ok(
            "computer difficulty changes the role sequence",
            roleSeries.every(Boolean) && new Set(roleSeries).size === 3,
        );
        const travel = [];
        for (let mode = 0; mode < 3; mode++) {
            start(mode);
            fixture(
                [
                    [40, 18],
                    [105, 18],
                ],
                [repeat(8, [40, 18]), repeat(8, [105, 18])],
            );
            set("computerStyle", 0, 1);
            set("styleTime", 200, 1);
            set("plannedChaser", 1, 1);
            run(75);
            travel.push(105 - get("playerX", 1));
            end();
        }
        ok(
            "higher difficulty closes the same gap sooner",
            travel[0] > 0 && travel[0] < travel[1] && travel[1] < travel[2],
            travel.join("/"),
        );
    }

    // Check expiry during pauses, ties, score ordering and the result cadence.
    function checkMatchResults() {
        start();
        contactFixture(69, 33);
        run(1);
        ok("tag lead is active before expiring", get("tagNotice") === 1 && get("headStart") === 175);
        set("score", 0x20);
        set("score", 0x20, 1);
        set("survivalFrames", 0, 1);
        end();
        ok(
            "time ends during the tag lead and can produce a draw",
            get("state") === 2 && get("tagNotice") > 0 && row(12).includes("DRAW"),
        );
        start();
        set("nextLevel", 1);
        run(1);
        ok("level stop is active before expiring", get("levelPause") === 50);
        end();
        ok("time ends during the level stop", get("state") === 2 && get("levelPause") > 0);
        start();
        set("scoreHundreds", 1);
        set("score", 0x99, 1);
        end();
        ok(
            "higher score wins across the hundreds boundary, with scores, colours and fire prompt",
            row(12).includes("PLAYER 1 WINS") &&
                row(15).includes("PLAYER 1 100") &&
                row(16).includes("PLAYER 2 099") &&
                (peek(0xd800 + 15 * 40 + 14) & 15) === 5 &&
                (peek(0xd800 + 16 * 40 + 14) & 15) === 4 &&
                row(20).includes("PRESS FIRE"),
        );
        joy2("fire down");
        run(150);
        ok("fire and direction cannot dismiss the winner early", get("state") === 2);
        joy2("");
        start(1);
        set("score", 0x11, 1);
        end();
        ok(
            "the computer is named on its winning screen",
            row(12).includes("COMPUTER WINS") && row(16).includes("COMPUTER 011"),
        );

        at(MAIN, null);
        videoRun(1);
        const oldFrame = get("frame");
        const oldVideo = get("videoFrame");
        videoRun(300);
        const gameSteps = (get("frame") - oldFrame + 256) & 255;
        const videoSteps = (get("videoFrame") - oldVideo + 256) & 255;
        ok(
            "300 video frames advance the right number of game steps",
            videoSteps === 44 && gameSteps === (get("videoStandard") ? 44 : 250),
            [gameSteps, videoSteps].join("/"),
        );
    }
}

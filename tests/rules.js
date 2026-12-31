// Runs in C64 Bridge through tools/bridge.mjs, which supplies the labels.
const extended = "levelIndex" in ZP;
let bad = 0;
const failures = [];
const videoRun = run;
// Count and log one rule assertion.
function ok(name, condition, detail = "") {
    if (!condition) {
        bad++;
        failures.push(name + " [" + detail + "]");
    }
    log((condition ? "ok   " : "FAIL ") + name + (detail === "" ? "" : " [" + detail + "]"));
}

if (extended) {
    extendedRules();
} else {
    rules2k();
}
failures.slice(0, 40).forEach((failure) => log("FAIL " + failure));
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
            if (tries === 200) {  // Loading a title or result takes many frames.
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
    // Every score is the sum of its sources less its losses, at every tick, unless it hit 999.
    const bcd = (value) => 10 * (value >> 4) + (value & 15);
    const points = (constant) => bcd(constant);  // Point constants are packed decimal in the source.
    const unbalanced = [];
    const balance = () => {
        if (get("state") !== 1) return;
        const low = bytes(LABELS.earnedLow, 8);
        const high = bytes(LABELS.earnedHigh, 8);
        const total = (kind, p) => 100 * bcd(high[kind + p]) + bcd(low[kind + p]);
        for (let p = 0; p < 2; p++) {
            const sum = total(CONST.runAward, p) + total(CONST.lootAward, p) + total(CONST.huntAward, p) -
                total(CONST.lostAward, p);
            if (score(p) !== sum && score(p) !== 999 && unbalanced.length < 8) {
                unbalanced.push(`player ${p + 1} score ${score(p)} sum ${sum} frame ${get("frame")}`);
            }
        }
    };
    const run = (count, afterEach) => runGameFrames(count, (done) => {
        balance();
        return afterEach && afterEach(done);
    });
    // Put points on the board as running points, so that the breakdown stays whole.
    const setScore = (player, value) => {
        const packed = (n) => (Math.floor(n / 10) % 10) * 16 + (n % 10);
        set("scoreHundreds", Math.floor(value / 100), player);
        set("score", packed(value % 100), player);
        poke(LABELS.earnedHigh + CONST.runAward + player, packed(Math.floor(value / 100)));
        poke(LABELS.earnedLow + CONST.runAward + player, packed(value % 100));
        for (const kind of [CONST.lootAward, CONST.huntAward, CONST.lostAward]) {
            poke(LABELS.earnedHigh + kind + player, 0);
            poke(LABELS.earnedLow + kind + player, 0);
        }
    };
    // Front-end dependent helpers. Re-point these when screens or modes change.
    // A null rival means two people, else a solo match against that computer player.
    const setMatch = (rival) => {
        poke(ZP.choice, rival === null ? 1 : 0);
        poke(ZP.rival, rival ?? 0);
        poke(LABELS.wins, [0, 0]);  // The fixtures belong to the first set of arenas.
        poke(LABELS.page, 0);
    };
    const press = (keys) => {
        joy2(keys);
        runGameFrames(1);
        joy2("");
        runGameFrames(1);
    };
    const startMatchByFire = () => press("fire");
    // Wait out the result, enter initials if asked and go back to the title.
    const leaveResult = () => {
        runGameFrames(CONST.resultWait + 1);
        for (let letter = 0; letter < 3 && peek(LABELS.entering); letter++) press("fire");
        press("up");
    };
    // Character screen row of the status screen as text.
    const screenRow = (y, base = 0x400) =>
        bytes(base + 40 * y, 40)
            .map((v) => String.fromCharCode(v < 32 ? v + 64 : v))
            .join("");
    // Image number shown by a sprite slot, from the pointer of the text screen's bank.
    const spriteImage = (slot) => peek(0x7f8 + slot) - LABELS.spriteGraphics / 64;
    const fieldPointer = (slot) => peek(0x87f8 + slot);
    // 0 player 1, 1 the opponent, 2 a draw; valid on the result screen.
    const matchWinner = (play) => {
        play();
        return peek(LABELS.winner);
    };
    const set = (name, value, player = 0) => poke(ZP[name] + player, value);
    const get = (name, player = 0) => peek(ZP[name] + player);
    const minY = 9;
    const maxY = 90;
    const wallBase = CONST.wallMap;
    const score = (p) =>
        100 * get("scoreHundreds", p) + 10 * (get("score", p) >> 4) + (get("score", p) & 15);
    // Read a head's logical field coordinates.
    const position = (p) => [get("playerX", p), get("playerY", p)];
    // Sprites of the match without the pop-up notice in slot 7.
    const sprites = () => peek(0xd015) & 0x7f;
    const row = (y) => screenRow(y);
    // Locate the byte containing a multicolour pixel pair.
    const bitmapAddress = (x, y) => 0xa000 + 320 * (y >> 2) + 8 * (x >> 2) + 2 * (y & 3);
    // Read the two-bit colour of a logical pixel.
    const bitmap = (x, y) => (peek(bitmapAddress(x, y)) >> (6 - 2 * (x & 3))) & 3;
    // Expected bitmap byte of a wall at a logical pixel, raster line 0 or 1 of it.
    const wallByte = (x, y, line) => {
        const charRow = y >> 2;
        const pattern = ((get("levelIndex") << 1) | (charRow & 1)) ^ 1;
        return peek(LABELS.wallPatterns + 16 * pattern + 2 * (2 * (y & 3) + line) + ((x >> 2) & 1));
    };
    // Read the padded wall tile map.
    const wallMap = () => bytes(wallBase, 240);
    // Check the four boundary corners of a head against the wall map.
    const fits = (walls, x, y) =>
        x >= 4 &&
        x <= 156 &&
        y >= minY &&
        y <= maxY &&
        [y - 3, y + 3].every((edge) =>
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
        const ys = bytes(LABELS.trailY + 128 * p, 128);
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
                    trail.push([peek(0xc000 + index), peek(LABELS.trailY + index)]);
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
                const address = bitmapAddress(x, y) - 0xa000;
                const shift = 6 - 2 * (x & 3);
                for (let line = 0; line < 2 && !mismatch; line++) {
                    const expected = wall ? (wallByte(x, y, line) >> shift) & 3
                        : a && b ? 1 + ((x ^ y) & 1) : a ? 1 : b ? 2 : 0;
                    const actual = (picture[address + line] >> shift) & 3;
                    if (actual !== expected) {
                        mismatch = `pixel ${x},${y} expected ${expected}, found ${actual}`;
                    }
                }
                if (mismatch) break;
            }
        }
        ok("field matches live segments " + sample, !invalid && !mismatch, [invalid, mismatch].filter(Boolean).join("; "));
        const spriteY = bytes(0xd000, 14);
        const enabled = sprites();
        // Each slot has one pointer per VIC bank: images 0..15 at $8000, 16..19 at $8800.
        const images = Array.from({ length: 7 }, (_, slot) => spriteImage(slot));
        const fieldPointers = Array.from({ length: 7 }, (_, slot) => fieldPointer(slot));
        let pointersAgree = true;
        let spriteIntrusions = false;
        for (let slot = 0; slot < 7; slot++) {
            if (!(enabled & (1 << slot))) continue;
            const image = images[slot];
            const field = image < 16 ? image : image + 16;
            const data = bytes(0x8000 + 64 * fieldPointers[slot], 63);
            pointersAgree &&= image >= 0 && image < 20 && fieldPointers[slot] === field &&
                data.join() === bytes(LABELS.spriteGraphics + 64 * image, 63).join();
            for (let line = 0; line < 21; line++) {
                const raster = spriteY[2 * slot + 1] + 1 + line;
                spriteIntrusions ||= (raster < 59 || raster >= 243) && data.slice(3 * line, 3 * line + 3).some(Boolean);
            }
        }
        ok("sprite pointers of both VIC banks show the same images " + sample, pointersAgree,
            images.join() + " / " + fieldPointers.join());
        const bottom = bytes(0x7c0, 40);
        const level = get("levelIndex");
        const centre = get("tagNotice") ? "TAG! " : null;
        ok(
            "field leaves the status rows intact " + sample,
            !spriteIntrusions &&
                row(0).slice(0, 8) === "PLAYER 1" &&
                bottom.slice(0, 6).join() === sprintBar(0).join() &&
                bottom.slice(34).join() === sprintBar(1).join() &&
                (centre ? row(24).slice(17, 22) === centre
                    : bottom.slice(17, 22).join() === [0, 1, 2, 3, 4].map((mark) =>
                        mark < level ? CONST.dotGlyph : mark === level ? CONST.starFullGlyph : 46).join()),
            row(0) + "|" + row(24) + "|" + bottom.slice(17, 22),
        );
    };
    const sprintBar = (player) => Array.from({ length: 6 }, (_, cell) =>
        CONST.barGlyph + Math.max(0, Math.min(8, get("sprintEnergy", player) - 8 * cell)));
    // Both names on top, each side's role below, the waiting chaser in grey.
    const checkRoles = (sample) => {
        const chaser = get("chaser");
        const roles = [row(24).slice(10, 16), row(24).slice(24, 30)];
        const colour = peek(0xd800 + 24 * 40 + (chaser ? 24 : 10)) & 15;
        ok("roles and names on the status rows " + sample,
            roles[chaser] === "CHASER" && roles[1 - chaser] === "RUNNER" &&
            colour === (get("headStart") ? 12 : 10) && row(0).slice(0, 8) === "PLAYER 1" &&
            row(0).slice(32) === (get("mode") ? "PLAYER 2" : rivalName(get("rival"))),
            row(0) + "|" + row(24) + " colour " + colour);
    };
    const rivalName = (rival) => bytes(LABELS.rivalNames + 8 * rival, 8)
        .map((v) => String.fromCharCode(v < 32 ? v + 64 : v))
        .join("");
    // Find the row of per-owner stamp coverage counts.
    const coverageRow = (p, y) => {
        const name = p ? "purple" : "green";
        return peek(LABELS[name + "Low"] + y) + 256 * peek(LABELS[name + "High"] + y);
    };
    // A fixture sets both representations. Movement and bites after setup use
    // the normal game loop, so the field and ring must stay in agreement.
    const fixture = (heads, trails, lengths = trails.map((trail) => trail.length), keepWalls = false) => {
        // Most fixtures use an empty field, so that they do not depend on a layout.
        if (!keepWalls) poke(wallBase, new Uint8Array(240));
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
                    for (let pair = 0; pair < 8; pair++) picture[address + pair] = wallByte(x, y + (pair >> 1), pair & 1);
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
            poke(LABELS.exhausted + p, 0);
            poke(LABELS.slideFlag + p, 0);
            poke(LABELS.ghostFreeze + p, 0);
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
                LABELS.trailY + 128 * p,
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
    // Remove pauses, scheduled transitions, the star and nearby gold from a fixture.
    const quiet = () => {
        for (const name of ["headStart", "tagNotice", "levelPause", "cutCount", "cutTail",
            "starTime", "starSearch"]) {
            set(name, 0);
        }
        set("tagArmed", 1);
        set("nextLevel", get("levelIndex"));
        set("levelElapsed", 1);
        set("framesToSecond", 50);
        set("goldPositionX", 144);
        set("goldPositionY", 84);
        set("goldPositionX", 145, 1);
        set("goldPositionY", 14, 1);
        set("goldPositionX", 0, 2);
        poke(LABELS.popupTime, 0);
        poke(LABELS.catchTime, 0);
        poke(LABELS.lossTime, 0);
        poke(LABELS.ghostRest, 250);  // Fixtures on later layouts stay unhaunted.
    };
    // Sit out the celebration of a catch.
    const celebrate = () => run(CONST.catchTicks + 1);
    // Advance to the expiry of the current match.
    const end = () => {
        poke(LABELS.catchTime, 0);
        set("levelPause", 0);
        set("levelIndex", 4);
        set("nextLevel", 4);
        set("levelElapsed", CONST.levelSeconds - 1);
        set("framesToSecond", 1);
        run(2);
    };
    // Start a match through the title: rival null for two players.
    const start = (rival = null) => {
        if (get("state") === 1) {
            end();
        }
        if (get("state") === 2) leaveResult();
        setMatch(rival);
        startMatchByFire();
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
    // Two short serpents at rest, player 1 running and player 2 chasing.
    const place = (first, second, keepWalls = false) => {
        set("chaser", 1);
        fixture([first, second], [repeat(8, first), repeat(8, second)], [8, 8], keepWalls);
    };
    const joy = (player) => (player ? joy1 : joy2);
    const release = () => {
        joy2("");
        joy1("");
    };
    // Earned points of one kind: 0 run, 2 gold, star and tails, 4 catches and bites, 6 losses.
    const earned = (kind, player) => {
        return 100 * bcd(peek(LABELS.earnedHigh + kind + player)) + bcd(peek(LABELS.earnedLow + kind + player));
    };
    const clearScores = () => {
        for (let p = 0; p < 2; p++) {
            set("score", 0, p);
            set("scoreHundreds", 0, p);
            set("survivalFrames", 0, p);
        }
        poke(LABELS.earnedLow, new Uint8Array(8));
        poke(LABELS.earnedHigh, new Uint8Array(8));
    };
        // Read VIC multicolour and individual sprite colours.
    const colours = () =>
        bytes(0xd025, 7)
            .map((value) => value & 15)
            .join();

    // The complete suite can exceed a bridge request's time limit. Each group
    // starts from the same title fixture and can also run on its own.
    // RULE_LEVEL (0..4) narrows the layout and corner groups to one layout.
    const group = typeof RULE_GROUP === "undefined" ? "all" : RULE_GROUP;
    const groups = ["all", "core", "movement", "scoring", "star", "layouts", "corners", "timing", "computer", "ghost", "catch", "boundaries", "contact"];
    if (!groups.includes(group)) {
        throw new Error("unknown rule group: " + group);
    }
    const levelList = typeof RULE_LEVEL === "undefined" ? [0, 1, 2, 3, 4] : [RULE_LEVEL];
    const selected = (name) => group === "all" || group === name;
    const playerColours = checkTitleAndStart();
    if (selected("core")) {
        checkGoldAndSurvival();
        checkBitesAndTags(playerColours);
        checkOverlappingTrails();
        checkSpriteImages();
        checkApproachTone();
        start();
        quiet();
        checkPadResponse(20);
    }
    if (selected("movement")) {
        checkSpeeds();
        checkWallSlide();
        checkSprintRules();
        checkExhaustion();
    }
    if (selected("scoring")) {
        checkDareRates();
        checkTailPayout();
        checkFinalDoubling();
        checkEffectPriorities();
        checkMatchResults();
    }
    if (selected("star")) checkStar();
    if (selected("layouts")) checkLevelLayouts();
    if (selected("corners")) checkCorners();
    if (selected("timing")) checkFrameTiming();
    if (selected("computer")) checkComputerDifficulty();
    if (selected("ghost")) checkGhost();
    if (selected("catch")) checkCatch();
    if (selected("boundaries")) checkBoundaries();
    if (selected("contact")) checkBiteContact();
    ok("score equals run plus loot plus hunt less lost at every tick", !unbalanced.length, unbalanced.join("; "));

    // Load another layout the way the match clock does and wait until the banner is gone.
    function loadLevel(level) {
        start();
        if (level) {
            set("nextLevel", level);
            run(CONST.bonusPauseFrames + 2);
        }
    }

    function checkGhost() {
        start();
        for (let level = 1; level <= 4; level++) {
            set("levelElapsed", CONST.levelSeconds - 1);
            set("framesToSecond", 1);
            run(1);
            ok("clock advances to layout " + (level + 1), get("levelIndex") === level);
            run(CONST.bonusPauseFrames + 1);
            ok("ghost visibility on layout " + (level + 1), sprites() === (level < 2 ? 31 : 63), sprites());
        }
        // A runner in one corner of the open field, the chaser far off, the ghost placed by hand.
        const haunt = (runner, level, ghost, at_ = [40, 40], rest = 0) => {
            const heads = [[144, 80], [144, 80]];
            heads[runner] = at_;
            set("levelIndex", level);
            set("nextLevel", level);
            set("chaser", 1 - runner);
            fixture(heads, heads.map((head) => repeat(8, head)));
            for (const [name, value] of [["ghostRest", rest], ["ghostFraction", 0], ["ghostX", ghost[0]],
                ["ghostY", ghost[1]], ["ghostHomeX", ghost[0]], ["ghostHomeY", ghost[1]]]) {
                poke(LABELS[name], value);
            }
        };
        const ghost = () => [peek(LABELS.ghostX), peek(LABELS.ghostY)];
        const speeds = bytes(LABELS.ghostSpeed, 5);
        ok("no ghost movement on the first two layouts, then ever faster, always slower than a walk",
            !speeds[0] && !speeds[1] && speeds[2] < speeds[3] && speeds[3] < speeds[4] &&
            speeds[4] < CONST.walkSpeed, speeds.join());
        for (const runner of [0, 1]) {
            for (const level of [2, 3, 4]) {
                for (const [from, direction] of [[[100, 70], [-1, -1]], [[10, 12], [1, 1]], [[100, 40], [-1, 0]]]) {
                    haunt(runner, level, from, [40, 40]);
                    run(40);
                    const moved = Math.floor((40 * speeds[level]) / 256);
                    const want = from.map((v, axis) => v + direction[axis] * moved);
                    ok("ghost drifts at " + speeds[level] + "/256 towards runner " + (runner + 1) + " from " + from,
                        ghost().join() === want.join(), ghost() + " expected " + want);
                }
            }
            haunt(runner, 1, [100, 70]);
            run(40);
            ok("the ghost does nothing on the second layout", ghost().join() === "100,70", ghost());
            haunt(runner, 3, [100, 70]);
            set("headStart", 100);
            run(40);
            ok("the ghost stands still during a lead", ghost().join() === "100,70", ghost());
            haunt(runner, 3, [100, 70], [40, 40], 90);
            poke(LABELS.ghostHomeX, 130);
            run(40);
            ok("a resting ghost goes home instead of hunting", ghost()[0] > 100 && peek(LABELS.ghostRest) === 50,
                [ghost(), peek(LABELS.ghostRest)]);
        }
        // The touch: within 6 units along both axes together, for runner and chaser alike.
        for (const runner of [0, 1]) {
            for (const victim of [0, 1]) {
                const head = victim === runner ? [40, 40] : [144, 80];
                for (const [dx, dy, hit] of [[6, 0, true], [-3, 3, true], [0, -6, true], [7, 0, false], [-4, -3, false]]) {
                    haunt(runner, 2, [head[0] + dx, head[1] + dy]);
                    // No step this tick, so the offset is what gets judged.
                    run(1);
                    const froze = peek(LABELS.ghostFreeze + victim);
                    ok("ghost at offset " + [dx, dy] + (hit ? " catches " : " misses ") + "player " + (victim + 1) +
                        " with runner " + (runner + 1), hit ? froze === CONST.gameFramesPerSecond &&
                        get("sprintEnergy", victim) === CONST.maxSprintEnergy / 2 &&
                        peek(LABELS.ghostRest) === 200 && peek(LABELS.ghostFreeze + 1 - victim) === 0
                        : froze === 0 && get("sprintEnergy", victim) === CONST.maxSprintEnergy,
                        [froze, get("sprintEnergy", victim), peek(LABELS.ghostRest)]);
                }
            }
            haunt(runner, 2, [40, 40], [40, 40], 30);
            run(20);
            ok("a resting ghost is harmless", !peek(LABELS.ghostFreeze + runner) &&
                get("sprintEnergy", runner) === CONST.maxSprintEnergy);
            haunt(runner, 2, [40, 40]);
            set("sprintEnergy", 7, runner);
            run(1);
            ok("the drain stops at zero", get("sprintEnergy", runner) === 0, get("sprintEnergy", runner));
            ok("it withdraws to the far side of the field",
                [peek(LABELS.ghostHomeX), peek(LABELS.ghostHomeY)].join() === [160 - 40, 108 - 40].join(),
                [peek(LABELS.ghostHomeX), peek(LABELS.ghostHomeY)]);
        }
        for (const runner of [0, 1]) {
            // One touch, then rest: the head stays where it is and is not frozen again.
            haunt(runner, 2, [40, 40]);
            run(1);
            poke(LABELS.ghostX, 40);
            poke(LABELS.ghostY, 40);
            poke(LABELS.ghostHomeX, 40);
            poke(LABELS.ghostHomeY, 40);
            run(CONST.gameFramesPerSecond + 5);
            ok("no second hit while it rests", !peek(LABELS.ghostFreeze + runner) &&
                get("sprintEnergy", runner) < CONST.maxSprintEnergy &&
                peek(LABELS.ghostRest) === CONST.ghostRestTicks - CONST.gameFramesPerSecond - 5,
                [peek(LABELS.ghostFreeze + runner), peek(LABELS.ghostRest)]);
            haunt(runner, 2, [40, 40]);
            set("headStart", 100);
            run(10);
            ok("a lead protects from the touch", !peek(LABELS.ghostFreeze + runner) &&
                get("sprintEnergy", runner) === CONST.maxSprintEnergy);
            // Dark while resting, its own colour while it hunts.
            const colours = (at_, ghostAt, rest) => {
                haunt(runner, 2, ghostAt, at_, rest);
                const seen = new Set();
                run(20, () => {
                    seen.add(peek(0xd02c) & 15);
                    poke(LABELS.ghostX, ghostAt[0]);
                    poke(LABELS.ghostY, ghostAt[1]);
                });
                return [...seen].sort((a, b) => a - b).join();
            };
            const calm = colours([40, 40], [120, 70], 0);
            ok("a hunting ghost far away keeps one colour", !calm.includes(",") && calm !== "11" && calm !== "1", calm);
            ok("a resting ghost is dark grey", colours([40, 40], [60, 40], 100) === "11", colours([40, 40], [60, 40], 100));
            const close = colours([40, 40], [60, 40], 0);
            ok("and so does one close by: it only has two looks", close === calm, close);
        }
        // Every layout starts with the ghost waiting in the middle.
        start();
        for (const level of [2, 3, 4]) {
            set("levelElapsed", CONST.levelSeconds - 1);
            set("framesToSecond", 1);
            set("levelIndex", level - 1);
            set("nextLevel", level - 1);
            poke(LABELS.ghostX, 10);
            poke(LABELS.ghostRest, 0);
            run(1);
            ok("layout " + (level + 1) + " starts with a resting ghost in the middle",
                peek(LABELS.ghostX) === 80 && peek(LABELS.ghostY) === 50 &&
                peek(LABELS.ghostRest) === CONST.ghostStartTicks,
                [peek(LABELS.ghostX), peek(LABELS.ghostY), peek(LABELS.ghostRest)]);
            run(CONST.bonusPauseFrames + 1);
        }
        // A catch stops the ghost too.
        haunt(0, 3, [100, 70]);
        poke(LABELS.ghostX, 100);
        set("chaser", 1);
        set("playerX", 65, 1);
        set("playerY", 40, 1);
        set("playerX", 60);
        set("playerY", 40);
        run(1);
        const held = [...ghost(), peek(LABELS.ghostRest), peek(LABELS.ghostFraction)].join();
        ok("the fixture makes a catch", peek(LABELS.catchTime) > 0);
        run(CONST.catchTicks);
        ok("a catch does not move the ghost",
            [...ghost(), peek(LABELS.ghostRest), peek(LABELS.ghostFraction)].join() === held, held + " / " + ghost());
        // A running rival flees from the ghost while it is the nearer danger and within its fear.
        const fear = bytes(LABELS.rivalFear, CONST.rivalCount);
        for (let rival = 0; rival < CONST.rivalCount; rival++) {
            start(rival);
            const flees = (distance) => {
                set("levelIndex", 3);
                set("nextLevel", 3);
                set("chaser", 0);
                const heads = [[12, 40], [90, 40]];
                fixture(heads, heads.map((head) => repeat(8, head)));
                set("computerControlled", 1, 1);
                for (const [name, value] of [["ghostRest", 0], ["ghostFraction", 0], ["ghostX", 90 + distance],
                    ["ghostY", 40], ["threatX", 0]]) {
                    poke(LABELS[name], value);
                }
                run(3);
                return Math.abs(peek(LABELS.threatX) - peek(LABELS.ghostX)) <= 2;
            };
            if (fear[rival]) {
                ok("rival " + rival + " flees from a ghost inside its fear " + fear[rival], flees(fear[rival] - 5));
            }
            ok("rival " + rival + " ignores a ghost beyond its fear " + fear[rival], !flees(fear[rival] + 8),
                [peek(LABELS.threatX), peek(LABELS.ghostX)]);
        }
        start();
        // The freeze blocks exactly 50 ticks of movement.
        for (const player of [0, 1]) {
            const other = 1 - player;
            haunt(player, 2, [16, 50], [16, 50]);
            const frozenStick = joy(player);
            const freeStick = joy(other);
            const remaining = () => peek(LABELS.ghostFreeze + player);
            run(1);
            set("movementFraction", 255, player);
            frozenStick("right fire");
            freeStick("left");
            run(3);
            freeStick("");
            ok("the freeze counts down", remaining() === 47 && get("sprintEnergy", player) === 24, remaining());
            ok("the other serpent can move", position(other)[0] < 144);
            run(46);
            ok("still frozen after 49 game ticks", remaining() === 1 && position(player).join() === "16,50");
            run(1);
            ok("movement is blocked for all 50 game ticks",
                remaining() === 0 && position(player).join() === "16,50" && get("sprintEnergy", player) === 24);
            run(1);
            frozenStick("");
            const x = 16 + Math.floor((255 + CONST.sprintSpeed) / 256);
            ok("movement resumes on the next game tick", position(player).join() === x + ",50" &&
                get("sprintEnergy", player) === 23, position(player));
        }
    }

    // Check the title, menu, sprite setup and status row.
    function checkTitleAndStart() {
        at(MAIN, () => true);
        videoRun(1500);
        ok("the title appears", cpu().pc === MAIN && get("state") === 0);
        start();
        ok(
            "two players, each with eight segments and two gold sprites",
            !get("computerControlled", 1) &&
                get("visibleLength") === 8 &&
                get("visibleLength", 1) === 8 &&
                sprites() === 31,
        );
        const pointers = [0, 1, 2, 3, 4].map(fieldPointer);
        ok(
            "bitmap sprite pointers address the ring and both gold pieces",
            pointers[2] === 13 && [pointers[3], pointers[4]].sort().join() === "14,15",
            pointers.join(),
        );
        const playerColours = colours();
        ok(
            "black and white shared with green, purple, red and yellow",
            playerColours === "0,1,5,4,10,7,7",
            playerColours,
        );
        checkRoles("in the two-player opening");
        checkField("at the first level start");
        start(2);
        set("computerControlled", 1);
        checkRoles("in the one-player opening");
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
        release();
        ok("serpents reach opposite field edges", position(0).join() === "4," + minY &&
            position(1).join() === "156," + maxY, [position(0), position(1)].join("/"));
        checkField("at opposite field edges");
        set("chaser", 0);
        run(2);
        checkField("with the chaser at the top edge");
        checkRoles("with player one chasing");
        start(2);
        set("chaser", 0);
        run(2);
        checkRoles("with the computer fleeing");
        start();
        return playerColours;
    }

    // Check gold growth, score awards and survival scoring.
    function checkGoldAndSurvival() {
        clearScores();
        set("goldPositionX", get("playerX"));
        set("goldPositionY", get("playerY"));
        run(1);
        ok(
            "gold pays five and grants four segments",
            score(0) === 5 && earned(2, 0) === 5 && get("serpentLength") === 12,
            [score(0), earned(2, 0), get("serpentLength")].join("/"),
        );
        ok("the points pop up in sprite 7", peek(LABELS.popupTime) === CONST.popupTicks &&
            (run(1), Boolean(peek(0xd015) & 128)), [peek(LABELS.popupTime), peek(0xd015)]);
        joy2("right");
        run(35);
        joy2("");
        run(10);
        ok("the pop-up leaves again", peek(LABELS.popupTime) === 0 && !(peek(0xd015) & 128));
        ok("gold growth appears at the tail as the runner moves", get("visibleLength") === 12);
        set("serpentLength", 63, 1);
        const cappedGold = score(1);
        set("goldPositionX", get("playerX", 1));
        set("goldPositionY", get("playerY", 1));
        run(1);
        ok(
            "chaser's gold caps the length and pays two",
            get("serpentLength", 1) === 64 && score(1) === cappedGold + 2,
        );
        set("goldPositionX", get("playerX", 1));
        set("goldPositionY", get("playerY", 1));
        run(1);
        ok(
            "gold still pays at the limit",
            get("serpentLength", 1) === 64 && score(1) === cappedGold + 4,
        );
        place([20, 40], [120, 40]);
        clearScores();
        set("survivalFrames", CONST.gameFramesPerSecond - 1);
        run(1);
        ok("one point per accumulated runner second", score(0) === 1 && score(1) === 0 &&
            earned(0, 0) === 1 && get("survivalFrames") === 0);
        for (const [dx, dy, hit] of [[3, 0, 1], [4, 0, 0], [0, -3, 1], [0, -4, 0], [-3, 3, 1], [-4, 3, 0]]) {
            place([20, 40], [120, 40]);
            clearScores();
            set("goldPositionX", 20 + dx);
            set("goldPositionY", 40 + dy);
            run(1);
            ok("gold contact at offset " + [dx, dy], score(0) === 5 * hit, score(0));
        }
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
                    score(1) - before === Math.ceil((8 - age) / 2),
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
            "a bite of 14 segments pays 7 and transfers them all",
            get("visibleLength") === 2 &&
                get("serpentLength", 1) === 62 &&
                score(1) - largeBiteScore === 7,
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
        run(1);
        ok("TAG appears between the roles and the field stays visible",
            row(24).slice(17, 22) === "TAG! " && bitmap(53, 33) === 1, row(24));
        celebrate();
        checkRoles("after the tag");
        checkField("during the tag lead");
        const time = row(0).slice(19, 21);
        const before = position(0).join();
        joy2("up");
        joy1("down");
        run(48);
        ok("only the new runner can move during the long lead",
            position(0).join() === before && position(1)[1] > 33 && get("headStart") === 126, [position(0), position(1), get("headStart")]);
        ok(
            "identity follows the player and the clock keeps running",
            colours() === playerColours &&
                (peek(0xd800) & 15) === 5 &&
                (peek(0xd800 + 32) & 15) === 4 &&
                /^\d{2}$/.test(time) &&
                /^\d{2}$/.test(row(0).slice(19, 21)),
            [colours(), time, row(0)],
        );
        joy1("");
        run(126);
        ok("TAG clears after a 175-tick lead", !get("headStart") && row(24).slice(17, 22) !== "TAG! " &&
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

    // Head images: five looks per expression, closed eyes and the ring.
    function checkSpriteImages() {
        const image = spriteImage;
        // Far apart: the runner looks where it went last, ahead once it has stood still.
        place([30, 40], [110, 40]);
        for (const [keys, look] of [["up", 1], ["down", 2], ["left", 3], ["right", 4]]) {
            joy2(keys);
            run(3);
            ok("calm runner looks " + keys, image(0) === look, image(0));
        }
        joy2("");
        run(30);
        ok("an idle runner looks ahead or blinks", image(0) === 0 || image(0) === 10, image(0));
        place([30, 40], [72, 40]);
        joy2("right");
        run(3);
        ok("a runner under a dare rate has wide eyes", get("dareRate") === 2 && image(0) === 9, image(0));
        joy2("");
        place([30, 40], [110, 40]);
        set("headStart", 100);
        run(3);
        ok("the waiting chaser closes its eyes and the ring shows the lead",
            image(1) === 10 && image(2) === 13, [image(1), image(2)]);
        set("headStart", 0);
        run(3);
        ok("the ring changes back after the lead", image(2) === 12, image(2));
        place([30, 40], [110, 40]);
        poke(LABELS.ghostFreeze, 50);
        const flashes = new Set();
        const looks = new Set();
        run(20, () => {
            flashes.add(peek(0xd027) & 15);
            looks.add(image(0));
        });
        ok("a frozen head closes its eyes and flashes", looks.has(10) && looks.size === 1 &&
            [...flashes].sort().join() === "3,5", [[...looks], [...flashes]].join("/"));
        poke(LABELS.ghostFreeze, 0);
    }

    // The hum target is a fixed function of the head gap.
    function checkApproachTone() {
        for (const gap of [130, 100, 99, 80, 40, 12]) {
            place([22, 20], [22 + gap, 20]);
            run(2);
            ok("approach tone level at gap " + gap,
                get("headGap") === gap && peek(LABELS.padLevel) === Math.max(0, CONST.approachRange - gap),
                [get("headGap"), peek(LABELS.padLevel)]);
        }
    }

    // Distance per tick is the Euclidean speed on every heading, for both players.
    function checkSpeeds() {
        ok("diagonal speeds are the straight speeds over the root of two",
            CONST.walkDiagonalSpeed === Math.round(CONST.walkSpeed / Math.SQRT2) &&
            CONST.sprintDiagonalSpeed === Math.round(CONST.sprintSpeed / Math.SQRT2) &&
            CONST.sprintSpeed > CONST.walkSpeed);
        start();
        const headings = [
            ["right", 1, 0, [20, 20]], ["left", -1, 0, [140, 20]], ["down", 0, 1, [30, 10]], ["up", 0, -1, [30, 88]],
            ["down right", 1, 1, [20, 10]], ["down left", -1, 1, [140, 10]],
            ["up right", 1, -1, [20, 89]], ["up left", -1, -1, [140, 89]],
        ];
        for (const sprint of [false, true]) {
            for (const [keys, dx, dy, from] of headings) {
                const diagonal = dx !== 0 && dy !== 0;
                const vertical = dx === 0;
                const ticks = vertical ? (sprint ? 64 : 100) : diagonal ? (sprint ? 92 : 128) : (sprint ? 96 : 128);
                const speed = sprint ? (diagonal ? CONST.sprintDiagonalSpeed : CONST.sprintSpeed)
                    : (diagonal ? CONST.walkDiagonalSpeed : CONST.walkSpeed);
                const expected = Math.floor((ticks * speed) / 256);
                for (const player of [0, 1]) {
                    const heads = [[84, 50], [84, 50]];
                    heads[player] = from;
                    place(heads[0], heads[1]);
                    joy(player)(keys + (sprint ? " fire" : ""));
                    run(ticks, () => {
                        set("sprintEnergy", 48, player);
                        set("levelElapsed", 1);
                    });
                    release();
                    const moved = [position(player)[0] - from[0], position(player)[1] - from[1]];
                    ok((sprint ? "sprint " : "walk ") + keys + ", player " + (player + 1) + ", " + ticks + " ticks",
                        moved[0] === dx * expected && moved[1] === dy * expected, moved.join() + " expected " + expected);
                    if (diagonal && player === 0) {
                        const straight = (ticks * (sprint ? CONST.sprintSpeed : CONST.walkSpeed)) / 256;
                        ok("diagonal covers the straight distance " + (sprint ? "sprinting " : "walking ") + keys,
                            Math.abs(Math.hypot(...moved) - straight) <= 1.5, [Math.hypot(...moved), straight]);
                    }
                }
            }
        }
    }

    // A diagonal against a flat limit keeps the straight speed from the second tick on.
    function checkWallSlide() {
        start();
        for (const [sprint, ticks] of [[false, 128], [true, 96]]) {
            place([10, minY], [120, 70]);
            joy2("up right" + (sprint ? " fire" : ""));
            run(ticks, () => {
                set("sprintEnergy", 48);
                set("levelElapsed", 1);
            });
            joy2("");
            const diagonal = sprint ? CONST.sprintDiagonalSpeed : CONST.walkDiagonalSpeed;
            const straight = sprint ? CONST.sprintSpeed : CONST.walkSpeed;
            const expected = Math.floor((diagonal + (ticks - 1) * straight) / 256);
            ok((sprint ? "sprinting" : "walking") + " along a limit uses the straight speed",
                position(0)[0] - 10 === expected && position(0)[1] === minY,
                position(0)[0] - 10 + " units, expected " + expected);
        }
    }

    function checkSprintRules() {
        start();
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
            const steps = Math.floor((expectedTicks * CONST.sprintSpeed) / 256);
            ok("both roles sprint equally and tire at length " + length,
                duration === expectedTicks && get("playerX") - 24 === steps &&
                get("playerX", 1) - 88 === steps, [duration, get("playerX") - 24]);
            checkField("with empty bars at length " + length);
            run(8);
            const after = Math.floor((expectedTicks * CONST.sprintSpeed + 8 * CONST.walkSpeed) / 256);
            ok("holding FIRE with no breath walks and breathes once in eight ticks at length " + length,
                get("playerX") - 24 === after && get("playerX", 1) - 88 === after &&
                get("sprintEnergy") === 1 && get("sprintEnergy", 1) === 1,
                [get("playerX") - 24, after, get("sprintEnergy")]);
            const before = [position(0), position(1)].join();
            joy2("fire");
            joy1("");
            run(32);
            ok("resting recharges one unit per four ticks even with FIRE held",
                get("sprintEnergy") === 9 && get("sprintEnergy", 1) === 9 &&
                before === [position(0), position(1)].join(), [get("sprintEnergy"), get("sprintEnergy", 1)]);
            checkField("with recharging bars at length " + length);
            joy2("");
        }
    }

    // An emptied bar only sprints again after FIRE has been let go.
    function checkExhaustion() {
        start();
        for (const player of [0, 1]) {
            const heads = [[20, 30], [20, 60]];
            place(heads[0], heads[1]);
            const stick = joy(player);
            const x = () => position(player)[0];
            set("sprintEnergy", 1, player);
            stick("right fire");
            run(2);
            ok("an empty bar marks player " + (player + 1) + " exhausted",
                peek(LABELS.exhausted + player) !== 0 && get("sprintEnergy", player) === 0);
            let from = x();
            set("movementFraction", 0, player);
            run(64);
            ok("held FIRE keeps walking while breath returns, player " + (player + 1),
                x() - from === Math.floor((64 * CONST.walkSpeed) / 256) && get("sprintEnergy", player) === 8,
                [x() - from, get("sprintEnergy", player)]);
            stick("right");
            run(1);
            ok("releasing FIRE ends exhaustion, player " + (player + 1), peek(LABELS.exhausted + player) === 0);
            set("sprintEnergy", 8, player);
            set("movementFraction", 0, player);
            from = x();
            stick("right fire");
            run(8);
            ok("a new press sprints again, player " + (player + 1),
                x() - from === Math.floor((8 * CONST.sprintSpeed) / 256) && get("sprintEnergy", player) === 0,
                [x() - from, get("sprintEnergy", player)]);
            release();
            set("sprintEnergy", 10, player);
            run(64);
            ok("rest returns one unit per four ticks, player " + (player + 1),
                get("sprintEnergy", player) === 26, get("sprintEnergy", player));
            stick("left");
            set("sprintEnergy", 10, player);
            run(64);
            release();
            ok("walking returns one unit per eight ticks, player " + (player + 1),
                get("sprintEnergy", player) === 18, get("sprintEnergy", player));
        }
    }

    // The runner's clock runs two or three times as fast near a free chaser.
    function checkDareRates() {
        start();
        const near = CONST.dareNearRange;
        const far = CONST.dareRange;
        const cases = [[near - 1, 4], [near, 2], [far - 1, 2], [far, 1], [10, 4], [120, 1]];
        const tick = (runner, gap) => {
            const heads = [];
            const dy = gap > 30 ? 13 : 3;
            heads[runner] = [40, 40];
            heads[1 - runner] = [40 + gap - dy, 40 + dy];
            fixture(heads, heads.map((head) => repeat(8, head)));
            set("chaser", 1 - runner);
            clearScores();
        };
        for (const runner of [0, 1]) {
            for (const [gap, rate] of cases) {
                tick(runner, gap);
                run(1);
                ok("runner " + (runner + 1) + " earns " + rate + " at gap " + gap,
                    get("headGap") === gap && get("dareRate") === rate && get("survivalFrames", runner) === rate &&
                    get("survivalFrames", 1 - runner) === 0,
                    [get("headGap"), get("dareRate"), get("survivalFrames", runner)]);
                run(2);
                const column = runner ? 31 : 7;
                const other = runner ? 7 : 31;
                const text = rate > 1 ? "X" + rate : "  ";
                ok("the HUD shows rate " + rate + " beside runner " + (runner + 1) + " at gap " + gap,
                    row(24).slice(column, column + 2) === text && row(24).slice(other, other + 2) === "  " &&
                    (rate === 1 || (peek(0xd800 + 24 * 40 + column) & 15) === 7),
                    row(24).slice(column, column + 2) + "/" + row(24).slice(other, other + 2));
            }
            tick(runner, 10);
            set("survivalFrames", 48, runner);
            run(1);
            ok("a fourfold tick carries its remainder, runner " + (runner + 1),
                score(runner) === 1 && get("survivalFrames", runner) === 2, get("survivalFrames", runner));
            tick(runner, 10);
            set("headStart", 100);
            run(1);
            ok("no dare bonus during the lead, runner " + (runner + 1),
                get("dareRate") === 1 && get("survivalFrames", runner) === 1);
            tick(runner, 10);
            poke(LABELS.ghostFreeze + 1 - runner, 10);
            run(1);
            ok("no dare bonus while the chaser is frozen, runner " + (runner + 1),
                get("dareRate") === 1 && get("survivalFrames", runner) === 1);
            tick(runner, 10);
            poke(LABELS.ghostFreeze + runner, 10);
            run(1);
            ok("a frozen runner still earns the dare rate, runner " + (runner + 1), get("dareRate") === 4);
        }
    }

    // Tails pay one point per two segments above eight at the end of a level, rounded up.
    function checkTailPayout() {
        for (const rival of [null, 1]) {
            for (const [first, second, paidFirst, paidSecond] of [[20, 64, 6, 28], [13, 9, 3, 1], [5, 30, 0, 11]]) {
                start(rival);
                set("computerControlled", 0, 1);
                place([20, 30], [120, 60]);
                clearScores();
                set("serpentLength", first);
                set("serpentLength", second, 1);
                set("nextLevel", 1);
                run(1);
                ok("tails of " + first + " and " + second + " pay " + paidFirst + " and " + paidSecond,
                    score(0) === paidFirst && score(1) === paidSecond && earned(2, 0) === paidFirst &&
                    earned(2, 1) === paidSecond, [score(0), score(1), earned(2, 0), earned(2, 1)]);
                ok("tails return to eight and the banner lasts longer",
                    get("serpentLength") === 8 && get("serpentLength", 1) === 8 &&
                    get("levelPause") === CONST.bonusPauseFrames,
                    [get("serpentLength"), get("serpentLength", 1), get("levelPause")]);
                const halted = () => [get("levelElapsed"), get("framesToSecond"), get("survivalFrames"),
                    get("survivalFrames", 1), score(0), score(1)].join();
                const before = halted();
                run(CONST.bonusPauseFrames - 1);
                ok("the clock and the runner's points stop behind the banner",
                    halted() === before && get("levelPause") === 1, before + " / " + halted());
                run(1);
                ok("play resumes after the bonus banner", get("levelPause") === 0 && get("levelIndex") === 1);
            }
        }
        start();
        end();
        leaveResult();
        setMatch(null);
        startMatchByFire();
        ok("a new match opens with the short pause", get("levelPause") === CONST.pauseFrames - 1 ||
            get("levelPause") === CONST.pauseFrames, get("levelPause"));
        run(52);
    }

    // Every award counts twice on the fifth level and only there.
    function checkFinalDoubling() {
        for (const level of [3, 4]) {
            const times = level === 4 ? 2 : 1;
            const at_ = " on level " + (level + 1);
            start();
            set("levelIndex", level);
            set("nextLevel", level);
            clearScores();
            place([20, 30], [120, 60]);
            set("survivalFrames", CONST.gameFramesPerSecond - 1);
            run(1);
            ok("survival pays " + times + at_, score(0) === times && earned(0, 0) === times, score(0));
            place([20, 30], [30, 30]);
            set("survivalFrames", CONST.gameFramesPerSecond - 3);
            run(1);
            ok("a fourfold dare tick still pays one point times " + times + at_,
                score(0) === 2 * times && earned(0, 0) === 2 * times, score(0));
            place([20, 30], [120, 60]);
            set("survivalFrames", 0);
            set("goldPositionX", 20);
            set("goldPositionY", 30);
            run(1);
            ok("gold pays " + 5 * times + at_, earned(2, 0) === 5 * times && score(0) === 7 * times, score(0));
            place([20, 30], [120, 60]);
            set("survivalFrames", 0);
            set("goldPositionX", 120, 2);
            set("goldPositionY", 60, 2);
            set("starTime", 100);
            run(1);
            ok("the star pays " + 10 * times + at_, earned(2, 1) === 10 * times && score(1) === 10 * times, score(1));
            contactFixture(68, 29);
            set("survivalFrames", 0);
            run(1);
            ok("a six-segment bite pays " + 3 * times + at_,
                earned(4, 1) === 3 * times && score(1) === 13 * times, [earned(4, 1), score(1)]);
            place([20, 30], [120, 60]);
            set("survivalFrames", 0);
            set("serpentLength", 20);
            set("serpentLength", 12, 1);
            const loot = [earned(2, 0), earned(2, 1)];
            if (level === 4) {
                end();
            } else {
                set("nextLevel", level + 1);
                run(1);
            }
            ok("tails pay " + times + " fold" + at_,
                earned(2, 0) - loot[0] === 6 * times && earned(2, 1) - loot[1] === 2 * times,
                [earned(2, 0) - loot[0], earned(2, 1) - loot[1]]);
            for (const player of [0, 1]) {
                const sum = earned(0, player) + earned(2, player) + earned(4, player) - earned(6, player);
                ok("breakdown of player " + (player + 1) + " adds up to the score" + at_,
                    sum === score(player), [sum, score(player)]);
            }
        }
        start();
        clearScores();
        set("levelIndex", 4);
        set("nextLevel", 4);
        place([20, 30], [120, 60]);
        setScore(0, 995);
        set("goldPositionX", 20);
        set("goldPositionY", 30);
        run(1);
        ok("scores clamp at 999", score(0) === 999, score(0));
    }

    // A new effect only replaces a sounding one of the same or lower priority.
    function checkEffectPriorities() {
        const head = () => {
            set("goldPositionX", 20);
            set("goldPositionY", 30);
        };
        const events = [
            ["dare", 0, () => { place([20, 30], [60, 30]); set("survivalFrames", CONST.gameFramesPerSecond - 2); }],
            ["near dare", 1, () => { place([20, 30], [30, 30]); set("survivalFrames", CONST.gameFramesPerSecond - 3); }],
            ["clock", 2, () => {
                place([20, 30], [120, 60]);
                set("levelElapsed", CONST.levelSeconds - CONST.warningSeconds - 1);
                set("framesToSecond", 1);
            }],
            ["star appears", 3, () => {
                place([20, 30], [120, 60]);
                set("starSearch", 1);
                poke(LABELS.starRating, 0);
                poke(LABELS.starTile, 45);
            }],
            ["level", 4, () => { place([20, 30], [120, 60]); set("nextLevel", get("levelIndex") + 1); }],
            ["gold", 5, () => { place([20, 30], [120, 60]); head(); }],
            ["bite", 6, () => contactFixture(68, 29)],
            ["star", 7, () => {
                place([20, 30], [120, 60]);
                set("goldPositionX", 20, 2);
                set("goldPositionY", 30, 2);
                set("starTime", 100);
            }],
            ["freeze", 8, () => {
                place([16, 50], [120, 60]);
                set("levelIndex", 2);
                set("nextLevel", 2);
                for (const [name, value] of [["ghostRest", 0], ["ghostFraction", 0], ["ghostX", 16], ["ghostY", 50],
                    ["ghostHomeX", 16], ["ghostHomeY", 50]]) {
                    poke(LABELS[name], value);
                }
            }],
            ["tag", 9, () => contactFixture(69, 33)],
        ];
        start();
        for (const [name, priority, prepare] of events) {
            for (const [sounding, wins] of [[priority + 1, false], [priority, true], [priority - 1, true]]) {
                if (sounding < 0) continue;
                // One match serves all cases; the fixtures restore the state they need.
                set("levelIndex", 0);
                prepare();
                if (priority > 1) set("survivalFrames", 0);
                if (priority > 1) set("survivalFrames", 0, 1);
                poke(LABELS.effectWait, 30);
                poke(LABELS.effectPriority, sounding);
                poke(LABELS.effectStep, 0);
                run(1);
                const got = [peek(LABELS.effectPriority), peek(LABELS.effectStep), peek(LABELS.effectWait)];
                ok(name + (wins ? " replaces " : " yields to ") + "priority " + sounding,
                    wins ? got[0] === priority && got[1] === peek(LABELS.effectStart + priority) + 4
                        : got[0] === sounding && got[1] === 0 && got[2] === 29, got);
            }
        }
    }

    // The star: two searches per level, a fair tile, a fixed life and its award.
    function checkStar() {
        start();
        for (const [seconds, searching] of [[13, false], [CONST.starFirstSecond, true], [15, false],
            [33, false], [CONST.starSecondSecond, true], [35, false]]) {
            place([20, 30], [120, 60]);
            set("levelElapsed", seconds - 1);
            set("framesToSecond", 1);
            run(1);
            ok("star search " + (searching ? "starts" : "stays off") + " at second " + seconds,
                get("starSearch") === (searching ? CONST.starSearchTries : 0), get("starSearch"));
        }
        const spots = [[[20, 14], [140, 14]], [[20, 14], [20, 80]], [[84, 16], [20, 80]], [[140, 80], [84, 16]],
            [[60, 80], [100, 14]], [[12, 50], [150, 40]]];
        spots.forEach(([first, second], index) => {
            loadLevel(0);
            place(first, second, true);
            set("randomSeed", 37 * index + 11);
            set("levelElapsed", CONST.starFirstSecond - 1);
            set("framesToSecond", 1);
            run(1);
            const from = peek(LABELS.goldTile);
            const walls = wallMap();
            const gold = [0, 1].map((p) => [get("goldPositionX", p), get("goldPositionY", p)]);
            const distance = (a, b) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]);
            let best;
            for (let k = 1; k <= CONST.starSearchTries; k++) {
                const tile = (from + k * CONST.tileStride) % CONST.tileCount;
                const centre = [8 * (tile % 20) + 4, 8 * Math.floor(tile / 20) + 8];
                if (walls[tile] || [first, second, ...gold].some((p) => distance(p, centre) < CONST.goldHeadClearance)) {
                    continue;
                }
                const unfair = Math.abs(distance(first, centre) - distance(second, centre));
                if (!best || unfair < best.unfair) best = { centre, unfair };
            }
            run(CONST.starSearchTries - 1);
            ok("no star before the last tile is rated " + index, get("goldPositionX", 2) === 0);
            run(1);
            const star = [get("goldPositionX", 2), get("goldPositionY", 2)];
            ok("the star takes the fairest rated tile " + index,
                best && star.join() === best.centre.join() && get("starTime") === CONST.starLifetime,
                star.join() + " expected " + (best && best.centre.join() + " unfairness " + best.unfair));
            const frame = get("frame");
            let ticks = 0;
            if (index < 2) {
                run(2 * CONST.starLifetime + 4, () => {
                    ticks++;
                    set("levelElapsed", 1);
                    return get("goldPositionX", 2) === 0;
                });
                ok("the star lasts two ticks per unit " + index,
                    ticks === 2 * CONST.starLifetime - (frame & 1), [ticks, frame]);
            }
        });
        start();
        place([20, 30], [120, 60]);
        for (const left of [CONST.starWarning + 20, CONST.starWarning, CONST.starWarning - 1,
            52, 51, 20, 8, 3]) {
            set("starTime", left);
            set("goldPositionX", 80, 2);
            set("goldPositionY", 48, 2);
            run(1);
            const visible = left >= CONST.starWarning || (left & 4) !== 0;
            ok("star sprite " + (visible ? "shown" : "hidden") + " with " + left + " units left",
                Boolean(peek(0xd015) & 64) === visible, peek(0xd015));
        }
        ok("the star sprite stands on its tile", peek(0xd00c) === ((2 * 80 + 12) & 255) && peek(0xd00d) === 2 * 48 + 41,
            [peek(0xd00c), peek(0xd00d)]);
        for (const player of [0, 1]) {
            for (const [dx, dy, hit] of [[3, -3, true], [4, 0, false], [0, 4, false]]) {
                const heads = [[20, 30], [120, 60]];
                place(heads[0], heads[1]);
                clearScores();
                set("sprintEnergy", 5, player);
                poke(LABELS.exhausted + player, 1);
                joy(player)("fire");
                set("goldPositionX", heads[player][0] + dx, 2);
                set("goldPositionY", heads[player][1] + dy, 2);
                set("starTime", 100);
                const goldCount = get("goldCount");
                run(1);
                release();
                const taken = score(player) === 10 && earned(2, player) === 10 && get("goldPositionX", 2) === 0 &&
                    get("starTime") === 0 && get("sprintEnergy", player) === CONST.maxSprintEnergy &&
                    peek(LABELS.exhausted + player) === 0;
                const missed = score(player) === 0 && get("goldPositionX", 2) !== 0;
                ok("player " + (player + 1) + (hit ? " takes" : " misses") + " the star at offset " + [dx, dy],
                    hit ? taken : missed, [score(player), get("sprintEnergy", player), get("starTime")]);
                ok("the star grows no tail and is not gold", get("serpentLength", player) === 8 &&
                    get("goldCount") === goldCount);
            }
        }
        place([20, 30], [120, 60]);
        clearScores();
        set("goldPositionX", 40, 2);
        set("goldPositionY", 30, 2);
        set("starTime", 1);
        run(2);
        ok("an expired star disappears", get("goldPositionX", 2) === 0 && get("starTime") === 0);
        set("playerX", 40);
        run(1);
        ok("an expired star pays nothing", score(0) === 0);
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
        const seenLayouts = new Set();
        for (const level of levelList) {
            start();
            if (level) {
                set("serpentLength", 64);
                set("serpentLength", 64, 1);
                set("nextLevel", level);
                run(1);
                ok(
                    "level " + (level + 1) + " opens behind the long banner",
                    get("levelPause") === CONST.bonusPauseFrames,
                );
                run(CONST.bonusPauseFrames + 1);
                ok(
                    "the new level starts with short tails",
                    get("serpentLength") === 8 &&
                        get("serpentLength", 1) === 8 &&
                        get("visibleLength") === 2 &&
                        get("visibleLength", 1) === 2,
                );
            }
            checkField("at level " + (level + 1) + " start");
            const walls = wallMap();
            seenLayouts.add(walls.join(""));
            ok("layout " + (level + 1) + " is mirrored", Array.from({ length: 220 }, (_, i) =>
                walls[i] === walls[i - (i % 20) + 19 - (i % 20)]).every(Boolean) && walls.some(Boolean));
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
            // Is any place where a head can stand close enough to collect from this point?
            const collectable = ([x, y]) => todo.some(([a, b]) =>
                Math.abs(a - x) <= CONST.goldContactRadius && Math.abs(b - y) <= CONST.goldContactRadius);
            const closed = [];
            for (let tile = 0; tile < CONST.tileCount; tile++) {
                const centre = [8 * (tile % 20) + 4, 8 * Math.floor(tile / 20) + 8];
                if (!walls[tile] && !collectable(centre)) closed.push(centre.join(":"));
            }
            ok("every open tile centre of level " + (level + 1) + " can be collected", !closed.length,
                closed.join(" "));
            const gold = [0, 1].map((p) => [get("goldPositionX", p), get("goldPositionY", p)]);
            ok(
                "two reachable, widely separated gold pieces in level " + (level + 1),
                gold.every(collectable) &&
                    Math.abs(gold[0][0] - gold[1][0]) + Math.abs(gold[0][1] - gold[1][1]) >= CONST.goldPieceClearance,
                gold.join("/"),
            );
            if (level === 0) {
                place([36, 12], [36, 40], true);
                joy2("down");
                joy1("up");
                run(75);
                ok(
                    "solid wall separates heads and prevents tags",
                    get("chaser") === 1 && get("playerY") === 16 && get("playerY", 1) === 31,
                    [position(0), position(1)].join("/"),
                );
                joy2("down right");
                joy1("");
                run(6);
                joy2("");
                ok(
                    "the blocked player can slide on the other axis",
                    get("playerX") > 36 && get("playerY") === 16,
                    position(0),
                );
            }
            // Rows above and below every layout are open, so full rings start there.
            const trail = (p) =>
                Array.from({ length: 64 }, (_, i) => [9 + (i % 43) * 3, (p ? 80 : 10) + Math.floor(i / 43) * 4]);
            const full = () => fixture(
                [
                    [36, 12],
                    [113, 80],
                ],
                [trail(0), trail(1)],
                [64, 64],
                true,
            );
            full();
            let safe = true;
            let samples = 0;
            let cuts = 0;
            run(3000, () => {
                if (samples++ % 11 === 0) {
                    joy2(randomKey());
                    joy1(randomKey());
                }
                set("levelElapsed", 1);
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
                        fits(walls, ...position(p)) &&
                        trail.every((segment) =>
                            footprint(segment).every(
                                ([x, y]) => y < 4 || y >= 92 || !walls[20 * ((y - 4) >> 3) + (x >> 3)],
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
                if (get("cutCount") || get("visibleLength") < 64 || get("visibleLength", 1) < 64) {
                    cuts++;
                    full();
                }
            });
            release();
            ok(
                "full-length bodies and heads stay clear of walls for 60 s in level " + (level + 1),
                safe && cuts < 30,
                "refills " + cuts,
            );
            place([84, 16], [84, 80], true);
            set("rival", 1);
            set("mode", 0);
            set("computerControlled", 1, 1);
            let chase = 0;
            run(850, () => {
                chase++;
                set("levelElapsed", 1);
                return get("chaser") === 0;
            });
            ok(
                "computer reaches a stationary player in level " + (level + 1),
                get("chaser") === 0,
                chase + " frames",
            );
            end();
        }
        if (levelList.length === 5) ok("the five layouts differ", seenLayouts.size === 5, seenLayouts.size);
    }

    // Push at every place beside an opening, at every place with none and into every corner.
    function checkCorners() {
        const directions = [["right", 1, 0], ["left", -1, 0], ["down", 0, 1], ["up", 0, -1]];
        for (const level of levelList) {
            loadLevel(level);
            const walls = wallMap();
            const free = (x, y) => fits(walls, x, y);
            const eased = [];
            const stuck = [];
            const corners = [];
            for (let y = minY; y <= maxY; y++) {
                for (let x = 4; x <= 156; x++) {
                    if (!free(x, y)) continue;
                    for (const [key, dx, dy] of directions) {
                        // Field limits are flat, only walls have openings.
                        if (free(x + dx, y + dy) || x + dx < 4 || x + dx > 156 || y + dy < minY || y + dy > maxY) {
                            continue;
                        }
                        const opening = (offset) => free(x + dx + Math.abs(dy) * offset, y + dy + Math.abs(dx) * offset);
                        const path = (offset) => Array.from({ length: Math.abs(offset) }, (_, i) => (i + 1) * Math.sign(offset))
                            .every((k) => free(x + Math.abs(dy) * k, y + Math.abs(dx) * k));
                        let side;
                        for (let n = 1; n <= 4 && !side; n++) {
                            side = [n, -n].find((offset) => opening(offset) && path(offset));
                        }
                        if (side) eased.push({ x, y, key, dx, dy, side });
                        else if ([5, -5].some((offset) => opening(offset) && path(offset))) stuck.push({ x, y, key });
                    }
                    for (const [vertical, dy] of [["up", -1], ["down", 1]]) {
                        for (const [horizontal, dx] of [["left", -1], ["right", 1]]) {
                            if (!free(x + dx, y) && !free(x, y + dy)) corners.push({ x, y, key: vertical + " " + horizontal });
                        }
                    }
                }
            }
            // A stride spreads the samples over the whole layout.
            const sample = (list, count) => list.filter((_, i) => i % Math.max(1, Math.ceil(list.length / count)) === 0);
            const push = ({ x, y, key }, ticks) => {
                set("playerX", x);
                set("playerY", y);
                set("movementFraction", 255);
                set("headStart", 100);
                set("levelElapsed", 1);
                set("goldPositionX", 0);
                set("goldPositionX", 0, 1);
                poke(LABELS.slideFlag, 0);
                joy2(key);
                run(ticks);
                joy2("");
                return position(0);
            };
            set("chaser", 1);
            const failed = [];
            const cases = sample(eased, 260);
            for (const spot of cases) {
                const [x, y] = push(spot, 9);
                if ((x - spot.x) * spot.dx + (y - spot.y) * spot.dy < 1 || !free(x, y)) {
                    failed.push([spot.x, spot.y, spot.key, "->", x, y].join(" "));
                }
            }
            ok("every approach within four units enters the passage, level " + (level + 1),
                eased.length > 0 && !failed.length,
                cases.length + " of " + eased.length + " places, " + failed.slice(0, 5).join("; "));
            const slid = [];
            const flat = sample(stuck, 50);
            for (const spot of flat) {
                const [x, y] = push(spot, 6);
                if (x !== spot.x || y !== spot.y) slid.push([spot.x, spot.y, spot.key, "->", x, y].join(" "));
            }
            ok("an opening five units away does not pull the head, level " + (level + 1), !slid.length,
                flat.length + " places, " + slid.slice(0, 5).join("; "));
            const turned = [];
            const held = sample(corners, 120);
            for (const spot of held) {
                const [x, y] = push(spot, 6);
                if (x !== spot.x || y !== spot.y) turned.push([spot.x, spot.y, spot.key, "->", x, y].join(" "));
            }
            ok("a real corner does not ease, level " + (level + 1), held.length > 0 && !turned.length,
                held.length + " corners, " + turned.slice(0, 5).join("; "));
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
        const stress = () => {
            fixture(
                [
                    [39, 18],
                    [116, 18],
                ],
                [stressTrail(0), stressTrail(1)],
                [64, 64],
                true,
            );
            set("computerControlled", 1);
        };
        set("chaser", 1);
        const lineCycles = get("videoStandard") ? 63 : 65;
        const frameLines = get("videoStandard") ? 312 : 263;
        const rasterLines = new Set();
        let peak = 0;
        let peakStage = 0;
        let qualifying = 0;
        let videoFrames = 0;
        const lostChange = [];
        const lostPlay = [];
        let lastTick = get("frame");
        let startedFull = false;
        at(LABELS.gameFrame, () => {
            startedFull = get("visibleLength") === 64 && get("visibleLength", 1) === 64;
            return false;
        });
        at(LABELS.kernalRasterIrq, (registers) => {
            rasterLines.add(registers.line);
            return false;
        });
        // The loop is back at main when a tick's work is done.
        at(MAIN, (registers) => {
            if (get("frame") !== lastTick && get("state") === 1) {
                lastTick = get("frame");
                const cycles = ((registers.line - 249 + frameLines) % frameLines) * lineCycles + registers.cycle;
                if (cycles > peak) {
                    peak = cycles;
                    peakStage = get("levelIndex");
                }
                if (startedFull) qualifying++;
            }
            return false;
        });
        // Stop early in a frame, far from line 249, so that each video frame holds one loop.
        const align = () => {
            at(LABELS.kernalRasterIrq, (registers) => registers.line < 100);
            videoRun(3);
            at(LABELS.kernalRasterIrq, (registers) => {
                rasterLines.add(registers.line);
                return false;
            });
        };
        const frames = (count, each) => {
            for (let i = 0; i < count; i++) {
                const before = get("videoFrame");
                videoRun(1);
                videoFrames++;
                const advanced = (get("videoFrame") - before) & 255;
                // The final tick draws the result screen and is not part of play.
                if (advanced !== 1 && get("state") === 1) {
                    // The tick that loads a level builds walls and banner; count it apart from play.
                    const change = get("levelPause") === CONST.bonusPauseFrames;
                    (change ? lostChange : lostPlay).push("L" + (get("levelIndex") + 1) + " pause " + get("levelPause") +
                        " star " + get("starSearch") + " s" + get("levelElapsed") + " +" + advanced);
                }
                if (each) each();
            }
        };
        align();
        for (let level = 0; level < 5; level++) {
            if (level) {
                set("nextLevel", level);
                frames(Math.ceil((CONST.bonusPauseFrames + 5) * 1.2));
            }
            stress();
            frames(320, () => {
                set("levelElapsed", 1);
                // Refill between roles if the stress case was cut.
                if (get("visibleLength") < 64 || get("visibleLength", 1) < 64) {
                    stress();
                }
            });
            // The star search, a pickup and the last seconds of a level.
            set("levelElapsed", CONST.starFirstSecond - 1);
            set("framesToSecond", 1);
            frames(CONST.starSearchTries + 15);
            set("goldPositionX", get("playerX"));
            set("goldPositionY", get("playerY"));
            set("levelElapsed", CONST.levelSeconds - 3);
            frames(60);
        }
        at(LABELS.gameFrame, null);
        at(LABELS.kernalRasterIrq, null);
        ok("no video frame is lost in play", !lostPlay.length,
            lostPlay.length + " of " + videoFrames + ": " + lostPlay.slice(0, 6).join(", "));
        // The tick that builds the next level takes longer, while the field stands still behind the banner.
        ok("a level change loses at most one video frame", lostChange.length <= 4 &&
            new Set(lostChange.map((text) => text.slice(0, 2))).size === lostChange.length,
            lostChange.length + ": " + lostChange.slice(0, 6).join(", "));
        ok(
            "both full-length computers fit in the measured raster budget",
            qualifying >= 600 && peak < lineCycles * frameLines && rasterLines.size >= 2,
            peak +
                " of " + lineCycles * frameLines + " cycles, " +
                qualifying +
                " frames, level " +
                (peakStage + 1) +
                ", raster " +
                [...rasterLines].join("/"),
        );
        at(MAIN, () => true);
        end();

        start(2);
        stress();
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
        const modes = typeof RULE_MODE === "undefined" ? [0, 4, 7] : [RULE_MODE];
        // A whole match needs more than one request on two standards: RULE_TICKS cuts it short.
        const limit = typeof RULE_TICKS === "undefined" ? 18000 : RULE_TICKS;
        for (const mode of modes) {
            start(mode);
            set("randomSeed", 0xa7);
            set("computerControlled", 1);
            const levels = new Set();
            const sprintRoles = new Set();
            let hunter = get("chaser");
            let frames = 0;
            let last = 0;
            const times = [];
            // One breakpoint per loop is far faster than stepping tick by tick.
            let lastTick = get("frame");
            at(MAIN, () => {
                if (get("frame") === lastTick) return false;
                lastTick = get("frame");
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
                return get("state") !== 1 || frames >= limit;
            });
            videoRun(limit + 5000);
            at(MAIN, () => true);
            roleSeries.push(times.join());
            if (limit >= 18000) ok("computer sprints as chaser and runner in mode " + mode, sprintRoles.size === 2,
                [...sprintRoles].join("/"));
            if (limit >= 18000) ok(
                "270-second match includes all five levels in mode " + mode,
                levels.size === 5 && Math.abs(frames - (CONST.pauseFrames + 4 * CONST.bonusPauseFrames +
                    5 * 50 * CONST.levelSeconds - 52 + (CONST.catchTicks + 1) * times.length)) <= CONST.catchTicks + 3,
                [frames, times.length + " catches"],
            );
            // Two heads that stick together re-tag every few seconds.
            const sorted = [...times].sort((a, b) => a - b);
            if (limit >= 18000) ok(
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
        // Meaningful only when all rivals ran in one request. Tables are checked in difficulty.js.
        if (modes.length === 3) ok("rivals change the role sequence", new Set(roleSeries).size === 3);
    }

    // Heads of the two serpents side by side, with the given player about to catch.
    function catchFixture(catcher, level = 0) {
        const heads = [[60, 40], [60, 40]];
        heads[1 - catcher] = [65, 40];
        set("levelIndex", level);
        set("nextLevel", level);
        fixture(heads, heads.map((head) => repeat(8, head)));
        set("chaser", catcher);
    }
    // The twelve letters that the game drew into its four sprite images, read back through its font.
    function catchMessage() {
        const images = bytes(0x8900, 256);
        const font = bytes(0x3800, 512);
        let text = "";
        for (let slot = 0; slot < 12; slot++) {
            const lines = [0, 1, 2, 3, 4, 5, 6].map((r) => images[64 * Math.floor(slot / 3) + 9 + (slot % 3) + 6 * r]);
            if (!lines.some(Boolean)) {
                text += " ";
                continue;
            }
            let found = "?";
            for (let code = 0; code < 64; code++) {
                if (lines.every((line, r) => font[8 * code + r] === line)) {
                    found = String.fromCharCode(code < 32 ? code + 64 : code);
                    break;
                }
            }
            text += found;
        }
        return text.trimEnd();
    }

    // The match stops for a moment after a catch.
    function checkCatch() {
        const catchPoints = points(CONST.catchPoints);
        const caughtPoints = points(CONST.caughtPoints);
        // CATCH_PART (1..3) runs one part of this group on a busy machine.
        const part = (number) => typeof CATCH_PART === "undefined" || CATCH_PART === number;
        if (part(1)) for (const catcher of [0, 1]) {
            const caught = 1 - catcher;
            const who = " by player " + (catcher + 1);
            start();
            catchFixture(catcher);
            clearScores();
            setScore(caught, 50);
            set("starTime", 100);
            set("goldPositionX", 100, 2);
            set("goldPositionY", 70, 2);
            run(1);
            ok("a catch starts the celebration" + who, peek(LABELS.catchTime) === CONST.catchTicks + 1 &&
                get("chaser") === caught && get("headStart") === CONST.tagHeadStart,
                [peek(LABELS.catchTime), get("chaser"), get("headStart")]);
            ok("the catcher gets " + catchPoints + " and the caught loses " + caughtPoints + who,
                score(catcher) === catchPoints && score(caught) === 50 - caughtPoints &&
                earned(4, catcher) === catchPoints && earned(6, caught) === caughtPoints,
                [score(0), score(1)]);
            const halted = () => JSON.stringify([position(0), position(1), bytes(ZP.trailHead, 2),
                bytes(ZP.sprintEnergy, 2), bytes(ZP.survivalFrames, 2), get("levelElapsed"), get("framesToSecond"),
                get("headStart"), get("starTime"), get("starSearch"), peek(LABELS.ghostRest), peek(LABELS.ghostX), peek(LABELS.ghostY), score(0), score(1),
                bytes(LABELS.earnedLow, 8), bytes(0xa000, 8000)]);
            const before = halted();
            // The new runner's gold lies under its head, and both sticks push.
            set("goldPositionX", get("playerX", caught));
            set("goldPositionY", get("playerY", caught));
            joy2("left fire");
            joy1("right fire");
            run(1);
            ok("the border flashes in the new chaser's colour" + who,
                (peek(0xd020) & 15) === (peek(LABELS.playerColours + caught) & 15), peek(0xd020) & 15);
            ok("letters use four double-size sprites and the popup sprite is hidden" + who,
                peek(0xd017) === 0xf0 && peek(0xd01d) === 0xf0 && (peek(0xd015) & 0xf0) === 0xf0 &&
                (peek(0xd015) & 8) === 0, [peek(0xd015), peek(0xd017), peek(0xd01d)]);
            run(CONST.catchTicks - 1);
            release();
            ok("nothing moves and no points change while the celebration runs" + who,
                halted() === before && peek(LABELS.catchTime) === 1, peek(LABELS.catchTime));
            ok("the border is dark again" + who, (peek(0xd020) & 15) === 0, peek(0xd020));
            const rows = [0, 2, 4, 6].map((n) => peek(0xd009 + n));
            ok("the letters stand in one line on screen" + who, new Set(rows).size === 1 && rows[0] > 50 &&
                rows[0] < 230, rows);
            set("goldPositionX", 144);
            set("goldPositionY", 84);
            run(1);
            ok("the celebration ends and the catch is announced" + who, peek(LABELS.catchTime) === 0 &&
                get("headStart") === CONST.tagHeadStart && peek(LABELS.popupTime) === CONST.popupTicks,
                [peek(LABELS.catchTime), get("headStart"), peek(LABELS.popupTime)]);
            run(2);
            ok("sprites are single size again and the lead runs" + who, peek(0xd017) === 0 && peek(0xd01d) === 0 &&
                get("headStart") === CONST.tagHeadStart - 2, [peek(0xd017), peek(0xd01d), get("headStart")]);
        }

        // A new runner who never moves off the chaser is caught again once the lead is over.
        if (part(1)) for (const catcher of [0, 1]) {
            start();
            catchFixture(catcher);
            clearScores();
            run(1);
            celebrate();
            ok("the lead starts with the heads still together", get("chaser") === 1 - catcher &&
                get("headStart") === CONST.tagHeadStart && get("tagNotice") === 1, get("headStart"));
            run(CONST.tagHeadStart - 1);
            ok("no second catch during the lead", get("chaser") === 1 - catcher && get("headStart") === 1 &&
                !peek(LABELS.catchTime), [get("chaser"), get("headStart")]);
            run(4);
            ok("a runner who stays on the chaser is caught again soon after the lead, by player " + (2 - catcher),
                get("chaser") === catcher && peek(LABELS.catchTime) > 0, [get("chaser"), peek(LABELS.catchTime)]);
            celebrate();
        }

        // The celebration and the lead earn no bonus, however close the heads are.
        if (part(2)) for (const catcher of [0, 1]) {
            start();
            catchFixture(catcher);
            clearScores();
            run(1);
            const seen = new Set([get("dareRate")]);
            run(CONST.catchTicks, () => {
                seen.add(get("dareRate"));
            });
            run(20, () => {
                seen.add(get("dareRate"));
            });
            run(2);
            ok("the runner's rate is 1 from the catch on, catcher " + (catcher + 1),
                [...seen].join() === "1" && !row(24).slice(7, 9).includes("X") && !row(24).slice(31, 33).includes("X"),
                [...seen].join() + " " + row(24));
            celebrate();
        }

        // Low letters stay above the lower head.
        if (part(2)) for (const [height, wanted] of [[30, 55], [60, 18]]) {
            start();
            catchFixture(0);
            set("playerY", height);
            set("playerY", height, 1);
            for (let p = 0; p < 2; p++) {
                poke(LABELS.trailY + 128 * p, new Uint8Array(8).fill(height));
            }
            run(30);
            ok("the letters stand at " + wanted + " when the heads are at " + height, peek(LABELS.catchY) === wanted,
                peek(LABELS.catchY));
            celebrate();
        }

        // The message for each case.
        const expect = (label, catcher, wanted, rival = null, demo = 0) => {
            start(rival);
            set("computerControlled", 0, 1);
            set("demo", demo);
            if (demo) poke(LABELS.demoTime + 1, 4);  // Else it ends at once.
            catchFixture(catcher);
            run(3);
            const text = catchMessage();
            ok("catch message " + label, text === wanted, text + " expected " + wanted);
            set("demo", 0);
            celebrate();
        };
        if (part(2)) {
            expect("two players, player 1 caught", 1, "P1 IS IT!");
            expect("two players, player 2 caught", 0, "P2 IS IT!");
            expect("solo, the person is caught", 1, "YOU'RE IT!", 0);
            expect("demonstration", 0, "P2 IS IT!", 0, 1);
            for (let rival = 0; rival < CONST.rivalCount; rival++) {
                expect("solo, the person catches rival " + rival, 0, "GOT " + rivalName(rival).trim() + "!", rival);
            }
        }
        if (!part(3)) return;

        // In the last second of a level the celebration holds the clock.
        start();
        catchFixture(0);
        clearScores();
        set("levelElapsed", CONST.levelSeconds - 1);
        set("framesToSecond", 2);
        run(1);
        celebrate();
        ok("a catch in the last second holds the level", get("levelIndex") === 0 && get("levelPause") === 0 &&
            score(0) === catchPoints, [get("levelIndex"), get("levelPause"), score(0)]);
        run(1);
        ok("the level ends on the tick after the celebration", get("levelIndex") === 1 &&
            get("levelPause") === CONST.bonusPauseFrames, [get("levelIndex"), get("levelPause")]);

        // The tick that ends a level and makes contact at once.
        start();
        catchFixture(0);
        clearScores();
        set("levelElapsed", CONST.levelSeconds - 1);
        set("framesToSecond", 1);
        run(1);
        const atEnd = [peek(LABELS.catchTime), get("levelIndex"), get("levelPause"), score(0)];
        run(CONST.catchTicks + CONST.bonusPauseFrames + 5);
        ok("contact on the level's last tick leaves a playable next level", get("levelIndex") === 1 &&
            get("levelPause") === 0 && peek(LABELS.catchTime) === 0 && peek(0xd017) === 0 && get("state") === 1,
            [atEnd, get("levelIndex"), get("levelPause"), peek(LABELS.catchTime)]);
        log("contact on the level's last tick: catchTime, level, pause, score " + atEnd.join());

        // Last level: everything twice. The match ends only after the celebration.
        for (const catcher of [0, 1]) {
            start();
            catchFixture(catcher, 4);
            clearScores();
            setScore(1 - catcher, 100);
            set("levelElapsed", CONST.levelSeconds - 1);
            set("framesToSecond", 2);
            run(1);
            ok("a catch on the last level pays " + 2 * catchPoints + " and costs " + 2 * caughtPoints,
                score(catcher) === 2 * catchPoints && score(1 - catcher) === 100 - 2 * caughtPoints, [score(0), score(1)]);
            celebrate();
            ok("the last level does not end during the celebration", get("state") === 1, get("state"));
            run(1);
            ok("the match ends after it with plain sprites and a dark border", get("state") === 2 &&
                peek(0xd017) === 0 && peek(0xd01d) === 0 && (peek(0xd020) & 15) === 0,
                [get("state"), peek(0xd017), peek(0xd020)]);
        }
        start();
    }

    // Losses stop at zero and record only what was taken; bites pay half their length, rounded up.
    function checkBoundaries() {
        const caughtPoints = points(CONST.caughtPoints);
        const catchPoints = points(CONST.catchPoints);
        const lossColumns = [14, 23];
        const levels = typeof RULE_LEVEL === "undefined" ? [0, 4] : [RULE_LEVEL];
        start();  // One match serves all cases; the fixtures restore what they need.
        for (const level of levels) {
            const times = level === 4 ? 2 : 1;
            for (const [index, before] of [0, 5, 9, 10, 19, 20, 100, 105, 200].entries()) {
                const catcher = index & 1;
                const caught = 1 - catcher;
                catchFixture(catcher, level);
                clearScores();
                setScore(caught, before);
                run(1);
                const taken = Math.min(before, times * caughtPoints);
                ok("caught with " + before + " points on level " + (level + 1) + " loses " + taken,
                    score(caught) === before - taken && earned(6, caught) === taken &&
                    score(catcher) === times * catchPoints, [score(caught), earned(6, caught), score(catcher)]);
                run(2);
                const notice = row(0).slice(lossColumns[caught], lossColumns[caught] + 3);
                ok("the loss stands beside the victim's score at " + before + " on level " + (level + 1),
                    notice === (taken ? "-" + String(taken).padStart(2, "0") : "   ") &&
                    row(0).slice(lossColumns[catcher], lossColumns[catcher] + 3) === "   ", notice);
                run(CONST.lossTicks);
                ok("the loss notice leaves again", row(0).slice(lossColumns[caught], lossColumns[caught] + 3) === "   ",
                    row(0));
                run(CONST.catchTicks);
            }
        }
        // Bites of n segments: the runner keeps two, and n more lie behind them.
        for (const level of levels) {
            const times = level === 4 ? 2 : 1;
            for (const [n, before] of [[1, 0], [1, 5], [2, 0], [3, 1], [3, 100], [4, 100], [7, 9], [16, 9],
                [17, 5], [17, 100], [21, 200], [22, 10]]) {
                const length = n + 2;
                const trail = Array.from({ length }, (_, i) => [74 - i * 3, 33]);
                set("levelIndex", level);
                set("nextLevel", level);
                set("chaser", 1);
                fixture([[74, 33], [68, 29]], [trail, repeat(8, [133, 67])], [length, 8]);
                clearScores();
                setScore(0, before);
                run(1);
                const pays = times * Math.ceil(n / 2);
                const taken = Math.min(before, pays);
                ok("a bite of " + n + " segments on level " + (level + 1) + " pays " + pays + ", the victim has " + before,
                    score(1) === pays && earned(4, 1) === pays && score(0) === before - taken &&
                    earned(6, 0) === taken && get("serpentLength") === 2 && get("serpentLength", 1) === 8 + n,
                    [score(1), score(0), earned(6, 0), get("serpentLength"), get("serpentLength", 1)]);
            }
        }
    }

    // The game reads contact out of the bitmap. Compare it with the pixels that the runner covers.
    function checkBiteContact() {
        const rows = CONST.headBitePairRows;
        const signed = (v) => (v > 127 ? v - 256 : v);
        const lefts = bytes(LABELS.headPairLeft, rows).map(signed);
        const rights = bytes(LABELS.headPairRight, rows);
        let seed = 7;
        const random = (n) => {
            seed = (seed * 75 + 74) % 65537;
            return seed % n;
        };
        let reached = false;
        start();
        at(LABELS.findBite, () => {
            reached = true;
            return false;
        });
        for (const runner of [0, 1]) {
            const chaser = 1 - runner;
            let wrong = [];
            const counts = { contact: 0, wall: 0, own: 0, clear: 0 };
            for (let sample = 0; sample < 90; sample++) {
                const walls = new Uint8Array(240);
                for (let i = 0; i < 9; i++) walls[20 * (3 + random(6)) + 3 + random(10)] = 1;
                const bodies = [[], []];
                const origin = [40 + random(40), 36 + random(30)];
                for (const p of [0, 1]) {
                    for (let i = 0; i < 6; i++) bodies[p].push([origin[0] - 14 + random(29), origin[1] - 10 + random(21)]);
                }
                // Serpents never lie on a wall: drop every wall tile under a body.
                for (const segment of bodies.flat()) {
                    for (const [x, y] of footprint(segment)) walls[20 * ((y - 4) >> 3) + (x >> 3)] = 0;
                }
                poke(wallBase, walls);
                // The runner's head stays far away, so that only its body can be touched.
                const heads = [[0, 0], [0, 0]];
                heads[runner] = [148, 84];
                heads[chaser] = origin;
                set("chaser", chaser);
                fixture(heads, bodies, [6, 6], true);
                const covered = [new Set(), new Set()];
                for (const p of [0, 1]) {
                    for (const segment of bodies[p]) {
                        for (const [x, y] of footprint(segment)) covered[p].add(160 * y + x);
                    }
                }
                let expected = false;
                let onWall = false;
                let onOwn = false;
                for (let line = 0; line < rows; line++) {
                    const y = origin[1] - CONST.headBiteFirstPairRow + line;
                    for (let x = origin[0] + lefts[line]; x <= origin[0] + rights[line]; x++) {
                        const key = 160 * y + x;
                        const wall = y >= 4 && y < 92 && walls[20 * ((y - 4) >> 3) + (x >> 3)];
                        onWall ||= Boolean(wall);
                        onOwn ||= covered[chaser].has(key);
                        if (wall || !covered[runner].has(key)) continue;
                        // Where both bodies lie, the two colours alternate.
                        if (!covered[chaser].has(key) || 1 + ((x ^ y) & 1) === runner + 1) expected = true;
                    }
                }
                counts.contact += expected;
                counts.wall += !expected && onWall;
                counts.own += !expected && onOwn;
                counts.clear += !expected && !onWall && !onOwn;
                reached = false;
                run(1);
                if (reached !== expected) wrong.push(`sample ${sample} head ${origin} expected ${expected}`);
            }
            ok("bite contact of player " + (chaser + 1) + " agrees with the pixel model", !wrong.length,
                wrong.length + ": " + wrong.slice(0, 4).join("; "));
            ok("the samples cover contact, wall and own ink for player " + (chaser + 1),
                counts.contact > 10 && counts.wall >= 3 && counts.own >= 3, JSON.stringify(counts));
        }
        at(LABELS.findBite, null);
    }

    // Check expiry during pauses, ties and score ordering.
    function checkMatchResults() {
        start();
        contactFixture(69, 33);
        run(1);
        ok("tag lead is active before expiring", get("tagNotice") === 1 && get("headStart") === 175);
        setScore(0, 20);
        setScore(1, 20);
        const drawn = matchWinner(end);
        ok(
            "time ends during the tag lead and can produce a draw",
            get("state") === 2 && get("tagNotice") > 0 && score(0) === 20 && score(1) === 20 && drawn === 2,
            [score(0), score(1), drawn],
        );
        start();
        place([20, 30], [120, 60]);
        clearScores();
        setScore(0, 100);
        setScore(1, 99);
        const first = matchWinner(end);
        ok(
            "higher score wins across the hundreds boundary",
            get("state") === 2 && score(0) === 100 && score(1) === 99 && first === 0,
            [score(0), score(1), first],
        );
        start(1);
        place([20, 30], [120, 60]);
        clearScores();
        setScore(1, 11);
        const second = matchWinner(end);
        ok("the computer can win", get("state") === 2 && score(1) === 11 && second === 1, second);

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
        at(MAIN, () => true);
    }
}

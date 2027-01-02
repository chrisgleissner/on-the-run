// Runs in C64 Bridge through tools/bridge.mjs, which supplies the labels.
const extended = "roundIndex" in ZP;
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
    // 300 video frames: 300 ticks on PAL. NTSC averages five in six, a little less when a tick runs long.
    ok("PAL and NTSC advance at about 50 logical ticks per nominal second",
        peek(0x02a6) ? logicalTicks === 44 : logicalTicks >= 243 && logicalTicks <= 251, logicalTicks);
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
    poke(LABELS.musicOn, 0);  // The hum sounds without music only.
    poke(LABELS.jingleTime, 0);  // This fixture cuts the banner short, and the intro would still sound.
    const levels = [130, 80, 40, 12, 130].map(atDistance);
    ok("approach tone is silent far away and grows as the heads close",
        levels[0] === 0 && levels[1] > 0 && levels[2] > levels[1] && levels[3] > levels[2] &&
        levels[4] === 0, levels.join("/"));
}

function extendedRules() {
    const run = (count, afterEach) => runGameFrames(count, afterEach);
    const bcd = (value) => 10 * (value >> 4) + (value & 15);
    const packed = (n) => (Math.floor(n / 10) % 10) * 16 + (n % 10);
    // Points are stored in tens: two packed decimal digits and two more for the thousands.
    const setScore = (player, points) => {
        set("scoreHundreds", packed(Math.floor(points / 1000)), player);
        set("score", packed(Math.floor(points / 10) % 100), player);
    };
    // Front-end dependent helpers. Re-point these when screens or modes change.
    // A null rival means two people, else a solo match against that computer player.
    const setMatch = (rival) => {
        poke(ZP.choice, rival === null ? 1 : 0);
        poke(ZP.rival, rival ?? 0);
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
        for (let letter = 0; letter < 8 && peek(LABELS.entering); letter++) press("fire");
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
    const score = (p) => 10 * (100 * bcd(get("scoreHundreds", p)) + bcd(get("score", p)));
    // Read a head's logical field coordinates.
    const position = (p) => [get("playerX", p), get("playerY", p)];
    // Sprites of the match without the pop-up notice in slot 7.
    const sprites = () => peek(0xd015) & 0x7f;
    const row = (y) => screenRow(y);
    // Locate the byte containing a multicolour pixel pair.
    const bitmapAddress = (x, y) => 0xa000 + 320 * (y >> 2) + 8 * (x >> 2) + 2 * (y & 3);
    // Read the two-bit colour of a logical pixel.
    const bitmap = (x, y) => (peek(bitmapAddress(x, y)) >> (6 - 2 * (x & 3))) & 3;
    // Floor and walls of the current arena as the game paints them, built from its theme.
    const background = (walls) => {
        const theme = bytes(LABELS.themeBuffer, CONST.themeSize);
        const shapes = bytes(LABELS.shapeOffset, 8);
        const wall = (t) => (t >= 0 && t < 220 && walls[t] ? 1 : 0);
        const picture = new Uint8Array(8000);
        for (let t = 0; t < 220; t++) {
            const corner = 320 * (1 + 2 * Math.floor(t / 20)) + 16 * (t % 20);
            [[-1, -20], [1, -20], [-1, 20], [1, 20]].forEach(([side, level], quarter) => {
                const shape = 4 * wall(t + level) + 2 * wall(t + side) + wall(t + level + side);
                const from = walls[t] ? shapes[shape] + 40 * quarter : 160 + 8 * quarter;
                picture.set(theme.slice(from, from + 8), corner + 320 * (quarter >> 1) + 8 * (quarter & 1));
            });
        }
        return picture;
    };
    // Serpent ink. The floor uses only the values 0 and 3.
    const ink = (x, y) => [1, 2].includes(bitmap(x, y));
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
    // A stamp covers four by three pixels. Of the last stamp of a trail only a part may be left.
    const footprint = ([x, y], [left, top, width, height] = [0, 0, 4, 3]) =>
        Array.from({ length: width * height }, (_, i) =>
            [x - 2 + left + (i % width), y - 1 + top + Math.floor(i / width)]);
    const restOf = (slot) => ["restLeft", "restTop", "restWidth", "restHeight"].map((name) => peek(LABELS[name] + slot));
    // All pixels of a serpent: its live trail and its part of a tail that is being cut.
    const bodyPixels = (p) => {
        const trail = liveTrail(p);
        const pixels = trail.flatMap((segment, i) =>
            i === trail.length - 1 ? footprint(segment, restOf(p)) : footprint(segment));
        if (get("cutPlayer") === p) {
            for (let i = 0; i < get("cutCount"); i++) {
                const index = p * 128 + ((get("cutTail") + i) & 127);
                const segment = [peek(0xc000 + index), peek(LABELS.trailY + index)];
                pixels.push(...(i ? footprint(segment) : footprint(segment, restOf(2))));
            }
        }
        return pixels;
    };
    // The look of a body depends only on its finished shape: a pixel with a gap in both directions is an outer
    // corner and stays empty, one without a neighbour above or to the left is light. In the cells of the other
    // serpent the light would have the wrong colour, so there it is left out.
    const lightColour = (p) => {
        const light = peek(LABELS.lightOf + (peek(LABELS.playerColours + p) & 15));
        return light !== (peek(LABELS.arenaLight) & 15) ? light : light === 1 ? 15 : 1;
    };
    const lookOf = (masks, x, y, colour, lights) => {
        const looks = [0, 1].map((p) => {
            const at_ = (dx, dy) => x + dx >= 0 && x + dx < 160 && masks[p][160 * (y + dy) + x + dx];
            if (!at_(0, 0)) return null;
            if (!(at_(0, -1) && at_(0, 1)) && !(at_(-1, 0) && at_(1, 0))) return 0;
            return !(at_(0, -1) && at_(-1, 0)) && colour === lights[p] ? 3 : p + 1;
        });
        return looks[0] && looks[1] ? 1 + ((x ^ y) & 1) : looks[0] || looks[1] || (looks[0] ?? looks[1]);
    };
    const finishPainting = () => {
        for (let w = 0; w < CONST.windowCount; w++) {
            if (peek(LABELS.windowRight + w)) call(LABELS.paintWindow, { x: w });
        }
    };
    const cellOf = ([x, y]) => 40 * (y >> 2) + (x >> 2);
    const touchedCells = () => new Set([0, 1].flatMap((p) =>
        liveTrail(p).flatMap((segment) => footprint(segment)).concat(bodyPixels(p)).map(cellOf)));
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
    // Compare the picture with the live rings, pending cuts and the painted arena.
    const fieldMismatch = (from = 0, to = 96) => {
        finishPainting();
        const masks = [new Uint8Array(16000), new Uint8Array(16000)];
        const colours = bytes(0xd800, 1000).map((value) => value & 15);
        const lights = [lightColour(0), lightColour(1)];
        const walls = wallMap();
        for (let p = 0; p < 2; p++) {
            for (const [x, y] of bodyPixels(p)) masks[p][160 * y + x] = 1;
        }
        const picture = bytes(0xa000, 8000);
        const under = background(walls);
        // The cells of a serpent show no floor. Near a part of a stamp both are right.
        const touched = touchedCells();
        let mismatch;
        for (let y = from; y < to && !mismatch; y++) {
            for (let x = 0; x < 160 && !mismatch; x++) {
                const a = masks[0][160 * y + x];
                const b = masks[1][160 * y + x];
                const address = bitmapAddress(x, y) - 0xa000;
                const shift = 6 - 2 * (x & 3);
                for (let line = 0; line < 2 && !mismatch; line++) {
                    const expected = a || b ? lookOf(masks, x, y, colours[40 * (y >> 2) + (x >> 2)], lights)
                        : (under[address + line] >> shift) & 3;
                    const actual = (picture[address + line] >> shift) & 3;
                    const bare = !a && !b && !actual && touched.has(40 * (y >> 2) + (x >> 2));
                    if (actual !== expected && !bare) {
                        mismatch = `pixel ${x},${y} expected ${expected}, found ${actual}`;
                    }
                }
            }
        }
        return mismatch;
    };
    // Rebuild the displayed field from the live rings, pending cuts and the painted arena.
    const checkField = (sample) => {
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
                if (x < 4 || x > 156 || y < minY || y > maxY) invalid = `player ${p + 1} segment at ${x},${y}`;
            }
        }
        const mismatch = fieldMismatch();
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
            // A burst borrows a sprite and shows its own images.
            if (peek(LABELS.burstTime) && slot === peek(LABELS.burstSprite)) continue;
            const image = images[slot];
            const field = image < 16 ? image : image + 16;
            const data = bytes(0x8000 + 64 * fieldPointers[slot], 63);
            // From 14 on the images are animated, and only the bank in use gets the next step.
            pointersAgree &&= image >= 14 || (image >= 0 && fieldPointers[slot] === field &&
                data.join() === bytes(LABELS.spriteGraphics + 64 * image, 63).join());
            for (let line = 0; line < 21; line++) {
                const raster = spriteY[2 * slot + 1] + 1 + line;
                spriteIntrusions ||= (raster < 59 || raster >= 243) && data.slice(3 * line, 3 * line + 3).some(Boolean);
            }
        }
        ok("sprite pointers of both VIC banks show the same images " + sample, pointersAgree,
            images.join() + " / " + fieldPointers.join());
        const bottom = bytes(0x7c0, 40);
        ok(
            "field leaves the status rows intact " + sample,
            !spriteIntrusions &&
                row(0).slice(0, 8) === "PLAYER 1" &&
                bottom.slice(0, 6).join() === sprintBar(0).join() &&
                bottom.slice(34).join() === sprintBar(1).join() &&
                centre() === wantedCentre(),
            row(0) + "|" + row(24) + "|" + centre() + " wanted " + wantedCentre(),
        );
    };
    const sprintBar = (player) => Array.from({ length: 6 }, (_, cell) =>
        CONST.barGlyph + Math.max(0, Math.min(8, get("sprintEnergy", player) - 8 * cell)));
    // The middle of the lower row: the hearts against the computer, else the round of ten.
    const centre = () => bytes(0x7c0 + 17, 5).join();
    const wantedCentre = () => {
        const code = (text) => [...text].map((c) => c.charCodeAt(0));
        if (get("mode")) {
            const round = peek(LABELS.round);
            return code((round > 15 ? String(round >> 4) : " ") + (round & 15) + "/10").join();
        }
        return [32, ...[0, 1, 2].map((x) => (x < get("lives") ? CONST.heartGlyph : CONST.dotGlyph)), 32].join();
    };
    // Both names on top, each side's role below, the waiting chaser in grey.
    const checkRoles = (sample) => {
        const chaser = get("chaser");
        const roles = [row(24).slice(10, 16), row(24).slice(24, 30)];
        const colour = peek(0xd800 + 24 * 40 + (chaser ? 24 : 10)) & 15;
        const right = get("mode") ? row(0).slice(32) === "PLAYER 2"
            : row(0).slice(23, 29) === "ROUND " && Number(row(0).slice(29, 31)) === bcd(peek(LABELS.round));
        ok("roles and names on the status rows " + sample,
            roles[chaser] === "CHASER" && roles[1 - chaser] === "RUNNER" &&
            colour === (get("headStart") ? 12 : 10) && row(0).slice(0, 8) === "PLAYER 1" && right,
            row(0) + "|" + row(24) + " colour " + colour);
    };
    const rivalName = (rival) => bytes(LABELS.rivalNames + 8 * rival, 8)
        .map((v) => String.fromCharCode(v < 32 ? v + 64 : v))
        .join("");
    // Half a byte per pixel counts the stamps of both players, two bits each. Three means three or more.
    const coverageRow = (y) => peek(LABELS.coverageLow + y) + 256 * peek(LABELS.coverageHigh + y);
    // A fixture sets both representations. Movement and bites after setup use
    // the normal game loop, so the field and ring must stay in agreement.
    const fixture = (heads, trails, lengths = trails.map((trail) => trail.length), keepWalls = false) => {
        // Most fixtures use an empty field, so that they do not depend on a layout.
        if (!keepWalls) poke(wallBase, new Uint8Array(240));
        const picture = background(wallMap());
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
            [0, 0, 4, 3].forEach((value, i) => poke(LABELS[["restLeft", "restTop", "restWidth", "restHeight"][i]] + p, value));
            set("movementFraction", 0, p);
            poke(LABELS.exhausted + p, 0);
            poke(LABELS.slideFlag + p, 0);
            poke(LABELS.ghostFreeze + p, 0);
            set("sprintEnergy", 48, p);
            set("breathDebt", 0, p);
            poke(0xc000 + 128 * p, trail.slice().reverse().map((point) => point[0]));
            poke(LABELS.trailY + 128 * p, trail.slice().reverse().map((point) => point[1]));
            for (const segment of trail) {
                for (const [x, y] of footprint(segment)) {
                    masks[p][160 * y + x]++;
                }
            }
        }
        // The cells of a serpent are lit and show no floor.
        const lights = [lightColour(0), lightColour(1)];
        const cells = trails.map((trail) => new Set(trail.flatMap((segment) => footprint(segment)).map(cellOf)));
        const colours = new Map();
        [1, 0].forEach((p) => cells[p].forEach((cell) => colours.set(cell, lights[p])));
        colours.forEach((colour, cell) => {
            picture.fill(0, 8 * cell, 8 * cell + 8);
            poke(0xd800 + cell, colour);
        });
        poke(LABELS.windowRight, new Uint8Array(CONST.windowCount));
        for (let y = minY - 1; y <= maxY + 1; y++) {
            const counts = new Uint8Array(80);
            for (let x = 0; x < 160; x++) {
                const a = masks[0][160 * y + x];
                const b = masks[1][160 * y + x];
                counts[x >> 1] |= (Math.min(a, 3) | (Math.min(b, 3) << 2)) << (4 * (x & 1));
                if (!a && !b) {
                    continue;
                }
                const value = lookOf(masks, x, y, colours.get(cellOf([x, y])), lights);
                const address = bitmapAddress(x, y) - 0xa000;
                const shift = 6 - 2 * (x & 3);
                for (let line = 0; line < 2; line++) {
                    picture[address + line] = (picture[address + line] & ~(3 << shift)) | (value << shift);
                }
            }
            poke(coverageRow(y), counts);
        }
        poke(0xa000, picture);
        quiet();
    };
    // Remove pauses, scheduled transitions, the star and nearby gold from a fixture.
    const quiet = () => {
        for (const name of ["headStart", "levelPause", "cutCount", "cutTail", "starTime", "starSearch", "turn",
            "paused"]) {
            set(name, 0);
        }
        set("tagArmed", 1);
        set("lives", 3);
        set("levelElapsed", 1);
        set("turnLimit", 30);
        set("framesToSecond", 50);
        set("goldPositionX", 144);
        set("goldPositionY", 84);
        set("goldPositionX", 145, 1);
        set("goldPositionY", 14, 1);
        set("goldPositionX", 0, 2);
        poke(LABELS.popupTime, 0);
        poke(LABELS.catchTime, 0);
        poke(LABELS.fieldShake, 0);
        poke(LABELS.revealColumn, 20);
        poke(LABELS.ghostRest, 250);  // Fixtures in later rounds stay unhaunted.
        poke(LABELS.statusNames, 0);  // Draw both status rows afresh.
        poke(LABELS.statusCache, 255);
    };
    // Sit out the celebration of a decided turn.
    const celebrate = () => run(CONST.celebrationTicks + 1);
    // Reach the result screen: the last life, or the last round of two people.
    const end = () => {
        set("paused", 0);
        set("levelPause", 0);
        set("demo", 0);
        if (get("mode")) {
            set("roundIndex", CONST.roundsForTwo - 1);
            set("turn", 1);
        } else {
            set("lives", 0);
        }
        poke(LABELS.catchTime, 1);
        run(1);
    };
    // Let the running turn be the second of its round and finish its celebration.
    const nextRound = () => {
        set("paused", 0);
        set("levelPause", 0);
        set("turn", 1);
        // A decided turn swaps the roles, which is what redraws the status rows. This skips it.
        poke(LABELS.statusCache, 255);
        poke(LABELS.catchTime, 1);
        run(1);
    };
    // Go to the given tick after the reveal. The screen before a round is cut from five seconds to what the
    // drawing of the field needs; flow.js and the group "rounds" check its real length.
    const passBanner = (ticks) => {
        run(1);
        set("levelPause", 89);
        run(89 + CONST.screenColumns / 2 + ticks);
    };
    // Start a match through the title: rival null for two players. Wait for the banner and the reveal.
    const start = (rival = null) => {
        if (get("state") === 1) {
            end();
        }
        if (get("state") === 2) leaveResult();
        setMatch(rival);
        startMatchByFire();
        passBanner(2);
    };
    // Play a given arena the way a new round loads it. Against the computer the rival stays.
    const loadArena = (arena, rival = null) => {
        start(rival);
        const before = rival === null ? 0 : 2 * rival;
        set("roundIndex", before);
        poke(LABELS.round, packed(before + 1));
        poke(LABELS.arenaStart, (arena + CONST.arenaCount - before - 1) % CONST.arenaCount);
        nextRound();
        passBanner(1);
    };
    // Only the collision map of an arena, for checks that need no picture.
    const useArena = (arena) => {
        poke(LABELS.arena, arena);
        call(LABELS.selectArena);
        call(LABELS.buildWallMap);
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
    const clearScores = () => {
        for (let p = 0; p < 2; p++) {
            set("score", 0, p);
            set("scoreHundreds", 0, p);
        }
    };
        // Read VIC multicolour and individual sprite colours.
    const colours = () =>
        bytes(0xd025, 7)
            .map((value) => value & 15)
            .join();

    // The complete suite can exceed a bridge request's time limit. Each group
    // starts from the same title fixture and can also run on its own.
    // RULE_ARENA (0..39) narrows the layout and corner groups to one arena, RULE_ARENAS names a list.
    const group = typeof RULE_GROUP === "undefined" ? "all" : RULE_GROUP;
    const groups = ["all", "core", "bites", "points", "ends", "walk", "dash", "movement", "rounds", "tables", "effects", "star", "arenas", "layouts", "corners",
        "timing", "cadence", "computer", "ghost", "fear", "catch", "messages", "boundaries", "contact"];
    if (!groups.includes(group)) {
        throw new Error("unknown rule group: " + group);
    }
    const arenaList = (fallback) => typeof RULE_ARENA !== "undefined" ? [RULE_ARENA]
        : typeof RULE_ARENAS !== "undefined" ? RULE_ARENAS : fallback;
    const selected = (name) => group === "all" || group === name;
    const playerColours = checkTitleAndStart();
    if (selected("core")) {
        checkGold();
        checkOverlappingTrails();
        checkSpriteImages();
        checkApproachTone();
        start();
        quiet();
        checkPadResponse(20);
    }
    if (selected("bites")) checkBitesAndTags(playerColours);
    if (selected("walk")) checkSpeeds([false]);
    if (selected("dash")) checkSpeeds([true]);
    if (selected("movement")) {
        checkWallSlide();
        checkSprintRules();
        checkExhaustion();
    }
    if (selected("rounds")) checkRounds("turns");
    if (selected("points")) checkRounds("points");
    if (selected("ends")) checkRounds("ends");
    if (selected("tables")) checkTables();
    if (selected("effects")) checkEffectPriorities();
    if (selected("star")) checkStar();
    if (selected("arenas")) checkArenas();
    if (selected("layouts")) checkLevelLayouts();
    if (selected("corners")) checkCorners();
    if (selected("timing")) checkFrameTiming();
    if (selected("cadence")) checkCadence();
    if (selected("computer")) checkComputer();
    if (selected("ghost")) checkGhost();
    if (selected("fear")) checkFear();
    if (selected("catch")) checkCatch();
    if (selected("messages")) checkMessages();
    if (selected("boundaries")) checkBoundaries();
    if (selected("contact")) checkBiteContact();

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
            pointers[2] === 13 && [pointers[3], pointers[4]].every((image) => image === 14 || image === 15),
            pointers.join(),
        );
        const playerColours = colours();
        const second = peek(LABELS.playerColours + 1);
        ok(
            "black and white shared with green, the rival's colour, red and yellow",
            playerColours === "0,1,5," + second + ",10,7,7" && second !== 5,
            playerColours,
        );
        checkRoles("in the two-player opening");
        checkField("at the first level start");
        start(2);
        set("computerControlled", 1);
        checkRoles("in the one-player opening");
        checkField("at the computer match start");
        for (let sample = 1; sample <= 4; sample++) {
            run(40);
            call(LABELS.updateStatus);  // After heavy drawing the bars would follow a tick later.
            checkField("during the computer match " + sample);
        }
        loadArena(0);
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
        set("chaser", 1);
        run(2);
        checkField("with the other chaser at the top edge");
        checkRoles("with player two chasing");
        start(2);
        set("chaser", 1);
        run(2);
        checkRoles("with the computer chasing");
        start();
        return playerColours;
    }

    // Gold pays ten to either role and grows the tail. Running itself pays nothing.
    function checkGold() {
        start();
        quiet();
        clearScores();
        set("goldPositionX", get("playerX"));
        set("goldPositionY", get("playerY"));
        run(1);
        ok("gold pays ten and grants four segments", score(0) === 10 && get("serpentLength") === 12,
            [score(0), get("serpentLength")].join("/"));
        ok("the points pop up in sprite 7", peek(LABELS.popupTime) === CONST.popupTicks &&
            (run(1), Boolean(peek(0xd015) & 128)), [peek(LABELS.popupTime), peek(0xd015)]);
        // Finds pay more in later rounds, up to round 19. The pop-up shows the same number.
        const shown = () => bytes(LABELS.popupText, 3).map((code) => String.fromCharCode(code)).join("");
        const paid = [];
        for (const [round, slot] of [[1, 0], [1, 2], [7, 0], [7, 2], [12, 0], [12, 2], [19, 2], [20, 0], [34, 2]]) {
            clearScores();
            poke(LABELS.round, Math.floor(round / 10) * 16 + round % 10);
            set("goldPositionX", get("playerX"), slot);
            set("goldPositionY", get("playerY"), slot);
            run(1);
            const want = (slot === 2 ? 50 : 10) * Math.min(round, 19);
            if (score(0) !== want || Number(shown().replace("+", "")) !== want) paid.push([round, slot, score(0), shown()].join("/"));
        }
        poke(LABELS.round, 1);
        set("serpentLength", 12);
        ok("gold and stars pay by the round", !paid.length, paid.join(" "));
        set("goldPositionX", 144);  // The new piece must not lie in the way.
        set("goldPositionY", 84);
        joy2("right");
        run(35);
        release();
        run(10);
        ok("the pop-up leaves again", peek(LABELS.popupTime) === 0 && !(peek(0xd015) & 128));
        ok("gold growth appears at the tail as the serpent moves", get("visibleLength") === 12,
            get("visibleLength"));
        set("serpentLength", 63, 1);
        const cappedGold = score(1);
        for (const taken of [1, 2]) {
            set("goldPositionX", get("playerX", 1));
            set("goldPositionY", get("playerY", 1));
            run(1);
            ok("gold caps the length and still pays ten, piece " + taken,
                get("serpentLength", 1) === 64 && score(1) === cappedGold + 10 * taken,
                [get("serpentLength", 1), score(1)]);
        }
        place([20, 40], [120, 40]);
        clearScores();
        run(200);
        ok("time alone pays nobody", score(0) === 0 && score(1) === 0, [score(0), score(1)]);
        for (const [dx, dy, hit] of [[3, 0, 1], [4, 0, 0], [0, -3, 1], [0, -4, 0], [-3, 3, 1], [-4, 3, 0]]) {
            place([20, 40], [120, 40]);
            clearScores();
            set("goldPositionX", 20 + dx);
            set("goldPositionY", 40 + dy);
            run(1);
            ok("gold contact at offset " + [dx, dy], score(0) === 10 * hit, score(0));
        }
    }

    // Exercise exact pixel contact, severing and the tag pause.
    function checkBitesAndTags(playerColours) {
        start();
        const playerColoursNow = colours();
        for (let age = 0; age < 8; age++) {
            contactFixture(74 - age * 3, 27);
            set("playerX", 92);
            run(1);
            ok(
                "gap beside segment " + (age + 1) + " does not trigger a bite or tag",
                get("chaser") === 1 && !peek(LABELS.catchTime) && get("visibleLength") === 8,
            );
        }
        for (const [age, x, y, chaserLength] of [
            [7, 50, 29, 8],
            [4, 59, 29, 8],
            [2, 65, 29, 8],
            [4, 59, 29, 62],
        ]) {
            contactFixture(x, y, chaserLength);
            clearScores();
            set("sprintEnergy", 10, 1);
            run(1);
            const breath = Math.min(48, 10 + 2 * (8 - age));
            ok(
                "bite at age " + age + " with chaser length " + chaserLength,
                !peek(LABELS.catchTime) &&
                    get("chaser") === 1 &&
                    get("serpentLength") === age &&
                    get("visibleLength") === age &&
                    get("serpentLength", 1) === Math.min(64, chaserLength + 8 - age) &&
                    score(0) === 0 && score(1) === 0 &&
                    [breath, breath + 1].includes(get("sprintEnergy", 1)),
                [get("visibleLength"), get("serpentLength", 1), score(1), get("sprintEnergy", 1)].join("/"),
            );
            checkField("during bite cleanup at age " + age);
            run(10);
            ok("the cut leaves no pixels at the old tail", !ink(53, 33));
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
        clearScores();
        set("sprintEnergy", 40, 1);
        run(1);
        ok(
            "a bite of 14 segments transfers them all, fills the breath and pays nothing",
            get("visibleLength") === 2 && get("serpentLength", 1) === 62 && score(1) === 0 &&
                get("sprintEnergy", 1) === 48,
            [get("visibleLength"), get("serpentLength", 1), score(1), get("sprintEnergy", 1)],
        );
        contactFixture(69, 33, 36);
        run(1);
        ok(
            "head touch takes precedence over body contact: the turn is over",
            get("chaser") === 0 && peek(LABELS.catchTime) === CONST.celebrationTicks + 1 &&
                get("serpentLength", 1) === 36,
            [get("chaser"), peek(LABELS.catchTime), get("serpentLength", 1)],
        );
        celebrate();
        ok("the second turn opens with a head start and a fresh clock",
            get("turn") === 1 && get("headStart") === CONST.turnLead && get("levelElapsed") === 0,
            [get("turn"), get("headStart"), get("levelElapsed")]);
        run(2);
        checkRoles("after the catch");
        checkField("during the head start");
        const before = position(0).join();
        joy2("up");
        joy1("down");
        run(48);
        ok("only the new runner can move during the head start",
            position(0).join() === before && position(1)[1] > 33 && get("headStart") === CONST.turnLead - 50,
            [position(0), position(1), get("headStart")]);
        ok("identity follows the player and the clock waits",
            colours() === playerColoursNow && (peek(0xd800) & 15) === 5 && get("levelElapsed") === 0,
            [colours(), get("levelElapsed"), row(0)]);
        joy1("");
        run(CONST.turnLead - 50);
        ok("the head start ends", !get("headStart") && position(0).join() === before);
        run(5);
        ok("chaser can move after it", position(0)[1] < 33);
        release();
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
        ok("an older overlapping stamp can be erased without a hole", bitmap(43, 18) === 1, bitmap(43, 18));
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
                    footprint(segment).some(([x, y]) => [p + 1, 3].includes(bitmap(x, y))),
                ),
            ),
        );
        start();
        ok(
            "a new match clears old stamps and starts at eight",
            !ink(43, 18) && get("visibleLength") === 8 && get("visibleLength", 1) === 8,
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
        place([30, 40], [60, 40]);
        joy2("right");
        run(3);
        ok("a runner with the chaser near has wide eyes", get("headGap") < CONST.nearRange && image(0) === 9,
            [get("headGap"), image(0)]);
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
        poke(LABELS.musicOn, 0);  // The hum sounds without music only.
        poke(LABELS.jingleTime, 0);  // This fixture cuts the banner short, and the intro would still sound.
        for (const gap of [130, 100, 99, 80, 40, 12]) {
            place([22, 20], [22 + gap, 20]);
            const before = get("frame");  // On NTSC two frames can hold a single tick.
            run(8, () => ((get("frame") - before) & 255) >= 2);
            ok("approach tone level at gap " + gap,
                get("headGap") === gap && peek(LABELS.padLevel) === Math.max(0, CONST.approachRange - gap),
                [get("headGap"), peek(LABELS.padLevel)]);
        }
    }

    // Distance per tick is the Euclidean speed on every heading, for both players.
    function checkSpeeds(paces) {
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
        for (const sprint of paces) {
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
            call(LABELS.updateStatus);  // After heavy drawing the bars would follow a tick later.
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
            set("frame", 1);  // No breath returns on the next two ticks.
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

    // A round is one arena and two turns. The winner of a turn gets a hundred times the round.
    function checkRounds(section) {
        // Decide the running turn by a catch of the chaser, or by the clock.
        const decide = (byCatch) => {
            const chaser = get("chaser");
            const heads = [[20, 30], [120, 60]];
            if (byCatch) {
                heads[chaser] = [60, 40];
                heads[1 - chaser] = [65, 40];
            }
            const keep = [get("turn"), get("lives")];
            fixture(heads, heads.map((head) => repeat(8, head)));
            set("turn", keep[0]);
            set("lives", keep[1]);
            if (!byCatch) {
                set("levelElapsed", get("turnLimit") - 1);
                set("framesToSecond", 1);
            }
            run(1);
            return byCatch ? chaser : 1 - chaser;
        };
        if (section === "points") return checkPoints(decide);
        if (section === "ends") return checkEnds(decide);
        start();
        ok("a match starts in round 1 with player 1 chasing",
            get("roundIndex") === 0 && peek(LABELS.round) === 1 && get("turn") === 0 && get("chaser") === 0 &&
            get("turnLimit") === CONST.secondsForTwo && get("lives") === 3,
            [get("roundIndex"), peek(LABELS.round), get("turn"), get("chaser"), get("turnLimit")]);
        let arena = peek(LABELS.arena);
        for (const [byCatch, what] of [[true, "a catch"], [false, "the clock"]]) {
            start();
            arena = peek(LABELS.arena);
            clearScores();
            const chaser = get("chaser");
            const winner = decide(byCatch);
            const wanted = [0, 0];
            wanted[winner] = 100;
            ok("turn 1 decided by " + what + " pays the " + (byCatch ? "chaser" : "runner"),
                score(0) === wanted[0] && score(1) === wanted[1], [score(0), score(1)]);
            ok("the roles swap after " + what, get("chaser") === 1 - chaser &&
                peek(LABELS.turnWinner) === winner && peek(LABELS.catchTime) === CONST.celebrationTicks + 1,
                [get("chaser"), peek(LABELS.turnWinner), peek(LABELS.catchTime)]);
            celebrate();
            ok("turn 2 follows " + what + " on the same arena", get("turn") === 1 && get("roundIndex") === 0 &&
                peek(LABELS.arena) === arena && get("levelElapsed") === 0, [get("turn"), get("roundIndex")]);
            set("headStart", 0);
            decide(byCatch);
            ok("the roles swap again after " + what, get("chaser") === chaser, get("chaser"));
            // prepareLevel shows the banner screen. What it holds then is seen until the new banner is drawn.
            const banner = () => bytes(CONST.bannerScreen + 40, 920);
            const written = banner().some((code) => code !== 32);
            let shown = null;
            let waits = null;
            at(LABELS.prepareLevel, () => {       // A match can end while the rest of a bite is still erased.
                poke(LABELS.burstWaits, 1);
                return false;
            });
            at(LABELS.levelBanner, () => {
                shown = banner();
                waits = peek(LABELS.burstWaits);
                return false;
            });
            celebrate();
            at(LABELS.levelBanner, null);
            at(LABELS.prepareLevel, null);
            ok("no burst of an earlier turn waits after prepareLevel", waits === 0, waits);
            ok("no old round number is left on the banner screen after prepareLevel",
                written && shown !== null && shown.every((code) => code === 32),
                [written, shown && shown.filter((code) => code !== 32).length]);
            ok("round 2 follows with a banner and the next arena", get("turn") === 0 && get("roundIndex") === 1 &&
                peek(LABELS.round) === 2 && peek(LABELS.arena) === (arena + 1) % CONST.arenaCount &&
                get("levelPause") === CONST.pauseFrames && get("headStart") === CONST.openingHeadStart,
                [get("turn"), get("roundIndex"), peek(LABELS.arena), get("levelPause"), get("headStart")]);
            // The banner's video bank holds other sprite pointers, so no sprite may still be shown.
            ok("the tick that loads the next round switches every sprite off",
                peek(0xd015) === 0 && get("levelPause") > 0, [peek(0xd015), get("levelPause")]);
            run(CONST.pauseFrames);
            ok("the arena is revealed after the banner", get("levelPause") === 0 && peek(LABELS.revealColumn) === 0,
                [get("levelPause"), peek(LABELS.revealColumn)]);
            const still = [position(0), position(1), get("levelElapsed"), get("framesToSecond"), get("headStart")]
                .join();
            run(19);
            ok("nothing moves during the reveal", peek(LABELS.revealColumn) === 19 &&
                [position(0), position(1), get("levelElapsed"), get("framesToSecond"), get("headStart")]
                    .join() === still, [peek(LABELS.revealColumn), still]);
            run(3);
            ok("then play goes on", peek(LABELS.revealColumn) === 20 && get("headStart") < CONST.openingHeadStart);
        }
    }

    // Points: a hundred times the round, with the carry into the thousands.
    function checkPoints(decide) {
        for (const [round, before, player] of [[1, 0, 0], [2, 90, 1], [9, 500, 0], [10, 0, 1], [10, 990, 0],
            [12, 990, 1], [25, 12340, 0], [99, 0, 1]]) {
            start();
            poke(LABELS.round, packed(round));
            clearScores();
            setScore(player, before);
            set("chaser", player);
            decide(true);
            ok("round " + round + " pays " + 100 * round + " on top of " + before,
                score(player) === before + 100 * round && score(1 - player) === 0, [score(0), score(1)]);
        }
    }

    function checkEnds(decide) {
        // Against the computer a lost turn costs a life, and the last one ends the match.
        start(0);
        set("computerControlled", 0, 1);
        const lives = [get("lives")];
        for (const [chaser, byCatch, lost] of [[0, true, 0], [1, false, 0], [1, true, 1], [0, false, 1]]) {
            set("chaser", chaser);
            const before = get("lives");
            decide(byCatch);
            ok("chaser " + (chaser + 1) + (byCatch ? " catches" : " runs out of time") + " costs " + lost + " lives",
                get("lives") === before - lost, [before, get("lives")]);
            celebrate();
            set("levelPause", 0);
            poke(LABELS.revealColumn, 20);
        }
        run(2);
        ok("two hearts are gone from the status row", centre() === wantedCentre() && get("lives") === 1,
            [centre(), wantedCentre()]);
        set("chaser", 1);
        decide(true);
        ok("the last life is gone at once, the match after the celebration",
            get("lives") === 0 && get("state") === 1, [get("lives"), get("state")]);
        celebrate();
        run(1);
        ok("no lives left ends the match with plain sprites and a dark border", get("state") === 2 &&
            peek(0xd017) === 0 && peek(0xd01d) === 0 && (peek(0xd020) & 15) === 0,
            [get("state"), peek(0xd017), peek(0xd020)]);
        // Two people play ten rounds, both turns of each.
        for (const [roundIndex, turn, state] of [[8, 1, 1], [9, 0, 1], [9, 1, 2]]) {
            start();
            set("roundIndex", roundIndex);
            poke(LABELS.round, packed(roundIndex + 1));
            set("chaser", turn);
            fixture([[60, 40], [65, 40]], [repeat(8, [60, 40]), repeat(8, [65, 40])]);
            set("turn", turn);
            set("lives", 0);
            run(1);
            celebrate();
            ok("two people " + (state === 2 ? "end" : "go on") + " after round " + (roundIndex + 1) + ", turn " +
                (turn + 1), get("state") === state, [get("state"), get("roundIndex"), get("turn")]);
        }
    }

    // The rival changes every two rounds, the ghost's danger rises with it, and the climb gets harder.
    function checkTables() {
        start();
        const steps = CONST.lastStep + 1;
        const chase = bytes(LABELS.chaseSeconds, steps);
        const escape = bytes(LABELS.escapeSeconds, steps);
        const flee = bytes(LABELS.fleePace, steps);
        const hunt = bytes(LABELS.huntPace, steps);
        const rises = (list, sign) => list.every((v, i) => !i || sign * (v - list[i - 1]) >= 0) &&
            sign * (list[steps - 1] - list[0]) > 0;
        ok("the person gets ever less time to catch", rises(chase, -1), chase.join());
        ok("and must escape ever longer", rises(escape, 1), escape.join());
        ok("the computer walks ever more often", rises(flee, 1) && rises(hunt, 1), flee.join() + " " + hunt.join());
        const wrong = [];
        for (const mode of [0, 1]) {
            for (let index = 0; index < 90; index++) {
                poke(ZP.mode, mode);
                set("roundIndex", index);
                set("rival", 6);
                poke(LABELS.arenaStart, 7);
                call(LABELS.setupRound);
                const got = [get("rival"), get("danger"), peek(LABELS.arena), get("turn"), get("turnLimit")];
                const step = Math.min(index, CONST.lastStep);
                const want = [mode ? 6 : Math.min(index >> 1, 7), Math.min(index >> 1, 4),
                    (index + 7) % CONST.arenaCount, 0, mode ? CONST.secondsForTwo : chase[step]];
                if (got.join() !== want.join()) wrong.push(`mode ${mode} round ${index + 1}: ${got} want ${want}`);
                if (!mode && peek(LABELS.pace) !== flee[step]) wrong.push("flee pace in round " + (index + 1));
                set("turn", 1);
                call(LABELS.startClock);
                if (get("turnLimit") !== (mode ? CONST.secondsForTwo : escape[step]) ||
                    (!mode && peek(LABELS.pace) !== hunt[step])) wrong.push("turn 2 of round " + (index + 1));
            }
        }
        ok("rival, danger, arena, clock and pace of every round", !wrong.length, wrong.slice(0, 4).join("; "));
        poke(ZP.mode, 0);
        for (let rival = 0; rival < CONST.rivalCount; rival++) {
            start(rival);
            ok("rival " + rival + " opens round " + (2 * rival + 1),
                get("rival") === rival && get("roundIndex") === 2 * rival && bcd(peek(LABELS.round)) === 2 * rival + 1 &&
                get("danger") === Math.min(rival, 4) && peek(LABELS.chosenRival) === rival,
                [get("rival"), get("roundIndex"), peek(LABELS.round), get("danger")]);
        }
        // A climb goes on with the arena after the last one of the climb before.
        poke(LABELS.tour, 38);
        const visited = [];
        for (const rival of [0, 3, 7]) {
            start(rival);
            visited.push(peek(LABELS.arena));
        }
        ok("every climb starts where the last one stopped", visited.join() === "38,39,0" && peek(LABELS.tour) === 1,
            [visited, peek(LABELS.tour)].join("/"));
        const arenas = new Set();
        for (let match = 0; match < 6; match++) {
            start();
            arenas.add(peek(LABELS.arena));
        }
        ok("two people start on various arenas", arenas.size > 1, [...arenas].join());
        // The clock counts down, turns yellow at the end, and waits for a head start.
        start();
        place([20, 30], [120, 60]);
        set("levelElapsed", get("turnLimit") - CONST.warningSeconds - 1);
        set("framesToSecond", 1);
        run(1);
        ok("the last seconds are yellow", row(0).slice(19, 21) === "0" + CONST.warningSeconds &&
            (peek(0xd800 + 19) & 15) === 7, row(0).slice(19, 21));
        set("headStart", 100);
        set("framesToSecond", 1);
        run(60);
        ok("the clock waits for the chaser", get("levelElapsed") === get("turnLimit") - CONST.warningSeconds &&
            get("framesToSecond") === 1);
        // Scores end at 99,990.
        for (const [before, x] of [[99980, 0], [99990, 0], [99000, 1]]) {
            start();
            poke(LABELS.round, 0x99);
            clearScores();
            setScore(x, before);
            set("chaser", x);
            place([20, 30], [120, 60]);
            set("chaser", x);
            set("goldPositionX", x ? 120 : 20);
            set("goldPositionY", x ? 60 : 30);
            run(1);
            const gold = Math.min(before + 190, 99990);
            ok("gold on " + before + " gives " + gold, score(x) === gold, score(x));
            catchFixture(x);
            run(1);
            ok("a turn won with " + gold + " stops at 99,990", score(x) === 99990, score(x));
        }
    }

    // A new effect only replaces a sounding one of the same or lower priority.
    function checkEffectPriorities() {
        const head = () => {
            set("goldPositionX", 20);
            set("goldPositionY", 30);
        };
        const haunted = () => {
            place([16, 50], [120, 60]);
            set("danger", 2);
            for (const [name, value] of [["ghostRest", 0], ["ghostFraction", 0], ["ghostX", 16], ["ghostY", 50],
                ["ghostHomeX", 16], ["ghostHomeY", 50]]) {
                poke(LABELS[name], value);
            }
        };
        const clock = (elapsed) => {
            place([20, 30], [120, 60]);
            set("levelElapsed", elapsed);
            set("framesToSecond", 1);
        };
        const events = [
            ["clock", 2, () => clock(30 - CONST.warningSeconds - 1)],
            ["star appears", 3, () => {
                place([20, 30], [120, 60]);
                set("starSearch", 1);
                poke(LABELS.starRating, 0);
                poke(LABELS.starTile, 45);
            }],
            ["gold", 4, () => { place([20, 30], [120, 60]); head(); }],
            ["bite", 5, () => contactFixture(68, 29)],
            ["star", 6, () => {
                place([20, 30], [120, 60]);
                set("goldPositionX", 20, 2);
                set("goldPositionY", 30, 2);
                set("starTime", 100);
                poke(LABELS.starFlight, 0);  // The star of an earlier case may still fly in.
            }],
            ["freeze", 7, haunted],
            ["catch", 8, () => contactFixture(69, 33)],
        ];
        // A catch has a blow, and its jingle tells who made it. An escape has the cadence, and against the computer
        // its escape the walk down the stairs.
        for (const [rival, chaser, byClock, jingle] of [[null, 0, false, CONST.wonJingle],
            [null, 1, false, CONST.caughtJingle], [null, 0, true, CONST.passedJingle],
            [0, 1, true, CONST.passedJingle], [0, 0, true, CONST.slowJingle], [0, 0, false, CONST.wonJingle],
            [0, 1, false, CONST.caughtJingle]]) {
            start(rival);
            set("computerControlled", 0, 1);
            if (byClock) clock(29);
            else catchFixture(chaser);
            set("chaser", chaser);
            poke(LABELS.effectWait, 0);
            poke(LABELS.effectPriority, 0);
            run(1);
            ok("jingle of " + (byClock ? "an escape" : "a catch") + " by chaser " + (chaser + 1) + " against " + rival,
                (peek(LABELS.jinglePlays) & 3) === jingle && peek(LABELS.jingleTime) > 0 &&
                (peek(LABELS.effectPriority) === CONST.tagEffect) === !byClock,
                [peek(LABELS.jinglePlays), peek(LABELS.jingleTime), peek(LABELS.effectPriority)]);
        }
        start();
        for (const [name, priority, prepare] of events) {
            for (const [sounding, wins] of [[priority + 1, false], [priority, true], [priority - 1, true]]) {
                if (sounding < 0 || sounding > CONST.tagEffect) continue;
                // One match serves all cases; the fixtures restore the state they need.
                set("danger", 0);
                set("roundIndex", 0);
                prepare();
                poke(LABELS.effectWait, 30);
                poke(LABELS.effectPriority, sounding);
                const soundingStart = peek(LABELS.effectLow + sounding) + 256 * peek(LABELS.effectHigh + sounding);
                poke(LABELS.effectPointer, soundingStart & 255);
                poke(LABELS.effectPointer + 1, soundingStart >> 8);
                run(1);
                const got = [peek(LABELS.effectPriority),
                    peek(LABELS.effectPointer) + 256 * peek(LABELS.effectPointer + 1), peek(LABELS.effectWait)];
                const priorityStart = peek(LABELS.effectLow + priority) + 256 * peek(LABELS.effectHigh + priority);
                ok(name + (wins ? " replaces " : " yields to ") + "priority " + sounding,
                    wins ? got[0] === priority && (got[1] === priorityStart || got[1] === priorityStart + 6)
                        : got[0] === sounding && got[1] === soundingStart && got[2] <= 30 && got[2] >= 27, got);  // A tick can hold three sound ticks on NTSC.
            }
        }
    }

    // The star: two searches per level, a fair tile, a fixed life and its award.
    function checkStar() {
        start();
        for (const [seconds, searching] of [[CONST.starSecond - 1, false], [CONST.starSecond, true],
            [CONST.starSecond + 1, false], [15, false]]) {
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
            useArena(0);
            place(first, second, true);
            set("randomSeed", 37 * index + 11);
            set("levelElapsed", CONST.starSecond - 1);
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
        // The star turns: its image takes all eight steps in turn.
        place([20, 30], [120, 60]);
        const frames = Array.from({ length: 9 }, (_, i) => bytes(LABELS.starImages + 64 * i, 63).join());
        const steps = new Set();
        set("goldPositionX", 80, 2);
        set("goldPositionY", 48, 2);
        set("starTime", 200);
        run(80, () => {
            const shown = bytes(0x8000 + 64 * fieldPointer(6), 63).join();
            if (frames.includes(shown)) steps.add(frames.indexOf(shown));
        });
        ok("the star turns through its images", steps.size === new Set(frames).size && steps.size > 6, [...steps].join());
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
                const taken = score(player) === 50 && get("goldPositionX", 2) === 0 &&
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

    // Every arena: the map follows its record, is mirrored and connected, and is painted from its theme.
    function checkArenas() {
        start();
        const names = new Set();
        const layouts = new Set();
        for (const arena of arenaList([...Array(CONST.arenaCount).keys()])) {
            useArena(arena);  // Unpacks the arenas to the bitmap, where they stay until the field is painted.
            const record = bytes(LABELS.allArenas + CONST.arenaSize * arena, CONST.arenaSize);
            const walls = wallMap().slice(0, 220);
            const expected = Array.from({ length: 220 }, (_, i) => {
                const word = record[2 * Math.floor(i / 20)] + 256 * record[2 * Math.floor(i / 20) + 1];
                return (word >> Math.min(i % 20, 19 - (i % 20))) & 1;
            });
            names.add(record.slice(25).join());
            layouts.add(walls.join(""));
            const id = " in arena " + arena;
            ok("the wall map follows the arena data" + id,
                walls.join("") === expected.join("") && walls.some(Boolean), walls.join("").slice(0, 60));
            const { todo, exits, free } = explore(walls, [39, 12]);
            ok("two ways out of every connected free place" + id, exits && todo.length === free,
                [exits, todo.length, free]);
            const closed = [];
            for (let tile = 0; tile < CONST.tileCount; tile++) {
                const centre = [8 * (tile % 20) + 4, 8 * Math.floor(tile / 20) + 8];
                if (!walls[tile] && !collectable(todo, centre)) closed.push(centre.join(":"));
            }
            ok("every open tile centre can be collected" + id, !closed.length, closed.join(" "));
            set("paintLine", 0);
            while (get("paintLine") < CONST.fieldLastRow) call(LABELS.paintWallRow);
            const picture = bytes(0xa000, 8000).slice(320, 320 * 23);
            const wanted = background(walls).slice(320, 320 * 23);
            const at_ = picture.findIndex((value, i) => value !== wanted[i]);
            ok("walls and floor are painted from the theme" + id, at_ < 0, "byte " + (at_ + 320));
            // No serpent takes a colour of the walls, whoever the rival is.
            const used = [record[23] >> 4, record[23] & 15, record[24] >> 4];
            const mode = get("mode");
            const clashes = [];
            for (let rival = 0; rival <= CONST.rivalCount; rival++) {
                poke(ZP.mode, rival === CONST.rivalCount ? 1 : 0);
                set("rival", rival % CONST.rivalCount);
                call(LABELS.chooseRivalColour);
                const colour = peek(LABELS.playerColours + 1);
                if (used.slice(0, 2).includes(colour) || colour === (record[24] & 15) || colour === used[2] ||
                    colour === 5 || peek(LABELS.figureColour + 1) !== colour) clashes.push(rival + ":" + colour);
            }
            poke(ZP.mode, mode);
            ok("the other serpent keeps apart from the wall colours" + id, !clashes.length,
                clashes.join() + " wall " + [record[23], record[24]]);
        }
        if (names.size > 1) {
            ok("arena names and layouts differ", names.size === layouts.size && layouts.size ===
                arenaList([...Array(CONST.arenaCount).keys()]).length, [names.size, layouts.size]);
        }
    }

    // Every place a head can reach from a start, and whether each has two ways out.
    function explore(walls, from) {
        const todo = [from];
        const seen = new Set([from.join()]);
        let exits = true;
        for (let i = 0; i < todo.length; i++) {
            const [x, y] = todo[i];
            const next = [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]].filter(([a, b]) => fits(walls, a, b));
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
            for (let x = 4; x <= 156; x++) free += fits(walls, x, y) ? 1 : 0;
        }
        return { todo, exits, free };
    }

    // Is any place where a head can stand close enough to collect from this point?
    function collectable(places, [x, y]) {
        return places.some(([a, b]) =>
            Math.abs(a - x) <= CONST.goldContactRadius && Math.abs(b - y) <= CONST.goldContactRadius);
    }

    // Arenas as a new round brings them: field, gold, full serpents and computer pursuit.
    function checkLevelLayouts() {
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
        for (const arena of arenaList([0, 13, 26, 39])) {
            start();
            set("serpentLength", 64);
            set("serpentLength", 64, 1);
            poke(LABELS.arenaStart, (arena + CONST.arenaCount - 1) % CONST.arenaCount);
            nextRound();
            const id = " in arena " + arena;
            ok("a new round opens behind the banner" + id, get("levelPause") === CONST.pauseFrames &&
                peek(LABELS.arena) === arena, [get("levelPause"), peek(LABELS.arena)]);
            passBanner(0);
            ok("the new round starts with the serpents drawn in short" + id,
                get("visibleLength") === 2 && get("visibleLength", 1) === 2,
                [get("visibleLength"), get("visibleLength", 1)]);
            checkField("at the start" + id);
            const walls = wallMap();
            const { todo } = explore(walls, position(0));
            const gold = [0, 1].map((p) => [get("goldPositionX", p), get("goldPositionY", p)]);
            ok("two reachable, widely separated gold pieces" + id,
                gold.every((piece) => collectable(todo, piece)) &&
                    Math.abs(gold[0][0] - gold[1][0]) + Math.abs(gold[0][1] - gold[1][1]) >= CONST.goldPieceClearance,
                gold.join("/"));
            // The first wall of three tiles in a row with open ground above and below.
            const tile = walls.findIndex((wall, t) => t >= 20 && t < 200 && t % 20 < 17 &&
                [0, 1, 2].every((i) => walls[t + i] && !walls[t + i - 20] && !walls[t + i + 20]));
            if (tile >= 0) {
                const x = 8 * (tile % 20) + 12;
                const y = 8 * Math.floor(tile / 20);
                place([x, y - 3], [x, y + 18], true);
                joy2("down");
                joy1("up");
                run(40);
                ok("a solid wall separates the heads and prevents a catch" + id,
                    !peek(LABELS.catchTime) && get("playerY") === y && get("playerY", 1) === y + 15,
                    [position(0), position(1), y]);
                joy2("down right");
                joy1("");
                run(6);
                release();
                ok("the blocked player can slide on the other axis" + id, get("playerX") > x && get("playerY") === y,
                    position(0));
            }
            // Full rings start on free places at the top and at the bottom.
            const trail = (p) => {
                const rows = p ? [80, 84, 88, 76, 72] : [10, 14, 18, 22, 26];
                return rows.flatMap((y) => Array.from({ length: 49 }, (_, i) => [8 + 3 * i, y]))
                    .filter(([x, y]) => fits(walls, x, y)).slice(0, 64);
            };
            const full = () => {
                const trails = [trail(0), trail(1)];
                fixture([trails[0][0], trails[1][0]], trails, [64, 64], true);
            };
            // The painter may leave a part for the next tick.
            const waiting = (x, y) => {
                const [left, top, right, bottom] = ["Left", "Top", "Right", "Bottom"]
                    .map((side) => bytes(LABELS["window" + side], CONST.windowCount));
                return right.some((edge, w) => edge && x >= left[w] && x <= edge && y >= top[w] && y <= bottom[w]);
            };
            full();
            let safe = true;
            let samples = 0;
            let cuts = 0;
            run(1500, () => {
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
                            trail.slice(1, -1).every((segment) =>  // What is left of the last one can be a round corner.
                                footprint(segment).some(
                                    ([x, y]) => [p + 1, 3].includes(bitmap(x, y)) || waiting(x, y),
                                ),
                            );
                    }
                }
                if (get("cutCount") || get("visibleLength") < 64 || get("visibleLength", 1) < 64) {
                    cuts++;
                    full();
                }
            });
            release();
            ok("full-length bodies and heads stay clear of walls for 30 s" + id, safe && cuts < 30, "refills " + cuts);
            // The first reachable free places far apart.
            place([39, 12], [116, 12], true);
            set("mode", 0);
            set("rival", 1);
            set("computerControlled", 1, 1);
            set("chaser", 1);
            poke(LABELS.pace, 255);
            let chase = 0;
            run(850, () => {
                chase++;
                set("levelElapsed", 1);
                return get("chaser") === 0;
            });
            ok("computer reaches a stationary player" + id, get("chaser") === 0, chase + " ticks");
            set("computerControlled", 0, 1);
            set("mode", 1);
        }
    }

    // Push at every place beside an opening, at every place with none and into every corner.
    function checkCorners() {
        const directions = [["right", 1, 0], ["left", -1, 0], ["down", 0, 1], ["up", 0, -1]];
        start();
        quiet();
        for (const level of arenaList([0, 8, 16, 24, 32])) {
            useArena(level);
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
                set("cutCount", 0);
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
            ok("every approach within four units enters the passage, arena " + level,
                eased.length > 0 && !failed.length,
                cases.length + " of " + eased.length + " places, " + failed.slice(0, 5).join("; "));
            const slid = [];
            const flat = sample(stuck, 50);
            for (const spot of flat) {
                const [x, y] = push(spot, 6);
                if (x !== spot.x || y !== spot.y) slid.push([spot.x, spot.y, spot.key, "->", x, y].join(" "));
            }
            ok("an opening five units away does not pull the head, arena " + level, !slid.length,
                flat.length + " places, " + slid.slice(0, 5).join("; "));
            const turned = [];
            const held = sample(corners, 120);
            for (const spot of held) {
                const [x, y] = push(spot, 6);
                if (x !== spot.x || y !== spot.y) turned.push([spot.x, spot.y, spot.key, "->", x, y].join(" "));
            }
            ok("a real corner does not ease, arena " + level, held.length > 0 && !turned.length,
                held.length + " corners, " + turned.slice(0, 5).join("; "));
        }
    }

    // Measure raster workload and video-to-game cadence.
    // The stress fixture: two packed serpents of 64 segments, both steered by the computer. It asks far more
    // than normal play, which must lose no frame and is measured by tests/timing.js.
    function stressFixture() {
        const trail = (p) =>
            Array.from({ length: 64 }, (_, i) => [
                p ? 91 + (i % 16) * 3 : 9 + (i % 16) * 3,
                10 + Math.floor(i / 16) * 3,
            ]);
        fixture(
            [
                [39, 18],
                [116, 18],
            ],
            [trail(0), trail(1)],
            [64, 64],
            true,
        );
        set("computerControlled", 1);
        set("chaser", 1);
    }

    // Game ticks per video frame. PAL runs one tick a frame, NTSC five in six.
    function stressLimit() {
        return get("videoStandard") ? 0.9 : 0.81;
    }

    function checkFrameTiming() {
        start(2);
        let playFrames = 0;
        let playTicks = 0;
        let stage = 0;
        const lostChange = [];
        // Stop early in a frame, far from line 249, so that each video frame holds one loop.
        const align = () => {
            at(LABELS.kernalRasterIrq, (registers) => registers.line < 100);
            videoRun(3);
            at(LABELS.kernalRasterIrq, null);
        };
        // One video frame at a time, so the byte counters cannot wrap between two readings.
        const frames = (count, each) => {
            for (let i = 0; i < count; i++) {
                const before = get("videoFrame");
                const tick = get("frame");
                videoRun(1);
                const advanced = (get("videoFrame") - before) & 255;
                // The final tick draws the result screen and is not part of play.
                if (get("state") === 1) {
                    // The tick that loads a level builds walls and banner; count it apart from play.
                    if (get("levelPause") === CONST.pauseFrames) {
                        if (advanced !== 1) lostChange.push({ stage, lost: advanced ? advanced - 1 : 1 });
                    } else {
                        playFrames++;
                        // NTSC also counts display-only frames in videoFrame, so it reads the tick counter.
                        playTicks += get("videoStandard") ? advanced : Math.min(2, (get("frame") - tick) & 255);
                    }
                }
                if (each) each();
            }
        };
        // A loaded tick ends late in the frame, after videoRun has returned. Larger changes therefore wait
        // for the end of a tick: trails rewritten under running code crash the game. The breakpoint at
        // the game loop stops videoRun early, so it is set only for that wait.
        const atTickEnd = (change) => {
            at(MAIN, () => true);
            run(1);
            change();
            at(MAIN, null);
        };
        at(MAIN, null);
        align();
        const stages = arenaList([0, 8, 21, 27, 39]);
        for (const [index, arena] of stages.entries()) {
            stage = index;
            // Change the round as the game does, at the end of a celebration.
            atTickEnd(() => {
                poke(LABELS.arenaStart, (arena + CONST.arenaCount - get("roundIndex") - 1) % CONST.arenaCount);
                set("turn", 1);
                set("lives", 3);
                poke(LABELS.catchTime, 1);
            });
            frames(Math.ceil((CONST.pauseFrames + CONST.screenColumns / 2 + 5) * 1.2));
            atTickEnd(() => {
                stressFixture();
                set("danger", 4);
                poke(LABELS.ghostRest, 0);
            });
            frames(320, () => {
                set("levelElapsed", 1);
                // Refill between roles if the stress case was cut.
                if (peek(LABELS.catchTime) || get("visibleLength") < 64 || get("visibleLength", 1) < 64) {
                    atTickEnd(() => {
                        stressFixture();
                        set("danger", 4);
                    });
                }
            });
            // The star search, a pickup and the last seconds of a turn.
            set("levelElapsed", CONST.starSecond - 1);
            set("framesToSecond", 1);
            frames(CONST.starSearchTries + 15);
            set("goldPositionX", get("playerX"));
            set("goldPositionY", get("playerY"));
            set("levelElapsed", get("turnLimit") - 3);
            frames(60);
            // A catch of two full serpents, with the burst.
            atTickEnd(() => {
                stressFixture();
                set("playerX", get("playerX") + 5, 1);
                set("playerX", get("playerX"), 1);
                set("playerY", get("playerY"), 1);
            });
            frames(CONST.celebrationTicks - 5);
        }
        const ratio = playTicks / playFrames;
        ok("stress limit: two full computer serpents and the ghost keep " + stressLimit() + " ticks per video frame",
            playFrames > 0 && ratio >= stressLimit(),
            ratio.toFixed(4) + ", " + playTicks + " ticks in " + playFrames + " frames");
        // The tick that builds the next level takes longer, while the field stands still behind the banner.
        const perChange = stages.map((_, index) =>
            lostChange.filter((entry) => entry.stage === index).reduce((sum, entry) => sum + entry.lost, 0));
        // Unpacking the arena and the song takes about half a second, with a dark screen and no sound.
        ok("a round change loses at most 40 video frames", perChange.every((lost) => lost <= 40), perChange.join());
        at(MAIN, () => true);
        end();
    }

    // The same fixture left alone for some seconds, through catches and cuts.
    function checkCadence() {
        start(2);
        stressFixture();
        at(MAIN, null);
        videoRun(1);
        for (let sample = 0; sample < 4; sample++) {
            let ticks = 0;
            // Steps of 100 frames stay below the wrap of the byte counters.
            for (let step = 0; step < 3; step++) {
                const before = get("videoFrame");
                const tick = get("frame");
                videoRun(100);
                ticks += get("videoStandard") ? (get("videoFrame") - before) & 255 : (get("frame") - tick) & 255;
            }
            ok("stress limit: cadence over 300 video frames, sample " + (sample + 1), ticks >= 300 * stressLimit(),
                (ticks / 300).toFixed(4) + ", " + ticks + " ticks");
        }
        at(MAIN, () => true);
        run(1);
        end();
    }

    // Short checks only: whole matches are played by the simulator in tests/sim.
    function checkComputer() {
        for (const rival of typeof RULE_RIVALS === "undefined" ? [0, 7] : RULE_RIVALS) {
            start(rival);
            set("computerControlled", 1);
            const sprints = new Set();
            let turns = 0;
            let chaser = get("chaser");
            run(2500, () => {
                for (let player = 0; player < 2; player++) {
                    const stick = get("computerStick", player);
                    if (stick & 16 && stick & 15) sprints.add(player === get("chaser") ? "chaser" : "runner");
                }
                if (get("chaser") !== chaser) {
                    turns++;
                    chaser = get("chaser");
                }
                set("lives", 3);
                return turns >= 3 && sprints.size === 2;
            });
            ok("computers of rival " + rival + " sprint in both roles and decide turns",
                turns >= 2 && sprints.size === 2, [turns, [...sprints]]);
        }
        // A computer walks in pace of 256 ticks.
        start(3);
        const distance = (pace) => {
            place([10, 12], [140, 84]);
            set("computerControlled", 1, 1);
            let moved = 0;
            let frames = 0;
            let last = position(1);
            poke(LABELS.paceCount, [0, 0]);
            // The first frames go into planning a route, so only the later ones count.
            run(128, () => {
                poke(LABELS.pace, pace);
                set("sprintEnergy", 0, 1);
                const now = position(1);
                if (frames++ >= 40) {
                    moved += Math.abs(now[0] - last[0]) + Math.abs(now[1] - last[1]);
                }
                last = now;
                set("levelElapsed", 1);
            });
            console.log("pace", pace, moved);
            return moved;
        };
        const full = distance(255);
        const half = distance(128);
        ok("half the pace walks about half as far", full > 40 && half > 0.35 * full && half < 0.65 * full,
            [full, half]);
    }

    // Heads of the two serpents side by side, with the given player about to catch.
    function catchFixture(catcher) {
        const heads = [[60, 40], [60, 40]];
        heads[1 - catcher] = [65, 40];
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

    // The match stops for a moment after a turn, and a caught body bursts.
    function checkCatch() {
        const long = (y) => Array.from({ length: 20 }, (_, i) => [74 - i * 3, y]);
        for (const catcher of [0, 1]) {
            const caught = 1 - catcher;
            const who = " by player " + (catcher + 1);
            start();
            const heads = [[0, 0], [0, 0]];
            const trails = [null, null];
            heads[caught] = [74, 33];
            trails[caught] = long(33);
            heads[catcher] = [79, 33];
            trails[catcher] = repeat(12, [133, 67]);
            fixture(heads, trails);
            set("serpentLength", 30, caught);
            set("serpentLength", 12, catcher);
            set("chaser", catcher);
            clearScores();
            setScore(caught, 50);
            set("starTime", 100);
            set("goldPositionX", 100, 2);
            set("goldPositionY", 70, 2);
            run(1);
            ok("a catch starts the celebration" + who,
                peek(LABELS.catchTime) === CONST.celebrationTicks + 1 && get("chaser") === caught &&
                get("headStart") === 0, [peek(LABELS.catchTime), get("chaser"), get("headStart")]);
            ok("the catcher gets 100 and the caught loses nothing" + who,
                score(catcher) === 100 && score(caught) === 50, [score(0), score(1)]);
            ok("the caught body bursts and only the head's end is left" + who,
                get("visibleLength", caught) === CONST.minimumLength &&
                get("serpentLength", caught) === CONST.initialLength && get("cutCount") === 18 &&
                get("cutPlayer") === caught && get("serpentLength", catcher) === 12,
                [get("visibleLength", caught), get("serpentLength", caught), get("cutCount"),
                    get("serpentLength", catcher)]);
            const halted = () => JSON.stringify([position(0), position(1), bytes(ZP.trailHead, 2),
                bytes(ZP.sprintEnergy, 2), get("levelElapsed"), get("framesToSecond"), get("headStart"),
                get("starTime"), get("starSearch"), peek(LABELS.ghostRest), peek(LABELS.ghostX),
                peek(LABELS.ghostY), score(0), score(1)]);
            const before = halted();
            // The caught serpent's gold lies under its head, and both sticks push.
            set("goldPositionX", get("playerX", caught));
            set("goldPositionY", get("playerY", caught));
            joy2("left fire");
            joy1("right fire");
            const shakes = new Set();
            run(1);
            ok("the border flashes in the new chaser's colour" + who,
                (peek(0xd020) & 15) === (peek(LABELS.playerColours + caught) & 15), peek(0xd020) & 15);
            ok("letters use four double-size sprites and the burst a fifth" + who,
                peek(0xd017) === 0xf8 && peek(0xd01d) === 0xf8 && (peek(0xd015) & 0xf8) === 0xf8 &&
                peek(LABELS.burstSprite) === 3, [peek(0xd015), peek(0xd017), peek(0xd01d)]);
            run(8, () => { shakes.add(peek(LABELS.fieldShake)); });
            const letters = () => bytes(CONST.popupImage, 4 * 64).filter((_, i) => i % 64 < 63).join();
            const drawn = letters();
            run(CONST.burstTicks + 10);
            ok("the letters stay whole when the burst ends" + who, peek(LABELS.burstTime) === 0 && letters() === drawn &&
                [1, 2].every((image) => bytes(CONST.popupImage + 64 * image, 63).some(Boolean)));
            run(CONST.celebrationTicks - 19 - CONST.burstTicks);
            release();
            ok("the field shakes and comes to rest" + who, shakes.size > 1 && peek(LABELS.fieldShake) === 0,
                [...shakes].join());
            ok("nothing moves and no points change while the celebration runs" + who,
                halted() === before && peek(LABELS.catchTime) === 1, peek(LABELS.catchTime));
            ok("the fragments are gone" + who, get("cutCount") === 0, get("cutCount"));
            checkFieldOnly("after the burst" + who);
            ok("the border is dark again" + who, (peek(0xd020) & 15) === 0, peek(0xd020));
            const rows = [0, 2, 4, 6].map((n) => peek(0xd009 + n));
            ok("the letters stand in one line on screen" + who, new Set(rows).size === 1 && rows[0] > 50 &&
                rows[0] < 230, rows);
            set("goldPositionX", 144);
            set("goldPositionY", 84);
            run(1);
            ok("the celebration ends with the second turn" + who, peek(LABELS.catchTime) === 0 &&
                get("turn") === 1 && get("headStart") === CONST.turnLead && get("levelElapsed") === 0,
                [peek(LABELS.catchTime), get("turn"), get("headStart")]);
            run(2);
            ok("sprites are single size again and the lead runs" + who, peek(0xd017) === 0 && peek(0xd01d) === 0 &&
                get("headStart") === CONST.turnLead - 2, [peek(0xd017), peek(0xd01d), get("headStart")]);
        }
        // An escape bursts nothing and does not shake.
        start();
        fixture([[74, 33], [120, 70]], [long(33), repeat(8, [120, 70])]);
        set("chaser", 1);
        set("levelElapsed", 29);
        set("framesToSecond", 1);
        const seen = new Set();
        run(1);
        run(20, () => { seen.add(peek(LABELS.fieldShake)); });
        ok("an escape keeps both bodies and the field still", get("visibleLength") === 20 && !get("cutCount") &&
            [...seen].join() === "0" && peek(LABELS.turnWinner) === 0, [get("visibleLength"), [...seen]]);
        // A catch while a bite is still falling off: the rest of the bite goes twice as fast, then the body bursts.
        start();
        fixture([[74, 33], [53, 29]], [long(33), repeat(8, [133, 67])], [20, 8]);
        set("chaser", 1);
        run(1);
        const falling = get("cutCount");
        const left = get("visibleLength");
        set("playerX", get("playerX") + 5, 1);
        set("playerY", get("playerY"), 1);
        run(1);
        ok("a catch right after a bite first waits for the rest of it", falling > 1 && left > 2 &&
            peek(LABELS.catchTime) > 0 && get("visibleLength") === left && peek(LABELS.burstWaits) > 0,
            [falling, left, get("cutCount"), peek(LABELS.catchTime)]);
        run(falling, () => !peek(LABELS.burstWaits));
        ok("then the body bursts, soon after", get("visibleLength") === 2 && get("cutCount") === left - 3 &&
            CONST.celebrationTicks - peek(LABELS.catchTime) <= (falling >> 1) + 2,
            [get("visibleLength"), get("cutCount"), peek(LABELS.catchTime)]);
        run(left);
        checkFieldOnly("after bite and burst");

        // A runner who never moves off the chaser is caught once the head start of turn 2 is over.
        for (const catcher of [0, 1]) {
            start();
            catchFixture(catcher);
            run(1);
            celebrate();
            ok("the second turn starts with the heads still together", get("chaser") === 1 - catcher &&
                get("headStart") === CONST.turnLead && get("turn") === 1, get("headStart"));
            run(CONST.turnLead - 1);
            ok("no catch during the head start", get("chaser") === 1 - catcher && get("headStart") === 1 &&
                !peek(LABELS.catchTime), [get("chaser"), get("headStart")]);
            run(4);
            ok("a runner who stays is caught soon after, by player " + (2 - catcher),
                get("chaser") === catcher && peek(LABELS.catchTime) > 0, [get("chaser"), peek(LABELS.catchTime)]);
        }

        // Low letters stay above the lower head.
        for (const [height, wanted] of [[30, 55], [60, 18]]) {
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
        }

        // A catch in the last second counts, and the clock stands.
        start();
        catchFixture(0);
        clearScores();
        set("levelElapsed", 29);
        set("framesToSecond", 2);
        run(1);
        celebrate();
        ok("a catch in the last second goes to the chaser", score(0) === 100 && score(1) === 0 && get("turn") === 1 &&
            get("roundIndex") === 0, [score(0), score(1), get("turn")]);
        // On the very last tick the clock decides first.
        start();
        catchFixture(0);
        clearScores();
        set("levelElapsed", 29);
        set("framesToSecond", 1);
        run(1);
        ok("the clock running out wins over contact on the same tick", score(1) === 100 && score(0) === 0 &&
            get("chaser") === 1, [score(0), score(1)]);
        celebrate();
        run(1);
        ok("and leaves a playable second turn", get("turn") === 1 && peek(LABELS.catchTime) === 0 &&
            peek(0xd017) === 0 && get("state") === 1);
    }

    // The message of the letters and the notice in the lower row.
    function checkMessages() {
        const lower = () => row(24);
        const expect = (label, catcher, byClock, wanted, rival = null, demo = 0) => {
            start(rival);
            set("computerControlled", 0, 1);
            set("demo", demo);
            if (demo) poke(LABELS.demoTime + 1, 4);  // Else it ends at once.
            catchFixture(catcher);
            if (byClock) {
                set("playerX", 120, 1 - catcher);
                set("levelElapsed", 29);
                set("framesToSecond", 1);
            }
            run(3);
            const text = catchMessage();
            ok("turn message " + label, text === wanted, text + " expected " + wanted);
            const lost = rival !== null && !demo && peek(LABELS.turnWinner) === 1;
            ok("notice " + label, lost ? lower().slice(13, 23) === "LIVES LEFT" &&
                bytes(0x7c0 + 24, 3).join() === [CONST.heartGlyph, CONST.heartGlyph, 32].join()
                : lower().slice(17, 22).trim() === "+" + 100 * bcd(peek(LABELS.round)) && (peek(0xd800 + 24 * 40 + 17) & 15) ===
                    (peek(LABELS.playerColours + peek(LABELS.turnWinner)) & 15), lower());
            set("demo", 0);
        };
        expect("two players, player 1 caught", 1, false, "P1 IS IT!");
        expect("two players, player 2 caught", 0, false, "P2 IS IT!");
        expect("two players, escape", 0, true, "ESCAPED!");
        expect("solo, the person is caught", 1, false, "YOU'RE IT!", 0);
        expect("solo, the person is too slow", 0, true, "TOO SLOW!", 0);
        expect("solo, the person escapes", 1, true, "ESCAPED!", 0);
        expect("demonstration", 0, false, "P2 IS IT!", 0, 1);
        for (let rival = 0; rival < CONST.rivalCount; rival++) {
            expect("solo, the person catches rival " + rival, 0, false, "GOT " + rivalName(rival).trim() + "!", rival);
        }
    }

    // The field alone, while the lower row holds a notice.
    function checkFieldOnly(sample) {
        const mismatch = fieldMismatch(4, 92);
        ok("field matches live segments " + sample, !mismatch, mismatch ?? "");
    }

    // A bite cuts the tail and gives breath, two units for a segment, and no points.
    function checkBoundaries() {
        start();  // One match serves all cases; the fixtures restore what they need.
        for (const [n, breath] of [[1, 0], [2, 10], [3, 44], [7, 9], [16, 0], [17, 20], [21, 0], [22, 47], [62, 0]]) {
            const length = n + 2;
            const trail = Array.from({ length }, (_, i) => [74 - (i % 22) * 3, 33 + 8 * Math.floor(i / 22)]);
            set("chaser", 1);
            fixture([[74, 33], [68, 29]], [trail, repeat(8, [133, 67])], [length, 8]);
            clearScores();
            setScore(0, 300);
            set("sprintEnergy", breath, 1);
            run(1);
            const want = Math.min(48, breath + 2 * n);
            ok("a bite of " + n + " segments with " + breath + " breath",
                score(0) === 300 && score(1) === 0 && get("serpentLength") === 2 &&
                get("serpentLength", 1) === Math.min(64, 8 + n) && [want, want + 1].includes(get("sprintEnergy", 1)) &&
                !peek(LABELS.catchTime) && get("chaser") === 1,
                [score(0), score(1), get("serpentLength"), get("serpentLength", 1), get("sprintEnergy", 1)]);
        }
    }

    // The game reads contact out of the counts of the stamps. Compare it with the pixels that the runner covers.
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
                // Nor does a head: the game keeps three units around it clear.
                for (const side of [-3, 3]) {
                    for (const edge of [-3, 3]) {
                        walls[20 * ((origin[1] + edge - 4) >> 3) + ((origin[0] + side) >> 3)] = 0;
                    }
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
                        // Pixels below the body of the chaser count as well.
                        if (!wall && covered[runner].has(key)) expected = true;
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
                counts.contact > 10 && counts.own >= 3, JSON.stringify(counts));
        }
        // A chaser pressed against the underside of a wall, the runner far away, in every theme: no tail
        // is cut, no length changes and the roles stay. Themed wall pixels may start the search for a
        // bite, so the check is on the rule and not on the search.
        for (const chaser of [0, 1]) {
            const changed = [];
            for (let theme = 0; theme < CONST.themeCount; theme++) {
                const walls = new Uint8Array(240);
                walls.fill(1, 20 * 4 + 5, 20 * 4 + 9);
                poke(wallBase, walls);
                poke(LABELS.arenaTheme, theme);
                const heads = [[0, 0], [0, 0]];
                heads[chaser] = [52, 47];  // Tile row 4 ends at line 43.
                heads[1 - chaser] = [148, 84];
                set("chaser", chaser);
                fixture(heads, [repeat(6, [20, 20]), repeat(6, [20, 20])], [6, 6], true);
                const state = () => [get("chaser"), get("turn"), peek(LABELS.catchTime), get("cutCount"),
                    get("visibleLength", 0), get("visibleLength", 1),
                    get("serpentLength", 0), get("serpentLength", 1)].join();
                const before = state();
                for (let tick = 0; tick < 8; tick++) {
                    run(1);
                    if (state() !== before) {
                        changed.push(`theme ${theme}: ${before} became ${state()}`);
                        break;
                    }
                }
            }
            ok("a wall above chaser " + (chaser + 1) + " cuts no tail and changes no length or role in any theme",
                !changed.length && CONST.themeCount === 14, changed.slice(0, 3).join("; "));
        }
        at(LABELS.findBite, null);
    }

    function checkFear() {
        // A running rival flees from the ghost while it is the nearer danger and within its fear.
        const fear = bytes(LABELS.rivalFear, CONST.rivalCount);
        for (let rival = 0; rival < CONST.rivalCount; rival++) {
            start(rival);
            const flees = (distance) => {
                set("chaser", 0);
                const heads = [[12, 40], [90, 40]];
                fixture(heads, heads.map((head) => repeat(8, head)));
                set("danger", 3);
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
    }
    function checkGhost() {
        start();
        quiet();
        for (let danger = 0; danger <= 4; danger++) {
            set("danger", danger);
            run(2);
            ok("ghost visibility at danger " + danger, sprites() === (danger < 2 ? 31 : 63), sprites());
        }
        // Every step of the ghost and the gold needs a picture: an empty one makes the figure blink.
        const pixels = [[], []];
        for (let tick = 0; tick < 40; tick++) {
            run(1);
            [5, 3].forEach((sprite, index) => {
                const image = peek(CONST.fieldScreen + CONST.spritePointerOffset + sprite);
                pixels[index].push(bytes(0x8000 + 64 * image, 63).filter(Boolean).length);
            });
        }
        ok("the ghost has a picture in every tick", Math.min(...pixels[0]) >= 35, pixels[0]);
        ok("the gold has a picture in every tick", Math.min(...pixels[1]) >= 25, pixels[1]);
        // A runner in one corner of the open field, the chaser far off, the ghost placed by hand.
        const haunt = (runner, level, ghost, at_ = [40, 40], rest = 0) => {
            const heads = [[144, 80], [144, 80]];
            heads[runner] = at_;
            set("chaser", 1 - runner);
            fixture(heads, heads.map((head) => repeat(8, head)));
            set("danger", level);
            for (const [name, value] of [["ghostRest", rest], ["ghostFraction", 0], ["ghostX", ghost[0]],
                ["ghostY", ghost[1]], ["ghostHomeX", ghost[0]], ["ghostHomeY", ghost[1]]]) {
                poke(LABELS[name], value);
            }
        };
        const ghost = () => [peek(LABELS.ghostX), peek(LABELS.ghostY)];
        const speeds = bytes(LABELS.ghostSpeed, 5);
        ok("no ghost movement at danger 0 and 1, then ever faster, always slower than a walk",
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
            ok("the ghost does nothing at danger 1", ghost().join() === "100,70", ghost());
            haunt(runner, 3, [100, 70]);
            set("headStart", 100);
            run(40);
            ok("the ghost stands still during a head start", ghost().join() === "100,70", ghost());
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
        // Every round starts with the ghost waiting in the middle.
        for (const roundIndex of [3, 5, 8]) {
            start();
            set("roundIndex", roundIndex);
            poke(LABELS.ghostX, 10);
            poke(LABELS.ghostRest, 0);
            nextRound();
            ok("round " + (roundIndex + 2) + " starts with a resting ghost in the middle",
                peek(LABELS.ghostX) === 80 && peek(LABELS.ghostY) === 50 &&
                peek(LABELS.ghostRest) === CONST.ghostStartTicks,
                [peek(LABELS.ghostX), peek(LABELS.ghostY), peek(LABELS.ghostRest)]);
        }
        start();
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
        run(CONST.celebrationTicks - 1);
        ok("a catch does not move the ghost",
            [...ghost(), peek(LABELS.ghostRest), peek(LABELS.ghostFraction)].join() === held, held + " / " + ghost());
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
}

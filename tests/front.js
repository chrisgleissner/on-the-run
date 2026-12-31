// The front end as a player meets it: menu, rival ladder, hall and help pages, attract cycle, result
// with initials, rematch, two-player tally, pause and quit, and held joysticks across every change of
// screen. Joystick and keys drive the game; pokes only shorten matches. Texts are read as screen codes.
//
//   node tools/bridge.mjs --both tests/front.js
//   node tools/bridge.mjs --set 'PART="menu"' tests/front.js    (scene, menu, panel, result, rating, two, attract)
let bad = 0;
const failures = [];
const videoRun = run;
function ok(name, condition, detail = "") {
    if (!condition) {
        bad++;
        failures.push(name + " [" + detail + "]");
    }
    log((condition ? "ok   " : "FAIL ") + name + (detail === "" ? "" : " [" + detail + "]"));
}
const get = (name, player = 0) => peek(ZP[name] + player);
const set = (name, value, player = 0) => poke(ZP[name] + player, value);

// Screen codes to text; graphics of the game's font get a sign of their own.
const glyphs = {
    [CONST.starFullGlyph]: "*", [CONST.starEmptyGlyph]: "o", [CONST.lockGlyph]: "&",
    [CONST.crownGlyph]: "^", [CONST.arrowRightGlyph]: ">", [CONST.lineGlyph]: "_",
};
const decode = (code) => glyphs[code] ?? (code < 32 ? String.fromCharCode(code + 64) : code < 64 ? String.fromCharCode(code) : "#");
const text = (row, column = 0, length = 40 - column) => bytes(0x400 + 40 * row + column, length).map(decode).join("");
const line = (row) => text(row).trim();
const colour = (row, column) => peek(0xd800 + 40 * row + column) & 15;
const stored = (address, length) => bytes(address, length).map(decode).join("");
const rivalName = (rival) => stored(LABELS.rivalNames + 8 * rival, 8).trim();
const bcd = (value) => 10 * (value >> 4) + (value & 15);
const strength = (rival) => 100 * bcd(peek(LABELS.rivalStrength + rival));

// Goes on by game ticks and stops at the start of the game loop. Changes of screen take many frames.
function step(count, afterEach) {
    for (let done = 0; done < count; done++) {
        const before = peek(ZP.frame);
        for (let tries = 0; peek(ZP.frame) === before || cpu().pc !== MAIN; tries++) {
            if (tries === 300) throw new Error("the game loop stopped at " + JSON.stringify(cpu()));
            videoRun(5);
        }
        if (afterEach && afterEach(done)) return done + 1;
    }
    return 0;
}
// Port 1 shares its lines with the keys, and the emulated stick keeps driving all of them once used.
// Only the last check of the run touches it.
const release = () => joy2("");
const press = (keys, joystick = joy2) => {
    joystick(keys);
    step(2);
    joystick("");
    step(2);
};
const RUN_STOP = 0x80;
const tap = (key) => {
    poke(0xdc01, 0xff ^ key);
    poke(0xdc03, key);
    step(2);
    poke(0xdc03, 0);
    step(2);
};
const onTitle = () => get("state") === 0;
const panel = () => peek(LABELS.page);
const menu = () => [get("choice"), get("rival")].join();
const pause = (held) => {
    held("fire left");
    step(4);
};
// Choose a menu line from any other one.
const moveTo = (choice) => {
    while (get("choice") !== choice) press("down");
};
const chooseRival = (rival) => {
    moveTo(0);
    while (get("rival") !== rival) press(get("rival") < rival ? "right" : "left");
};
const playable = () => step(400, () => get("state") === 1 && !get("openingLevel") && !get("levelPause"));
// End the running match with these scores and wait for the result screen.
const finish = (mine, theirs, sources) => {
    playable();
    for (const [player, value] of [[0, mine], [1, theirs]]) {
        set("scoreHundreds", Math.floor(value / 100), player);
        set("score", (Math.floor(value / 10) % 10) * 16 + (value % 10), player);
        set("survivalFrames", 0, player);
        set("serpentLength", 8, player);
        const packed = (n) => (Math.floor(n / 10) % 10) * 16 + (n % 10);
        // Unless the case says otherwise, all of it was earned by running.
        const parts = sources ? sources[player] : [value, 0, 0, 0];
        parts.forEach((part, index) => {
            poke(LABELS.earnedHigh + 2 * index + player, packed(Math.floor(part / 100)));
            poke(LABELS.earnedLow + 2 * index + player, packed(part % 100));
        });
    }
    poke(LABELS.catchTime, 0);
    set("levelIndex", 4);
    set("nextLevel", 4);
    set("levelElapsed", CONST.levelSeconds - 1);
    set("framesToSecond", 1);
    if (!step(10, () => get("state") === 2)) throw new Error("the match did not end");
};
const waitForResult = () => step(CONST.resultWait + 1);

// The four rows of quadrant blocks that the game builds for a big word from its font.
const bigWord = (word) => Array.from({ length: 4 }, (_, row) =>
    [...word].flatMap((character) => {
        const code = character.charCodeAt(0);
        const screenCode = code >= 64 ? code - 64 : code;
        const [upper, lower] = bytes(0x3800 + 8 * screenCode + 2 * row, 2);
        return [3, 2, 1, 0].map((cell) => 96 + 4 * ((upper >> (2 * cell)) & 3) + ((lower >> (2 * cell)) & 3));
    }).join());
const showsBigWord = (word, column) => bigWord(word).every((codes, row) =>
    bytes(0x400 + 40 * (1 + row) + column, 4 * word.length).join() === codes);

// The points in one row of the table.
const tableRow = (player) => Number(text(7 + 2 * player, 33, 3));
const rated = () => 100 * bcd(peek(LABELS.rating)) + bcd(peek(LABELS.rating + 1));

// Rows of the menu below the picture.
const CARD = CONST.panelRow + 1;
const FACTS = CONST.panelRow + 3;
const WORDS = CONST.choiceLine;
const words = [[1, "2 PLAYERS"], [14, "HALL OF FAME"], [28, "HOW TO PLAY"]];
const arrowColumns = [0, 13, 27];

// Only the chosen word carries the arrow and is white.
const marked = (choice) => words.every(([column], index) =>
    (text(WORDS, arrowColumns[index], 1) === ">") === (choice === index + 1) &&
    (colour(WORDS, column) === 1) === (choice === index + 1));

at(MAIN, () => true);
videoRun(1500);
ok("the title appears", cpu().pc === MAIN && onTitle() && panel() === 0, JSON.stringify(cpu()));
ok("a new player starts with a rival of medium strength", get("rival") === 2, get("rival"));
chooseRival(0);
const part = typeof PART === "undefined" ? "all" : PART;
const selected = (name) => part === "all" || part === name;
if (selected("scene")) checkScene();
if (selected("menu")) checkMenu();
if (selected("panel")) checkSteadyPanel();
if (selected("result")) checkResult();
if (selected("rating")) checkRating();
if (selected("two")) checkTwoPlayers();
if (selected("attract")) checkAttract();
press("down", joy1);
ok("port 1 moves the menu too", get("choice") === 1);
failures.slice(0, 40).forEach((failure) => log("FAIL " + failure));
log(bad ? "FAILED " + bad : "ALL OK");

function checkCard(rival) {
    const name = "card of rival " + rival + ": ";
    ok(name + "position in the ladder", text(FACTS, 34, 3) === rival + 1 + "/8", text(FACTS, 34, 3));
    ok(name + "says what it starts", line(CONST.panelRow).includes(" 1 PLAYER VS COMPUTER "), line(CONST.panelRow));
    ok(name + "arrows", text(CARD, 8, 1) === "<" && text(CARD, 18, 1) === ">", line(CARD));
    ok(name + "name and trait", text(CARD, 10, 8).trim() === rivalName(rival) &&
        text(CARD, 21, 16).trim() === stored(LABELS.rivalTraits + 16 * rival, 16).trim(), line(CARD));
    ok(name + "strength", text(FACTS, 10, 8) === "STRENGTH" &&
        text(FACTS, 19, 4).trim() === String(strength(rival)), line(FACTS));
    const stars = peek(LABELS.careerStars + rival);
    ok(name + "stars", text(FACTS, 25, 3) === "*".repeat(stars) + "o".repeat(3 - stars), line(FACTS));
    ok(name + "how to choose and start", line(CONST.hintLine) === "FIRE: PLAY  LEFT: EASIER  RIGHT: HARDER",
        line(CONST.hintLine));
}
function checkMenu() {
    ok("the three words stand side by side", words.every(([column, word]) => text(WORDS, column, word.length) === word),
        line(WORDS));
    ok("the best rating stands below", text(CONST.bestLine, 11, 9) === "TOP RATED" &&
        text(CONST.bestLine, 21, 4).trim() === String(100 * bcd(peek(LABELS.hall + CONST.hallRating)) +
            bcd(peek(LABELS.hall + CONST.hallRating + 1))) &&
        text(CONST.bestLine, 26, 3) === stored(LABELS.hall, 3), line(CONST.bestLine));
    // Choice wraps in both directions.
    for (const [keys, expected] of [["down", 1], ["down", 2], ["down", 3], ["down", 0], ["up", 3], ["up", 2],
        ["up", 1], ["up", 0]]) {
        press(keys);
        ok("menu " + keys + " reaches " + expected, get("choice") === expected && marked(expected), get("choice"));
    }
    press("down");
    // Left and right step along the words and leave the rival alone.
    for (const [keys, expected] of [["right", 2], ["right", 3], ["left", 2], ["left", 1]]) {
        press(keys);
        ok("menu " + keys + " on the words reaches " + expected,
            get("choice") === expected && get("rival") === 0 && marked(expected), menu());
    }
    press("right");
    press("right");
    press("right");
    ok("right from the last word returns to the card", get("choice") === 0 && get("rival") === 0, menu());
    press("down");
    press("left");
    ok("left from the first word returns to the card", get("choice") === 0 && get("rival") === 0, menu());
    press("down");
    joy2("down");
    step(40);
    joy2("");
    step(2);
    ok("a held direction moves once", get("choice") === 2, get("choice"));
    press("up");
    press("up");
    // The ladder ends at the weakest and at the strongest rival, and every rival is open.
    press("left");
    ok("left stays at the weakest rival", get("rival") === 0);
    checkCard(0);
    for (let rival = 1; rival < 8; rival++) {
        press("right");
        ok("right leads to rival " + rival, get("rival") === rival, get("rival"));
        checkCard(rival);
    }
    press("right");
    ok("right stays at the strongest rival", get("rival") === 7);
    chooseRival(0);
    for (const [choice, hint] of [[1, "FIRE: PLAY  P1: PORT 2  P2: PORT 1"], [2, "FIRE: OPEN  UP/DOWN: BACK"]]) {
        moveTo(choice);
        ok("hint of menu entry " + choice, line(CONST.hintLine) === hint, line(CONST.hintLine));
    }

    // Hall of fame.
    moveTo(2);
    press("fire");
    ok("the hall opens", panel() === 1 && onTitle() && line(14) === "NAME   RATING   RIVAL", line(14));
    let previous = Infinity;
    for (let place = 0; place < CONST.hallEntries; place++) {
        const entry = LABELS.hall + place * CONST.hallEntrySize;
        const value = (offset) => 100 * bcd(peek(entry + offset)) + bcd(peek(entry + offset + 1));
        const rating = value(CONST.hallRating);
        const row = 16 + place;
        ok("hall place " + (place + 1), text(row, 7, 1) === String(place + 1) && text(row, 10, 3) === stored(entry, 3) &&
            text(row, 18, 4).trim() === String(rating) &&
            text(row, 26, 8).trim() === rivalName(peek(entry + CONST.hallRival)) &&
            rating <= previous, line(row));
        previous = rating;
    }
    press("fire");
    ok("fire closes the hall and keeps the line", panel() === 0 && onTitle() && get("choice") === 2);
    press("fire");
    press("down");
    ok("any direction closes a page without moving", panel() === 0 && get("choice") === 2);
    // Help.
    moveTo(3);
    press("fire");
    const pages = ["THE RUNNER SCORES EVERY SECOND", "GOLD: 5 FOR RUNNER, 2 FOR CHASER", "THE GHOST FREEZES WHO IT TOUCHES"];
    ok("help opens on its first page", panel() === 2 && text(15, 8).startsWith(pages[0]), line(15));
    ok("the help pictures are shown", (peek(0xd015) & 7) === 7, peek(0xd015));
    // A press turns to the next page; the one after the last returns to the menu.
    for (const [index, keys] of ["left", "fire", "down"].entries()) {
        press(keys);
        if (index < 2) {
            ok("a press on help page " + (index + 1) + " turns to the next", panel() === 3 + index &&
                text(15, 8).startsWith(pages[index + 1]), panel() + " " + line(15));
        }
    }
    ok("a press on the last help page returns to the menu", panel() === 0 && get("choice") === 3 &&
        text(WORDS, 1, 9) === "2 PLAYERS", [panel(), get("choice")]);
    // A page that the player opened stays until a key is pressed.
    press("fire");
    step(4 * CONST.idleTicks);
    ok("an opened help page stays", panel() === 2 && onTitle(), panel());
    for (let i = 0; i < 3; i++) press("fire");
    ok("three presses lead back to the menu", panel() === 0, panel());
    // Idle: hall, the three help pages in order, then the demonstration.
    const changes = [];
    for (let next = 1; next <= 4; next++) {
        const ticks = step(2 * CONST.idleTicks + 4, () => panel() === next);
        changes.push(ticks);
        ok("the idle title shows page " + next, panel() === next && onTitle() &&
            (next === 1 ? line(14).startsWith("NAME   RATING") : text(15, 8).startsWith(pages[next - 2])), line(15));
    }
    ok("each idle page lasts two ticks per unit", changes.slice(1).every((ticks) => ticks === 2 * CONST.idleTicks),
        changes.join());
    step(100);
    press("right");
    ok("a press returns from the tour to the menu", panel() === 0 && onTitle() && menu() === "3,0", menu());
    moveTo(0);
}

function checkResult() {
    chooseRival(0);
    // A held fire starts one match and no more.
    joy2("fire");
    step(2);
    ok("fire on the open rival starts a solo match", get("state") === 1 && get("mode") === 0 && get("rival") === 0);
    step(60);
    ok("held fire does not restart the match", get("state") === 1);
    release();
    playable();
    // Held input across the end of the match neither skips the result nor types initials.
    joy2("fire left");
    step(2);
    finish(300, 100);
    waitForResult();
    step(100);
    ok("held input cannot leave the result", get("state") === 2 && peek(LABELS.entering) === 1 &&
        peek(LABELS.entryLetter) === 0, [get("state"), peek(LABELS.entering), peek(LABELS.entryLetter)]);
    release();
    step(2);
    ok("a win is announced", showsBigWord("VICTORY", 6) && peek(LABELS.winner) === 0);
    ok("the table names both sides", text(7, 3, 8) === "PLAYER 1" && text(9, 3, 8).trim() === rivalName(0),
        line(7) + "|" + line(9));
    ok("the table shows the points", tableRow(0) === 300 && tableRow(1) === 100, tableRow(0) + "/" + tableRow(1));
    // Strength of the rival and two for each of the 200 points ahead.
    ok("the rating follows the formula", Math.abs(rated() - (strength(0) + 400)) <= 2 &&
        text(13, 8, 6) === "RATING" && text(13, 16, 4).trim() === String(rated()), line(13));
    ok("three times the points earn three stars", text(15, 18, 3) === "***" && peek(LABELS.careerStars) === 3);
    ok("the next rival is announced", text(17, 7).startsWith("NEXT, STRONGER RIVAL: " + rivalName(1)) &&
        peek(LABELS.lastRival) === 1 && get("rival") === 1, line(17));
    ok("the hall asks for initials", text(20, 8).startsWith("HALL OF FAME! INITIALS") &&
        text(20, 31, 3) === "YOU" && text(21, 31, 3) === "_  " && text(23, 1).startsWith("TYPE AND RETURN, OR JOYSTICK AND FIRE"),
        line(20) + "|" + line(21));
    // Initials: letters wrap through the full stop, the mark moves and fire confirms on the last one.
    for (const [keys, initials, mark] of [["up", "ZOU", "_  "], ["up", ".OU", "_  "], ["up", "AOU", "_  "],
        ["down", ".OU", "_  "], ["down", "ZOU", "_  "], ["right", "ZOU", " _ "], ["down", "ZNU", " _ "],
        ["right", "ZNU", "  _"], ["right", "ZNU", "  _"], ["left", "ZNU", " _ "], ["fire", "ZNU", "  _"]]) {
        press(keys);
        ok("initials after " + keys, text(20, 31, 3) === initials && text(21, 31, 3) === mark &&
            peek(LABELS.entering) === 1, text(20, 31, 3) + "|" + text(21, 31, 3));
    }
    press("fire");
    ok("fire on the last letter confirms", peek(LABELS.entering) === 0 && text(21, 31, 3) === "   " &&
        get("state") === 2 && text(23, 6).startsWith("FIRE: PLAY    UP/DOWN: MENU"), text(21, 31, 3) + line(23));
    ok("the entry is in the hall", stored(LABELS.hall + peek(LABELS.entryOffset), 3) === "ZNU");
    // The same with keys. Only the lines above the joystick ones can be pulled here: O, Q and RUN/STOP.
    // The other keys are compared with the matrix of the C64, and take the place of Q for a moment.
    const matrix = [`<>......`, `.WA.ZSE.`, `.RD.CFTX`, `.YG.BHUV`, `.IJ.MKON`, `.PL..,..`, `........`, `......Q!`];
    const keyCode = { "<": CONST.deleteKey, ">": CONST.returnKey, "!": CONST.stopCode };
    const wantedKeys = [...matrix.join("")].map((key, index) => index === 44 ? 46 : /[A-Z]/.test(key)
        ? key.charCodeAt(0) - 64 : keyCode[key] ?? 0);
    ok("the key table matches the matrix", bytes(LABELS.keyCodes, 64).join() === wantedKeys.join(),
        bytes(LABELS.keyCodes, 64).join());
    poke(LABELS.entering, 1);
    poke(LABELS.entryLetter, 0);
    const hitKey = (code) => {
        poke(LABELS.keyCodes + 7 * 8 + 6, code);
        tap(0x40);
    };
    for (const [code, initials, mark] of [[1, "ANU", " _ "], [2, "ABU", "  _"], [3, "ABC", "  _"],
        [CONST.deleteKey, "ABC", " _ "], [26, "AZC", "  _"], [CONST.stopCode, "AZC", "  _"]]) {
        hitKey(code);
        ok("initials after key " + code, text(20, 31, 3) === initials && text(21, 31, 3) === mark &&
            peek(LABELS.entering) === 1 && get("state") === 2, text(20, 31, 3) + "|" + text(21, 31, 3));
    }
    hitKey(CONST.returnKey);
    ok("RETURN confirms", peek(LABELS.entering) === 0 && get("state") === 2 &&
        stored(LABELS.hall + peek(LABELS.entryOffset), 3) === "AZC" && line(23) === "FIRE: PLAY    UP/DOWN: MENU", line(23));
    hitKey(1);
    ok("other keys do nothing then", get("state") === 2);
    poke(LABELS.lastInitials, [26, 14, 21]);
    // Rematch against the newly opened rival.
    joy2("fire");
    step(3);
    ok("fire after the entry plays again", get("state") === 1 && get("rival") === 1 && get("mode") === 0,
        [get("state"), get("rival")]);
    step(60);
    release();
    finish(100, 300);
    waitForResult();
    ok("a defeat is announced", showsBigWord("DEFEAT", 8) && peek(LABELS.winner) === 1);
    ok("a defeat earns the share of the strength and no stars", Math.abs(rated() - strength(1) / 2) <= 2 &&
        text(13, 16, 4).trim() === String(rated()) && line(15) === "", line(13) + "|" + line(15));
    ok("a poor rating stays out of the hall", !peek(LABELS.entering) && !line(20).includes("HALL"), line(20));
    // A direction held into the title does not move the menu.
    joy2("down");
    step(3);
    ok("a direction returns to the title", onTitle() && panel() === 0, get("state"));
    step(60);
    ok("the held direction does not move the menu", menu() === "0,1", menu());
    release();
    step(2);
    ok("the card shows the stars of the first rival", (press("left"), text(FACTS, 25, 3) === "***"), line(FACTS));
    // The second entry is offered the last initials.
    press("fire");
    finish(999, 10);
    waitForResult();
    ok("the last initials are offered again", text(20, 31, 3) === "ZNU", text(20, 31, 3));
    ok("every win leads on to the next rival", line(17).includes("STRONGER RIVAL") && get("rival") === 1 &&
        peek(LABELS.lastRival) === 1, line(17));
    press("fire");
    press("fire");
    press("fire");
    press("up");
    press("fire");
    finish(200, 200);
    waitForResult();
    ok("a draw is announced", showsBigWord("DRAW", 12) && peek(LABELS.winner) === 2 && line(15) === "", line(15));
    for (let letter = 0; letter < 3 && peek(LABELS.entering); letter++) press("fire");
    press("up");
    ok("back on the title", onTitle() && menu() === "0,1", menu());
}

function checkRating() {
    chooseRival(0);
    // Every point ahead counts twice, up to 800.
    for (const [mine, theirs, ahead] of [[120, 100, 40], [500, 101, 798], [501, 101, 800], [999, 10, 800]]) {
        press("fire");
        finish(mine, theirs);
        waitForResult();
        ok("rating at " + mine + " to " + theirs, rated() === strength(0) + ahead, [rated(), strength(0) + ahead]);
        for (let letter = 0; letter < 3 && peek(LABELS.entering); letter++) press("fire");
        press("up");
        chooseRival(0);
    }
}

// The picture's raster effect must not reach the text below it or any other screen.
function checkScene() {
    const dirty = (lines) => {
        const bad = new Set();
        let samples = 0;
        const sample = (registers) => {
            if (registers.line < lines[0] || registers.line >= lines[1]) {
                samples++;
                const background = peek(0xd021) & 15;
                const shift = peek(0xd016) & 7;
                if (background || shift) bad.add(`line ${registers.line}: ${background}/${shift}`);
            }
            return false;
        };
        at(LABELS.kernalRasterIrq, sample);
        at(MAIN, sample);
        for (let frame = 0; frame < 120; frame++) videoRun(1);
        at(LABELS.kernalRasterIrq, null);
        at(MAIN, () => true);
        return [samples, [...bad].slice(0, 5).join()];
    };
    const effect = () => {
        const colours = new Set();
        at(LABELS.kernalRasterIrq, (registers) => {
            colours.add(peek(0xd021) & 15);
            return false;
        });
        const shifts = new Set(bytes(LABELS.waterShift, 16).map((value) => value & 7));
        at(LABELS.kernalRasterIrq, null);
        return shifts.size;
    };
    step(40);
    ok("the water of the title ripples", effect() > 1, bytes(LABELS.waterShift, 16).join());
    let [samples, bad] = dirty([CONST.sceneTop, CONST.titleSplit + 2]);  // The split needs two lines to restore.
    ok("below and above the picture's effect the title is black and unshifted", samples > 100 && !bad,
        samples + " samples " + bad);
    for (const [name, open, close] of [
        ["a match", () => { moveTo(1); press("fire"); }, () => { tap(RUN_STOP); tap(RUN_STOP); }]]) {
        open();
        step(60);
        [samples, bad] = dirty([0, 0]);
        ok("no trace of the effect in " + name, get("state") === 1 && samples > 100 && !bad, samples + " samples " + bad);
        close();
    }
    ok("back on the title", onTitle(), get("state"));
    [samples, bad] = dirty([CONST.sceneTop, CONST.titleSplit + 2]);
    ok("and clean again on the title", samples > 100 && !bad, samples + " samples " + bad);
    moveTo(0);
}

function checkTwoPlayers() {
    moveTo(1);
    press("fire");
    ok("the second line starts two players", get("state") === 1 && get("mode") === 1 &&
        !get("computerControlled") && !get("computerControlled", 1));
    playable();
    ok("both names are on the status row", text(0, 0, 8) === "PLAYER 1" && text(0, 32, 8) === "PLAYER 2", text(0));

    // Pause and quit with the stick held.
    pause(joy2);
    let x = get("playerX");
    tap(RUN_STOP);
    ok("RUN/STOP pauses with the stick held", get("paused") === 1 && text(24).trim() === "PAUSED  FIRE: PLAY ON  RUN/STOP: QUIT",
        [get("paused"), get("state"), peek(LABELS.catchTime), text(24)]);
    x = get("playerX");
    step(100);
    ok("nothing moves while paused", get("playerX") === x && get("paused") === 1);
    release();
    step(2);
    press("fire");
    joy2("left");
    step(20);
    ok("fire resumes", get("paused") === 0 && get("playerX") !== x, [x, get("playerX")]);
    tap(RUN_STOP);
    tap(RUN_STOP);
    ok("RUN/STOP quits a paused match", onTitle() && panel() === 0 && get("paused") === 0);
    step(60);
    ok("the held stick does nothing on the title", onTitle() && menu() === "1,0" && panel() === 0, menu());
    release();
    step(2);

    const tallies = () => [text(15, 16, 2), text(15, 21, 2)].join("-");
    press("fire");
    finish(120, 80);
    waitForResult();
    ok("player 1 wins", showsBigWord("P1 WINS", 6) && peek(LABELS.winner) === 0);
    ok("two people get a tally instead of a rating", text(13, 14, 11) === "MATCHES WON" && tallies() === "01-00" &&
        !line(13).includes("RATING") && !line(20).includes("HALL") && text(9, 3, 8) === "PLAYER 2",
        line(13) + "|" + tallies());
    press("fire");
    ok("fire rematches", get("state") === 1 && get("mode") === 1);
    finish(80, 120);
    waitForResult();
    ok("player 2 wins", showsBigWord("P2 WINS", 6) && tallies() === "01-01", tallies());
    press("fire");
    finish(90, 90);
    waitForResult();
    ok("a draw leaves the tally", showsBigWord("DRAW", 12) && tallies() === "01-01", tallies());
    press("fire");
    finish(120, 80);
    waitForResult();
    ok("the tally counts on", tallies() === "02-01", tallies());
    press("up");
    ok("a direction returns to the title", onTitle() && get("choice") === 1);
    moveTo(0);
}

function checkAttract() {
    const chosen = menu();
    press("down");  // Start the idle time afresh.
    press("up");
    const awaitDemo = () => step(12 * CONST.idleTicks, () => get("state") === 1 && get("demo") === 1);
    const ticks = awaitDemo();
    ok("the idle title ends in a demonstration", ticks > 0 && get("computerControlled") === 1 &&
        get("computerControlled", 1) === 1 && get("mode") === 0, ticks);
    ok("five pages pass before it", ticks >= 10 * CONST.idleTicks - 6 && ticks <= 10 * CONST.idleTicks + 1, ticks);
    step(200);
    ok("the demonstration is marked", text(24, 17, 5) === "DEMO ", text(24));
    joy2("fire");
    step(3);
    ok("input ends the demonstration", onTitle() && !get("demo") && panel() === 0 && menu() === chosen, menu());
    step(60);
    ok("the held button does nothing more", onTitle() && menu() === chosen && panel() === 0);
    release();
    step(2);
    ok("a second demonstration follows", awaitDemo() > 0);
    const length = step(CONST.demoTicks + 100, () => get("state") !== 1);
    ok("an untouched demonstration ends on time", length === CONST.demoTicks + 1, length);
    ok("the title returns with the menu as it was", onTitle() && panel() === 0 && menu() === chosen, menu());
}

// Changing the rival or the menu entry must leave everything else on the screen alone in every single frame.
function checkSteadyPanel() {
    const first = 51 + 8 * CONST.panelRow;
    const part = (left, right, top, bottom) => {
        const colours = [];
        for (let y = top; y < bottom; y += 2) for (let x = left; x < right; x += 2) colours.push(pixel(x + 24, y));
        return colours.join("");
    };
    const heading = () => part(80, 232, first, first + 8);
    const frameSides = () => part(16, 24, first + 8, first + 32) + part(296, 304, first + 8, first + 32);
    const wordRow = () => part(112, 320, first + 48, first + 56);
    let changes = 0;
    let presses = 0;
    for (const [keys, parts] of [["right", [heading, frameSides, wordRow]], ["right", [heading, frameSides, wordRow]],
        ["left", [heading, frameSides, wordRow]], ["left", [heading, frameSides, wordRow]],
        ["down", [heading, wordRow]], ["up", [heading, wordRow]]]) {
        step(6);
        videoRun(1);
        const before = parts.map((area) => area()).join();
        presses++;
        joy2(keys);
        for (let i = 0; i < 12; i++) {
            if (i === 4) joy2("");
            videoRun(1);
            if (parts.map((area) => area()).join() !== before) changes++;
        }
    }
    ok("the panel stands still while the choice changes", presses === 6 && !changes, changes + " disturbed frames");
}

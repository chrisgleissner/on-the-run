// The front end as a player meets it: menu, rival ladder, hall and help pages, attract cycle, result
// with initials, rematch, two-player tally, pause and quit, and held joysticks across every change of
// screen. Joystick and keys drive the game; pokes only shorten matches. Texts are read as screen codes.
//
//   node tools/bridge.mjs --both tests/front.js
//   node tools/bridge.mjs --set 'PART="menu"' tests/front.js    (scene, menu, panel, result, hall, two, attract)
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
    [CONST.starFullGlyph]: "*", [CONST.starEmptyGlyph]: "o", [CONST.heartGlyph]: "&",
    [CONST.crownGlyph]: "^", [CONST.arrowRightGlyph]: ">", [CONST.lineGlyph]: "_",
};
const decode = (code) => glyphs[code] ?? (code < 32 ? String.fromCharCode(code + 64) : code < 64 ? String.fromCharCode(code) : "#");
const text = (row, column = 0, length = 40 - column) => bytes(0x400 + 40 * row + column, length).map(decode).join("");
const line = (row) => text(row).trim();
const colour = (row, column) => peek(0xd800 + 40 * row + column) & 15;
const stored = (address, length) => bytes(address, length).map(decode).join("");
const rivalName = (rival) => stored(LABELS.rivalNames + 8 * rival, 8).trim();
const bcd = (value) => 10 * (value >> 4) + (value & 15);
const packed = (n) => (Math.floor(n / 10) % 10) * 16 + (n % 10);
// An entry of the hall: table 0 for one player, 1 for two.
const entry = (table, place) => {
    const address = LABELS.hall + table * CONST.hallSize + place * CONST.hallEntrySize;
    const [high, low, round] = bytes(address + CONST.hallScore, 3);
    return { name: stored(address, 3), points: 10 * (100 * bcd(high) + bcd(low)), round: bcd(round) };
};
const table = (index) => Array.from({ length: CONST.hallEntries }, (_, place) => entry(index, place));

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
const playable = () => step(400, () => get("state") === 1 && !get("openingLevel") && !get("levelPause") &&
    peek(LABELS.revealColumn) === 20);
// End the running match with these points in this round and wait for the result screen.
const finish = (mine, theirs, round = 1) => {
    playable();
    for (const [player, value] of [[0, mine], [1, theirs]]) {
        set("scoreHundreds", packed(Math.floor(value / 1000)), player);
        set("score", packed(Math.floor(value / 10) % 100), player);
    }
    poke(LABELS.round, packed(round));
    // The last turn: of the tenth round for two people, with the last life against the computer.
    if (get("mode")) {
        set("roundIndex", CONST.roundsForTwo - 1);
        set("turn", 1);
    } else {
        set("lives", 0);
    }
    poke(LABELS.catchTime, 1);
    if (!step(10, () => get("state") === 2)) throw new Error("the match did not end");
};
const waitForResult = () => step(CONST.resultWait + 1);
// Confirm the initials of the person being asked, not those of the next one.
const enterInitials = () => {
    const player = peek(LABELS.entryPlayer);
    for (let letter = 0; letter < 3 && peek(LABELS.entering) && peek(LABELS.entryPlayer) === player; letter++) {
        press("fire");
    }
};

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

// Rows of the menu below the picture.
const CARD = CONST.panelRow + 1;
const FACTS = CONST.panelRow + 3;
const WORDS = CONST.choiceLine;
const words = [[1, "2 PLAYERS"], [13, "SCORES"], [21, "RULES"], [28, "MUSIC: ON"]];
const arrowColumns = [0, 12, 20, 27];

// Only the chosen word carries the arrow and is white.
const marked = (choice) => words.every(([column], index) =>
    (text(WORDS, arrowColumns[index], 1) === ">") === (choice === index + 1) &&
    (colour(WORDS, column) === 1) === (choice === index + 1));

at(MAIN, () => true);
videoRun(1500);
ok("the title appears", cpu().pc === MAIN && onTitle() && panel() === 0, JSON.stringify(cpu()));
ok("a new player starts with the first rival", get("rival") === 0, get("rival"));
const part = typeof PART === "undefined" ? "all" : PART;
const selected = (name) => part === "all" || part === name;
if (selected("scene")) checkScene();
if (selected("menu")) checkMenu();
if (selected("panel")) checkSteadyPanel();
if (selected("result")) checkResult();
if (selected("hall")) checkHall();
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
    ok(name + "first round", text(FACTS, 10, 15) === "STARTS AT ROUND" &&
        text(FACTS, 26, 2).trim() === String(2 * rival + 1), line(FACTS));
    ok(name + "how to choose and start", line(CONST.hintLine) === "FIRE: PLAY  LEFT: EASIER  RIGHT: HARDER",
        line(CONST.hintLine));
}
// The best score of a way to play, below the menu.
function checkBest(index, name) {
    const best = entry(index, 0);
    ok("the best score " + name + " stands below", text(CONST.bestLine, 11, 10) === "BEST SCORE" &&
        text(CONST.bestLine, 22, 5).trim() === String(best.points) && text(CONST.bestLine, 28, 3) === best.name,
        line(CONST.bestLine));
}
function checkMenu() {
    ok("the four words stand side by side", words.every(([column, word]) => text(WORDS, column, word.length) === word),
        line(WORDS));
    checkBest(0, "against the computer");
    moveTo(1);
    checkBest(1, "of two people");
    moveTo(0);
    // Choice wraps in both directions.
    for (const [keys, expected] of [["down", 1], ["down", 2], ["down", 3], ["down", 4], ["down", 0], ["up", 4],
        ["up", 3], ["up", 2], ["up", 1], ["up", 0]]) {
        press(keys);
        ok("menu " + keys + " reaches " + expected, get("choice") === expected && marked(expected), get("choice"));
    }
    press("down");
    // Left and right step along the words and leave the rival alone.
    for (const [keys, expected] of [["right", 2], ["right", 3], ["right", 4], ["left", 3], ["left", 2], ["left", 1]]) {
        press(keys);
        ok("menu " + keys + " on the words reaches " + expected,
            get("choice") === expected && get("rival") === 0 && marked(expected), menu());
    }
    press("right");
    press("right");
    press("right");
    press("right");
    ok("right from the last word returns to the card", get("choice") === 0 && get("rival") === 0, menu());
    press("down");
    press("left");
    ok("left from the first word returns to the card", get("choice") === 0 && get("rival") === 0, menu());
    moveTo(4);
    ok("music starts on", peek(LABELS.musicOn) === 1 && text(WORDS, 28, 9) === "MUSIC: ON", text(WORDS, 28, 9));
    press("fire");
    ok("fire turns music off and stays on the title", onTitle() && get("choice") === 4 && peek(LABELS.musicOn) === 0 &&
        text(WORDS, 28, 10) === "MUSIC: OFF", text(WORDS, 28, 10));
    press("fire");
    ok("fire turns music on again", onTitle() && get("choice") === 4 && peek(LABELS.musicOn) === 1 &&
        text(WORDS, 28, 9) === "MUSIC: ON", text(WORDS, 28, 9));
    moveTo(0);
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
    for (const [choice, hint] of [[1, "FIRE: PLAY  P1: PORT 2  P2: PORT 1"], [2, "FIRE: OPEN  UP/DOWN: BACK"],
        [3, "FIRE: OPEN  UP/DOWN: BACK"], [4, "FIRE: CHANGE  KEY M: AT ANY TIME"]]) {
        moveTo(choice);
        ok("hint of menu entry " + choice, line(CONST.hintLine) === hint, line(CONST.hintLine));
    }

    // Hall of fame.
    moveTo(2);
    press("fire");
    ok("the hall opens", panel() === 1 && onTitle(), panel());
    checkHallPage();
    press("fire");
    ok("fire closes the hall and keeps the line", panel() === 0 && onTitle() && get("choice") === 2);
    press("fire");
    press("down");
    ok("any direction closes a page without moving", panel() === 0 && get("choice") === 2);
    // Help.
    moveTo(3);
    press("fire");
    const pages = ["THE RING MARKS THE CHASER", "GOLD: 10 X ROUND", "THE GHOST FREEZES WHO IT TOUCHES"];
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
            (next === 1 ? line(14) === "1 PLAYER           2 PLAYERS" : text(15, 8).startsWith(pages[next - 2])), line(15));
    }
    ok("each idle page lasts two ticks per unit", changes.slice(1).every((ticks) => ticks === 2 * CONST.idleTicks),
        changes.join());
    step(100);
    press("right");
    ok("a press returns from the tour to the menu", panel() === 0 && onTitle() && menu() === "3,0", menu());
    moveTo(0);
}

// Both tables side by side, each sorted.
function checkHallPage() {
    ok("the hall names both ways to play", line(CONST.panelRow) === "1 PLAYER           2 PLAYERS",
        line(CONST.panelRow));
    for (const [index, column] of [[0, 4], [1, 23]]) {
        const entries = table(index);
        entries.forEach((item, place) => {
            const row = CONST.panelRow + 2 + place;
            ok("table " + (index + 1) + " place " + (place + 1), text(row, column, 1) === String(place + 1) &&
                text(row, column + 3, 3) === item.name && text(row, column + 8, 5).trim() === String(item.points),
                line(row));
        });
        ok("table " + (index + 1) + " is sorted", entries.every((item, i) => !i || item.points <= entries[i - 1].points),
            entries.map((item) => item.points).join());
    }
}

function checkResult() {
    chooseRival(0);
    // A held fire starts one match and no more.
    joy2("fire");
    step(2);
    ok("fire on the card starts a solo match", get("state") === 1 && get("mode") === 0 && get("rival") === 0);
    step(60);
    ok("held fire does not restart the match", get("state") === 1);
    release();
    playable();
    // Held input across the end of the match neither skips the result nor types initials.
    joy2("fire left");
    step(2);
    finish(12300, 300, 7);
    waitForResult();
    step(100);
    ok("held input cannot leave the result", get("state") === 2 && peek(LABELS.entering) === 1 &&
        peek(LABELS.entryLetter) === 0, [get("state"), peek(LABELS.entering), peek(LABELS.entryLetter)]);
    release();
    step(2);
    ok("the end is announced", showsBigWord("GAME OVER", 2) && peek(LABELS.winner) === 3, peek(LABELS.winner));
    ok("score and round are shown", text(8, 8, 5) === "SCORE" && text(8, 27, 5).trim() === "12300" &&
        text(10, 8, 5) === "ROUND" && text(10, 30, 2).trim() === "7", line(8) + "|" + line(10));
    ok("the entry heads the table with its round", entry(0, 0).points === 12300 && entry(0, 0).round === 7 &&
        entry(0, 1).points === 5000, JSON.stringify(entry(0, 0)));
    ok("the hall asks for initials", text(18, 8).startsWith("HALL OF FAME! INITIALS") &&
        text(18, 31, 3) === "YOU" && text(19, 31, 3) === "_  " &&
        text(23, 1).startsWith("TYPE AND RETURN, OR JOYSTICK AND FIRE"), line(18) + "|" + line(19));
    // Initials: letters wrap through the full stop, the mark moves and fire confirms on the last one.
    for (const [keys, initials, mark] of [["up", "ZOU", "_  "], ["up", ".OU", "_  "], ["up", "AOU", "_  "],
        ["down", ".OU", "_  "], ["down", "ZOU", "_  "], ["right", "ZOU", " _ "], ["down", "ZNU", " _ "],
        ["right", "ZNU", "  _"], ["right", "ZNU", "  _"], ["left", "ZNU", " _ "], ["fire", "ZNU", "  _"]]) {
        press(keys);
        ok("initials after " + keys, text(18, 31, 3) === initials && text(19, 31, 3) === mark &&
            peek(LABELS.entering) === 1, text(18, 31, 3) + "|" + text(19, 31, 3));
    }
    press("fire");
    ok("fire on the last letter confirms", peek(LABELS.entering) === 0 && text(19, 31, 3) === "   " &&
        get("state") === 2 && line(23) === "FIRE: PLAY    UP/DOWN: MENU", text(19, 31, 3) + line(23));
    ok("the entry is in the hall", entry(0, 0).name === "ZNU", entry(0, 0).name);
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
        ok("initials after key " + code, text(18, 31, 3) === initials && text(19, 31, 3) === mark &&
            peek(LABELS.entering) === 1 && get("state") === 2, text(18, 31, 3) + "|" + text(19, 31, 3));
    }
    hitKey(CONST.returnKey);
    ok("RETURN confirms", peek(LABELS.entering) === 0 && get("state") === 2 && entry(0, 0).name === "AZC" &&
        line(23) === "FIRE: PLAY    UP/DOWN: MENU", line(23));
    hitKey(1);
    ok("other keys do nothing then", get("state") === 2);
    poke(LABELS.lastInitials, [26, 14, 21]);
    // Another try against the same rival.
    joy2("fire");
    step(3);
    ok("fire after the entry plays again from the start", get("state") === 1 && get("rival") === 0 &&
        get("mode") === 0 && get("lives") === 3 && get("roundIndex") === 0 && !get("score") && !get("scoreHundreds"),
        [get("state"), get("rival"), get("lives"), get("roundIndex")]);
    step(60);
    release();
    // As many points as the last entry stay out.
    const lowest = entry(0, CONST.hallEntries - 1).points;
    finish(lowest, 0);
    waitForResult();
    ok("a score that only equals the last entry stays out", !peek(LABELS.entering) && !line(18).includes("HALL"),
        line(18));
    // A direction held into the title does not move the menu.
    joy2("down");
    step(3);
    ok("a direction returns to the title", onTitle() && panel() === 0, get("state"));
    step(60);
    ok("the held direction does not move the menu", menu() === "0,0", menu());
    release();
    step(2);
    checkBest(0, "after a record");
    press("fire");
    finish(0, 0);
    waitForResult();
    ok("nothing is not a score", !peek(LABELS.entering), peek(LABELS.entering));
    press("up");
    // Equal scores keep the older entry on top, and the last initials are offered again.
    press("fire");
    finish(12300, 10, 9);
    waitForResult();
    ok("the last initials are offered again", text(18, 31, 3) === "ZNU", text(18, 31, 3));
    ok("an equal score comes below the older one", entry(0, 0).name === "AZC" && entry(0, 1).points === 12300 &&
        entry(0, 1).round === 9, JSON.stringify([entry(0, 0), entry(0, 1)]));
    enterInitials();
    ok("the older entry keeps its initials", entry(0, 0).name === "AZC" && entry(0, 1).name === "ZNU",
        [entry(0, 0).name, entry(0, 1).name]);
    press("up");
    ok("back on the title", onTitle() && menu() === "0,0", menu());
    // A later rival is remembered for the next time.
    chooseRival(3);
    press("fire");
    finish(0, 0);
    waitForResult();
    ok("the chosen rival is kept", peek(LABELS.lastRival) === 3 && get("rival") === 3,
        [peek(LABELS.lastRival), get("rival")]);
    press("up");
    chooseRival(0);
}

// The hall page shows new entries.
function checkHall() {
    press("fire");
    finish(99990, 0, 99);
    waitForResult();
    enterInitials();
    press("up");
    ok("the highest score heads the table", entry(0, 0).points === 99990 && entry(0, 0).round === 99,
        JSON.stringify(entry(0, 0)));
    moveTo(2);
    press("fire");
    checkHallPage();
    press("fire");
    moveTo(0);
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
    step(CONST.openingHeadStart);  // Player 1 chases first and has to wait.
    ok("both names are on the status row", text(0, 0, 8) === "PLAYER 1" && text(0, 32, 8) === "PLAYER 2", text(0));

    // Pause and quit with the stick held.
    pause(joy2);
    let x = get("playerX");
    tap(RUN_STOP);
    ok("RUN/STOP pauses with the stick held", get("paused") === 1 && text(24).trim() === "PAUSED  FIRE: PLAY ON  RUN/STOP: QUIT",
        [get("paused"), get("state"), peek(LABELS.catchTime), text(24)]);
    // The bar of a tick that had no time for it must not be drawn over the words.
    const energy = bytes(ZP.sprintEnergy, 2);
    poke(ZP.sprintEnergy, energy.map((value) => value ^ 8));
    step(2);
    ok("no sprint bar covers the words of a pause", text(24).trim() === "PAUSED  FIRE: PLAY ON  RUN/STOP: QUIT", text(24));
    poke(ZP.sprintEnergy, energy);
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

    const tallies = () => [text(14, 23, 2), text(14, 28, 2)].join("-");
    const solo = JSON.stringify(table(0));
    press("fire");
    finish(300, 0, 10);
    waitForResult();
    ok("player 1 wins", showsBigWord("P1 WINS", 6) && peek(LABELS.winner) === 0);
    ok("two people get a tally and both scores", text(14, 10, 11) === "MATCHES WON" && tallies() === "01-00" &&
        text(8, 8, 8) === "PLAYER 1" && text(10, 8, 8) === "PLAYER 2" && text(8, 27, 5).trim() === "300" &&
        text(10, 27, 5).trim() === "0", line(14) + "|" + line(8) + "|" + line(10));
    ok("a score of nothing and a small one do not ask", !peek(LABELS.entering), peek(LABELS.entering));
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
    // Both people reach the table of two, the second above the first.
    finish(20000, 25000, 10);
    waitForResult();
    ok("the winner is by points", showsBigWord("P2 WINS", 6) && tallies() === "01-02", tallies());
    ok("player 1 is asked first", peek(LABELS.entering) === 1 && peek(LABELS.entryPlayer) === 0 &&
        text(16, 16, 8) === "PLAYER 1", [peek(LABELS.entering), line(16)]);
    press("up");
    enterInitials();
    ok("then player 2", peek(LABELS.entering) === 1 && peek(LABELS.entryPlayer) === 1, line(16));
    ok("player 2 is named and offered the last initials", text(16, 16, 8) === "PLAYER 2" &&
        text(18, 31, 3) === entry(1, 1).name, line(16) + "|" + line(18));
    press("down");
    enterInitials();
    ok("both entries are kept with their initials", peek(LABELS.entering) === 0 && entry(1, 0).points === 25000 &&
        entry(1, 1).points === 20000 && entry(1, 0).name !== entry(1, 1).name && entry(1, 0).round === 10,
        JSON.stringify([entry(1, 0), entry(1, 1)]));
    ok("the table of one player is untouched", JSON.stringify(table(0)) === solo);
    press("fire");
    // Only player 2 qualifies.
    finish(0, 30000, 10);
    waitForResult();
    ok("player 2 alone is asked", peek(LABELS.entering) === 1 && peek(LABELS.entryPlayer) === 1 &&
        text(16, 16, 8) === "PLAYER 2", [peek(LABELS.entryPlayer), line(16)]);
    enterInitials();
    ok("and no one after", !peek(LABELS.entering) && entry(1, 0).points === 30000);
    press("up");
    ok("a direction returns to the title", onTitle() && get("choice") === 1);
    checkBest(1, "after a record of two");
    moveTo(2);
    press("fire");
    checkHallPage();
    press("fire");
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

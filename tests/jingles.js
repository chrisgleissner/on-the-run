// for p in intro end skip pause off demo; do node tools/bridge.mjs [--both] --set 'PART="'$p'"' tests/jingles.js; done
// The intro before a round and the jingles at the end of a turn: they start at once, use all three voices, keep to
// their grid of rows, are never cut, and the song takes over with the first beat of a bar. The raster interrupt calls
// updateSound once per tick of sound, so the checks count those ticks.
let bad = 0;
const ok = (name, condition, detail = "") => {
    bad += !condition;
    log((condition ? "ok   " : "FAIL ") + name + (detail === "" ? "" : ` [${detail}]`));
};
const label = (name, index = 0) => peek(LABELS[name] + index);
const three = (name) => bytes(LABELS[name], 3);
const videoRun = run;
const step = (count, until) => {
    for (let done = 0; done < count; done++) {
        const before = peek(ZP.frame);
        for (let tries = 0; peek(ZP.frame) === before || cpu().pc !== MAIN; tries++) {
            if (tries === 300) throw new Error("the game loop stopped at " + JSON.stringify(cpu()));
            videoRun(5);
        }
        if (until && until()) return done + 1;
    }
    return 0;
};

at(MAIN, () => true);
videoRun(1500);

// Log every attack, and the gates after every tick of sound.
let tick = 0;
let attacks = [];
let ticks = [];
let playing = () => "";
const inSong = () => label("activeHeader", CONST.songBars + 1) === LABELS.songHeader >> 8;
at(LABELS.updateSound, () => {
    tick++;
    ticks.push({ gates: three("voiceWave").filter((wave) => wave & 1).length, left: label("jingleTime"),
        song: inSong(), places: three("orderStep"), pad: label("padLevel") });
    return false;
});
at(LABELS.startEvent, (registers) => {
    if (label("nextKind", registers.x) === CONST.noteEvent) {
        attacks.push({ tick, voice: registers.x, note: label("nextNote", registers.x) + label("voiceKey", registers.x),
            drum: label("nextHit", registers.x), song: inSong(), place: label("orderStep", registers.x) });
    }
    return false;
});
const clear = () => { tick = 0; attacks = []; ticks = []; };
const rowsOf = () => label("activeHeader");
const onGrid = (list, row) => list.every((attack) => (attack.tick - list[0].tick) % row === 0);
const inBar = (voice) => attacks.filter((attack) => attack.voice === voice);
const show = (list) => list.map((a) => `${a.tick}:${a.voice}:${a.drum < 255 ? "d" + a.drum : ""}${a.note ? "n" + a.note : ""}`).join(" ");
const firstSong = (from) => attacks.filter((attack) => attack.tick > from);

const fire = () => { joy2("fire"); step(1); joy2(""); };
const begin = (choice) => {
    poke(ZP.choice, choice);
    step(2);
    clear();
    fire();
};
const quit = () => {
    for (let press = 0; press < 2; press++) {
        poke(0xdc01, 0x7f); poke(0xdc03, 0x80); step(2); poke(0xdc03, 0); step(2);
    }
    if (peek(ZP.state) !== 0) throw new Error("no title");
};
const entry = () => three("songHeader").length && bytes(LABELS.songHeader + CONST.songEntry, 3);

// The intro of the song that is loaded now: call it on the first ticks of a banner.
function checkIntro(name, musicOn) {
    const length = peek(LABELS.songHeader + CONST.songIntro);
    const row = rowsOf();
    step(CONST.pauseFrames - 20);
    const intro = attacks.filter((attack) => attack.tick <= attacks[0].tick + length - 1);
    ok(`${name}: the intro lasts two to three seconds`, length >= 100 && length <= 150, length);
    ok(`${name}: it starts at once`, attacks[0].tick <= 2, attacks[0].tick);
    ok(`${name}: all voices play on the grid`, onGrid(intro, row) && new Set(intro.map((a) => a.voice)).size === 3 &&
        ticks.slice(0, length).filter((t) => t.gates === 3).length > length / 3, show(intro));
    const later = firstSong(attacks[0].tick + length - 1);
    if (musicOn) {
        ok(`${name}: the song follows on the next beat`, later[0].tick === attacks[0].tick + length &&
            later.every((a) => a.place > entry()[a.voice]) && onGrid([attacks[0], ...later], row), later[0].tick);
    } else {
        ok(`${name}: without music nothing follows`, later.length === 0, show(later.slice(0, 5)));
    }
}

// Let the catch or the end of the clock decide the running turn.
function decide({ turn, chaser, caught, lives = 3, place }) {
    step(CONST.pauseFrames + 80, () => !peek(ZP.levelPause) && label("revealColumn") === 20);
    for (const [name, value] of [["turn", turn], ["chaser", chaser], ["lives", lives], ["headStart", 0], ["tagArmed", 1],
        ["levelElapsed", 1], ["framesToSecond", 50], ["computerControlled", 0]]) poke(ZP[name], value);
    poke(ZP.computerControlled + 1, 0);
    poke(ZP.playerX, 60); poke(ZP.playerX + 1, caught ? 100 : 130);
    poke(ZP.playerY, 14); poke(ZP.playerY + 1, 14);
    poke(LABELS.ghostRest, 250);
    step(3 + (place ?? 0));
    if (caught) poke(ZP.playerX + 1, 65);
    else {
        poke(ZP.levelElapsed, peek(ZP.turnLimit) - 1);
        poke(ZP.framesToSecond, 1);
    }
    clear();
    step(1);
}

function checkEnd(name, setup, { jingle, resumes, musicOn = true }) {
    decide(setup);
    ok(`${name}: its jingle is chosen`, (label("jinglePlays") & 3) === jingle && label("jinglePlays") > 0, label("jinglePlays"));
    const places = three("resumeStep");
    step(CONST.celebrationTicks - 4);
    const all = attacks.filter((a) => !a.song);
    // Ticks of sound before the decision count as well: one on PAL, up to two on NTSC, where a spare frame has one.
    ok(`${name}: it starts at once`, all[0].tick <= (peek(ZP.videoStandard) ? 3 : 4), all[0].tick);
    ok(`${name}: three voices on the grid`, onGrid(all, 5) && new Set(all.map((a) => a.voice)).size === 3, show(all));
    const song = attacks.filter((a) => a.song && a.tick >= all[0].tick);
    if (resumes && musicOn) {
        const at = all[0].tick + CONST.jingleBar;
        const first = three("resumeStep").map((place) => place + 1);
        ok(`${name}: the song returns at the beat after the bar`, song[0].tick === at,
            [song[0].tick, at]);
        ok(`${name}: all voices begin the same bar`, song.filter((a) => a.tick < at + 30).every((a) => a.place - first[a.voice] <= 1),
            show(song.slice(0, 8)));
        // The lists differ in length, but the interrupted bar must be the same one in every voice.
        ok(`${name}: the voices agree on the bar`, new Set(three("resumeStep").map((place, voice) => barsBefore(voice, place))).size === 1,
            three("resumeStep"));
    } else {
        ok(`${name}: no song starts`, song.length === 0, show(song.slice(0, 4)));
    }
}
// Count the bars in the list of a voice up to a place.
function barsBefore(voice, place) {
    const list = peek(LABELS.songHeader + CONST.songOrdersLow + voice) + 256 * peek(LABELS.songHeader + CONST.songOrdersHigh + voice);
    return bytes(list, 255).slice(0, place + 1).filter((value) => value < 0xc0).length;
}

const part = typeof PART === "undefined" ? "all" : PART;
const wants = (name) => part === "all" || part === name;
const musicWas = label("musicOn");
if (wants("intro")) {
    for (let song = 0; song < CONST.levelSongs; song++) {
        begin(0);
        if (song) {
            step(5);
            poke(ZP.roundIndex, song - 1);
            poke(ZP.turn, 1);
            poke(ZP.levelPause, 0);
            clear();
            poke(LABELS.catchTime, 1);
            at(LABELS.selectSong, () => { attacks = []; return false; });  // The song before may still start a note.
            step(1);
            at(LABELS.selectSong, null);
            attacks = attacks.filter((a) => a.song && a.tick >= tick - 1);
            const shift = tick - 1;
            attacks.forEach((a) => { a.tick -= shift; });
            tick -= shift;
            ticks = [];
        }
        log("song", song);
        checkIntro("song " + song, true);
        quit();
    }
}
if (wants("end")) {
    begin(0);
    checkEnd("the player catches", { turn: 0, chaser: 0, caught: true }, { jingle: 0, resumes: true });
    step(20);
    // A catch near the end of a bar finds the voices reading into the next one at different ticks.
    for (let wait = 1; wait < 8; wait++) {
        decide({ turn: 0, chaser: 0, caught: true, place: 90 - 2 * wait });
        step(30);
        ok("the voices agree on the bar after a catch at any time " + wait,
            new Set(three("resumeStep").map((place, voice) => barsBefore(voice, place))).size === 1, three("resumeStep"));
        step(100);
    }
    checkEnd("the rival escapes", { turn: 0, chaser: 0, caught: false }, { jingle: 3, resumes: true });
    step(20);
    checkEnd("the rival catches", { turn: 1, chaser: 1, caught: true }, { jingle: 1, resumes: false });
    step(40, () => peek(ZP.levelPause) > 0);
    checkEnd("the player escapes", { turn: 1, chaser: 1, caught: false }, { jingle: 2, resumes: false });
    step(40, () => peek(ZP.levelPause) > 0);
    checkEnd("the last life", { turn: 0, chaser: 0, caught: false, lives: 1 }, { jingle: 3, resumes: false });
    step(200, () => peek(ZP.state) === 2);
    ok("no jingle is left on the result", peek(ZP.state) === 2 && label("jingleTime") === 0, [peek(ZP.state), label("jingleTime")]);
}
if (wants("skip")) {
    for (const music of [1, 0]) {
        poke(LABELS.musicOn, music);
        begin(0);
        step(20);
        fire();
        step(60, () => peek(ZP.levelPause) > 0 && peek(ZP.levelPause) < CONST.skippedFrames);
        clear();
        step(40);
        const length = peek(LABELS.songHeader + CONST.songIntro);
        ok("fire ends the intro " + music, label("jingleTime") === 0 && length > 0, label("jingleTime"));
        if (music) {
            ok("the song starts with its first beat", attacks[0].tick <= 3 &&
                attacks.every((a) => a.place === entry()[a.voice] + 1 || a.place === entry()[a.voice] + 2) &&
                onGrid(attacks, rowsOf()), show(attacks.slice(0, 8)));
        } else {
            ok("no song starts without music", attacks.length === 0, show(attacks));
        }
        quit();
    }
    poke(LABELS.musicOn, musicWas);
}
if (wants("off")) {
    poke(LABELS.musicOn, 0);
    begin(0);
    checkIntro("music off", false);
    checkEnd("a catch without music", { turn: 0, chaser: 0, caught: true }, { jingle: 0, resumes: true, musicOn: false });
    step(60);
    ok("no song follows, the hum is back", attacks.every((a) => !a.song) && label("jingleTime") === 0, label("padLevel"));
    poke(LABELS.musicOn, musicWas);
}
if (wants("pause")) {
    begin(0);
    decide({ turn: 0, chaser: 0, caught: true });
    step(20);
    poke(0xdc01, 0x7f); poke(0xdc03, 0x80); step(2); poke(0xdc03, 0); step(2);
    const left = label("jingleTime");
    step(60);
    ok("a halted match halts the jingle", label("jingleTime") === left && left > 0 && peek(ZP.paused) === 1, left);
    fire();
    step(20);
    ok("and it goes on", label("jingleTime") < left, label("jingleTime"));
}
if (wants("demo")) {
    poke(ZP.demo, 0);
    step(3000, () => peek(ZP.state) === 1 && peek(ZP.demo) === 1);
    ok("a demonstration has no intro", label("jingleTime") === 0 && three("orderStep").every((place, voice) => place > entry()[voice]),
        [label("jingleTime"), three("orderStep")]);
}
log(bad ? "FAILED " + bad : "ALL OK");

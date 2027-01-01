// Play matches back to back in C64 Bridge and check movement and frame progress.
const extended = "roundIndex" in ZP;
const directions = [
    "",
    "left",
    "right",
    "up",
    "down",
    "left up",
    "left down",
    "right up",
    "right down",
];
// Extended: MODE 0 plays computer RIVAL (0..7), MODE 1 two people. 2K: MODE 0..2 computer, 3 two people.
const mode = typeof MODE === "undefined" ? (extended ? 1 : 3) : MODE;
const rival = typeof RIVAL === "undefined" ? 0 : RIVAL;
const twoPlayers = extended ? mode === 1 : mode === 3;
// START (1..9) shortens every match, so that results and rematches recur sooner: two people skip that
// many rounds, against the computer only one life is left.
const startRound = typeof START === "undefined" ? 0 : START;
let skipped = false;
const frameLimit = typeof FRAMES === "undefined" ? 34000 : FRAMES;
let randomState = typeof SEED === "undefined" ? 19 : SEED;

// Return a repeatable decision sample between zero and one.
function random() {
    randomState = (randomState * 1103515245 + 12345) & 0x7fffffff;
    return randomState / 0x7fffffff;
}

// Usually steer toward the opponent, mixing in random inputs.
function steer(player) {
    const playerX = peek(ZP.playerX + player);
    const opponentX = peek(ZP.playerX + 1 - player);
    const playerY = peek(ZP.playerY + player);
    const opponentY = peek(ZP.playerY + 1 - player);
    if (random() < 0.3) {
        return directions[Math.floor(random() * directions.length)];
    }
    const horizontal = playerX < opponentX - 2 ? "right " : playerX > opponentX + 2 ? "left " : "";
    const vertical = playerY < opponentY - 3 ? "down " : playerY > opponentY + 3 ? "up " : "";
    return (horizontal + vertical + (extended && random() < 0.5 ? "fire" : "")).trim();
}

// Feed menu or match input at fixed video-frame intervals.
function sendInput(state, frame) {
    if (state !== 1) {
        // The extended result takes a while, may ask for three initials and then rematches on FIRE.
        if (frame % 12 === 0) {
            const startPort = !extended && twoPlayers ? joy1 : joy2;
            joy1("");
            joy2("");
            startPort(frame % 24 ? "fire" : "");
        }
        if (state === 0 && extended) {
            poke(ZP.choice, mode);
            poke(ZP.rival, rival);
            poke(LABELS.page, 0);
        }
    } else if (frame % 9 === 0) {
        joy2(steer(0));
        joy1(twoPlayers ? steer(1) : "");
    }
}

// Inspect the heads and visible ring samples within the extended playfield.
function extendedBoundsErrors() {
    const errors = [];
    const outside = (x, y) => x < 4 || x > 156 || y < 8 || y > 92;
    for (let player = 0; player < 2; player++) {
        const x = peek(ZP.playerX + player);
        const y = peek(ZP.playerY + player);
        if (outside(x, y)) {
            errors.push(` head ${player} at ${x},${y}`);
        }
        const trailX = bytes(0xc000 + player * 128, 128);
        const trailY = bytes(LABELS.trailY + player * 128, 128);
        const head = peek(ZP.trailHead + player);
        const length = peek(ZP.visibleLength + player);
        for (let age = 0; age < length; age++) {
            const index = (head - age) & 127;
            if (outside(trailX[index], trailY[index])) {
                errors.push(` segment ${player}/${age} at ${trailX[index]},${trailY[index]}`);
            }
        }
    }
    return errors.join("");
}

// Check both heads and the three visible body samples behind each one.
function compactBoundsErrors() {
    const errors = [];
    const left = peek(ZP.wallLeft);
    for (let player = 0; player < 2; player++) {
        const head = peek(ZP.trailHead + player);
        for (let segment = 0; segment < 4; segment++) {
            const index = (head - 6 * segment) & 255;
            const x = peek(0xc000 + 256 * player + index);
            const y = peek(0xc200 + 256 * player + index);
            if (x < 12 || x > 160 || y < 58 || y > 124) {
                errors.push(` player ${player} sample ${segment} at ${x},${y}`);
            }
        }
        const x = peek(ZP.playerX + player);
        const y = peek(ZP.playerY + player);
        if (y >= 80 && y < 106 && [left, left + 64].some((start) => x >= start && x < start + 34)) {
            errors.push(` player ${player} entered the wall at ${x},${y}`);
        }
    }
    return errors.join("");
}

// Sample the processor and stack to help diagnose a stopped game loop.
function reportFreeze(frame) {
    const registersByAddress = {};
    for (let sample = 0; sample < 40; sample++) {
        run(1);
        const registers = cpu();
        registersByAddress["$" + registers.pc.toString(16)] = [
            registers.a,
            registers.x,
            registers.y,
            registers.sp,
        ].join("/");
    }
    log("FROZEN after", frame, "frames, processor at", JSON.stringify(registersByAddress));
    log(
        Object.entries(ZP)
            .map(([name, address]) => name + "=" + peek(address))
            .join(" "),
    );
    log(
        "stack",
        bytes(0x1d0, 48)
            .map((value) => value.toString(16))
            .join(" "),
    );
    shot("frozen");
}

// Scores only grow, by ten for gold, fifty for the star and a hundred times the round for a turn.
let wrongScore;
let checked = 0;
let before;
function checkScores() {
    if (!extended || peek(ZP.state) !== 1) {
        before = undefined;
        return false;
    }
    const bcd = (value) => 10 * (value >> 4) + (value & 15);
    const scores = [0, 1].map((player) =>
        10 * (100 * bcd(peek(ZP.scoreHundreds + player)) + bcd(peek(ZP.score + player))));
    const round = bcd(peek(LABELS.round));
    const finds = [0, 10, 20, 50, 60, 70];
    for (let player = 0; before && player < 2; player++) {
        const gained = scores[player] - before[player];
        if (!finds.includes(gained) && !finds.includes(gained - 100 * round) && scores[player] !== 99990) {
            wrongScore ??= `player ${player + 1} from ${before[player]} to ${scores[player]} in round ${round}`;
        }
    }
    before = scores;
    checked++;
    return false;
}
// The field and the scores are read between ticks, when neither is half written.
let outsideErrors = "";
function checkTick() {
    if (peek(ZP.state) === 1 && (!extended || !peek(ZP.openingLevel))) {
        outsideErrors ||= extended ? extendedBoundsErrors() : compactBoundsErrors();
    }
    return checkScores();
}
run(200);
at(MAIN, checkTick);
let lastGameTick = -1;
let repeatedTicks = 0;
let longestGap = 0;
let frames = 0;
let finished = 0;
let previousState;
const stopped = run(frameLimit, () => {
    frames++;
    const state = peek(ZP.state);
    if (state === 2 && previousState === 1) finished++;
    previousState = state;
    sendInput(state, frames);
    if (state !== 1) {
        skipped = false;
    } else if (extended && !skipped && startRound && !peek(ZP.openingLevel) && !peek(ZP.levelPause)) {
        if (peek(ZP.mode)) {
            poke(ZP.roundIndex, startRound);
            poke(LABELS.round, startRound + 1);
        } else {
            poke(ZP.lives, 1);
        }
        skipped = true;
    }
    if (outsideErrors) {
        log("OUTSIDE THE FIELD after", frames, "frames", outsideErrors.slice(0, 300));
        shot("outside");
        return true;
    }
    const gameTick = peek(ZP.frame);
    repeatedTicks = gameTick === lastGameTick ? repeatedTicks + 1 : 0;
    longestGap = Math.max(longestGap, repeatedTicks);
    lastGameTick = gameTick;
    // Unpacking the other part of the program at a change of screen takes many frames.
    if (repeatedTicks === 400) {
        reportFreeze(frames);
        return true;
    }
});
log(stopped ? "STOPPED" : `no freeze in ${frames} frames, ${finished} completed matches`);
log(`longest wait for a game tick: ${longestGap} video frames`);
if (extended) log(`scores checked at ${checked} ticks: ${wrongScore ?? "only known awards"}`);
if (wrongScore) throw new Error("unexpected change of a score: " + wrongScore);
if (stopped) throw new Error("the soak stopped early: " + (outsideErrors || "the game loop froze"));
if (!stopped && (frameLimit >= 34000 || startRound) && !finished) {
    throw new Error("the soak never completed a match");
}

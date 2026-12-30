// Play matches back to back in C64 Bridge and check movement and frame progress.
const extended = "levelIndex" in ZP;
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
const mode = typeof MODE === "undefined" ? 3 : MODE;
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
        if (frame % 12 === 0) {
            const startPort = !extended && mode === 3 ? joy1 : joy2;
            joy1("");
            joy2("");
            startPort(frame % 24 ? "fire" : "");
        }
        if (state === 0 && extended) {
            poke(ZP.mode, mode);
        }
    } else if (frame % 9 === 0) {
        joy2(steer(0));
        joy1(mode === 3 ? steer(1) : "");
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
        const trailY = bytes(0x8000 + player * 128, 128);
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

run(200);
let lastGameTick = -1;
let repeatedTicks = 0;
let frames = 0;
let finished = 0;
let previousState;
const stopped = run(frameLimit, () => {
    frames++;
    const state = peek(ZP.state);
    if (state === 2 && previousState === 1) finished++;
    previousState = state;
    sendInput(state, frames);
    if (state === 1 && (!extended || !peek(ZP.openingLevel))) {
        const errors = extended ? extendedBoundsErrors() : compactBoundsErrors();
        if (errors) {
            log("OUTSIDE THE FIELD after", frames, "frames", errors.slice(0, 300));
            shot("outside");
            return true;
        }
    }
    const gameTick = peek(ZP.frame);
    repeatedTicks = gameTick === lastGameTick ? repeatedTicks + 1 : 0;
    lastGameTick = gameTick;
    if (repeatedTicks === 8) {
        reportFreeze(frames);
        return true;
    }
});
log(stopped ? "STOPPED" : `no freeze in ${frames} frames, ${finished} completed matches`);
if (!stopped && frameLimit >= 17000 && !finished) {
    throw new Error("the soak never completed a match");
}

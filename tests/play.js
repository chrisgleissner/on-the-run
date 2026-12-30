// Play full matches with simulated people through C64 Bridge.
// CONFIG entries contain mode, first skill, second skill or null, and match count.
// Use CONFIG = [] or COMPUTER_MATCHES = 0 to run either part on its own.
const PEOPLE = {
    beginner: { delay: 26, interval: 22, error: 9, sprint: 0.35, caution: 0.4 },
    average: { delay: 16, interval: 13, error: 5, sprint: 0.6, caution: 0.7 },
    good: { delay: 10, interval: 8, error: 2, sprint: 0.85, caution: 0.95 },
};
const extended = "levelIndex" in ZP;
const gameTicksPerSecond = 50;
const compactInputInterval = 4;
const matchesToPlay = typeof CONFIG === "undefined"
    ? [[1, "beginner", null, 1], [3, "average", "good", 1]]
    : CONFIG;
const computerMatches = typeof COMPUTER_MATCHES === "undefined" ? 3 : COMPUTER_MATCHES;
let randomState = typeof SEED === "undefined" ? 19 : SEED;

// Return the next deterministic decision sample between zero and one.
function random() {
    randomState = (randomState * 1103515245 + 12345) & 0x7fffffff;
    return randomState / 0x7fffffff;
}

// Read either the extended decimal score or the digits on the 2K screen.
function score(player) {
    if (extended) {
        const lowDigits = peek(ZP.score + player);
        return 100 * peek(ZP.scoreHundreds + player) + 10 * (lowDigits >> 4) + (lowDigits & 15);
    }
    const address = player ? 0x7ca : 0x40a;
    return (peek(address) - 48) * 100 + (peek(address + 1) - 48) * 10 + peek(address + 2) - 48;
}

// Read the positions and energy used for one simulated observation.
function readField(player) {
    const observation = {
        x: [peek(ZP.playerX), peek(ZP.playerX + 1)],
        y: [peek(ZP.playerY), peek(ZP.playerY + 1)],
        chaser: peek(ZP.chaser),
        energy: extended ? peek(ZP.sprintEnergy + player) : 0,
        gold: [],
        mines: [],
    };
    if (extended) {
        for (let slot = 0; slot < 2; slot++) {
            observation.gold.push([peek(ZP.goldPositionX + slot), peek(ZP.goldPositionY + slot)]);
        }
    } else {
        observation.gold.push([peek(ZP.goldX), peek(ZP.goldY)]);
    }
    return observation;
}

// Rate eight directions by separation, a field-edge penalty and judgement error.
function escapeTarget(playerX, playerY, opponentX, opponentY, skill) {
    let bestRating = -1e9;
    let targetX;
    let targetY;
    for (let direction = 0; direction < 8; direction++) {
        const angle = (direction * Math.PI) / 4;
        const x = Math.max(extended ? 4 : 12, Math.min(extended ? 156 : 160, playerX + 40 * Math.cos(angle)));
        const y = Math.max(extended ? 8 : 58, Math.min(extended ? 92 : 124, playerY + 40 * Math.sin(angle)));
        let edgePenalty = 0;
        if (random() < skill.caution) {
            edgePenalty =
                (x < 20 || x > 152 ? 15 : 0) +
                (y < (extended ? 14 : 64) || y > (extended ? 86 : 119) ? 8 : 0);
        }
        const rating =
            Math.abs(x - opponentX) +
            Math.abs(y - opponentY) / 2 -
            edgePenalty +
            random() * 12 * (1 - skill.caution);
        if (rating > bestRating) {
            bestRating = rating;
            targetX = x;
            targetY = y;
        }
    }
    return [targetX, targetY];
}

// Keep a decision function with delayed observations and a variable reaction interval.
function simulatedPlayer(skillName, player) {
    const skill = PEOPLE[skillName];
    const history = [];
    let keys = "";
    let nextDecision = 0;

    return (frame) => {
        const current = readField(player);
        history.push({ frame, field: current });
        while (history.length > 1 && history[1].frame <= frame - skill.delay) {
            history.shift();
        }
        if (frame < nextDecision) {
            return keys;
        }
        nextDecision = frame + skill.interval * (0.6 + 0.8 * random());

        const observed = history[0].field;
        const playerX = current.x[player];
        const playerY = current.y[player];
        const error = () => (random() * 2 - 1) * skill.error;
        const opponentX = observed.x[1 - player] + error();
        const opponentY = observed.y[1 - player] + error();
        const separation = Math.abs(playerX - opponentX) + Math.abs(playerY - opponentY) / 2;

        let targetX;
        let targetY;
        let sprint;
        if (observed.chaser === player) {
            targetX = opponentX;
            targetY = opponentY;
            sprint = separation > 14 && random() < skill.sprint;
        } else if (separation < 30) {
            [targetX, targetY] = escapeTarget(playerX, playerY, opponentX, opponentY, skill);
            sprint = random() < skill.sprint;
        } else {
            const distanceToGold = ([x, y]) => Math.abs(x - playerX) + Math.abs(y - playerY) / 2;
            const nearest = observed.gold
                .slice()
                .sort((first, second) => distanceToGold(first) - distanceToGold(second))[0];
            targetX = nearest[0] + error() / 2;
            targetY = nearest[1] + error() / 2;
            sprint = false;
        }

        if (random() < skill.caution) {
            for (const [mineX, mineY] of observed.mines) {
                if (
                    Math.abs(mineX - playerX) < 14 &&
                    Math.abs(mineY - playerY) < 18 &&
                    (targetX - playerX) * (mineX - playerX) > 0
                ) {
                    targetY = playerY + (playerY > mineY ? 20 : -20);
                }
            }
        }
        const horizontal = targetX < playerX - 2 ? "left " : targetX > playerX + 2 ? "right " : "";
        const vertical = targetY < playerY - 3 ? "up " : targetY > playerY + 3 ? "down " : "";
        const fire = sprint && current.energy > 8 ? "fire" : "";
        keys = (horizontal + vertical + fire).trim();
        return keys;
    };
}

// Start the selected mode with the fire button on the appropriate port.
function startMatch(mode, secondSkill) {
    if (extended) {
        poke(ZP.mode, mode);
    }
    const joystick = !extended && secondSkill ? joy1 : joy2;
    joystick("fire");
    run(6);
    joystick("");
    run(4);
}

// Play one match and log the scores, catches, lead changes and role durations.
function playMatch(mode, firstSkill, secondSkill) {
    startMatch(mode, secondSkill);
    const firstPlayer = simulatedPlayer(firstSkill, 0);
    const secondPlayer = secondSkill ? simulatedPlayer(secondSkill, 1) : null;
    let frames = 0;
    const catches = [0, 0];
    let chaser = peek(ZP.chaser);
    let lead = 0;
    let leadChanges = 0;
    const roleDurations = [];
    const scoreSamples = [];
    let nextLeadCheck = 25;
    let nextScoreSample = 2700;
    let roleStartedAt = 0;
    let lastGameTick = peek(ZP.frame);

    const observeTick = () => {
        const nextTick = peek(ZP.frame);
        if (nextTick === lastGameTick || (extended && peek(ZP.openingLevel))) {
            return false;
        }
        frames += (nextTick - lastGameTick) & 255;
        lastGameTick = nextTick;
        joy2(firstPlayer(frames));
        if (secondPlayer) {
            joy1(secondPlayer(frames));
        }
        const nextChaser = peek(ZP.chaser);
        if (nextChaser !== chaser) {
            catches[chaser]++;
            roleDurations.push(frames - roleStartedAt);
            roleStartedAt = frames;
            chaser = nextChaser;
        }
        if (frames >= nextLeadCheck) {
            nextLeadCheck += 25;
            const margin = score(0) - score(1);
            if (margin && Math.sign(margin) !== lead) {
                if (lead) {
                    leadChanges++;
                }
                lead = Math.sign(margin);
            }
        }
        if (frames >= nextScoreSample) {
            nextScoreSample += 2700;
            scoreSamples.push(score(0) + ":" + score(1));
        }
        return peek(ZP.state) !== 1;
    };
    if (extended) {
        run(17000, observeTick);
    } else {
        // Joystick decisions are slower than the display. Batch a few video
        // frames at a time while keeping reactions in logical game ticks.
        for (let video = 0; video < 17000; video += compactInputInterval) {
            run(compactInputInterval);
            if (observeTick()) break;
        }
    }
    if (peek(ZP.state) !== 2) {
        throw new Error("simulated match did not finish");
    }
    joy1("");
    joy2("");
    roleDurations.push(frames - roleStartedAt);
    roleDurations.sort((first, second) => first - second);

    log(
        [
            ["easy", "medium", "hard", "two"][mode],
            firstSkill + (secondSkill ? " v " + secondSkill : " v computer"),
            score(0) + ":" + score(1),
            "catches " + catches.join(":"),
            "lead changes " + leadChanges,
            "longest role " + (roleDurations.at(-1) / gameTicksPerSecond).toFixed(0) + "s",
            "median role " + (roleDurations[roleDurations.length >> 1] / gameTicksPerSecond).toFixed(1) + "s",
            scoreSamples.join(" "),
        ]
            .filter(Boolean)
            .join(" | "),
    );
    run(220);
}

run(200);
for (const [mode, firstSkill, secondSkill, matchCount] of matchesToPlay) {
    for (let match = 0; match < matchCount; match++) {
        playMatch(mode, firstSkill, secondSkill);
    }
}

// Pool the intervals bounded by two tags. The opening lead and the unfinished
// last role do not measure time between role changes.
function checkComputerRoleTimes() {
    const intervals = [];
    let tags = 0;
    // The lead prevents two swaps within one sample. The recorded tick gives
    // the exact tag time even when a level change or a result ends the lead.
    const sampleInterval = 48;
    for (let match = 0; match < computerMatches; match++) {
        startMatch(1, null);
        poke(ZP.computerControlled, 1);
        let previousChaser = peek(ZP.chaser);
        let previousTick = peek(ZP.frame);
        let previousTag;
        let ticks = 0;
        for (let video = 0; video < 17000 && peek(ZP.state) === 1; video += sampleInterval) {
            run(sampleInterval);
            const tick = peek(ZP.frame);
            ticks += (tick - previousTick) & 255;
            previousTick = tick;
            const chaser = peek(ZP.chaser);
            if (chaser !== previousChaser) {
                const tag = ticks - ((tick - peek(ZP.lastTagFrame)) & 255);
                tags++;
                if (previousTag !== undefined) {
                    intervals.push((tag - previousTag) / gameTicksPerSecond);
                }
                previousTag = tag;
                previousChaser = chaser;
            }
        }
        if (peek(ZP.state) !== 2) {
            throw new Error("two-computer match did not finish");
        }
        run(220);
    }
    intervals.sort((a, b) => a - b);
    const quartile = (fraction) => {
        const index = (intervals.length - 1) * fraction;
        const low = Math.floor(index);
        return intervals[low] + (intervals[Math.ceil(index)] - intervals[low]) * (index - low);
    };
    const [q1, median, q3] = [0.25, 0.5, 0.75].map(quartile);
    log(`computer vs computer: ${computerMatches} matches, ${tags} tags, ${intervals.length} intervals, ` +
        `Q1/median/Q3 = ${[q1, median, q3].map((time) => time.toFixed(2)).join("/")} s`);
    if (intervals.length < computerMatches || !(median >= 4)) {
        throw new Error("two-computer matches need enough tags and a median interval of at least four seconds");
    }
}

if (!extended && computerMatches > 0) {
    checkComputerRoleTimes();
}

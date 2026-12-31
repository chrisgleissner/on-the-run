// Play whole matches through the joystick ports with simulated players of different plans and skills.
// The script only unlocks the rivals in memory, so that it can choose one in the menu. From there on
// nothing is written, so every result is a real match of the shipped program.
//
//   node tools/bridge.mjs --set SEED=1..6 --set 'FIRST=["gold","good"]' --set 'SECOND=1' tests/arena.js
//
// FIRST and SECOND name a plan and a skill. A number for SECOND picks the rival, 0 to 7.
// Plans differ in what they go for in each role, skills in delay, decision rate, error and sprinting.
const SKILLS = {
    novice: { delay: 24, interval: 20, error: 9, sprint: 0.3 },
    average: { delay: 14, interval: 10, error: 4, sprint: 0.6 },
    good: { delay: 7, interval: 5, error: 1.5, sprint: 0.9 },
    expert: { delay: 4, interval: 2, error: 0, sprint: 1 },
};
// chase: head, gold, tail or mixed. run: far, gold, dare (stay close to the chaser) or mixed.
const PLANS = {
    mixed: { chase: "mixed", run: "mixed" },
    hunter: { chase: "head", run: "far" },
    gold: { chase: "gold", run: "gold" },
    tail: { chase: "tail", run: "mixed" },
    dare: { chase: "head", run: "dare" },
    coward: { chase: "none", run: "far" },
    masher: { chase: "random", run: "random" },
    idle: { chase: "none", run: "none" },
    // The same hands, different heads. A naive player knows only "chase it" and "run away" and holds
    // FIRE all the time. A clever one uses what the game teaches: save breath for the last metres, head
    // for where the runner will be, weigh gold and tails against the chase, and run within bonus range.
    naive: { chase: "head", run: "far", waste: true },
    clever: { chase: "clever", run: "clever" },
};
const seed = typeof SEED === "undefined" ? 1 : SEED;
const first = typeof FIRST === "undefined" ? ["mixed", "average"] : FIRST;
const second = typeof SECOND === "undefined" ? 1 : SECOND;
const trace = typeof TRACE === "undefined" ? false : TRACE;
// PART = [first level, number of levels] plays a piece of a match, for quick comparisons of balance.
// Only this option writes to the game: it asks for the level, as the end of the previous one would.
const part = typeof PART === "undefined" ? null : PART;
// TUNE = {"sprintNear+6": [44, 44]} replaces entries of the rivals' tables, to try a setting before building it.
if (typeof TUNE !== "undefined") {
    run(120);
    for (const [place, values] of Object.entries(TUNE)) {
        const [name, offset = 0] = place.split("+");
        poke(LABELS[name] + Number(offset), values);
    }
}
const COLUMNS = 20;
const ROWS = 11;

let randomState = seed * 7919 + 17;
function random() {
    randomState = (randomState * 1103515245 + 12345) & 0x7fffffff;
    return (randomState >> 8) / 0x7fffff;
}

const zpEnd = Math.max(...Object.values(ZP)) + 2;
let page = [];
const at0 = (name, index = 0) => page[ZP[name] - 2 + index];
const readPage = () => { page = bytes(2, zpEnd - 2); };
const score = (player) => 100 * ((at0("scoreHundreds", player) >> 4) * 10 + (at0("scoreHundreds", player) & 15)) +
    10 * (at0("score", player) >> 4) + (at0("score", player) & 15);
let walls = [];
const node = (x, y) => COLUMNS * Math.max(0, Math.min(ROWS - 1, (y - 4) >> 3)) + Math.min(COLUMNS - 1, x >> 3);
const centre = (n) => [(n % COLUMNS) * 8 + 4, Math.max(9, Math.floor(n / COLUMNS) * 8 + 8)];
function neighbours(n) {
    const column = n % COLUMNS;
    return [column > 0 && n - 1, column < COLUMNS - 1 && n + 1, n >= COLUMNS && n - COLUMNS, n < COLUMNS * (ROWS - 1) && n + COLUMNS]
        .filter((next) => next !== false && !walls[next]);
}
function flood(start) {
    const distance = new Array(COLUMNS * ROWS).fill(999);
    distance[start] = 0;
    const queue = [start];
    for (let head = 0; head < queue.length; head++) {
        for (const next of neighbours(queue[head])) {
            if (distance[next] === 999) {
                distance[next] = distance[queue[head]] + 1;
                queue.push(next);
            }
        }
    }
    return distance;
}
// Aim at the next node, but line up with the lane first when a corner is in the way.
function lane(x, y, here, next) {
    const [cx, cy] = centre(here);
    const [nx, ny] = centre(next);
    if (clearLine(x, y, nx, ny)) return [nx, ny];
    // The joystick ignores a difference of one, so that counts as lined up.
    if (nx !== cx) return Math.abs(y - cy) > 1 ? [x, cy] : [nx, ny];
    return Math.abs(x - cx) > 1 ? [cx, y] : [nx, ny];
}
function clearLine(x0, y0, x1, y1) {
    for (let row = (Math.min(y0, y1) - 7) >> 3; row <= (Math.max(y0, y1) - 1) >> 3; row++) {
        for (let column = (Math.min(x0, x1) - 3) >> 3; column <= (Math.max(x0, x1) + 3) >> 3; column++) {
            if (walls[row * COLUMNS + column]) return false;
        }
    }
    return true;
}

// Sample what a person could see: heads, gold, roles, energy and the visible tail.
function observe() {
    const tails = [0, 1].map((player) => {
        const tail = at0("trailTail", player);
        return [peek(0xc000 + tail), peek((LABELS.trailY ?? 0x8000) + tail)];
    });
    return {
        x: [at0("playerX"), at0("playerX", 1)],
        y: [at0("playerY"), at0("playerY", 1)],
        chaser: at0("chaser"),
        lead: at0("headStart"),
        energy: [at0("sprintEnergy"), at0("sprintEnergy", 1)],
        length: [at0("visibleLength"), at0("visibleLength", 1)],
        tails,
        gold: [0, 1].map((slot) => [at0("goldPositionX", slot), at0("goldPositionY", slot)]).filter(([x]) => x),
        starAt: "starTime" in ZP && at0("starTime") ? [at0("goldPositionX", 2), at0("goldPositionY", 2)] : null,
        // Null while the ghost is absent, resting or not hunting in this version of the game.
        ghost: "ghostRest" in LABELS && at0("levelIndex") > 1 && !peek(LABELS.ghostRest)
            ? [peek(LABELS.ghostX), peek(LABELS.ghostY)] : null,
        star: "starTime" in ZP ? at0("starTime") : 0,
    };
}

function makePlayer([planName, skillName], me) {
    const plan = PLANS[planName];
    const skill = SKILLS[skillName];
    const history = [];
    let nextDecision = 0;
    let keys = "";
    let mood = 0;
    let moodUntil = 0;
    const steer = (x, y, targetX, targetY, sprint) =>
        ((targetX < x - 1 ? "left " : targetX > x + 1 ? "right " : "") +
            (targetY < y - 1 ? "up " : targetY > y + 1 ? "down " : "") + (sprint ? "fire" : "")).trim();
    return (tick, now) => {
        history.push(now);
        if (history.length > skill.delay + 1) history.shift();
        if (tick < nextDecision) return keys;
        nextDecision = tick + skill.interval * (0.6 + 0.8 * random());
        const seen = history[0];
        const other = 1 - me;
        const [x, y] = [now.x[me], now.y[me]];
        const wobble = () => (random() * 2 - 1) * skill.error;
        const [ox, oy] = [seen.x[other] + wobble(), seen.y[other] + wobble()];
        const gap = Math.abs(x - ox) + Math.abs(y - oy);
        const chasing = seen.chaser === me;
        const pieces = seen.starAt ? [...seen.gold, seen.starAt] : seen.gold;
        const nearest = (px, py) => pieces.slice().sort((a, b) =>
            Math.abs(a[0] - px) + Math.abs(a[1] - py) - Math.abs(b[0] - px) - Math.abs(b[1] - py))[0];
        if (tick > moodUntil) {
            mood = random();
            moodUntil = tick + 100 + 200 * random();
        }
        let action = chasing ? plan.chase : plan.run;
        if (action === "none") return (keys = "");
        if (action === "random") {
            return (keys = ["left", "right", "up", "down", "left up", "left down", "right up", "right down"][Math.floor(random() * 8)] +
                (random() < 0.4 ? " fire" : ""));
        }
        const piece = nearest(x, y);
        if (chasing && now.lead) action = "gold";      // Cannot move, but keep a direction ready.
        if (action === "mixed" && chasing) {
            const pieceGap = piece ? Math.abs(piece[0] - x) + Math.abs(piece[1] - y) : 999;
            action = pieceGap < 24 && gap > 30 ? "gold" : mood < 0.25 ? "tail" : mood < 0.45 ? "gold" : "head";
        }
        let target;
        let sprint = false;
        let flee = false;
        if (action === "clever") {
            const distance = (point) => point ? Math.abs(point[0] - x) + Math.abs(point[1] - y) : 999;
            const pieceGap = distance(piece);
            const theirGap = piece ? Math.abs(piece[0] - ox) + Math.abs(piece[1] - oy) : 0;
            const breath = now.energy[me];
            if (chasing) {
                const before = history[Math.max(0, history.length - 9)];
                const then = history[0] === before ? seen : before;
                const ahead = Math.min(1.5, gap / 40);
                const aim = [ox + (ox - then.x[other]) * ahead, oy + (oy - then.y[other]) * ahead];
                const tail = seen.length[other] > 9 ? seen.tails[other] : null;
                if (pieceGap < 20 && pieceGap < gap) target = piece;
                else if (tail && distance(tail) < gap * 0.7) target = tail;
                else target = gap > 40 && clearLine(x, y, aim[0], aim[1]) ? aim : [ox, oy];
                target = [Math.max(24, Math.min(172, target[0])), Math.max(50, Math.min(230, target[1]))];
                sprint = (gap < 40 ? breath > 4 : gap < 80 && breath > 24) && target !== piece;
            } else {
                if (gap < 16 + 2.5 * skill.delay) flee = true;     // Slow hands need more room.
                else if (piece && pieceGap < theirGap - 6 && pieceGap < 90) target = piece;
                else if (gap > 54 && breath > 30 && skill.delay < 10) target = [ox, oy];   // Come back into bonus range, if quick enough.
                else if (gap > 100) return (keys = "");                // Standing still, breath returns faster.
                else flee = true;
                sprint = gap < 24 && breath > 4 && !now.lead;
            }
        } else if (chasing) {
            if (action === "gold" && piece) target = piece;
            else if (action === "tail" && seen.length[other] > 5) target = seen.tails[other];
            else target = [ox, oy];
            sprint = action !== "gold" && gap > 6 && now.energy[me] > 6 && (gap < 70) && random() < skill.sprint;
        } else {
            const pieceGap = piece ? Math.abs(piece[0] - x) + Math.abs(piece[1] - y) : 999;
            const theirGap = piece ? Math.abs(piece[0] - ox) + Math.abs(piece[1] - oy) : 0;
            const danger = action === "dare" ? 16 : action === "gold" ? 20 : 30;
            if (gap < danger || (action === "far" && gap < 90)) flee = true;
            else if (action === "dare" && gap > 26) target = [ox, oy];
            else if (action === "dare") flee = true;
            else if (piece && (action === "gold" || pieceGap < theirGap)) target = piece;
            else flee = true;
            sprint = flee && gap < 26 && now.energy[me] > 4 && !now.lead && random() < skill.sprint;
        }
        // A runner that knows the ghost keeps away from it as well.
        const ghost = seen.ghost;
        const ghostGap = ghost ? Math.abs(ghost[0] - x) + Math.abs(ghost[1] - y) : 999;
        const dodge = !chasing && !plan.waste && ghostGap < 26;
        if (dodge) flee = true;
        if (plan.waste) sprint = true;                 // Never lets go, so breath never comes back in time.
        const here = node(x, y);
        if (flee) {
            const mine = flood(here);
            let theirs = flood(node(ox, oy));
            if (dodge) {
                const threat = theirs;
                theirs = threat.map((steps, n) => {
                    const [gx, gy] = centre(n);
                    return Math.min(steps, (Math.abs(gx - ghost[0]) + Math.abs(gy - ghost[1])) / 8 * 1.6);
                });
            }
            let best = here;
            let bestRating = -1e9;
            for (let n = 0; n < COLUMNS * ROWS; n++) {
                if (walls[n] || mine[n] > 9 || mine[n] >= theirs[n] + 1) continue;
                const rating = theirs[n] * 2 - mine[n] + neighbours(n).length * 0.6 + random() * skill.error;
                if (rating > bestRating) {
                    bestRating = rating;
                    best = n;
                }
            }
            // The first step matters most: do not run through the chaser on the way.
            const back = flood(best);
            const steps = neighbours(here).sort((a, b) => back[a] - theirs[a] * 0.6 - back[b] + theirs[b] * 0.6);
            target = lane(x, y, here, best === here ? steps[0] ?? here : clearLine(x, y, ...centre(best)) ? best : steps[0]);
        } else if (here !== node(target[0], target[1]) && !clearLine(x, y, target[0], target[1])) {
            const back = flood(node(target[0], target[1]));
            const steps = neighbours(here).sort((a, b) => back[a] - back[b]);
            target = lane(x, y, here, steps[0] ?? here);
        }
        keys = steer(x, y, target[0], target[1], sprint);
        return keys;
    };
}

// Pick the mode from the menu as a person does, with a pause that depends on the seed.
run(150 + (seed * 37) % 211);
const press = (keys) => { joy2(keys); run(4); joy2(""); run(4); };
if ("rival" in ZP) {
    // The ladder opens one rival at a time. The test skips that, everything else is played.
    if (typeof second === "number") {
        poke(LABELS.lastRival, 7);
        for (let tries = 0; peek(ZP.rival) !== second && tries < 12; tries++) press("right");
        if (peek(ZP.rival) !== second) throw new Error("the menu never reached rival " + second);
    } else {
        press("down");
        if (peek(ZP.choice) !== 1) throw new Error("the menu never reached two players");
    }
} else {
    const mode = typeof second === "number" ? second : 3;
    for (let tries = 0; peek(ZP.mode) !== mode && tries < 12; tries++) press("down");
    if (peek(ZP.mode) !== mode) throw new Error("the menu never reached mode " + mode);
}
joy2("fire"); run(5); joy2("");
const players = [makePlayer(first, 0), typeof second === "number" ? null : makePlayer(second, 1)];

const result = {
    seed, first: first.join("/"), second: typeof second === "number" ? "cpu" + second : second.join("/"),
    scores: [0, 0], runs: [0, 0], gold: [0, 0], bites: [0, 0], other: [0, 0], tags: [0, 0],
    leadChanges: 0, levels: [], near: 0, far: 0, moving: [0, 0], frozen: 0, hits: [0, 0], ghostTags: 0, stuck: 0, lost: 0, stars: [0, 0], dare: [0, 0, 0, 0, 0],
};
const roles = [];
let lastKeys = "";
const keysOf = () => lastKeys;
const frozen = [0, 0];
const lastHit = [-999, -999];
let ticks = 0;
let previous;
let lastTick = -1;
let leader = 0;
let roleTicks = 0;
let level = -1;
let still = [0, 0];
let lastVideo = -1;
if (part && part[0]) {
    run(200, () => peek(ZP.levelPause) === 0 && peek(ZP.openingLevel) === 0);
    poke(ZP.nextLevel, part[0]);
    run(3);
}
run(20000, () => {
    readPage();
    if (at0("state") !== 1) return ticks > 100;
    if (part && at0("nextLevel") >= part[0] + part[1]) return true;
    // The main loop must come round once per video frame. A longer tick shows up as a lost frame.
    const video = at0("videoFrame");
    if (lastVideo >= 0 && ticks > 1) result.lost += (((lastVideo + 1) & 255) !== video);
    lastVideo = video;
    const tick = at0("frame");
    if (tick === lastTick) return false;
    lastTick = tick;
    if (at0("openingLevel") || at0("levelPause")) {
        level = -1;
        return false;
    }
    if (level !== at0("levelIndex")) {
        level = at0("levelIndex");
        walls = bytes(LABELS.wallMap ?? 0xc100, 220);
        if (previous) result.levels.push(previous.scores.join(":"));
    }
    ticks++;
    const now = observe();
    now.scores = [score(0), score(1)];
    now.goldCount = at0("goldCount");
    now.biteCount = at0("biteCount");
    if (previous) {
        for (const player of [0, 1]) {
            const freeze = "ghostFreeze" in LABELS ? peek(LABELS.ghostFreeze + player) : 0;
            if (freeze > frozen[player]) { result.hits[player]++; lastHit[player] = ticks; }
            frozen[player] = freeze;
            result.frozen += freeze > 0;
            const gain = now.scores[player] - previous.scores[player];
            if (gain > 0) {
                if (now.star === 0 && previous.star && gain >= 10) result.stars[player]++;
                const kind = now.goldCount !== previous.goldCount && gain >= 2 ? "gold"
                    : now.biteCount !== previous.biteCount && player === previous.chaser ? "bites"
                        : gain <= 3 && player !== previous.chaser ? "runs" : "other";
                result[kind][player] += gain;
            }
            const moved = now.x[player] !== previous.x[player] || now.y[player] !== previous.y[player];
            result.moving[player] += moved;
            still[player] = moved ? 0 : still[player] + 1;
            if (still[player] === 150) {
                result.stuck++;
                if (trace) log("stuck", player, now.x[player], now.y[player], "chaser", now.chaser, "gold", JSON.stringify(now.gold));
            }
        }
        if (now.chaser !== previous.chaser) {
            result.tags[previous.chaser]++;
            if (ticks - lastHit[1 - previous.chaser] < 150) result.ghostTags++;
            roles.push(roleTicks);
            roleTicks = 0;
            if (trace) log("tag by", previous.chaser, now.scores.join(":"));
        }
    }
    roleTicks++;
    if (trace && ticks % 50 === 0) log("at", now.x.join("/"), now.y.join("/"), "chaser", now.chaser, "lead", now.lead, "breath", now.energy.join("/"), "keys", keysOf());
    result.dare["dareRate" in ZP ? at0("dareRate") : 1]++;
    const gap = Math.abs(now.x[0] - now.x[1]) + Math.abs(now.y[0] - now.y[1]);
    result.near += gap <= 30;
    result.far += gap > 90;
    if (ticks % 25 === 0) {
        const sign = Math.sign(now.scores[0] - now.scores[1]);
        if (sign && sign !== leader) {
            result.leadChanges += leader !== 0;
            leader = sign;
        }
    }
    previous = now;
    lastKeys = players[0](ticks, now);
    joy2(lastKeys);
    if (players[1]) joy1(players[1](ticks, now));
    return false;
});
joy1(""); joy2("");
run(3); readPage();
if (at0("state") !== 2 && !part) throw new Error("the match did not finish");
result.scores = [score(0), score(1)];
result.ticks = ticks;
for (const key of ["near", "far"]) result[key] = Number((result[key] / ticks).toFixed(3));
result.moving = result.moving.map((count) => Number((count / ticks).toFixed(2)));
// The game keeps its own breakdown: running, gold and stars, bites, tails.
if ("earnedLow" in LABELS) {
    const bcd = (value) => (value >> 4) * 10 + (value & 15);
    result.earned = [0, 1].map((player) => [0, 1, 2, 3].map((kind) =>
        bcd(peek(LABELS.earnedLow + 2 * kind + player)) + 100 * bcd(peek(LABELS.earnedHigh + 2 * kind + player))));
    ["runs", "gold", "bites", "other"].forEach((key, kind) => {
        result[key] = [0, 1].map((player) => result.earned[player][kind]);
    });
}
roles.sort((a, b) => a - b);
result.medianRole = roles.length ? roles[roles.length >> 1] / 50 : null;
result.longestRole = Math.max(roleTicks, ...roles) / 50;
log("RESULT " + JSON.stringify(result));

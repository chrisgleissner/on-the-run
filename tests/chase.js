// Optional benchmark build, prepared with prepare.py. The trails start out
// folded at each older end, preserving the visible setup and full trail length.
// Read a named address, optionally indexed by player or row.
const get = (name, player = 0) => peek(LABELS[name] + player);
// Write to a named address, optionally indexed by player.
const set = (name, value, player = 0) => poke(LABELS[name] + player, value);
// Extend coverage and both trail rings without moving the visible tail.
const foldAtTail = (player, length) => {
    const oldLength = get("visibleLength", player);
    const tail = get("trailTail", player);
    const tailX = peek(0xc000 + tail);
    const tailY = peek(0x8000 + tail);
    const extra = length - oldLength;
    for (let age = 1; age <= extra; age++) {
        const index = ((tail - age) & 127) + 128 * player;
        poke(0xc000 + index, tailX);
        poke(0x8000 + index, tailY);
    }
    const colour = player ? "purple" : "green";
    for (let offset = -1; offset <= 1; offset++) {
        const row = tailY + offset;
        const address = get(colour + "Low", row) + 256 * get(colour + "High", row);
        const left = offset === 0 ? tailX - 2 : tailX - 1;
        const right = offset === 0 ? tailX + 1 : tailX;
        for (let column = left; column <= right; column++) {
            poke(address + column, peek(address + column) + extra);
        }
    }
    set("trailTail", ((tail - extra) & 127) + 128 * player, player);
    set("serpentLength", length, player);
    set("visibleLength", length, player);
};

// Run one timed chase, then return to the result screen for the next trial.
function runTrial(difficulty, level, seed) {
    set("mode", difficulty);
    set("randomSeed", seed);
    joy2("fire");
    run(4);
    joy2("");
    run(55);
    if (level) {
        set("nextLevel", level);
        run(53);
    }
    set("elapsedSeconds", level * 18);
    set("framesToSecond", 50);
    set("nextLevel", level);
    set("chaser", 1);
    set("observedChaser", 1);
    set("observedTags", 0);
    set("roleFramesLow", 0);
    set("roleFramesHigh", 0);
    set("headStart", 0);
    set("tagNotice", 0);
    set("cutCount", 0);
    set("plannedChaser", 255);
    set("plannedChaser", 255, 1);
    foldAtTail(0, 8);
    foldAtTail(1, 64);
    // Suppress the timed level change without intervening in the chase.
    set("elapsedSeconds", level === 4 ? 72 : level * 18 + 1);
    set("framesToSecond", 250);
    run(1000);
    const tags = get("observedTags");
    const time = (get("roleTimesLow") + 256 * get("roleTimesHigh")) / 50;
    const catchTime = tags && time <= 20 ? time : null;
    set("elapsedSeconds", 89);
    set("framesToSecond", 1);
    run(4);
    return catchTime;
}

run(150);
for (const difficulty of DIFFICULTIES) {
    for (let level = 0; level < 5; level++) {
        const times = [];
        for (const seed of TRIAL_SEEDS) {
            times.push(runTrial(difficulty, level, seed));
        }
        log(
            JSON.stringify({
                difficulty,
                level: level + 1,
                caught: times.filter((time) => time !== null).length,
                trials: times.length,
                times,
            }),
        );
    }
}

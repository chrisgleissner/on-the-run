// Assemble with -D benchmark=1 and use prepare.py. Match sampling stays
// in the emulator so the monitor only needs the result of each match.
// Read a label, optionally indexed by player or observer sample.
const get = (name, player = 0) => peek(LABELS[name] + player);
// Write a game control value by its label.
const set = (name, value) => poke(LABELS[name], value);
// Convert one packed BCD byte to a decimal number.
const packed = (value) => (value >> 4) * 10 + (value & 15);
// Read the observer match score for a player.
const score = (player) => packed(get("scoreHundreds", player)) * 100 + packed(get("score", player));
// Interpolate a quantile from an already sorted sample.
const quantile = (values, fraction) => {
    const index = (values.length - 1) * fraction;
    const low = Math.floor(index);
    const high = Math.ceil(index);
    return values[low] + (values[high] - values[low]) * (index - low);
};
// Calculate the arithmetic mean of the samples.
const average = (values) => values.reduce((sum, value) => sum + value, 0) / values.length;

// Run a computer match and read its observer statistics at expiry.
function runMatch(difficulty, match) {
    const seed = 1 + ((FIRST_SEED + match * 29) % 255);
    set("mode", difficulty);
    set("randomSeed", seed);
    joy2("fire");
    run(4);
    joy2("");
    run(13650);
    for (let extra = 0; get("state") === 1 && extra < 24; extra++) {
        run(150);
    }
    if (get("state") !== 2) {
        throw new Error("match did not finish at seed " + seed);
    }
    const tags = get("observedTags");
    const roles = Array.from(
        { length: tags },
        (_, i) => (get("roleTimesLow", i) + 256 * get("roleTimesHigh", i)) / 50,
    );
    const margin = Math.abs(score(0) - score(1));
    const winner = score(0) === score(1) ? 0 : score(0) > score(1) ? 1 : 2;
    const largestBite = winner ? get("largestBite", winner - 1) : 0;
    const lateLeader = get("lateLead");
    const result = {
        seed,
        tags,
        roles,
        finalRole: (get("roleFramesLow") + 256 * get("roleFramesHigh")) / 50,
        bites: get("biteCount"),
        gold: get("goldCount"),
        leadChanges: get("leadChanges"),
        eligibleLateLeader: lateLeader !== 0,
        lateLeaderLost: lateLeader !== 0 && lateLeader !== winner,
        close: margin <= 10,
        largestBite,
        margin,
    };
    if (PRINT_MATCHES) {
        log(JSON.stringify(result));
    }
    run(220);
    return result;
}

run(150);
for (const difficulty of DIFFICULTIES) {
    const matches = [];
    for (let match = 0; match < MATCHES; match++) {
        matches.push(runMatch(difficulty, match));
    }
    const roles = matches.flatMap((match) => match.roles).sort((a, b) => a - b);
    const mean = average(roles);
    const summarize = (key) => average(matches.map((match) => Number(match[key])));
    log(
        JSON.stringify({
            difficulty,
            matches: matches.length,
            mean,
            deviation: Math.sqrt(average(roles.map((time) => (time - mean) ** 2))),
            quartiles: [0.25, 0.5, 0.75].map((value) => quantile(roles, value)),
            short: average(roles.map((time) => time < 5)),
            long: average(roles.map((time) => time > 12)),
            longest: Math.max(...matches.flatMap((match) => [...match.roles, match.finalRole])),
            matchesOver30: average(
                matches.map((match) => Math.max(...match.roles, match.finalRole) > 30),
            ),
            tags: summarize("tags"),
            bites: summarize("bites"),
            gold: summarize("gold"),
            leadChanges: summarize("leadChanges"),
            lateLeaderLost: summarize("lateLeaderLost") / summarize("eligibleLateLeader"),
            close: summarize("close"),
            biteCouldChangeWinner: average(
                matches.map((match) => match.largestBite > match.margin),
            ),
        }),
    );
}

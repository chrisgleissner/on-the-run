// node tools/bridge.mjs tests/songs.js
// Unpack every song of New extended and play it for a while with the player of the game.
// Each song must lie where its own pointers expect it, and no tick may hang or take too long.
at(MAIN, () => true);
run(1500);
const problems = [];
const inBuffer = (address) => address >= LABELS.songHeader && address < LABELS.songHeader + CONST.songBufferSize;
const instruments = () => bytes(LABELS.imageStart, LABELS.songHeader - LABELS.imageStart).join();
const shared = instruments();
for (let song = 0; song < CONST.levelSongs + 2; song++) {
    poke(LABELS.musicOn, 1);
    call(LABELS.selectSong, {x: song});
    for (let voice = 0; voice < 3; voice++) {
        const order = peek(LABELS.songHeader + CONST.songOrdersLow + voice)
            + 256 * peek(LABELS.songHeader + CONST.songOrdersHigh + voice);
        if (!inBuffer(order)) problems.push(`song ${song}: the orders of voice ${voice} lie at ${order.toString(16)}`);
        else if (!bytes(order, 200).some((value) => value >= 0xc0)) problems.push(`song ${song}: voice ${voice} has no end`);
    }
    if (instruments() !== shared) problems.push(`song ${song} overwrites the instruments`);
    if (problems.length) break;
    for (let tick = 0; tick < 200; tick++) call(LABELS.playSong);
}
log(problems.length ? "FAILED " + problems.join("; ") : "all songs lie in their buffer and play");
if (problems.length) throw new Error(problems.join("; "));

/* Check after every tick that the bitmap shows exactly the live stamps and the untouched floor, with a stick that often turns to and fro.
   trails PRG SYM SEED TICKS SHUTTLE [ntsc]. SEED also chooses the first rival. ARENA=0..39 in the environment sets every arena. */
#define main unused
#include "play.c"
#undef main
int main(int n, char **a) {
    const char *s = a[2]; FILE *f = fopen(a[1], "rb"); u8 h[2]; fread(h, 1, 2, f);
    static u8 want[100][160]; A(state); A(rival); A(updateMatch); A(startMatch); A(titleInput); A(trailX); A(trailY); A(trailHead); A(trailTail); A(visibleLength); A(cutCount); A(cutPlayer); A(cutTail); A(levelPause); A(serpentLength); A(randomSeed); A(roundIndex); A(restLeft); A(restTop); A(restWidth); A(restHeight);
    A(framesPassed); A(catchTime); A(revealColumn); int fresh = 1; A(arena); A(prepareLevel); long shownFor = 0, longestWait = 0, headsLate = 0, longestHead = 0, gaps = 0, gapsInCatch = 0, waited[32] = {0}; A(wallMap); A(windowLeft); A(windowRight); A(windowTop); A(windowBottom); A(playerColours); A(arenaLight); static const u8 lightOf[] = {12, 1, 10, 1, 10, 13, 14, 1, 7, 8, 1, 12, 15, 1, 3, 1}; A(floorCells); u16 entry = sym(s, "main"), field = sym(s, "fieldBitmap"); int ntsc = n > 6, windows = sym(s, "windowCount");
    fread(c.m + 0x801, 1, 40000, f); c.lines = ntsc ? 263 : 312; c.perLine = ntsc ? 65 : 63; c.m[1] = 0x37; c.m[0x2a6] = !ntsc; c.s = 0xff;
    for (int i = 0x806; c.m[i] >= '0' && c.m[i] <= '9'; i++) c.pc = c.pc * 10 + c.m[i] - '0';
    while (c.pc != titleInput) step(&c);
    rs = atoi(a[3]) * 2654435761u + 1; c.m[randomSeed] = 1 + atoi(a[3]); c.m[rival] = atoi(a[3]) & 7;
    c.m[256 + c.s--] = (entry - 1) >> 8; c.m[256 + c.s--] = entry - 1; c.pc = startMatch;
    long t = 0, max = atol(a[4]), bad = 0, checked = 0, deepest = 0, slow = 0, longest = 0, waiting = 0, whole = c.lines * c.perLine; double shuttle = atof(a[5]); int dir = 8; uint64_t began = 0;
    while (c.m[state] != 1) step(&c);
    irqVector = sym(s, "hardwareRasterIrq");
    while (t < max && c.m[state] == 1) {
        if (c.pc == entry + 2) { long d = c.cycles - began; if (began) { if (d > longest) longest = d; slow += d > whole; } waitTick(&c, c.m[entry + 1], c.m[framesPassed]); began = c.cycles; }
        if (c.pc == prepareLevel && getenv("ARENA")) c.m[arena] = atoi(getenv("ARENA"));
        if (c.pc == updateMatch) {
            if (c.m[levelPause]) fresh = 1;
            t++; if (rnd() < shuttle) dir = dir == 8 ? 4 : dir == 4 ? 8 : dir == 1 ? 2 : 1; else if (rnd() < .02) dir = (const int[]){1, 2, 4, 8, 5, 6, 9, 10}[(int)(rnd() * 8)];
            c.joy2 = dir; if (!(t % 50)) c.m[serpentLength] = 64;
            if (!c.m[levelPause] && c.m[revealColumn] >= 20 && shownFor++) {
                static u8 used[25][40], touched[25][40], by[25][40]; memset(by, 0, sizeof by); memset(used, 0, sizeof used); memset(touched, 0, sizeof touched); memset(want, 0, sizeof want); static int deep[100][160];
                for (int p = 0; p < 2; p++) { memset(deep, 0, sizeof deep);
                    for (int part = 0; part < 2; part++) { int i = part ? c.m[cutTail] : c.m[trailTail + p], left = part ? (c.m[cutPlayer] == p ? c.m[cutCount] : 0) : c.m[visibleLength + p], slot = part ? 2 : p;
                        int l = c.m[restLeft + slot], t0 = c.m[restTop + slot], w0 = c.m[restWidth + slot], h0 = c.m[restHeight + slot];
                        for (; left > 0; left--, i = ((i + 1) & 127) | p << 7, l = t0 = 0, w0 = 4, h0 = 3) { for (int q = 0; q < 4; q++) { int row = (c.m[trailY + i] - 1 + (q & 1) * 2) / 4, column = (c.m[trailX + i] - 2 + (q >> 1) * 3) / 4; touched[row][column] = 1; by[row][column] |= 1 << p; } for (int k = t0; k < t0 + h0; k++) for (int w = l; w < l + w0; w++) {
                            int y = c.m[trailY + i] - 1 + k, x = c.m[trailX + i] - 2 + w; want[y][x] |= 1 << p; if (++deep[y][x] > deepest) deepest = deep[y][x]; } } } }
                for (int y = 0; y < 100; y++) for (int x = 0; x < 160; x++) if (want[y][x]) used[y / 4][x / 4] = 1;
                checked++; int wrong = 0, shown[2];
                for (int p = 0; p < 2; p++) { int l = lightOf[c.m[playerColours + p] & 15] & 15; shown[p] = l != (c.m[arenaLight] & 15) ? l : l == 1 ? 15 : 1; }
                for (int w = 0; w < windows; w++) { int now = !!c.m[windowRight + w]; waiting += now; waited[w] = now ? waited[w] + 1 : 0; if (waited[w] > longestWait) longestWait = waited[w]; if (w < 2) { headsLate += now; if (waited[w] > longestHead) longestHead = waited[w]; } }
                for (int y = 8; y < 92; y++) for (int x = 0; x < 160; x++) {
                    if (c.m[wallMap + (y - 4) / 8 * 20 + x / 8]) { /* The walls never change during a round. */
                        static u8 wall[100][160]; u8 now = c.m[field + y / 4 * 320 + x / 4 * 8 + y % 4 * 2] >> (6 - x % 4 * 2) & 3;
                        if (fresh) wall[y][x] = now; else if (wall[y][x] != now) { if (!bad++) printf("wall at %d,%d was %d, is %d, tick %ld level %d\n", x, y, wall[y][x], now, t, c.m[roundIndex]); }
                        continue;
                    }
                    int pending = 0; for (int w = 0; w < windows; w++) if (c.m[windowRight + w] && x >= c.m[windowLeft + w] - 1 && x <= c.m[windowRight + w] + 1 && y >= c.m[windowTop + w] - 1 && y <= c.m[windowBottom + w] + 1) pending = 1;
                    if (pending) continue;
                    /* A pixel with a gap in both directions is an outer corner; one without a neighbour above or to the left is light. */
                    int colour = c.io[0x800 + y / 4 * 40 + x / 4] & 15, look[2] = {0, 0}, shift = 6 - 2 * (x & 3), line = (2 * y - 8) & 15;
                    for (int p = 0; p < 2; p++) if (want[y][x] >> p & 1) {
                        int U = want[y - 1][x] >> p & 1, D = want[y + 1][x] >> p & 1, L = x && want[y][x - 1] >> p & 1, R = x < 159 && want[y][x + 1] >> p & 1;
                        look[p] = !((U && D) || (L && R)) ? -1 : !(U && L) && colour == shown[p] ? 3 : p + 1;
                    }
                    int w = look[0] && look[1] ? look[0] < 0 && look[1] < 0 ? 0 : look[0] < 0 ? look[1] : look[1] < 0 ? look[0] : 1 + ((x ^ y) & 1) : look[0] + look[1];
                    for (int k = 0; k < 2; k++) {
                        int have = c.m[field + (y / 4) * 320 + (y % 4) * 2 + k + (x / 4) * 8] >> shift & 3;
                        /* A cell with a body in it shows no floor; near the rest of a last stamp both are right. */
                        int ground = c.m[floorCells + (line & 8) * 2 + (x & 4) * 2 + (line & 7) + k] >> shift & 3;
                        if (used[y / 4][x / 4]) ground = 0; else if (touched[y / 4][x / 4] && !have) ground = 0;
                        if (have != (w > 0 ? w : w < 0 ? 0 : ground)) { if (!wrong && !bad) printf("at %d,%d want %d have %d ground %d own %d colour %d\n", x, y, w, have, ground, want[y][x], colour); wrong++; }
                    }
                }
                /* A cell that only one serpent touches has the light of that serpent. */
                for (int y = 2; y < 23; y++) for (int x = 0; x < 40; x++) if (by[y][x] == 1 || by[y][x] == 2) {
                    int p = by[y][x] - 1, colour = c.io[0x800 + y * 40 + x] & 15; if (colour == shown[!p] && used[y][x]) { gaps++; if (c.m[catchTime] && c.m[catchTime] < 64) gapsInCatch++; }
                }
                fresh = 0;
                if (wrong && !bad++) printf("tick %ld level %d: %d wrong pixels, cut %d\n", t, c.m[roundIndex], wrong, c.m[cutCount]);
            }
        }
        step(&c);
    }
    printf("seed %s: %ld ticks checked, %ld wrong, deepest pile %ld, windows waiting %.2f, at most %ld ticks, heads waiting in %ld ticks, at most %ld, ticks over a frame %ld, longest %ld of %ld cycles, cells with the light of the other serpent %ld, in the second half of a celebration %ld\n", a[3], checked, bad, deepest, (double)waiting / checked, longestWait, headsLate, longestHead, slow, longest, whole, gaps, gapsInCatch); return bad || gapsInCatch;
}

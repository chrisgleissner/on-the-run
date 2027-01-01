/* Check after every tick that the bitmap shows exactly the live stamps and the untouched floor, with a stick that often turns to and fro.
   trails PRG SYM SEED TICKS SHUTTLE [ntsc] */
#define main unused
#include "play.c"
#undef main
int main(int n, char **a) {
    const char *s = a[2]; FILE *f = fopen(a[1], "rb"); u8 h[2]; fread(h, 1, 2, f);
    static u8 want[100][160]; A(state); A(rival); A(updateMatch); A(startMatch); A(titleInput); A(trailX); A(trailY); A(trailHead); A(trailTail); A(visibleLength); A(cutCount); A(cutPlayer); A(cutTail); A(levelPause); A(serpentLength); A(randomSeed); A(roundIndex); A(restLeft); A(restTop); A(restWidth); A(restHeight);
    A(wallMap); A(floorCells); u16 entry = sym(s, "main"), field = sym(s, "fieldBitmap"); int ntsc = n > 6;
    fread(c.m + 0x801, 1, 40000, f); c.lines = ntsc ? 263 : 312; c.perLine = ntsc ? 65 : 63; c.m[1] = 0x37; c.m[0x2a6] = !ntsc; c.s = 0xff;
    for (int i = 0x806; c.m[i] >= '0' && c.m[i] <= '9'; i++) c.pc = c.pc * 10 + c.m[i] - '0';
    while (c.pc != titleInput) step(&c);
    rs = atoi(a[3]) * 2654435761u + 1; c.m[randomSeed] = 1 + atoi(a[3]); c.m[rival] = atoi(a[3]) & 7;
    c.m[256 + c.s--] = (entry - 1) >> 8; c.m[256 + c.s--] = entry - 1; c.pc = startMatch;
    long t = 0, max = atol(a[4]), bad = 0, checked = 0, deepest = 0, slow = 0, longest = 0, whole = c.lines * c.perLine; double shuttle = atof(a[5]); int dir = 8; uint64_t began = 0;
    while (c.m[state] != 1) step(&c);
    irqVector = sym(s, "hardwareRasterIrq");
    while (t < max && c.m[state] == 1) {
        if (c.pc == entry + 2) { long d = c.cycles - began; if (began) { if (d > longest) longest = d; slow += d > whole; } waitLine(&c, c.m[entry + 1]); began = c.cycles; }
        if (c.pc == updateMatch) {
            t++; if (rnd() < shuttle) dir = dir == 8 ? 4 : dir == 4 ? 8 : dir == 1 ? 2 : 1; else if (rnd() < .02) dir = (const int[]){1, 2, 4, 8, 5, 6, 9, 10}[(int)(rnd() * 8)];
            c.joy2 = dir; if (!(t % 50)) c.m[serpentLength] = 64;
            if (!c.m[levelPause]) {
                static u8 used[25][40], touched[25][40]; memset(used, 0, sizeof used); memset(touched, 0, sizeof touched); memset(want, 0, sizeof want); static int deep[100][160];
                for (int p = 0; p < 2; p++) { memset(deep, 0, sizeof deep);
                    for (int part = 0; part < 2; part++) { int i = part ? c.m[cutTail] : c.m[trailTail + p], left = part ? (c.m[cutPlayer] == p ? c.m[cutCount] : 0) : c.m[visibleLength + p], slot = part ? 2 : p;
                        int l = c.m[restLeft + slot], t0 = c.m[restTop + slot], w0 = c.m[restWidth + slot], h0 = c.m[restHeight + slot];
                        for (; left > 0; left--, i = ((i + 1) & 127) | p << 7, l = t0 = 0, w0 = 4, h0 = 3) { for (int q = 0; q < 4; q++) touched[(c.m[trailY + i] - 1 + (q & 1) * 2) / 4][(c.m[trailX + i] - 2 + (q >> 1) * 3) / 4] = 1; for (int k = t0; k < t0 + h0; k++) for (int w = l; w < l + w0; w++) {
                            int y = c.m[trailY + i] - 1 + k, x = c.m[trailX + i] - 2 + w; want[y][x] |= 1 << p; if (++deep[y][x] > deepest) deepest = deep[y][x]; } } } }
                for (int y = 0; y < 100; y++) for (int x = 0; x < 160; x++) if (want[y][x]) used[y / 4][x / 4] = 1;
                checked++; int wrong = 0;
                for (int y = 8; y < 92; y++) for (int x = 0; x < 160; x++) {
                    if (c.m[wallMap + (y - 4) / 8 * 20 + x / 8]) continue;
                    int w = want[y][x], shift = 6 - 2 * (x & 3), line = (2 * y - 8) & 15;
                    for (int k = 0; k < 2; k++) {
                        int have = c.m[field + (y / 4) * 320 + (y % 4) * 2 + k + (x / 4) * 8] >> shift & 3;
                        /* A cell with a body in it shows no floor; near the rest of a last stamp both are right. */
                        int ground = c.m[floorCells + (line & 8) * 2 + (x & 4) * 2 + (line & 7) + k] >> shift & 3;
                        if (used[y / 4][x / 4]) ground = 0; else if (touched[y / 4][x / 4] && !have) ground = 0;
                        if (w ? (w == 3 ? have != 1 && have != 2 : have != w && have != 3) : have != ground) wrong++;
                    }
                }
                if (wrong && !bad++) printf("tick %ld level %d: %d wrong pixels, cut %d\n", t, c.m[roundIndex], wrong, c.m[cutCount]);
            }
        }
        step(&c);
    }
    printf("seed %s: %ld ticks checked, %ld wrong, deepest pile %ld, ticks over a frame %ld, longest %ld of %ld cycles\n", a[3], checked, bad, deepest, slow, longest, whole); return bad != 0;
}

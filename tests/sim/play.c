/* Play whole matches of the packed game with a simulated person at joystick 2.
   play PRG SYM RIVAL SKILL SEED... prints one line of totals per match.
   A person sees the field late, looks again only after a while, and sometimes errs. */
#include "cpu.h"
static Machine c; static u16 sym(const char *file, const char *name) {
    static char line[400]; FILE *f = fopen(file, "r"); int n = strlen(name);
    while (fgets(line, 400, f)) if (!strncmp(line, name, n) && (line[n] == ' ' || line[n] == '\t' || line[n] == '=')) {
        char *v = strchr(line, '=') + 1; while (*v == ' ' || *v == '\t') v++;
        fclose(f); return *v == '$' ? strtol(v + 1, 0, 16) : atoi(v);
    }
    fprintf(stderr, "no symbol %s\n", name); exit(1);
}
typedef struct { const char *name; int late, look; double err, sprint; int ahead, plan; } Skill;
/* late: ticks between seeing and acting; look: ticks between decisions; err: share of wrong decisions;
   sprint: share of useful moments in which sprint is used; ahead: ticks of prediction; plan: weighs safety and routes. */
static const Skill skills[] = {{"beginner", 18, 16, .22, .30, 0, 0}, {"average", 12, 9, .10, .60, 6, 1}, {"good", 9, 5, .04, .85, 12, 1}, {"expert", 6, 3, .01, .95, 16, 1}};
#define HIST 64
typedef struct { int x[2], y[2], chaser, gx[3], gy[3], hx, hy, haunt; } View;
static View seen[HIST]; static uint32_t rs; static double rnd(void) { rs ^= rs << 13; rs ^= rs >> 17; rs ^= rs << 5; return rs / 4294967296.0; }
static u8 *wall;
static int tile(int x, int y) { int r = (y - 4) >> 3, k = x >> 3; if (r < 0) r = 0; if (r > 10) r = 10; if (k > 19) k = 19; return r * 20 + k; }
static void flood(int from, int *dist) {
    int q[220], h = 0, t = 0; for (int i = 0; i < 220; i++) dist[i] = 999; dist[from] = 0; q[t++] = from;
    while (h < t) { int n = q[h++], k = n % 20, r = n / 20; int to[4] = {r ? n - 20 : -1, r < 10 ? n + 20 : -1, k ? n - 1 : -1, k < 19 ? n + 1 : -1};
        for (int i = 0; i < 4; i++) if (to[i] >= 0 && !wall[to[i]] && dist[to[i]] == 999) { dist[to[i]] = dist[n] + 1; q[t++] = to[i]; } }
}
static int dirTo(int x, int y, int tx, int ty) { return (ty < y - 1 ? 1 : ty > y + 1 ? 2 : 0) | (tx < x - 1 ? 4 : tx > x + 1 ? 8 : 0); }
static int decide(const Skill *k, View *v, View *old, int me, int breath) {
    int you = !me, ox = v->x[you], oy = v->y[you], x = v->x[me], y = v->y[me], mine[220], theirs[220], goal[220];
    if (k->ahead) { ox += (ox - old->x[you]) * k->ahead / 8; oy += (oy - old->y[you]) * k->ahead / 8; ox = ox < 4 ? 4 : ox > 156 ? 156 : ox; oy = oy < 9 ? 9 : oy > 90 ? 90 : oy; }
    int here = tile(x, y), there = tile(ox, oy); if (wall[there]) there = tile(v->x[you], v->y[you]);
    flood(here, mine); flood(there, theirs); int target = there, gap = theirs[here], sprint = 0;
    if (v->chaser == me) {
        sprint = gap < 7 && breath > 8;
        for (int i = 0; i < 2; i++) if (v->gx[i]) { int g = tile(v->gx[i], v->gy[i]); if (mine[g] < 3 && gap > 5) target = g, sprint = 0; }
    } else {
        double best = -1e9; for (int n = 0; n < 220; n++) if (mine[n] < 999 && mine[n] <= (k->plan ? 14 : 8)) {
            double lead = theirs[n] - mine[n], s = k->plan ? (lead > 1 ? theirs[n] * .5 + lead * .5 : lead * 3 - 20) : theirs[n];
            for (int i = 0; i < 3; i++) if (v->gx[i] && tile(v->gx[i], v->gy[i]) == n && (lead > (k->plan ? 2 : 0))) s += (i == 2 ? 26 : 16) - mine[n] * .6;
            if (v->haunt) { double d = abs(v->hx - (n % 20 * 8 + 4)) + abs(v->hy - (n / 20 * 8 + 8)); if (d < 30) s -= (30 - d) * .5; }
            s += rnd() * .8; if (s > best) best = s, target = n;
        }
        sprint = gap < 5 && breath > 4;
    }
    if (rnd() < k->err) return (const int[]){1, 2, 4, 8, 5, 6, 9, 10}[(int)(rnd() * 8)];
    int s;
    if (v->chaser == me && abs(x - ox) + abs(y - oy) < 14) s = dirTo(x, y, ox, oy);
    else if (target == here) s = 0;
    else { flood(target, goal); int next = here, bd = goal[here], q[4] = {here - 20, here + 20, here % 20 ? here - 1 : -1, here % 20 < 19 ? here + 1 : -1};
        for (int i = 0; i < 4; i++) if (q[i] >= 0 && q[i] < 220 && goal[q[i]] < bd) bd = goal[q[i]], next = q[i];
        s = dirTo(x, y, next % 20 * 8 + 4, next / 20 * 8 + 8); }
    return s | (sprint && rnd() < k->sprint ? 16 : 0);
}
static int bcd(int v) { return (v >> 4) * 10 + (v & 15); }
/* Every seed starts in another arena, and 40 seeds in a row start in all of them. ARENA=n keeps to one arena.
   TURNS=1 prints a line for each turn: arena, round, role, result, seconds, distance, share of sprinting, gold, bites,
   tiles the runner visited and points for finds. FREE=n refills the lives and stops after n rounds, to measure every round on its own. NTSC=1 selects that machine. */
int main(int n, char **a) {
    static u8 image[65536]; const char *s = a[2]; FILE *f = fopen(a[1], "rb"); u8 h[2]; fread(h, 1, 2, f); fread(image + 0x801, 1, 40000, f);
#define A(v) u16 v = sym(s, #v)
    A(state); A(rival); A(chaser); A(playerX); A(playerY); A(goldPositionX); A(goldPositionY); A(score); A(scoreHundreds); A(danger); A(levelPause); A(sprintEnergy);
    A(ghostX); A(ghostY); A(ghostRest); A(ghostFreeze); A(updateMatch); A(startMatch); A(main); A(wallMap); A(headStart); A(goldCount); A(biteCount); A(headGap); A(framesPassed); A(randomSeed);
    A(titleInput); A(fleePace); A(mode); A(demo); A(catchTime); A(endTurn); A(turn); A(lives); A(roundIndex); A(levelElapsed); A(arena); A(prepareLevel);
    int who = atoi(a[3]), spare = getenv("FREE") ? atoi(getenv("FREE")) : 0, ntsc = getenv("NTSC") != 0;
    const Skill *k = 0; for (int i = 0; i < 4; i++) if (!strcmp(skills[i].name, a[4])) k = &skills[i];
    static Machine fresh; memcpy(fresh.m, image, 65536); fresh.lines = ntsc ? 263 : 312; fresh.perLine = ntsc ? 65 : 63; fresh.m[1] = 0x37; fresh.m[0x2a6] = !ntsc; fresh.s = 0xff;
    for (int i = 0x806; image[i] >= '0' && image[i] <= '9'; i++) fresh.pc = fresh.pc * 10 + image[i] - '0';
    c = fresh; while (c.pc != titleInput) step(&c); fresh = c; wall = c.m + wallMap;
    for (int g = 5; g < n; g++) {
        c = fresh; rs = atoi(a[g]) * 2654435761u + who * 97 + 1; for (int i = 0; i < 8; i++) rnd();
        c.m[randomSeed] = 1 + (int)(rnd() * 255); c.m[rival] = who; c.m[mode] = 0; c.m[demo] = 0;
        if (getenv("PACE")) memset(c.m + fleePace, atoi(getenv("PACE")), 48);     /* Both tables follow each other. */
        c.m[256 + c.s--] = (main - 1) >> 8; c.m[256 + c.s--] = (main - 1); c.pc = startMatch; c.m[sym(s, "tour")] = atoi(a[g]) * 7 % 40;
        long t = 0; int stick = 0, wait = 0, was = 0, ghosted[2] = {0}, froze[2] = {0}, freeTicks = 0, gapSum = 0, near = 0, slow = 0; uint64_t began = 0; char log[4000] = "", *l = log;
        irqVector = 0; spriteSteal = 1; while (c.m[state] != 1 || c.pc != main) { if (c.pc == prepareLevel && getenv("ARENA")) c.m[arena] = atoi(getenv("ARENA")); step(&c); }
        irqVector = sym(s, "hardwareRasterIrq");
        int won = 0, tn = 0, tg = 0, ts = 0, g0 = 0, b0 = 0, sc0 = 0, tiles = 0; static u8 been[220]; memset(been, 0, 220); int lastE = 0;
        while (1) {
            if (c.pc == prepareLevel && getenv("ARENA")) c.m[arena] = atoi(getenv("ARENA"));
            if (c.pc == main + 2) { long d = c.cycles - began; if (began && !c.m[levelPause] && !c.m[catchTime] && d > c.lines * c.perLine) slow++; waitTick(&c, c.m[main + 1], c.m[framesPassed]); began = c.cycles; }
            if (c.pc == endTurn) { int sc = (bcd(c.m[scoreHundreds]) * 100 + bcd(c.m[score])) * 10;
                if (getenv("TURNS")) printf("T %d %d %c %c secs %d gap %.1f sprint %.3f gold %d bites %d tiles %d side %d\n", c.m[arena], c.m[roundIndex] + 1, c.m[turn] ? 'r' : 'c', c.x ? '-' : '+', c.m[levelElapsed], tg / (tn + .01), ts / (tn + .01), (u8)(c.m[goldCount] - g0), (u8)(c.m[biteCount] - b0), tiles, sc - sc0 - won); won = c.x ? 0 : 100 * (c.m[roundIndex] + 1);
                tn = tg = ts = tiles = 0; memset(been, 0, 220); g0 = c.m[goldCount]; b0 = c.m[biteCount]; sc0 = sc + (c.x ? 0 : 0); l += sprintf(l, " %d%c%c%d", c.m[roundIndex] + 1, c.m[turn] ? 'r' : 'c', c.x ? '-' : '+', c.m[levelElapsed]); if (spare) c.m[lives] = 3; }
            if (c.pc == updateMatch) {
                View *v = &seen[t % HIST];
                for (int i = 0; i < 2; i++) v->x[i] = c.m[playerX + i], v->y[i] = c.m[playerY + i];
                for (int i = 0; i < 3; i++) v->gx[i] = c.m[goldPositionX + i], v->gy[i] = c.m[goldPositionY + i];
                v->chaser = c.m[chaser]; v->hx = c.m[ghostX]; v->hy = c.m[ghostY]; v->haunt = c.m[danger] > 1 && !c.m[ghostRest];
                if (v->chaser != was) was = v->chaser, wait = k->late;
                for (int i = 0; i < 2; i++) { if (c.m[ghostFreeze + i] > froze[i]) ghosted[i]++; froze[i] = c.m[ghostFreeze + i]; }
                if (!c.m[levelPause] && !c.m[headStart] && !c.m[catchTime]) { int rn = !c.m[chaser], e = c.m[sprintEnergy + rn], w = tile(c.m[playerX + rn], c.m[playerY + rn]); tn++; tg += c.m[headGap]; ts += e < lastE; lastE = e; if (!been[w]) been[w] = 1, tiles++; freeTicks++; gapSum += c.m[headGap]; near += c.m[headGap] < 32; }
                if (t > HIST) { if (wait) wait--; else { stick = decide(k, &seen[(t - k->late) % HIST], &seen[(t - k->late - 8) % HIST], 0, c.m[sprintEnergy]); wait = k->look; } }
                c.joy2 = stick; t++;
            }
            if (c.m[state] == 2 || t > 150000 || (spare && c.m[roundIndex] >= spare)) break;
            step(&c);
        }
        printf("%d %s %s %d round %d ghost %d %d gold %d bites %d gap %.0f near %.2f secs %.0f slow %d of %d :%s\n", who, k->name, a[g], (bcd(c.m[scoreHundreds]) * 100 + bcd(c.m[score])) * 10, c.m[roundIndex] + 1,
            ghosted[0], ghosted[1], c.m[goldCount], c.m[biteCount], (double)gapSum / freeTicks, (double)near / freeTicks, t / 50.0, slow, freeTicks, log); fflush(stdout);
    }
}

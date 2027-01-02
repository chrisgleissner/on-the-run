/* Measure lost frames and the pace of matches between two computers of the strongest rival, as tests/timing.js does in VICE.
   pace PRG SYM SEEDS FRAMES [ntsc] prints one line per arena. SLOW=1 lists what the routines took in every tick that lost a frame,
   ARENA=n plays one arena only. */
#define main unused
#include "play.c"
#undef main
static struct { int at; char name[40]; } label[6000]; static int labels; static short owner[65536];
static int byPlace(const void *a, const void *b) { return *(int *)a - *(int *)b; }
int main(int n, char **a) {
    const char *s = a[2]; FILE *f = fopen(a[1], "rb"); u8 h[2]; static u8 image[65536]; fread(h, 1, 2, f); fread(image + 0x801, 1, 50000, f); fclose(f);
    int ntsc = n > 5, seeds = atoi(a[3]), frames = atoi(a[4]), worstLost = 0, allLost = 0, only = getenv("ARENA") ? atoi(getenv("ARENA")) : -1, show = getenv("SLOW") != 0; double slowest = 9;
    A(titleInput); A(startMatch); A(prepareLevel); A(rival); A(arena); A(state); A(randomSeed); A(levelPause); A(headStart); A(catchTime); A(framesPassed); A(mode); A(demo);
    u16 entry = sym(s, "main"), opening = sym(s, "openingHeadStart"), full = sym(s, "demoPauseFrames"), building = sym(s, "openingLevel"), ticks = sym(s, "frame"), standard = sym(s, "videoFrame");
    u16 columnAt = sym(s, "shapeColumn"), limitAt = sym(s, "paintSerpents");
    char name[300]; strcpy(name, s); strcpy(strrchr(name, '.'), ".lbl"); f = fopen(name, "r"); char word[100]; int at;
    while (fscanf(f, "al %x .%99s\n", &at, word) == 2) if (at >= 0x2000 && labels < 6000) { label[labels].at = at; snprintf(label[labels++].name, 40, "%s", word); }
    qsort(label, labels, sizeof *label, byPlace); for (int i = 0, k = -1; i < 65536; i++) { while (k + 1 < labels && label[k + 1].at <= i) k++; owner[i] = k; }
    static Machine fresh; memcpy(fresh.m, image, 65536); fresh.lines = ntsc ? 263 : 312; fresh.perLine = ntsc ? 65 : 63; fresh.m[1] = 0x37; fresh.m[0x2a6] = !ntsc; fresh.s = 0xff; spriteSteal = 1;
    for (int i = 0x806; image[i] >= '0' && image[i] <= '9'; i++) fresh.pc = fresh.pc * 10 + image[i] - '0';
    c = fresh; while (c.pc != titleInput) step(&c); fresh = c;
    for (int field = 0; field < 40; field++) for (int seed = 1; seed <= seeds; seed++) {
        if (only >= 0 && only != field) continue;
        c = fresh; c.m[randomSeed] = seed * 37; c.m[rival] = 7; c.m[mode] = 0; c.m[demo] = 1; irqVector = 0; irqLine = 61;
        c.m[256 + c.s--] = (entry - 1) >> 8; c.m[256 + c.s--] = entry - 1; c.pc = startMatch;
        while (c.m[state] != 1 || c.pc != entry) { if (c.pc == prepareLevel) c.m[arena] = field; step(&c); }
        irqVector = sym(s, "hardwareRasterIrq"); u16 begin = entry; while (c.m[begin] != 0xe6 || c.m[begin + 1] != standard) begin++;      /* INC videoFrame */
        long total = 0, lost = 0, shown = 0, played = 0, passed = 0; u8 before = 0; uint64_t began = 0; long worked = 0, lastColumn = 0, ready = 0; static long spent[6000]; memset(spent, 0, sizeof spent); int line = c.line; static long sum[6000];
        while (total < frames && c.m[demo]) {
            if (c.pc == prepareLevel) c.m[arena] = field;
            /* A tick belongs to the frame in which the beam last passed line 249, also if it starts late. */
            if (c.pc == entry) { worked = c.cycles - began; } if (c.pc == columnAt) lastColumn = c.cycles - began; if (c.pc == limitAt) ready = c.cycles - began;
            if (c.pc == entry + 2) { waitTick(&c, c.m[entry + 1], c.m[framesPassed]); if (line < 249 && c.line >= 249) passed++; line = c.line; }
            if (c.pc == begin && c.m[demo]) {                        /* The raster has reached the line of a new tick. */
                int pause = c.m[levelPause], skip = c.m[building] || pause >= full - 1 || pause == 1 || pause == 2 || (!pause && c.m[headStart] == opening) || total < 20;
                if (!skip) { shown += passed; played += (u8)(c.m[ticks] - before); lost += passed - 1;
                    if (passed > 1 && show) { printf("arena %d over %ld of %d ready %ld last %ld at tick %d pause %d catch %d lead %d:", field, worked - c.lines * c.perLine, c.lines * c.perLine, ready, lastColumn, c.m[ticks], pause, c.m[catchTime], c.m[headStart]);
                        for (int k = 0; k < labels; k++) { sum[k] += spent[k]; if (spent[k]) printf(" %s %ld", label[k].name, spent[k]); } puts(""); } }
                before = c.m[ticks]; began = c.cycles; total += passed; passed = 0; memset(spent, 0, sizeof spent);
            }
            int where = owner[c.pc]; uint64_t from = c.cycles;
            step(&c); if (where >= 0) spent[where] += c.cycles - from;
            if (line < 249 && c.line >= 249) passed++; line = c.line;
        }
        if (only >= 0 || !show) printf("arena %2d seed %d: lost %ld of %ld, %.3f ticks per frame\n", field, seed, lost, shown, (double)played / shown);
        allLost += lost; if (lost > worstLost) worstLost = lost; if ((double)played / shown < slowest) slowest = (double)played / shown;
    }
    printf("lost %d, at most %d in a run, slowest %.3f ticks per frame\n", allLost, worstLost, slowest);
}

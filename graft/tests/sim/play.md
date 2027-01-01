# tests/sim/play.c

- sym · function · L5-L12 — static Machine c; static u16 sym(const char *file, const char *name)
- Skill · type · L13-L13 — typedef struct { const char *name; int late, look; double err, sprint; int ahead, plan; } Skill;
- View · type · L18-L18 — typedef struct { int x[2], y[2], chaser, gx[3], gy[3], hx, hy, haunt; } View;
- rnd · function · L19-L19 — static View seen[HIST]; static uint32_t rs; static double rnd(void) { rs ^= rs << 13; rs ^= rs >> 17; rs ^= rs << 5; return rs / 4294967296.0; }
- tile · function · L21-L21 — static int tile(int x, int y) { int r = (y - 4) >> 3, k = x >> 3; if (r < 0) r = 0; if (r > 10) r = 10; if (k > 19) k = 19; return r * 20 + k; }
- flood · function · L22-L26 — static void flood(int from, int *dist)
- dirTo · function · L27-L27 — static int dirTo(int x, int y, int tx, int ty) { return (ty < y - 1 ? 1 : ty > y + 1 ? 2 : 0) | (tx < x - 1 ? 4 : tx > x + 1 ? 8 : 0); }
- decide · function · L28-L53 — static int decide(const Skill *k, View *v, View *old, int me, int breath)
- bcd · function · L54-L54 — static int bcd(int v) { return (v >> 4) * 10 + (v & 15); }
- main · function · L56-L93 — int main(int n, char **a)

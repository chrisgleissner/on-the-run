# tests/sim/cpu.h

- u16 · type · L8-L8 — typedef uint8_t u8; typedef uint16_t u16;
- u8 · type · L8-L8 — typedef uint8_t u8; typedef uint16_t u16;
- Machine · type · L9-L11 — typedef struct
- ioVisible · function · L13-L13 — static inline int ioVisible(Machine *c) { return (c->m[1] & 4) && (c->m[1] & 3); }
- romVisible · function · L14-L14 — static inline int romVisible(Machine *c) { return c->m[1] & 2; }
- follow · function · L16-L21 — static inline void follow(Machine *c)
- rasterLine · function · L22-L22 — static inline int rasterLine(Machine *c) { return c->line; }
- waitLine · function · L24-L24 — static inline void waitLine(Machine *c, int line) { while (c->line != line) { c->cycles = c->lineEnd; follow(c); } }
- rd · function · L25-L37 — static u8 rd(Machine *c, u16 a)
- wr · function · L38-L40 — static inline void wr(Machine *c, u16 a, u8 v)
- nz · function · L41-L41 — static inline u8 nz(Machine *c, u8 v) { c->p = (c->p & ~(N|Z)) | (v & N) | (v ? 0 : Z); return v; }
- adc · function · L42-L51 — static void adc(Machine *c, u8 v)
- sbc · function · L52-L60 — static void sbc(Machine *c, u8 v)
- cmp · function · L61-L61 — static void cmp(Machine *c, u8 r, u8 v) { nz(c, r - v); c->p = (c->p & ~C) | (r >= v); }
- push · function · L62-L62 — static void push(Machine *c, u8 v) { c->m[256 + c->s--] = v; }
- pull · function · L63-L63 — static u8 pull(Machine *c) { return c->m[256 + ++c->s]; }
- shift · function · L64-L69 — static u8 shift(Machine *c, int kind, u8 v)
- step · function · L75-L135 — static void step(Machine *c)

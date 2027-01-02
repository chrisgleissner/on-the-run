/* A small 6502 with just enough of a C64 around it to run the packed game: RAM, memory port,
   raster line, joysticks. Bad lines steal their cycles; sound is left out, and sprites take time only with spriteSteal. Set irqVector to
   the game's raster interrupt to have it at the lines of a match. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef uint8_t u8; typedef uint16_t u16;
typedef struct {
    u8 m[65536], io[4096], a, x, y, s, p; u16 pc; uint64_t cycles, lineEnd; u8 joy1, joy2; int lines, perLine, line;
} Machine;
enum {C=1, Z=2, I=4, D=8, B=16, U=32, V=64, N=128};
static inline int ioVisible(Machine *c) { return (c->m[1] & 4) && (c->m[1] & 3); }
static inline int romVisible(Machine *c) { return c->m[1] & 2; }
static int spriteSteal;
/* Cycles that the sprites take from a line: two for each, and up to three to claim the bus. */
static inline int spriteCycles(Machine *c) {
    int last = -9, taken = 0, on = c->io[0x15], tall = c->io[0x17], y = c->line;
    for (int i = 0; i < 8; i++) if (on >> i & 1) {
        int row = (y - c->io[2 * i + 1]) & 255;
        if (y < 256 && row < (tall >> i & 1 ? 42 : 21)) { taken += last == i - 1 ? 2 : last == i - 2 ? 4 : 5; last = i; }
    }
    return taken;
}
/* Follow the raster; a bad line takes 40 cycles away as it starts. */
static inline void follow(Machine *c) {
    while (c->cycles >= c->lineEnd) {
        c->lineEnd += c->perLine; if (++c->line >= c->lines) c->line = 0;
        if (c->line >= 51 && c->line < 251 && !((c->line - 51) & 7)) c->cycles += 40;
        if (spriteSteal) c->cycles += spriteCycles(c);
    }
}
static inline int rasterLine(Machine *c) { return c->line; }
/* Skip the wait for a raster line. */
static u16 irqVector; static int irqLine = 61;
static inline void waitLine(Machine *c, int line) { while (c->line != line && !(irqVector && c->line == irqLine)) { c->cycles = c->lineEnd; follow(c); } }
/* Skip the wait for the next tick. A tick that ended late starts the next one at once, before the field is shown. */
static inline void waitTick(Machine *c, int line, int late) {
    if (!late || (c->line >= 30 && c->line < line)) waitLine(c, line);
}
static u8 rd(Machine *c, u16 a) {
    if (a < 0xd000) return c->m[a];
    if (a < 0xe000) {
        if (!ioVisible(c)) return c->m[a];
        if (a == 0xd012) return rasterLine(c);
        if (a == 0xd011) return (c->io[0x11] & 127) | ((rasterLine(c) >> 8) << 7);
        if (a == 0xdc00) return ~c->joy2;
        if (a == 0xdc01) return ~c->joy1;
        if (a == 0xdc04 || a == 0xdc05 || a == 0xdc0d) return c->cycles >> (a == 0xdc05 ? 8 : 0);
        return c->io[a & 4095];
    }
    return romVisible(c) ? 0x60 : c->m[a];               /* Every KERNAL call returns at once. */
}
static inline void wr(Machine *c, u16 a, u8 v) {
    if (a >= 0xd000 && a < 0xe000 && ioVisible(c)) c->io[a & 4095] = v; else c->m[a] = v;
}
static inline u8 nz(Machine *c, u8 v) { c->p = (c->p & ~(N|Z)) | (v & N) | (v ? 0 : Z); return v; }
static void adc(Machine *c, u8 v) {
    int k = c->p & C, r = c->a + v + k;
    if (c->p & D) {
        int l = (c->a & 15) + (v & 15) + k, h = (c->a >> 4) + (v >> 4);
        if (l > 9) { l += 6; h++; }
        nz(c, r); if (h > 9) h += 6;
        c->p = (c->p & ~C) | (h > 15); c->a = (h << 4) | (l & 15); return;
    }
    c->p = (c->p & ~(C|V)) | (r > 255) | ((~(c->a ^ v) & (c->a ^ r) & 128) ? V : 0); c->a = nz(c, r);
}
static void sbc(Machine *c, u8 v) {
    int k = c->p & C, r = c->a - v - !k; u8 old = c->a;
    if (c->p & D) {
        int l = (old & 15) - (v & 15) - !k, h = (old >> 4) - (v >> 4);
        if (l < 0) { l -= 6; h--; } if (h < 0) h -= 6;
        nz(c, r); c->p = (c->p & ~C) | (r >= 0); c->a = (h << 4) | (l & 15); return;
    }
    c->p = (c->p & ~(C|V)) | (r >= 0) | (((old ^ v) & (old ^ r) & 128) ? V : 0); c->a = nz(c, r);
}
static void cmp(Machine *c, u8 r, u8 v) { nz(c, r - v); c->p = (c->p & ~C) | (r >= v); }
static void push(Machine *c, u8 v) { c->m[256 + c->s--] = v; }
static u8 pull(Machine *c) { return c->m[256 + ++c->s]; }
static u8 shift(Machine *c, int kind, u8 v) {
    int k = c->p & C, out = (kind & 2) ? v & 1 : v >> 7;
    v = (kind & 2) ? v >> 1 : v << 1;
    if (kind & 1) v |= (kind & 2) ? k << 7 : k;
    c->p = (c->p & ~C) | out; return nz(c, v);
}
static const u8 cyc[256] = {
7,6,2,8,3,3,5,5,3,2,2,2,4,4,6,6,2,5,2,8,4,4,6,6,2,4,2,7,4,4,7,7,6,6,2,8,3,3,5,5,4,2,2,2,4,4,6,6,2,5,2,8,4,4,6,6,2,4,2,7,4,4,7,7,
6,6,2,8,3,3,5,5,3,2,2,2,3,4,6,6,2,5,2,8,4,4,6,6,2,4,2,7,4,4,7,7,6,6,2,8,3,3,5,5,4,2,2,2,5,4,6,6,2,5,2,8,4,4,6,6,2,4,2,7,4,4,7,7,
2,6,2,6,3,3,3,3,2,2,2,2,4,4,4,4,2,6,2,6,4,4,4,4,2,5,2,5,5,5,5,5,2,6,2,6,3,3,3,3,2,2,2,2,4,4,4,4,2,5,2,5,4,4,4,4,2,4,2,4,4,4,4,4,
2,6,2,8,3,3,5,5,2,2,2,2,4,4,6,6,2,5,2,8,4,4,6,6,2,4,2,7,4,4,7,7,2,6,2,8,3,3,5,5,2,2,2,2,4,4,6,6,2,5,2,8,4,4,6,6,2,4,2,7,4,4,7,7};
static void step(Machine *c) {
    if (irqVector && c->line == irqLine && !(c->p & I)) {
        push(c, c->pc >> 8); push(c, c->pc); push(c, (c->p & ~B) | U); c->p |= I; c->pc = irqVector; c->cycles += 7;
        irqLine = irqLine == 61 ? 241 : 61; follow(c); return;
    }
    u8 op = rd(c, c->pc++); u16 a = 0; u8 t; int cc = op & 3, mode = (op >> 2) & 7;
    c->cycles += cyc[op];
#define F() rd(c, c->pc++)
#define W() (t = F(), t | F() << 8)
    if ((op & 0x1f) == 0x10) {
        static const u8 flag[4] = {N, V, C, Z}; int8_t d = F();
        if (!!(c->p & flag[op >> 6]) == ((op >> 5) & 1)) { c->pc += d; c->cycles++; }
        goto end;
    }
    switch (op) {
    case 0x00: fprintf(stderr, "BRK at %04x\n", c->pc - 1); abort();
    case 0x20: a = W(); c->pc--; push(c, c->pc >> 8); push(c, c->pc); c->pc = a; 
        if (a == 0xffb7 && romVisible(c)) { c->a = 0x80; c->p |= N; } else if (a >= 0xff00 && romVisible(c)) c->p &= ~C; goto end;
    case 0x40: c->p = pull(c); c->pc = pull(c); c->pc |= pull(c) << 8; goto end;
    case 0x60: c->pc = pull(c); c->pc |= pull(c) << 8; c->pc++; goto end;
    case 0x4c: a = W(); c->pc = a; goto end;
    case 0x6c: a = W(); c->pc = rd(c, a) | rd(c, (a & 0xff00) | ((a + 1) & 255)) << 8; goto end;
    case 0x08: push(c, c->p | B | U); goto end; case 0x28: c->p = pull(c); goto end;
    case 0x48: push(c, c->a); goto end; case 0x68: c->a = nz(c, pull(c)); goto end;
    case 0x18: c->p &= ~C; goto end; case 0x38: c->p |= C; goto end;
    case 0x58: c->p &= ~I; goto end; case 0x78: c->p |= I; goto end;
    case 0xb8: c->p &= ~V; goto end; case 0xd8: c->p &= ~D; goto end; case 0xf8: c->p |= D; goto end;
    case 0x88: nz(c, --c->y); goto end; case 0xc8: nz(c, ++c->y); goto end;
    case 0xca: nz(c, --c->x); goto end; case 0xe8: nz(c, ++c->x); goto end;
    case 0x8a: c->a = nz(c, c->x); goto end; case 0x98: c->a = nz(c, c->y); goto end;
    case 0xaa: c->x = nz(c, c->a); goto end; case 0xa8: c->y = nz(c, c->a); goto end;
    case 0xba: c->x = nz(c, c->s); goto end; case 0x9a: c->s = c->x; goto end; case 0xea: goto end;
    case 0x0a: case 0x2a: case 0x4a: case 0x6a: c->a = shift(c, op >> 5, c->a); goto end;
    }
    int useY = (op & 0xdf) == 0x96 || (op & 0xdf) == 0x9e || op == 0xb6 || op == 0xbe;  /* STX, LDX */
    if (cc == 1) switch (mode) {
        case 0: t = F() + c->x; a = c->m[t] | c->m[(u8)(t + 1)] << 8; break;
        case 1: a = F(); break; case 2: a = c->pc++; break; case 3: a = W(); break;
        case 4: t = F(); a = (c->m[t] | c->m[(u8)(t + 1)] << 8) + c->y; break;
        case 5: a = (u8)(F() + c->x); break; case 6: a = W(); a += c->y; break; case 7: a = W(); a += c->x; break;
    } else switch (mode) {
        case 0: a = c->pc++; break; case 1: a = F(); break; case 3: a = W(); break;
        case 5: a = (u8)(F() + (useY ? c->y : c->x)); break; case 7: a = W(); a += useY ? c->y : c->x; break;
        default: goto bad;
    }
    if (cc == 1) switch (op >> 5) {
        case 0: c->a = nz(c, c->a | rd(c, a)); break; case 1: c->a = nz(c, c->a & rd(c, a)); break;
        case 2: c->a = nz(c, c->a ^ rd(c, a)); break; case 3: adc(c, rd(c, a)); break;
        case 4: wr(c, a, c->a); break; case 5: c->a = nz(c, rd(c, a)); break;
        case 6: cmp(c, c->a, rd(c, a)); break; case 7: sbc(c, rd(c, a)); break;
    } else if (cc == 2) switch (op >> 5) {
        case 0: case 1: case 2: case 3: wr(c, a, shift(c, op >> 5, rd(c, a))); break;
        case 4: wr(c, a, c->x); break; case 5: c->x = nz(c, rd(c, a)); break;
        case 6: wr(c, a, nz(c, rd(c, a) - 1)); break; case 7: wr(c, a, nz(c, rd(c, a) + 1)); break;
    } else if (cc == 0) switch (op >> 5) {
        case 1: t = rd(c, a); c->p = (c->p & ~(N|V|Z)) | (t & (N|V)) | ((t & c->a) ? 0 : Z); break;
        case 4: wr(c, a, c->y); break; case 5: c->y = nz(c, rd(c, a)); break;
        case 6: cmp(c, c->y, rd(c, a)); break; case 7: cmp(c, c->x, rd(c, a)); break;
        default: goto bad;
    } else goto bad;
end:
    follow(c);
    return;
bad: fprintf(stderr, "opcode %02x at %04x\n", op, c->pc); abort();
}

# On the Run

A game for the Commodore 64 for one or two players. Each player steers a serpent in one half of the screen. One is the hunter, the other the prey, and a catch swaps the roles.

The first version dates from 1991 and was an entry for the 2 KB competition of the magazine 64'er. This repository holds two editions:

| Edition | Size | File |
|---|---|---|
| 2 KB edition | at most 2,048 bytes | `ontherun-2k.prg` |
| Extended edition | at most 16,384 bytes | `ontherun-ext.prg` |

## Play

- The prey earns a point every second. The hunter earns points by staying on the prey and catches it when the bar in the middle is full.
- Gold pays 5 points, a mine costs 5.
- Fire is a sprint. It uses energy that comes back when you let go.
- A match lasts 90 seconds and gets faster.

Extended edition: choose the mode with up and down on the joystick: three levels of computer opponent, or two players. 2 KB edition: fire on port 2 starts a game against the computer, fire on port 1 a game for two.

Joystick port 2 steers the upper serpent, port 1 the lower one.

## Build

`./build.sh` writes both programs to `build/` and fails when one is over its limit. It needs Python 3, [64tass](https://sourceforge.net/projects/tass64/), [zx02](https://github.com/dmsc/zx02) and [SIDWave](https://www.npmjs.com/package/sidwave). `ZX02` and `SIDWAVE` may name the commands. CI builds every push and keeps the programs as an artifact.

## Tests

The scripts in `tests/` run in the VICE emulator through [c64bridge](https://github.com/chrisgleissner/c64bridge) (`c64_program run_js`): `rules.js` checks the rules, `soak.js` looks for freezes and serpents outside their field, and `play.js` plays whole matches with simulated players.

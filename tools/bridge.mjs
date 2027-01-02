#!/usr/bin/env node
// Run the JavaScript suites through private C64 Bridge servers that can only reach VICE.
//
//   node tools/bridge.mjs [--jobs 3] [--prg FILE] [--labels FILE] [--both] [--save DIR]
//                         [--disk JSON] [--set NAME=JSON]... SUITE.js [SUITE.js ...]
//
// --both repeats every suite on NTSC. --disk puts a disk into drive 8, as run_js describes it:
// '{}' for an empty one, '"write protected"', '"drive off"' and so on. --set declares a constant in
// front of the suite, as in --set 'SEED=7'. "NAME=1..8" makes one job per value. --compare FILE runs
// the same code on a second PRG and reports the differences.
// Every worker owns one server process, one state folder and one emulator, so jobs cannot disturb
// each other or another session. The Ultimate addresses point at a closed local port.
import { spawn } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createInterface } from "node:readline";
import { tmpdir } from "node:os";
import { basename, dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const options = {
    jobs: 2,
    prg: join(root, "build/ontherun-new-extended.prg"),
    labels: undefined,
    sets: [],
    suites: [],
};
const words = process.argv.slice(2);
while (words.length) {
    const word = words.shift();
    if (word === "--jobs") options.jobs = Number(words.shift());
    else if (word === "--prg") options.prg = resolve(words.shift());
    else if (word === "--labels") options.labels = resolve(words.shift());
    else if (word === "--save") options.save = resolve(words.shift());
    else if (word === "--compare") options.compare = resolve(words.shift());
    else if (word === "--both") options.both = true;
    else if (word === "--disk") options.disk = JSON.parse(words.shift());
    else if (word === "--set") options.sets.push(words.shift());
    else options.suites.push(resolve(word));
}
options.labels ??= options.prg.replace(/\.prg$/, ".lbl");
if (!options.suites.length) throw new Error("name at least one suite");

// Turn the monitor labels into the constants that every suite uses.
const labels = Object.fromEntries(
    [...readFileSync(options.labels, "utf8").matchAll(/^al ([0-9a-f]+) \.(\w+)$/gm)]
        .map(([, address, name]) => [name, parseInt(address, 16)]),
);
const zeroPage = Object.fromEntries(Object.entries(labels).filter(([, address]) => address < 256));
// The assembler's symbol file adds the game's constants, so the suites follow a change of tuning.
const constants = {};
try {
    for (const [, name, value] of readFileSync(options.labels.replace(/\.lbl$/, ".sym"), "utf8")
        .matchAll(/^(\w+)\s*= (\$[0-9a-f]+|%[01]+|\d+)$/gm)) {
        constants[name] = value[0] === "$" ? parseInt(value.slice(1), 16)
            : value[0] === "%" ? parseInt(value.slice(1), 2) : Number(value);
    }
} catch {
    // Older builds have no symbol file.
}
const declarations = `const ZP=${JSON.stringify(zeroPage)};\nconst LABELS=${JSON.stringify(labels)};\n` +
    `const MAIN=${labels.main};\nconst CONST=${JSON.stringify(constants)};\n`;

// Expand ranges into the product of all requested constants.
let variants = [{ name: "", code: "" }];
for (const set of options.sets) {
    const [, name, value] = set.match(/^(\w+)=(.*)$/s);
    const range = value.match(/^(\d+)\.\.(\d+)$/);
    const values = range
        ? Array.from({ length: range[2] - range[1] + 1 }, (_, index) => String(Number(range[1]) + index))
        : [value];
    variants = variants.flatMap((variant) => values.map((item) => ({
        name: variant.name + (range ? ` ${name}=${item}` : ""),
        code: `${variant.code}const ${name}=${item};\n`,
    })));
}
const queue = options.suites.flatMap((suite) => variants.map((variant) => ({
    name: basename(suite) + variant.name,
    code: declarations + variant.code + readFileSync(suite, "utf8"),
})));

class Server {
    constructor(state) {
        const config = join(state, "config.json");
        writeFileSync(config, JSON.stringify({ vice: { exe: process.env.VICE_BINARY ?? "x64sc" } }));
        this.pending = new Map();
        this.nextId = 1;
        this.process = spawn("nice", ["-n", process.env.NICE ?? "10", "npx", "-y", process.env.C64BRIDGE_PACKAGE ?? "c64bridge@latest"], {
            cwd: root,
            detached: true,
            stdio: ["pipe", "pipe", "ignore"],
            env: {
                ...process.env,
                C64BRIDGE_CONFIG: config,
                C64BRIDGE_STATE_DIR: state,
                C64_TASK_STATE_FILE: join(state, "tasks.json"),
                C64BRIDGE_DISABLE_DIAGNOSTICS: "1",
                C64_MODE: "vice",
                C64U_HOST: "127.0.0.1",
                C64U_PORT: "1",
                U2_HOST: "127.0.0.1",
                U2_PORT: "1",
                VICE_VISIBLE: "false",
            },
        });
        createInterface({ input: this.process.stdout }).on("line", (line) => {
            let message;
            try {
                message = JSON.parse(line);
            } catch {
                return;
            }
            const waiting = this.pending.get(message.id);
            if (waiting) {
                this.pending.delete(message.id);
                if (message.error) waiting.reject(new Error(JSON.stringify(message.error)));
                else waiting.resolve(message.result);
            }
        });
        this.process.on("exit", (code) => {
            for (const waiting of this.pending.values()) waiting.reject(new Error(`the server left with ${code}`));
            this.pending.clear();
        });
    }

    request(method, params) {
        const id = this.nextId++;
        return new Promise((accept, reject) => {
            this.pending.set(id, { resolve: accept, reject });
            this.process.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
        });
    }

    async open() {
        await this.request("initialize", {
            protocolVersion: "2025-06-18",
            capabilities: {},
            clientInfo: { name: "bridge-runner", version: "1" },
        });
        this.process.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");
        const chosen = await this.request("tools/call", {
            name: "c64_select_backend", arguments: { op: "select", backend: "vice" },
        });
        if (chosen.isError) throw new Error(JSON.stringify(chosen.content));
    }

    close() {
        try {
            process.kill(-this.process.pid, "SIGTERM");
        } catch {
            // The server has already left.
        }
    }
}

let failures = 0;
async function work(worker) {
    const state = mkdtempSync(join(tmpdir(), "ontherun-bridge-"));
    const server = new Server(state);
    try {
        await server.open();
        for (let job = queue.shift(); job; job = queue.shift()) {
            const started = Date.now();
            const result = await server.request("tools/call", {
                name: "c64_program",
                arguments: {
                    op: "run_js",
                    ...(options.disk ? { disk: options.disk } : {}),
                    path: options.prg,
                    code: job.code,
                    ...(options.compare ? { compare: options.compare } : {}),
                    ...(options.both ? { bothStandards: true } : {}),
                },
            });
            let text = result.content.filter((part) => part.type === "text").map((part) => part.text).join("\n");
            // A run on both standards prints only what differs, so a failure on both is found in the logs alone.
            const logs = (text.match(/^The logs?: (.*)$/m)?.[1] ?? "").split(", ").filter((name) => name.endsWith(".txt"));
            if (options.both && !logs.length && !result.isError) text += "\nFAILED: the logs of both runs are missing";
            for (const name of logs) {
                const lines = readFileSync(name.trim(), "utf8").split("\n").filter((line) => /\bFAIL(ED)?\b/.test(line));
                if (lines.length) text += `\n${basename(name)}:\n${lines.join("\n")}`;
            }
            const failed = Boolean(result.isError) || /\bFAIL(ED)?\b|"ok":\s*false|Stopped in frame/.test(text);
            failures += failed;
            console.log(`=== ${job.name}: ${failed ? "FAILED" : "passed"} in ${((Date.now() - started) / 1000).toFixed(0)} s`);
            console.log(text);
            if (options.save) {
                mkdirSync(options.save, { recursive: true });
                const stem = job.name.replace(/[^\w.-]+/g, "_");
                writeFileSync(join(options.save, stem + ".txt"), text);
                result.content.filter((part) => part.type === "image").forEach((part, index) =>
                    writeFileSync(join(options.save, `${stem}-${index}.png`), Buffer.from(part.data, "base64")));
            }
        }
    } finally {
        server.close();
        rmSync(state, { recursive: true, force: true, maxRetries: 20, retryDelay: 250 });
    }
}
await Promise.all(Array.from({ length: Math.min(options.jobs, queue.length) }, (_, worker) => work(worker)));
process.exit(failures ? 1 : 0);

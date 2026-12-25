import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import { Brain, ConfigSchema, cleanName, giftEffect } from "../src/rules.ts";
import type { Config, SourceEvent } from "../src/rules.ts";

const config: Config = ConfigSchema.parse(JSON.parse(fs.readFileSync(new URL("../config/efek.json", import.meta.url), "utf8")));
const T0 = 1_000_000;
let n = 0;
const base = (user = "Ayu") => ({ id: `e${++n}`, user, userKey: `k-${user}`, ts: 0 });
const gift = (coins: number | null, extra: object = {}): SourceEvent =>
  ({ kind: "gift", ...base(), giftId: 1, giftName: "Mawar", unitCoins: coins, count: 1, streakable: false, streakEnd: true, groupKey: `g${n}`, ...extra }) as SourceEvent;

test("config bawaan sah dan menolak efek tak dikenal", () => {
  assert.ok(config.tiers.length >= 6);
  assert.throws(() => ConfigSchema.parse({ ...config, like: { every: 100, effect: "bom_nuklir" } }));
});

test("rentang koin memilih efek yang tepat di setiap batas", () => {
  const want: [number, string][] = [[1, "jurus_10"], [9, "jurus_10"], [10, "nyawa"], [49, "nyawa"], [50, "senjata_emas"], [99, "senjata_emas"],
    [100, "bom_perisai"], [499, "bom_perisai"], [500, "demam_rimba"], [999, "demam_rimba"], [1000, "musuh_elit"], [999999, "musuh_elit"]];
  for (const [coins, effect] of want) assert.equal(giftEffect(config, 7, coins).effect, effect, `${coins} koin`);
});

test("aturan giftId mengalahkan rentang koin", () => {
  const special: Config = { ...config, gifts: { "5655": { effect: "magnet" } } };
  assert.equal(giftEffect(special, 5655, 1000).effect, "magnet");
  assert.equal(giftEffect(special, 1, 1000).effect, "musuh_elit");
});

test("nilai koin tidak tersedia: efek terkecil dan dicatat", () => {
  const lines: string[] = [];
  const brain = new Brain(config, T0, (l) => lines.push(l));
  const [msg] = brain.handle(gift(null), T0);
  assert.equal(msg.effect, "jurus_10");
  assert.equal(lines.length, 1);
});

test("gift tunggal langsung; koin = nilai x jumlah", () => {
  const brain = new Brain(config, T0);
  const out = brain.handle(gift(10, { count: 5 }), T0);
  assert.equal(out.length, 1);
  assert.equal(out[0].coins, 50);
  assert.equal(out[0].effect, "senjata_emas");
  assert.equal(out[0].count, 5);
});

test("streak x50 diproses sekali saat selesai, jumlahnya 50", () => {
  const brain = new Brain(config, T0);
  const group = "streak-1";
  let total = 0;
  for (let i = 1; i <= 50; i++) total += brain.handle(gift(1, { streakable: true, streakEnd: false, count: i, groupKey: group }), T0).length;
  assert.equal(total, 0);
  const done = brain.handle(gift(1, { streakable: true, streakEnd: true, count: 50, groupKey: group }), T0);
  assert.equal(done.length, 1);
  assert.equal(done[0].count, 50);
  assert.equal(done[0].coins, 50);
  assert.equal(done[0].effect, "senjata_emas");
});

test("streak yang tidak pernah ditutup tetap dibayar sekali setelah diam", () => {
  const brain = new Brain(config, T0);
  brain.handle(gift(1, { streakable: true, streakEnd: false, count: 7, groupKey: "x" }), T0);
  assert.equal(brain.flush(T0 + 5000).length, 0);
  const late = brain.flush(T0 + 10000);
  assert.equal(late.length, 1);
  assert.equal(late[0].count, 7);
  assert.equal(brain.flush(T0 + 20000).length, 0);
});

test("ID ganda diabaikan", () => {
  const brain = new Brain(config, T0);
  const ev = gift(10);
  assert.equal(brain.handle(ev, T0).length, 1);
  assert.equal(brain.handle(ev, T0).length, 0);
});

test("peristiwa lama saat baru tersambung diabaikan", () => {
  const brain = new Brain(config, T0);
  assert.equal(brain.handle(gift(10, { ts: T0 - 60000 }), T0).length, 0);
  assert.equal(brain.handle(gift(10, { ts: T0 - 1000 }), T0).length, 1);
});

test("tiap 100 like (total) memberi magnet", () => {
  const brain = new Brain(config, T0);
  const like = (count: number): SourceEvent => ({ kind: "like", ...base(), count });
  assert.equal(brain.handle(like(60), T0).length, 0);
  const crossed = brain.handle(like(60), T0);
  assert.equal(crossed.length, 1);
  assert.equal(crossed[0].effect, "magnet");
  assert.equal(brain.handle(like(60), T0).length, 0);
  assert.equal(brain.handle(like(60), T0).length, 1);
});

test("follow memberi perisai, sekali per user", () => {
  const brain = new Brain(config, T0);
  const follow = (user: string): SourceEvent => ({ kind: "follow", ...base(user) });
  assert.equal(brain.handle(follow("Ayu"), T0)[0].effect, "perisai");
  assert.equal(brain.handle(follow("Ayu"), T0).length, 0);
  assert.equal(brain.handle(follow("Budi"), T0).length, 1);
});

test("komentar kera: jeda 15 detik per user dan 5 detik global", () => {
  const brain = new Brain(config, T0);
  const say = (user: string, text: string): SourceEvent => ({ kind: "comment", ...base(user), text });
  assert.equal(brain.handle(say("Ayu", "KERA dong!"), T0)[0].effect, "kera_penjarah");
  assert.equal(brain.handle(say("Budi", "kera"), T0 + 1000).length, 0, "global 5 dtk");
  assert.equal(brain.handle(say("Budi", "kera"), T0 + 6000).length, 1);
  assert.equal(brain.handle(say("Ayu", "kera"), T0 + 12000).length, 0, "Ayu masih 15 dtk");
  assert.equal(brain.handle(say("Ayu", "kera"), T0 + 16000).length, 1);
  assert.equal(brain.handle(say("Cici", "kerajaan"), T0 + 99000).length, 0, "bukan kata utuh");
});

test("komentar beku: jeda 60 detik global", () => {
  const brain = new Brain(config, T0);
  const say = (user: string): SourceEvent => ({ kind: "comment", ...base(user), text: "beku" });
  assert.equal(brain.handle(say("A"), T0)[0].effect, "jam_beku");
  assert.equal(brain.handle(say("B"), T0 + 30000).length, 0);
  assert.equal(brain.handle(say("B"), T0 + 61000).length, 1);
});

test("nama penonton: dibersihkan, dipotong 20, kata kasar disamarkan, kosong jadi Penonton", () => {
  assert.equal(cleanName("A\u0000B\u202eC"), "ABC");
  assert.equal(cleanName("x".repeat(50)).length, 20);
  assert.equal(cleanName("Si ANJING besar"), "Si ****** besar");
  assert.equal(cleanName("   "), "Penonton");
  assert.equal(cleanName(null), "Penonton");
  assert.equal(Array.from(cleanName("😀".repeat(30))).length, 20);
});

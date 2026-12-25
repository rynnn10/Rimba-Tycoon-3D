import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import http from "node:http";
import { fileURLToPath } from "node:url";
import { WebSocket } from "ws";
import { createApp } from "../src/app.ts";
import { MockSource } from "../src/sources/mock.ts";

const configSource = fileURLToPath(new URL("../config/efek.json", import.meta.url));

async function boot(extra: Record<string, unknown> = {}) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "rimba-live-"));
  const configPath = path.join(dir, "efek.json");
  fs.copyFileSync(configSource, configPath);
  const clock = { t: 1_700_000_000_000 };
  const app = createApp({ port: 0, host: "127.0.0.1", configPath, source: new MockSource(), code: "123456", dev: true, now: () => clock.t, log: () => {}, ...extra });
  const port = await app.start();
  return { app, port, clock, configPath, dir };
}

type Client = { ws: WebSocket; got: any[]; closed: Promise<number>; wait: (n: number, ms?: number) => Promise<void> };
function connect(port: number): Promise<Client> {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(`ws://127.0.0.1:${port}`);
    const got: any[] = [];
    const closed = new Promise<number>((r) => ws.on("close", (code) => r(code)));
    ws.on("message", (raw) => got.push(JSON.parse(raw.toString())));
    ws.on("error", reject);
    ws.on("open", () => resolve({ ws, got, closed, wait: async (n, ms = 2000) => {
      const end = Date.now() + ms;
      while (got.length < n && Date.now() < end) await new Promise((r) => setTimeout(r, 10));
    } }));
  });
}
async function login(port: number, code = "123456"): Promise<Client> {
  const c = await connect(port);
  c.ws.send(JSON.stringify({ type: "hello", code, user: "tes" }));
  return c;
}
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
function get(port: number, url: string): Promise<number> {
  return new Promise((resolve) => http.get({ port, host: "127.0.0.1", path: url }, (res) => { res.resume(); resolve(res.statusCode ?? 0); }));
}

test("kode benar: hello_ok; ping dibalas pong", async () => {
  const { app, port } = await boot();
  const c = await login(port);
  await c.wait(1);
  assert.deepEqual(c.got[0], { type: "hello_ok", v: 1 });
  c.ws.send('{"type":"ping"}');
  await c.wait(2);
  assert.equal(c.got[1].type, "pong");
  c.ws.close();
  await app.stop();
});

test("kode salah ditolak; percobaan berulang memblokir alamat, lalu bebas lagi", async () => {
  const { app, port, clock } = await boot({ maxTries: 3, blockMs: 60000 });
  for (let i = 0; i < 3; i++) {
    const c = await login(port, "000000");
    await c.wait(1);
    assert.equal(c.got[0].type, "error");
    assert.equal(await c.closed, 4002);
  }
  const blocked = await login(port, "123456");  // kode benar pun ditolak selama diblokir
  await blocked.wait(1);
  assert.equal(blocked.got[0].type, "error");
  assert.equal(await blocked.closed, 4003);
  clock.t += 61000;
  const ok = await login(port, "123456");
  await ok.wait(1);
  assert.equal(ok.got[0].type, "hello_ok");
  ok.ws.close();
  await app.stop();
});

test("tanpa hello, pesan lain tidak membuat game menerima apa pun; pesan rusak dan besar diabaikan", async () => {
  const { app, port } = await boot();
  const c = await connect(port);
  c.ws.send("bukan json");
  c.ws.send('{"type":"ping"}');
  app.simulate({ action: "gift", coins: 50 });
  await sleep(100);
  assert.equal(c.got.length, 0);
  c.ws.send("x".repeat(10000));  // melebihi batas: sambungan ditutup, server tetap hidup
  await c.closed;
  assert.equal(await get(port, "/health"), 200);
  await app.stop();
});

test("gift tiap tingkat sampai ke game dengan format pesan yang benar", async () => {
  const { app, port } = await boot();
  const c = await login(port);
  await c.wait(1);
  for (const coins of [1, 10, 50, 100, 500, 1000]) app.simulate({ action: "gift", coins, user: "Ayu", gift: "Mawar" });
  await c.wait(7);
  const effects = c.got.slice(1).map((m) => m.effect);
  assert.deepEqual(effects, ["jurus_10", "nyawa", "senjata_emas", "bom_perisai", "demam_rimba", "musuh_elit"]);
  const first = c.got[1];
  assert.equal(first.v, 1);
  assert.equal(first.type, "gift");
  assert.equal(first.user, "Ayu");
  assert.equal(first.gift, "Mawar");
  assert.equal(typeof first.id, "string");
  c.ws.close();
  await app.stop();
});

test("streak x50 lewat server: tepat satu pesan berjumlah 50", async () => {
  const { app, port } = await boot();
  const c = await login(port);
  await c.wait(1);
  app.simulate({ action: "streak", count: 50 });
  await sleep(150);
  const gifts = c.got.filter((m) => m.type === "gift");
  assert.equal(gifts.length, 1);
  assert.equal(gifts[0].count, 50);
  c.ws.close();
  await app.stop();
});

test("ID ganda satu pesan; banjir 200 gift semuanya sampai (batas ada di game)", async () => {
  const { app, port } = await boot();
  const c = await login(port);
  await c.wait(1);
  app.simulate({ action: "dup" });
  await sleep(100);
  assert.equal(c.got.filter((m) => m.type === "gift").length, 1);
  app.simulate({ action: "flood" });
  await c.wait(202, 4000);
  assert.equal(c.got.filter((m) => m.type === "gift").length, 201);
  assert.equal(new Set(c.got.filter((m) => m.id).map((m) => m.id)).size, 201, "semua ID unik");
  c.ws.close();
  await app.stop();
});

test("like, follow, komentar lewat server", async () => {
  const { app, port } = await boot();
  const c = await login(port);
  await c.wait(1);
  app.simulate({ action: "like", count: 100 });
  app.simulate({ action: "follow" });
  app.simulate({ action: "comment", text: "kera" });
  app.simulate({ action: "comment", text: "beku" });
  await c.wait(5);
  assert.deepEqual(c.got.slice(1).map((m) => m.effect), ["magnet", "perisai", "kera_penjarah", "jam_beku"]);
  c.ws.close();
  await app.stop();
});

test("putus lalu sambung ulang: pesan yang tertunda dikirim, tidak hilang", async () => {
  const { app, port } = await boot();
  const first = await login(port);
  await first.wait(1);
  app.simulate({ action: "drop" });
  assert.equal(await first.closed, 4000);
  await sleep(50);
  app.simulate({ action: "gift", coins: 100 });  // game sedang putus
  const again = await login(port);
  await again.wait(2);
  assert.equal(again.got[0].type, "hello_ok");
  assert.equal(again.got[1].effect, "bom_perisai");
  again.ws.close();
  await app.stop();
});

test("config/efek.json dimuat ulang tanpa memulai ulang; config rusak tidak mematikan server", async () => {
  const { app, port, clock, configPath } = await boot();
  const c = await login(port);
  await c.wait(1);
  const edited = JSON.parse(fs.readFileSync(configPath, "utf8"));
  edited.tiers[0].effect = "perisai";
  fs.writeFileSync(configPath, JSON.stringify(edited));
  fs.utimesSync(configPath, new Date(), new Date(Date.now() + 5000));
  clock.t += 2000;
  app.simulate({ action: "gift", coins: 1 });
  await c.wait(2);
  assert.equal(c.got[1].effect, "perisai");
  fs.writeFileSync(configPath, "{rusak");
  fs.utimesSync(configPath, new Date(), new Date(Date.now() + 9000));
  clock.t += 2000;
  app.simulate({ action: "gift", coins: 1 });
  await c.wait(3);
  assert.equal(c.got[2].effect, "perisai", "aturan lama tetap dipakai");
  c.ws.close();
  await app.stop();
});

test("simulator hanya hidup di mode development", async () => {
  const dev = await boot();
  assert.equal(await get(dev.port, "/simulator"), 200);
  await dev.app.stop();
  const prod = await boot({ dev: false });
  assert.equal(await get(prod.port, "/simulator"), 404);
  await prod.app.stop();
});

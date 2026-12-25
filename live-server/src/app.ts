// Server perantara: sumber peristiwa -> aturan (rules.ts) -> WebSocket ke game. Dibuat sebagai pabrik supaya bisa diuji di dalam proses.
import http from "node:http";
import https from "node:https";
import fs from "node:fs";
import { randomInt, timingSafeEqual } from "node:crypto";
import { WebSocketServer } from "ws";
import type { WebSocket } from "ws";
import { Brain, ConfigSchema } from "./rules.ts";
import type { Config, OutMessage, SourceEvent } from "./rules.ts";
import type { Source } from "./sources/source.ts";
import { MockSource } from "./sources/mock.ts";
import { SIMULATOR_HTML } from "./simulator.ts";

export type AppOptions = {
  port: number;
  host?: string;
  configPath: string;
  source: Source;
  code?: string;
  dev?: boolean;                       // halaman /simulator hanya hidup bila true (dan hanya dari komputer ini)
  tls?: { cert: string; key: string };
  now?: () => number;
  log?: (line: string) => void;
  maxTries?: number;                   // percobaan kode salah per alamat sebelum diblokir
  blockMs?: number;
};

const PENDING_MAX = 50;
const PENDING_TTL = 30000;

export function loadConfig(path: string): Config {
  return ConfigSchema.parse(JSON.parse(fs.readFileSync(path, "utf8")));
}

export function createApp(o: AppOptions) {
  const now = o.now ?? Date.now;
  const log = o.log ?? ((line: string) => console.log(`[${new Date().toISOString().slice(11, 19)}] ${line}`));
  const code = o.code ?? String(randomInt(0, 1000000)).padStart(6, "0");
  const maxTries = o.maxTries ?? 5;
  const blockMs = o.blockMs ?? 60000;
  let config = loadConfig(o.configPath);
  let mtime = fs.statSync(o.configPath).mtimeMs;
  let checked = 0;
  let brain = new Brain(config, now(), log);
  const clients = new Set<WebSocket>();
  const tries = new Map<string, { n: number; until: number }>();
  const pending: { at: number; text: string }[] = [];
  let timer: ReturnType<typeof setInterval> | null = null;
  const stats = { sent: 0, waiting: 0 };

  const handler: http.RequestListener = (req, res) => {
    const url = (req.url ?? "/").split("?")[0];
    const local = ["127.0.0.1", "::1", "::ffff:127.0.0.1"].includes(req.socket.remoteAddress ?? "");
    if (url === "/health") {
      res.writeHead(200, { "content-type": "application/json" }).end(JSON.stringify({ ok: true, clients: clients.size }));
    } else if (o.dev && local && url === "/simulator") {
      res.writeHead(200, { "content-type": "text/html; charset=utf-8" }).end(SIMULATOR_HTML);
    } else if (o.dev && local && url === "/sim" && req.method === "POST") {
      let body = "";
      req.on("data", (chunk) => { body += chunk; if (body.length > 4096) req.destroy(); });
      req.on("end", () => {
        try {
          const sent = simulate(JSON.parse(body));
          res.writeHead(200, { "content-type": "application/json" }).end(JSON.stringify({ ok: true, sent }));
        } catch (err) {
          res.writeHead(400, { "content-type": "application/json" }).end(JSON.stringify({ ok: false, error: String(err).slice(0, 80) }));
        }
      });
    } else {
      res.writeHead(404).end("rimba-live-server");
    }
  };
  const server = o.tls ? https.createServer(o.tls, handler) : http.createServer(handler);
  const wss = new WebSocketServer({ server, maxPayload: 4096 });

  wss.on("connection", (ws, req) => {
    const ip = req.socket.remoteAddress ?? "?";
    let authed = false;
    const timeout = setTimeout(() => { if (!authed) ws.close(4001, "hello terlambat"); }, 5000);
    ws.on("close", () => { clearTimeout(timeout); clients.delete(ws); });
    ws.on("error", () => {});
    ws.on("message", (raw) => {
      let msg: any;
      try { msg = JSON.parse(raw.toString()); } catch { return; }
      if (!msg || typeof msg !== "object") return;
      if (msg.type === "ping") { if (authed) ws.send('{"type":"pong"}'); return; }
      if (msg.type !== "hello" || authed) return;
      const record = tries.get(ip) ?? { n: 0, until: 0 };
      if (record.until > now()) {
        ws.send(JSON.stringify({ type: "error", reason: "terlalu banyak percobaan, tunggu sebentar" }));
        ws.close(4003);
        return;
      }
      const given = Buffer.from(String(msg.code ?? ""));
      const want = Buffer.from(code);
      if (given.length !== want.length || !timingSafeEqual(given, want)) {
        record.n += 1;
        if (record.n >= maxTries) { record.until = now() + blockMs; record.n = 0; log(`alamat ${ip} diblokir sementara (kode salah berulang)`); }
        tries.set(ip, record);
        ws.send(JSON.stringify({ type: "error", reason: "kode pairing salah" }));
        ws.close(4002);
        return;
      }
      tries.delete(ip);
      authed = true;
      clearTimeout(timeout);
      clients.add(ws);
      ws.send(JSON.stringify({ type: "hello_ok", v: 1 }));
      log(`game tersambung (${clients.size})`);
      for (const p of pending.splice(0)) if (now() - p.at < PENDING_TTL) ws.send(p.text);
    });
  });

  function reloadIfChanged(): void {
    if (now() - checked < 1000) return;
    checked = now();
    try {
      const next = fs.statSync(o.configPath).mtimeMs;
      if (next === mtime) return;
      mtime = next;
      config = loadConfig(o.configPath);
      brain.config = config;
      log("config/efek.json dimuat ulang");
    } catch (err) {
      log(`config/efek.json salah, aturan lama dipakai: ${String(err).slice(0, 100)}`);
    }
  }

  function send(msg: OutMessage): void {
    const text = JSON.stringify(msg);
    stats.sent += 1;
    if (clients.size === 0) {  // game belum tersambung: simpan sebentar, tidak dibuang diam-diam
      pending.push({ at: now(), text });
      if (pending.length > PENDING_MAX) pending.shift();
      stats.waiting = pending.length;
      return;
    }
    for (const ws of clients) if (ws.readyState === ws.OPEN) ws.send(text);
  }

  function onEvent(ev: SourceEvent): void {
    reloadIfChanged();
    for (const msg of brain.handle(ev, now())) send(msg);
  }

  const mock = o.source instanceof MockSource ? o.source : null;
  let serial = 0;
  function simulate(cmd: any): number {
    if (!mock) throw new Error("simulator hanya untuk sumber tiruan");
    const id = () => `sim-${now()}-${++serial}`;
    const user = String(cmd.user ?? "Penonton");
    const base = { user, userKey: `u-${user}`, ts: 0 };
    type GiftEvent = Extract<SourceEvent, { kind: "gift" }>;
    const gift = (coins: number, extra: Partial<GiftEvent> = {}): GiftEvent => ({
      kind: "gift", id: id(), giftId: Number(cmd.giftId ?? 1), giftName: String(cmd.gift ?? `Gift ${coins}`), unitCoins: coins, count: 1,
      streakable: false, streakEnd: true, groupKey: `g-${serial}`, ...base, ...extra });
    switch (cmd.action) {
      case "gift": mock.emit(gift(Math.max(0, Number(cmd.coins)))); return 1;
      case "gift_unknown": mock.emit({ ...gift(1), unitCoins: null }); return 1;
      case "streak": {
        const n = Math.max(1, Math.min(Number(cmd.count ?? 50), 9999));
        const group = `streak-${id()}`;
        for (let i = 1; i <= n; i++) mock.emit(gift(1, { streakable: true, streakEnd: false, count: i, groupKey: group }));
        mock.emit(gift(1, { streakable: true, streakEnd: true, count: n, groupKey: group }));
        return n + 1;
      }
      case "dup": { const ev = gift(1); mock.emit(ev); mock.emit(ev); return 2; }
      case "flood": {
        const coins = [1, 10, 50, 100, 500, 1000];
        for (let i = 0; i < 200; i++) mock.emit(gift(coins[i % coins.length]));
        return 200;
      }
      case "like": mock.emit({ kind: "like", id: id(), count: Math.max(1, Number(cmd.count ?? 100)), ...base }); return 1;
      case "follow": mock.emit({ kind: "follow", id: id(), ...base }); return 1;
      case "comment": mock.emit({ kind: "comment", id: id(), text: String(cmd.text ?? ""), ...base }); return 1;
      case "drop": for (const ws of clients) ws.close(4000, "simulasi putus"); return clients.size;
      default: throw new Error("aksi tidak dikenal");
    }
  }

  return {
    code,
    mock,
    get brain() { return brain; },
    get clientCount() { return clients.size; },
    stats,
    simulate,
    inject: onEvent,
    async start(): Promise<number> {
      brain = new Brain(config, now(), log);
      await new Promise<void>((resolve) => server.listen(o.port, o.host ?? "0.0.0.0", resolve));
      timer = setInterval(() => { reloadIfChanged(); for (const msg of brain.flush(now())) send(msg); }, 1000);
      await o.source.start(onEvent, (state) => log(`sumber: ${state}`));
      return (server.address() as { port: number }).port;
    },
    async stop(): Promise<void> {
      if (timer) clearInterval(timer);
      await o.source.stop();
      for (const ws of wss.clients) ws.terminate();
      await new Promise<void>((resolve) => wss.close(() => resolve()));
      await new Promise<void>((resolve) => server.close(() => resolve()));
    },
  };
}

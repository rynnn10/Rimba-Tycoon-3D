// Jalankan: npm start (TikTok sungguhan) atau npm run dev (sumber tiruan + /simulator).
import fs from "node:fs";
import { fileURLToPath } from "node:url";
import { createApp } from "./app.ts";
import { MockSource } from "./sources/mock.ts";
import { TikTokSource } from "./sources/tiktok.ts";

function readEnv(file: string): void {  // .env sederhana: KUNCI=nilai. Berkas ini tidak masuk git.
  if (!fs.existsSync(file)) return;
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z_]+)\s*=\s*(.*?)\s*$/);
    if (m && process.env[m[1]] === undefined) process.env[m[1]] = m[2].replace(/^["']|["']$/g, "");
  }
}

readEnv(fileURLToPath(new URL("../.env", import.meta.url)));
const mock = process.argv.includes("--mock") || process.env.SOURCE === "mock";
const production = process.env.NODE_ENV === "production";
const tls = process.env.CERT && process.env.KEY ? { cert: fs.readFileSync(process.env.CERT, "utf8"), key: fs.readFileSync(process.env.KEY, "utf8") } : undefined;
if (process.env.PUBLIC === "1" && !tls) {
  console.error("PUBLIC=1 (server internet) wajib memakai wss://: isi CERT dan KEY di .env, atau pasang di belakang proxy TLS dan jangan pakai PUBLIC=1.");
  process.exit(1);
}
if (!mock && !process.env.TIKTOK_USERNAME) {
  console.error("Isi TIKTOK_USERNAME di .env (tanpa @), atau jalankan npm run dev untuk sumber tiruan.");
  process.exit(1);
}
const port = Number(process.env.PORT ?? 8080);
const app = createApp({
  port,
  configPath: fileURLToPath(new URL("../config/efek.json", import.meta.url)),
  source: mock ? new MockSource() : new TikTokSource(process.env.TIKTOK_USERNAME!, process.env.EULER_API_KEY),
  dev: mock && !production,
  tls,
});
await app.start();
const scheme = tls ? "wss" : "ws";
console.log(`\nServer LIVE hidup di port ${port} (${scheme}://IP-LAPTOP:${port})`);
console.log(`KODE PAIRING: ${app.code}   <- ketik ini di game (Pengaturan LIVE)`);
if (mock && !production) console.log(`Simulator: http://localhost:${port}/simulator (hanya dari komputer ini)`);
process.on("SIGINT", async () => { await app.stop(); process.exit(0); });

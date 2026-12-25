// Aturan murni: peristiwa TikTok (SourceEvent) -> pesan untuk game (OutMessage). Tanpa jaringan, waktu disuntikkan (now).
import { z } from "zod";

export const EFFECTS = [
  "jurus_10", "nyawa", "senjata_emas", "bom_perisai", "demam_rimba",
  "musuh_elit", "magnet", "perisai", "kera_penjarah", "jam_beku",
] as const;
export type Effect = (typeof EFFECTS)[number];
const effect = z.enum(EFFECTS);
const params = z.object({ dur: z.number().min(1).max(15) }).partial().optional();

export const ConfigSchema = z.object({
  tiers: z.array(z.object({ min: z.number().int().min(0), max: z.number().int().nullable(), effect, params })).min(1),
  gifts: z.record(z.string(), z.object({ effect, params })).default({}),
  like: z.object({ every: z.number().int().min(1), effect }),
  follow: z.object({ effect, oncePerUser: z.boolean().default(true) }),
  comments: z.array(z.object({ word: z.string().min(1), effect, perUserMs: z.number().min(0), globalMs: z.number().min(0) })),
  streakIdleMs: z.number().int().min(1000).default(10000),
});
export type Config = z.infer<typeof ConfigSchema>;

export type SourceEvent =
  | { kind: "gift"; id: string; user: string; userKey: string; giftId: number; giftName: string; unitCoins: number | null;
      count: number; streakable: boolean; streakEnd: boolean; groupKey: string; ts: number }
  | { kind: "like"; id: string; user: string; userKey: string; count: number; ts: number }
  | { kind: "follow"; id: string; user: string; userKey: string; ts: number }
  | { kind: "comment"; id: string; user: string; userKey: string; text: string; ts: number };

export type OutMessage = {
  v: 1; id: string; type: "gift" | "like" | "follow" | "comment"; user: string; gift: string;
  count: number; coins: number; effect: Effect; params: { dur?: number };
};

const BAD = ["anjing", "babi", "bangsat", "bajingan", "kontol", "memek", "ngentot", "tolol", "goblok", "asu", "fuck", "shit", "bitch", "nigg", "cunt"];

// Nama penonton: tanpa karakter kontrol, kata kasar disamarkan, paling banyak 20 huruf.
export function cleanName(raw: unknown): string {
  let name = String(raw ?? "").replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, "").replace(/\s+/g, " ").trim();
  for (const word of BAD) name = name.replace(new RegExp(word, "gi"), (m) => "*".repeat(m.length));
  name = Array.from(name).slice(0, 20).join("");
  return name === "" ? "Penonton" : name;
}

export function giftEffect(config: Config, giftId: number, coins: number | null): { effect: Effect; params: { dur?: number }; known: boolean } {
  const special = config.gifts[String(giftId)];
  if (special) return { effect: special.effect, params: special.params ?? {}, known: true };
  const tiers = [...config.tiers].sort((a, b) => a.min - b.min);
  if (coins === null || coins <= 0) return { effect: tiers[0].effect, params: tiers[0].params ?? {}, known: false };
  const tier = tiers.findLast((t) => coins >= t.min && (t.max === null || coins <= t.max)) ?? tiers[0];
  return { effect: tier.effect, params: tier.params ?? {}, known: true };
}

type Streak = { event: Extract<SourceEvent, { kind: "gift" }>; last: number };

export class Brain {
  config: Config;
  log: (line: string) => void;
  connectedAt: number;
  private seen = new Set<string>();
  private likeTotal = 0;
  private followed = new Set<string>();
  private commentUser = new Map<string, number>();
  private commentGlobal = new Map<string, number>();
  private streaks = new Map<string, Streak>();
  counter = 0;

  constructor(config: Config, now: number, log: (line: string) => void = () => {}) {
    this.config = config;
    this.connectedAt = now;
    this.log = log;
  }

  // Satu peristiwa masuk; hasilnya nol atau lebih pesan untuk game.
  handle(ev: SourceEvent, now: number): OutMessage[] {
    if (this.seen.has(ev.id)) return [];
    if (ev.ts > 0 && ev.ts < this.connectedAt - 5000) return [];  // peristiwa lama dari riwayat saat baru tersambung
    this.seen.add(ev.id);
    if (this.seen.size > 5000) this.seen.delete(this.seen.values().next().value as string);
    switch (ev.kind) {
      case "gift": return this.gift(ev, now);
      case "like": return this.like(ev);
      case "follow": return this.follow(ev);
      case "comment": return this.comment(ev, now);
    }
  }

  // Gift beruntun yang tidak pernah ditutup (jaringan putus) tetap dibayar sekali setelah diam terlalu lama.
  flush(now: number): OutMessage[] {
    const out: OutMessage[] = [];
    for (const [key, s] of this.streaks) {
      if (now - s.last >= this.config.streakIdleMs) {
        this.streaks.delete(key);
        out.push(this.giftMessage(s.event));
      }
    }
    return out;
  }

  private gift(ev: Extract<SourceEvent, { kind: "gift" }>, now: number): OutMessage[] {
    if (ev.streakable && !ev.streakEnd) {
      this.streaks.set(ev.groupKey, { event: ev, last: now });  // simpan yang terbaru; jumlahnya sudah kumulatif
      return [];
    }
    this.streaks.delete(ev.groupKey);
    return [this.giftMessage(ev)];
  }

  private giftMessage(ev: Extract<SourceEvent, { kind: "gift" }>): OutMessage {
    const count = Math.max(1, Math.min(ev.count, 9999));
    const coins = ev.unitCoins === null ? null : Math.max(0, ev.unitCoins) * count;
    const pick = giftEffect(this.config, ev.giftId, coins);
    if (!pick.known) this.log(`nilai koin gift ${ev.giftId} tidak tersedia: pakai efek terkecil (${pick.effect})`);
    return { v: 1, id: ev.id, type: "gift", user: cleanName(ev.user), gift: String(ev.giftName).slice(0, 30), count, coins: coins ?? 0, effect: pick.effect, params: pick.params };
  }

  private like(ev: Extract<SourceEvent, { kind: "like" }>): OutMessage[] {
    const before = Math.floor(this.likeTotal / this.config.like.every);
    this.likeTotal += Math.max(0, Math.min(ev.count, 100000));
    const crossed = Math.floor(this.likeTotal / this.config.like.every) - before;
    if (crossed <= 0) return [];
    this.counter += 1;
    return [{ v: 1, id: `${ev.id}#${this.counter}`, type: "like", user: cleanName(ev.user), gift: "", count: this.likeTotal, coins: 0, effect: this.config.like.effect, params: {} }];
  }

  private follow(ev: Extract<SourceEvent, { kind: "follow" }>): OutMessage[] {
    if (this.config.follow.oncePerUser) {
      if (this.followed.has(ev.userKey)) return [];
      this.followed.add(ev.userKey);
    }
    return [{ v: 1, id: ev.id, type: "follow", user: cleanName(ev.user), gift: "", count: 1, coins: 0, effect: this.config.follow.effect, params: {} }];
  }

  private comment(ev: Extract<SourceEvent, { kind: "comment" }>, now: number): OutMessage[] {
    const words = new Set(ev.text.toLowerCase().split(/[^\p{L}\p{N}]+/u));
    for (const rule of this.config.comments) {
      if (!words.has(rule.word.toLowerCase())) continue;
      const mineKey = `${rule.word}|${ev.userKey}`;
      if (rule.perUserMs > 0 && now - (this.commentUser.get(mineKey) ?? -Infinity) < rule.perUserMs) continue;
      if (rule.globalMs > 0 && now - (this.commentGlobal.get(rule.word) ?? -Infinity) < rule.globalMs) continue;
      this.commentUser.set(mineKey, now);
      this.commentGlobal.set(rule.word, now);
      return [{ v: 1, id: ev.id, type: "comment", user: cleanName(ev.user), gift: "", count: 1, coins: 0, effect: rule.effect, params: {} }];
    }
    return [];
  }
}

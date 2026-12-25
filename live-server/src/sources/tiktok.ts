// Satu-satunya tempat yang tahu soal tiktok-live-connector (library tidak resmi: nama event dan field bisa berubah antar versi).
// Nama dibaca dari tiktok-live-connector 2.6.0: README dan tipe di tiktok-live-proto/dist/node/v3.d.ts.
// Contoh di README memakai data.user.uniqueId dan data.comment, tetapi tipe v3 punya user.nickname, user.displayId, content:
// kedua bentuk dibaca di sini supaya satu versi yang meleset tidak mematikan server.
import { TikTokLiveConnection, WebcastEvent, ControlEvent } from "tiktok-live-connector";
import type { SourceEvent } from "../rules.ts";
import type { Source } from "./source.ts";

type Loose = Record<string, any>;

// Bagian TikTokLiveConnection yang dipakai di sini. Tipe asli library membawa tipe emitter yang tidak selalu terbaca; adaptor ini hanya perlu tiga hal.
type Connection = {
  on(event: string, handler: (data: any) => void): unknown;
  connect(): Promise<unknown>;
  disconnect(): Promise<unknown>;
};

let anonymous = 0;
function who(u: Loose | undefined): { name: string; key: string } {
  const name = String(u?.nickname ?? u?.displayId ?? u?.uniqueId ?? "");
  const key = String(u?.id ?? u?.userId ?? u?.uniqueId ?? name);
  return { name, key };
}

function stamp(d: Loose): { id: string; ts: number } {
  const msgId = d?.common?.msgId ?? d?.msgId;
  anonymous += 1;
  const created = Number(d?.common?.createTime ?? d?.createTime ?? 0);
  // createTime dikirim dalam milidetik; bila kelihatan detik, dikalikan 1000
  const ts = created > 0 && created < 1e11 ? created * 1000 : created;
  return { id: msgId ? String(msgId) : `anon-${Date.now()}-${anonymous}`, ts };
}

export class TikTokSource implements Source {
  private connection: Connection | null = null;
  private stopped = false;
  private retry = 5000;
  private username: string;
  private apiKey: string | undefined;

  constructor(username: string, apiKey?: string) {
    this.username = username.replace(/^@/, "");
    this.apiKey = apiKey || undefined;
  }

  async start(onEvent: (ev: SourceEvent) => void, onState: (state: string) => void): Promise<void> {
    this.stopped = false;
    let waiting = false;  // putus dan gagal-connect bisa datang bersamaan: satu jadwal ulang saja
    const again = (): void => {
      if (this.stopped || waiting) return;
      waiting = true;
      setTimeout(() => { waiting = false; void attempt(); }, this.retry);
    };
    const attempt = async (): Promise<void> => {
      if (this.stopped) return;
      const connection = new TikTokLiveConnection(this.username, {
        processInitialData: false,  // riwayat obrolan lama tidak ikut masuk
        ...(this.apiKey ? { apiKey: this.apiKey } : {}),
      });
      const live = connection as unknown as Connection;
      this.connection = live;
      live.on(ControlEvent.DISCONNECTED, () => {
        onState("putus");
        again();
      });
      live.on(ControlEvent.ERROR, (err: unknown) => onState(`galat: ${String((err as Loose)?.message ?? err).slice(0, 80)}`));
      live.on(WebcastEvent.GIFT, (d: Loose) => {
        const s = stamp(d);
        const u = who(d.user);
        const gift: Loose = d.gift ?? {};
        const diamonds = Number(gift.diamondCount ?? d.diamondCount);
        onEvent({
          kind: "gift", id: s.id, ts: s.ts, user: u.name, userKey: u.key,
          giftId: Number(d.giftId ?? gift.id ?? 0), giftName: String(gift.name ?? d.giftName ?? "Gift"),
          unitCoins: Number.isFinite(diamonds) && diamonds > 0 ? diamonds : null,
          count: Math.max(1, Number(d.repeatCount ?? d.comboCount ?? 1)),
          streakable: Number(gift.type ?? d.giftType) === 1,  // type 1 = gift beruntun
          streakEnd: Boolean(Number(d.repeatEnd ?? 0)),
          groupKey: `${d.groupId ?? ""}|${u.key}|${d.giftId ?? gift.id ?? 0}`,
        });
      });
      live.on(WebcastEvent.LIKE, (d: Loose) => {
        const s = stamp(d);
        const u = who(d.user);
        onEvent({ kind: "like", id: s.id, ts: s.ts, user: u.name, userKey: u.key, count: Math.max(0, Number(d.count ?? d.likeCount ?? 1)) });
      });
      live.on(WebcastEvent.FOLLOW, (d: Loose) => {
        const s = stamp(d);
        const u = who(d.user);
        onEvent({ kind: "follow", id: s.id, ts: s.ts, user: u.name, userKey: u.key });
      });
      live.on(WebcastEvent.CHAT, (d: Loose) => {
        const s = stamp(d);
        const u = who(d.user);
        onEvent({ kind: "comment", id: s.id, ts: s.ts, user: u.name, userKey: u.key, text: String(d.content ?? d.comment ?? "").slice(0, 300) });
      });
      onState("menghubungkan");
      try {
        await live.connect();
        this.retry = 5000;
        onState("terhubung");
      } catch (err) {
        onState(`gagal: ${String((err as Loose)?.message ?? err).slice(0, 80)}`);
        this.retry = Math.min(this.retry * 2, 60000);
        again();
      }
    };
    await attempt();
  }

  async stop(): Promise<void> {
    this.stopped = true;
    await this.connection?.disconnect().catch(() => {});
    this.connection = null;
  }
}

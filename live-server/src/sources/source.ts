// Sumber peristiwa: TikTok sungguhan (tiktok.ts) atau tiruan untuk uji (mock.ts). Server tidak tahu bedanya.
import type { SourceEvent } from "../rules.ts";

export interface Source {
  start(onEvent: (ev: SourceEvent) => void, onState: (state: string) => void): Promise<void>;
  stop(): Promise<void>;
}

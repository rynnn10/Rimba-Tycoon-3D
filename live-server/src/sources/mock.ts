// Sumber tiruan: tidak membuka koneksi apa pun. Peristiwa datang dari simulator atau uji lewat emit().
import type { SourceEvent } from "../rules.ts";
import type { Source } from "./source.ts";

export class MockSource implements Source {
  private onEvent: ((ev: SourceEvent) => void) | null = null;
  private counter = 0;

  async start(onEvent: (ev: SourceEvent) => void, onState: (state: string) => void): Promise<void> {
    this.onEvent = onEvent;
    onState("tiruan");
  }

  async stop(): Promise<void> {
    this.onEvent = null;
  }

  emit(ev: SourceEvent): void {
    this.onEvent?.(ev);
  }

  nextId(): string {
    this.counter += 1;
    return `sim-${Date.now()}-${this.counter}`;
  }
}

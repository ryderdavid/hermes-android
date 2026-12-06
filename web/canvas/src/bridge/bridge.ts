/**
 * The typed bridge: wraps and checks the envelope of every message
 * (CONTRACT.md section 4). Inbound messages with a wrong `v`, a wrong
 * `channel`, an unknown `type`, a bad shape or over the size limit are
 * dropped; the reason goes to `onDrop` for diagnostics only.
 */
import { LIMITS, byteLength } from '../model/limits';
import { BRIDGE_VERSION, type InboundMessage, type OutboundMessage } from './messages';
import type { Transport } from './transport';
import { INBOUND_TYPES, validateInbound } from './validate';

export type DropReason =
  | 'oversize'
  | 'not_json'
  | 'not_object'
  | 'wrong_version'
  | 'wrong_channel'
  | 'unknown_type'
  | 'bad_shape';

export interface BridgeOptions {
  transport: Transport;
  channel: string;
  onMessage: (message: InboundMessage) => void;
  onDrop?: (reason: DropReason, detail: string) => void;
}

export type Decoded =
  | { ok: true; message: InboundMessage }
  | { ok: false; reason: DropReason; detail: string };

/** Checks one raw inbound string against the envelope and shape rules. */
export function decodeInbound(text: string, channel: string): Decoded {
  if (byteLength(text) > LIMITS.message_bytes) {
    return { ok: false, reason: 'oversize', detail: 'message is over the size limit' };
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(text);
  } catch {
    return { ok: false, reason: 'not_json', detail: 'message is not JSON' };
  }
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
    return { ok: false, reason: 'not_object', detail: 'message is not an object' };
  }
  const msg = parsed as Record<string, unknown>;
  if (msg.v !== BRIDGE_VERSION) return { ok: false, reason: 'wrong_version', detail: 'wrong v' };
  if (msg.channel !== channel) return { ok: false, reason: 'wrong_channel', detail: 'wrong channel' };
  if (typeof msg.type !== 'string' || !(INBOUND_TYPES as readonly string[]).includes(msg.type)) {
    return { ok: false, reason: 'unknown_type', detail: 'unknown type' };
  }
  const checked = validateInbound(msg);
  if (!checked.ok) return { ok: false, reason: 'bad_shape', detail: `${msg.type}: ${checked.problem}` };
  return { ok: true, message: checked.value };
}

export class Bridge {
  private readySent = false;

  constructor(private readonly options: BridgeOptions) {
    options.transport.listen((text) => this.receive(text));
  }

  private receive(text: string): void {
    const decoded = decodeInbound(text, this.options.channel);
    if (decoded.ok) this.options.onMessage(decoded.message);
    else this.options.onDrop?.(decoded.reason, decoded.detail);
  }

  /** Sends a message. Returns false when it would be over the size limit. */
  send(message: OutboundMessage): boolean {
    const text = JSON.stringify({ v: BRIDGE_VERSION, channel: this.options.channel, ...message });
    if (byteLength(text) > LIMITS.message_bytes) return false;
    this.options.transport.send(text);
    return true;
  }

  /** `ready` is sent once, however often this is called. */
  sendReady(engine: string, engineVersion: string): void {
    if (this.readySent) return;
    this.readySent = true;
    this.send({ type: 'ready', engine, engine_version: engineVersion });
  }

  close(): void {
    this.options.transport.close();
  }
}

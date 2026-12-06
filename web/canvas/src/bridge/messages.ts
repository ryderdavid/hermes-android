import type {
  ActionName,
  AnyOp,
  CanvasDocument,
  DocOp,
  Facts,
  Insets,
  Mode,
  Theme,
  Viewport,
} from '../model/types';

export const BRIDGE_VERSION = 1;

/** Something of this chat a live card can show, offered by the app. */
export interface RefOption {
  kind: string;
  id: string;
  title: string;
}

/** App to page. */
export type InboundMessage =
  | {
      type: 'init';
      document: CanvasDocument;
      facts: Facts;
      revision: number;
      mode: Mode;
      theme: Theme;
      images: Record<string, string>;
    }
  | { type: 'apply'; ops: AnyOp[]; revision: number }
  | { type: 'ack'; local_seq: number; revision: number }
  | { type: 'reject'; local_seq: number; reason: string; document: CanvasDocument; revision: number }
  | { type: 'facts'; facts: Facts }
  | { type: 'hint'; select?: string[]; viewport?: Viewport }
  | { type: 'set_mode'; mode: Mode }
  | { type: 'theme'; theme: Theme }
  | { type: 'image'; image_id: string; data_url: string }
  | { type: 'export_request'; id: string }
  | { type: 'ref_options'; id: string; options: RefOption[] }
  | ({ type: 'insets' } & Insets)
  | { type: 'back' };

export type InboundType = InboundMessage['type'];

/** Page to app. */
export type OutboundMessage =
  | { type: 'ready'; engine: string; engine_version: string }
  | { type: 'ops'; ops: DocOp[]; local_seq: number; base_revision: number }
  | { type: 'selection'; ids: string[]; labels: string[] }
  | { type: 'action'; name: ActionName; element_id: string }
  | { type: 'viewport'; x: number; y: number; zoom: number }
  | { type: 'export_result'; id: string; png_data_url: string }
  | { type: 'ref_options_request'; id: string }
  | { type: 'ui_state'; dialog: boolean }
  | { type: 'error'; message: string };

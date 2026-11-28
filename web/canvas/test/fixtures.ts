import factsUpdateJson from '../fixtures/facts-update.json';
import opsSequenceJson from '../fixtures/ops-sequence.json';
import sampleDocumentJson from '../fixtures/sample-document.json';
import sampleFactsJson from '../fixtures/sample-facts.json';
import sampleImagesJson from '../fixtures/sample-images.json';
import sampleThemeJson from '../fixtures/sample-theme.json';
import type { AnyOp, CanvasDocument, DocOp, Facts, Theme } from '../src/model/types';

const clone = <T>(value: T): T => JSON.parse(JSON.stringify(value)) as T;

export const sampleDocument = (): CanvasDocument => clone(sampleDocumentJson) as unknown as CanvasDocument;
export const sampleFacts = (): Facts => clone(sampleFactsJson) as Facts;
export const factsUpdate = (): Facts => clone(factsUpdateJson) as Facts;
export const sampleImages = (): Record<string, string> => clone(sampleImagesJson);
export const lightTheme = (): Theme => clone(sampleThemeJson.light) as Theme;
export const darkTheme = (): Theme => clone(sampleThemeJson.dark) as Theme;

export interface OpsSequence {
  base_revision: number;
  batches: { ops: DocOp[]; expect: Record<string, unknown> }[];
  refused: { ops: DocOp[]; reason: string }[];
  hints: AnyOp[];
}
export const opsSequence = (): OpsSequence => clone(opsSequenceJson) as unknown as OpsSequence;

export const CHANNEL = 'test-channel-1';

export function envelope(body: Record<string, unknown>, channel = CHANNEL): string {
  return JSON.stringify({ v: 1, channel, ...body });
}

export function initBody(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    type: 'init',
    document: sampleDocument(),
    facts: sampleFacts(),
    revision: 4,
    mode: 'edit',
    theme: lightTheme(),
    images: { img_shot_1: sampleImages().img_shot_1 },
    ...overrides,
  };
}

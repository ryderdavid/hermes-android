import { ListEngine } from './list/ListEngine';
import { ReactFlowEngine } from './reactflow/ReactFlowEngine';
import type { CanvasEngine } from './types';

/** `?engine=list` picks the list engine; anything else is React Flow. */
export function createEngine(search: string): CanvasEngine {
  const wanted = new URLSearchParams(search).get('engine');
  return wanted === 'list' ? new ListEngine() : new ReactFlowEngine();
}

/**
 * The page around the engine: mode badge, toolbar, selection bar, small
 * dialogs, notices and the text summary for assistive technology. All of
 * it is engine-neutral and talks to the store and the controller only.
 */
import { useEffect, useRef, useState, useSyncExternalStore } from 'react';
import type { Controller } from '../app/controller';
import { LIMITS } from '../model/limits';
import { labelOf } from '../model/geometry';
import { own } from '../model/safe';
import { type CanvasElement, SHAPES, TONES } from '../model/types';
import type { CanvasState } from '../sync/store';

function useCanvasState(controller: Controller): CanvasState {
  return useSyncExternalStore(
    (onChange) => controller.store.subscribe(() => onChange()),
    controller.store.getState,
  );
}

export function summaryText(state: CanvasState, labelFor: (id: string) => string): string {
  if (!state.initialized) return 'Canvas is loading.';
  const edges = state.document.elements.filter((el) => el.kind === 'edge').length;
  const elements = state.document.elements.length - edges;
  const parts = [
    `Canvas, ${state.mode === 'edit' ? 'editing' : 'read only'}.`,
    `${elements} ${elements === 1 ? 'element' : 'elements'}, ${edges} ${edges === 1 ? 'connection' : 'connections'}.`,
  ];
  if (state.selection.length > 0) {
    parts.push(`Selected: ${state.selection.map((id) => labelFor(id) || id).join(', ')}.`);
  } else {
    parts.push('Nothing selected.');
  }
  return parts.join(' ');
}

type Dialog =
  | { kind: 'edit'; id: string }
  | { kind: 'card' }
  | { kind: 'images' }
  | null;

const REF_KINDS = ['thread', 'bead', 'session', 'artifact'] as const;

function EditDialog({ element, controller, close }: { element: CanvasElement; controller: Controller; close: () => void }) {
  const [label, setLabel] = useState(labelOf(element));
  const [tone, setTone] = useState(typeof element.tone === 'string' ? element.tone : 'neutral');
  const [shape, setShape] = useState(typeof element.shape === 'string' ? element.shape : 'box');
  const [alt, setAlt] = useState(typeof element.alt === 'string' ? element.alt : '');
  const [directed, setDirected] = useState(element.directed !== false);
  const hasTone = element.kind === 'node' || element.kind === 'note';
  const save = () => {
    const patch: Record<string, unknown> = {};
    if (label !== labelOf(element)) patch.label = label;
    if (hasTone && tone !== (element.tone ?? 'neutral')) patch.tone = tone;
    if (element.kind === 'node' && shape !== (element.shape ?? 'box')) patch.shape = shape;
    if (element.kind === 'image' && alt !== (element.alt ?? '')) patch.alt = alt;
    if (element.kind === 'edge' && directed !== (element.directed !== false)) patch.directed = directed;
    if (Object.keys(patch).length === 0 || controller.update(element.id, patch)) close();
  };
  return (
    <div className="hc-dialog" role="dialog" aria-label="Edit element" aria-modal="false">
      <label className="hc-field">
        <span>Label</span>
        <textarea
          className="hc-input"
          value={label}
          maxLength={LIMITS.label_chars}
          rows={2}
          autoFocus
          onChange={(e) => setLabel(e.target.value)}
        />
      </label>
      {hasTone ? (
        <label className="hc-field">
          <span>Tone</span>
          <select className="hc-input" value={tone} onChange={(e) => setTone(e.target.value)}>
            {TONES.map((t) => (
              <option key={t} value={t}>
                {t}
              </option>
            ))}
          </select>
        </label>
      ) : null}
      {element.kind === 'node' ? (
        <label className="hc-field">
          <span>Shape</span>
          <select className="hc-input" value={shape} onChange={(e) => setShape(e.target.value)}>
            {SHAPES.map((s) => (
              <option key={s} value={s}>
                {s}
              </option>
            ))}
          </select>
        </label>
      ) : null}
      {element.kind === 'image' ? (
        <label className="hc-field">
          <span>Description</span>
          <input className="hc-input" value={alt} maxLength={LIMITS.label_chars} onChange={(e) => setAlt(e.target.value)} />
        </label>
      ) : null}
      {element.kind === 'edge' ? (
        <label className="hc-field hc-field-row">
          <input type="checkbox" checked={directed} onChange={(e) => setDirected(e.target.checked)} />
          <span>Show an arrow</span>
        </label>
      ) : null}
      <div className="hc-dialog-actions">
        <button type="button" className="hc-btn" onClick={close}>
          Cancel
        </button>
        <button type="button" className="hc-btn hc-btn-primary" onClick={save}>
          Save
        </button>
      </div>
    </div>
  );
}

const KIND_NAME: ReadonlyMap<string, string> = new Map([
  ['thread', 'Thread'],
  ['bead', 'Bead'],
  ['session', 'Chat'],
  ['artifact', 'File'],
]);

/**
 * Adds a live card. The app is asked what of this chat a card can show (its
 * threads, the chat itself) and the owner picks one. "Other" keeps the way
 * for an id the app did not offer.
 */
function CardDialog({ controller, state, close }: { controller: Controller; state: CanvasState; close: () => void }) {
  const [manual, setManual] = useState(false);
  const [refKind, setRefKind] = useState<string>('thread');
  const [refId, setRefId] = useState('');
  const [label, setLabel] = useState('');
  useEffect(() => {
    controller.store.requestRefOptions();
  }, [controller]);
  const options = state.refOptions;
  const add = () => {
    if (refId.trim() === '') return;
    if (controller.addCard(refKind, refId.trim(), label)) close();
  };
  return (
    <div className="hc-dialog" role="dialog" aria-label="Add a live card" aria-modal="false">
      {manual ? (
        <>
          <label className="hc-field">
            <span>Shows a</span>
            <select className="hc-input" value={refKind} onChange={(e) => setRefKind(e.target.value)}>
              {REF_KINDS.map((k) => (
                <option key={k} value={k}>
                  {k}
                </option>
              ))}
            </select>
          </label>
          <label className="hc-field">
            <span>Its id</span>
            <input className="hc-input" value={refId} maxLength={200} autoFocus onChange={(e) => setRefId(e.target.value)} />
          </label>
          <label className="hc-field">
            <span>Label (optional)</span>
            <input className="hc-input" value={label} maxLength={LIMITS.label_chars} onChange={(e) => setLabel(e.target.value)} />
          </label>
        </>
      ) : options === null ? (
        <p className="hc-dialog-text" role="status">
          Looking for what this chat has…
        </p>
      ) : options.length === 0 ? (
        <p className="hc-dialog-text">This chat has no threads to show yet.</p>
      ) : (
        <ul className="hc-option-list" aria-label="From this chat">
          {options.map((option) => {
            const kind = KIND_NAME.get(option.kind) ?? option.kind;
            const title = option.title || option.id;
            return (
              <li key={`${option.kind}:${option.id}`}>
                <button
                  type="button"
                  className="hc-btn hc-option"
                  aria-label={`Add a card for ${kind}: ${title}`}
                  onClick={() => {
                    if (controller.addCard(option.kind, option.id, option.title.slice(0, LIMITS.label_chars))) close();
                  }}
                >
                  <span className="hc-chip">{kind}</span>
                  <span className="hc-option-title">{title}</span>
                </button>
              </li>
            );
          })}
        </ul>
      )}
      <div className="hc-dialog-actions">
        {manual ? null : (
          <button type="button" className="hc-btn" aria-label="Other: type an id" onClick={() => setManual(true)}>
            Other…
          </button>
        )}
        <button type="button" className="hc-btn" onClick={close}>
          Cancel
        </button>
        {manual ? (
          <button type="button" className="hc-btn hc-btn-primary" disabled={refId.trim() === ''} onClick={add}>
            Add card
          </button>
        ) : null}
      </div>
    </div>
  );
}

function ImagesDialog({ controller, state, close }: { controller: Controller; state: CanvasState; close: () => void }) {
  const unplaced = controller.unplacedImages();
  return (
    <div className="hc-dialog" role="dialog" aria-label="Place an image" aria-modal="false">
      {unplaced.length === 0 ? (
        <p className="hc-dialog-text">No images are waiting. Add one from the app and it will appear here.</p>
      ) : (
        <ul className="hc-image-tray" aria-label="Images from the app">
          {unplaced.map((id, index) => (
            <li key={id}>
              <button
                type="button"
                className="hc-image-pick"
                aria-label={`Place image ${index + 1}`}
                onClick={() => {
                  if (controller.placeImage(id)) close();
                }}
              >
                <img src={own(state.images, id)} alt="" draggable={false} />
              </button>
            </li>
          ))}
        </ul>
      )}
      <div className="hc-dialog-actions">
        <button type="button" className="hc-btn" onClick={close}>
          Close
        </button>
      </div>
    </div>
  );
}

function NoticeBar({ controller, state }: { controller: Controller; state: CanvasState }) {
  const notice = state.notice;
  useEffect(() => {
    if (!notice) return;
    const timer = setTimeout(() => controller.store.dismissNotice(notice.seq), 5000);
    return () => clearTimeout(timer);
  }, [controller, notice]);
  return (
    <div className="hc-notice-slot" role="status" aria-live="polite">
      {notice ? (
        <div className="hc-notice">
          <span>{notice.text}</span>
          <button type="button" className="hc-btn" aria-label="Dismiss message" onClick={() => controller.store.dismissNotice(notice.seq)}>
            OK
          </button>
        </div>
      ) : null}
    </div>
  );
}

export function App({ controller }: { controller: Controller }) {
  const state = useCanvasState(controller);
  const engineRef = useRef<HTMLDivElement | null>(null);
  const [dialog, setDialog] = useState<Dialog>(null);
  const [selectMore, setSelectMore] = useState(false);

  useEffect(() => {
    if (engineRef.current) controller.mount(engineRef.current);
  }, [controller]);

  useEffect(() => {
    controller.engine.setSelectMore(selectMore);
  }, [controller, selectMore]);

  const canEdit = controller.canEdit;
  useEffect(() => {
    if (!canEdit) setDialog(null);
  }, [canEdit]);

  const byId = new Map(state.document.elements.map((el) => [el.id, el] as const));
  const selected = state.selection.map((id) => byId.get(id)).filter((el): el is CanvasElement => !!el);
  const single = selected.length === 1 ? selected[0] : undefined;
  const connectable = selected.filter((el) => el.kind !== 'edge');
  const editing = dialog?.kind === 'edit' ? byId.get(dialog.id) : undefined;
  const unplaced = controller.unplacedImages().length;
  const readOnly = state.initialized && !canEdit;

  return (
    <div className="hc-app" data-mode={state.mode} data-engine={controller.engine.name}>
      <header className="hc-status">
        {!controller.channel ? (
          <span className="hc-badge">Open this canvas from the Hermes app</span>
        ) : !state.initialized ? (
          <span className="hc-badge">Loading</span>
        ) : readOnly ? (
          <span className="hc-badge hc-badge-read" data-testid="mode-badge">
            Read only
          </span>
        ) : (
          <span className="hc-badge hc-badge-edit" data-testid="mode-badge">
            Editing
          </span>
        )}
        {state.unsaved > 0 ? <span className="hc-badge hc-badge-quiet">Saving</span> : null}
      </header>

      <div className="hc-engine" ref={engineRef} />

      <p className="hc-sr-only" aria-live="polite" data-testid="summary">
        {summaryText(state, (id) => controller.store.labelOf(id))}
      </p>

      <NoticeBar controller={controller} state={state} />

      {editing && canEdit ? (
        <EditDialog key={editing.id} element={editing} controller={controller} close={() => setDialog(null)} />
      ) : null}
      {dialog?.kind === 'card' && canEdit ? (
        <CardDialog controller={controller} state={state} close={() => setDialog(null)} />
      ) : null}
      {dialog?.kind === 'images' && canEdit ? (
        <ImagesDialog controller={controller} state={state} close={() => setDialog(null)} />
      ) : null}

      {state.initialized && selected.length > 0 ? (
        <div className="hc-bar hc-selection-bar" role="toolbar" aria-label="Selection">
          <span className="hc-bar-text">
            {selected.length === 1 ? controller.store.labelOf(selected[0]?.id ?? '') || selected[0]?.id : `${selected.length} selected`}
          </span>
          {single?.kind === 'card' ? (
            <button type="button" className="hc-btn" aria-label="Open what this card shows" onClick={() => controller.store.action('open_ref', single.id)}>
              Open
            </button>
          ) : null}
          {single && single.kind !== 'edge' ? (
            <>
              <button
                type="button"
                className="hc-btn"
                aria-label={single.kind === 'card' ? 'Ask about this card' : 'Ask about this'}
                onClick={() => controller.store.action('ask_about', single.id)}
              >
                Ask
              </button>
              <button
                type="button"
                className="hc-btn"
                aria-label={single.kind === 'card' ? 'Start a thread from this card' : 'Start a thread from this'}
                onClick={() => controller.store.action('start_thread', single.id)}
              >
                Thread
              </button>
            </>
          ) : null}
          {canEdit && single ? (
            <button type="button" className="hc-btn" onClick={() => setDialog({ kind: 'edit', id: single.id })}>
              Edit
            </button>
          ) : null}
          {canEdit && connectable.length === 2 && selected.length === 2 ? (
            <button type="button" className="hc-btn" onClick={() => controller.connectSelection()}>
              Connect
            </button>
          ) : null}
          {canEdit && single?.kind === 'image' ? (
            <button type="button" className="hc-btn" aria-label="Attach a note to this image" onClick={() => controller.attachNote(single.id)}>
              Attach note
            </button>
          ) : null}
          {canEdit ? (
            <button type="button" className="hc-btn hc-btn-danger" onClick={() => controller.deleteSelection()}>
              Delete
            </button>
          ) : null}
          <button type="button" className="hc-btn" aria-label="Clear selection" onClick={() => controller.store.select([])}>
            Clear
          </button>
        </div>
      ) : null}

      {state.initialized ? (
        <div className="hc-bar hc-toolbar" role="toolbar" aria-label="Canvas tools">
          <div className="hc-tools">
          {canEdit ? (
            <>
              <button type="button" className="hc-btn" aria-label="Add node" onClick={() => controller.addNode()}>
                Node
              </button>
              <button type="button" className="hc-btn" aria-label="Add note" onClick={() => controller.addNote()}>
                Note
              </button>
              <button type="button" className="hc-btn" aria-label="Add group" onClick={() => controller.addGroup()}>
                Group
              </button>
              <button type="button" className="hc-btn" aria-label="Add live card" onClick={() => setDialog({ kind: 'card' })}>
                Card
              </button>
              <button
                type="button"
                className="hc-btn"
                aria-label={`Place an image, ${unplaced} waiting`}
                onClick={() => setDialog({ kind: 'images' })}
              >
                Image{unplaced > 0 ? ` (${unplaced})` : ''}
              </button>
            </>
          ) : null}
          <button
            type="button"
            className={`hc-btn${selectMore ? ' is-on' : ''}`}
            aria-pressed={selectMore}
            aria-label="Select more than one"
            onClick={() => setSelectMore((on) => !on)}
          >
            Select more
          </button>
          </div>
          <button
            type="button"
            className="hc-btn hc-tool-pinned"
            aria-label="Show the whole canvas"
            onClick={() => controller.engine.fitView()}
          >
            Fit
          </button>
        </div>
      ) : null}
    </div>
  );
}

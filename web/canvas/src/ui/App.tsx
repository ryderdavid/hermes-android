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

/** Material Symbols paths for the floating controls (24-unit view box). */
const ICON = {
  fit: 'M17 4h3c1.1 0 2 .9 2 2v2h-2V6h-3V4zM4 8V6h3V4H4c-1.1 0-2 .9-2 2v2h2zm16 8v2h-3v2h3c1.1 0 2-.9 2-2v-2h-2zM7 18H4v-2H2v2c0 1.1.9 2 2 2h3v-2zM16 8H8v8h8V8z',
  node: 'M18 4H6c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V6c0-1.1-.9-2-2-2zm0 14H6V6h12v12z',
  note: 'M19 3H5c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h10l6-6V5c0-1.1-.9-2-2-2zM5 19V5h14v9h-5v5H5zm2-12h10v2H7zm0 4h6v2H7z',
  group:
    'M3 5h2V3c-1.1 0-2 .9-2 2zm0 8h2v-2H3v2zm4 8h2v-2H7v2zM3 9h2V7H3v2zm10-6h-2v2h2V3zm6 0v2h2c0-1.1-.9-2-2-2zM5 21v-2H3c0 1.1.9 2 2 2zm-2-4h2v-2H3v2zM9 3H7v2h2V3zm2 18h2v-2h-2v2zm8-8h2v-2h-2v2zm0 8c1.1 0 2-.9 2-2h-2v2zm0-12h2V7h-2v2zm0 8h2v-2h-2v2zm-4 4h2v-2h-2v2zm0-16h2V3h-2v2z',
  card: 'M19 4H5c-1.11 0-2 .9-2 2v12c0 1.1.89 2 2 2h14c1.1 0 2-.9 2-2V6c0-1.1-.89-2-2-2zm0 14H5V8h14v10z',
  image:
    'M19 5v14H5V5h14m0-2H5c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h14c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2zm-4.86 8.86-3 3.87L9 13.14 6 17h12l-3.86-5.14z',
  multi:
    'M20 4v12H8V4h12m0-2H8c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zm-7.53 12L9 10.5l1.4-1.41 2.07 2.08L17.6 6 19 7.41 12.47 14zM4 6H2v14c0 1.1.9 2 2 2h14v-2H4V6z',
  chat: 'M20 2H4c-1.1 0-2 .9-2 2v18l4-4h14c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zm0 14H6l-2 2V4h16v12z',
  thread:
    'M21 6h-2v9H6v2c0 .55.45 1 1 1h11l4 4V7c0-.55-.45-1-1-1zm-4 6V3c0-.55-.45-1-1-1H3c-.55 0-1 .45-1 1v14l4-4h10c.55 0 1-.45 1-1z',
  edit: 'M3 17.25V21h3.75L17.81 9.94l-3.75-3.75L3 17.25zM5.92 19H5v-.92l9.06-9.06.92.92L5.92 19zM20.71 5.63l-2.34-2.34a1 1 0 0 0-1.41 0l-1.83 1.83 3.75 3.75 1.83-1.83a1 1 0 0 0 0-1.41z',
  link: 'M3.9 12c0-1.71 1.39-3.1 3.1-3.1h4V7H7c-2.76 0-5 2.24-5 5s2.24 5 5 5h4v-1.9H7c-1.71 0-3.1-1.39-3.1-3.1zM8 13h8v-2H8v2zm9-6h-4v1.9h4c1.71 0 3.1 1.39 3.1 3.1s-1.39 3.1-3.1 3.1h-4V17h4c2.76 0 5-2.24 5-5s-2.24-5-5-5z',
  del: 'M16 9v10H8V9h8m-1.5-6h-5l-1 1H5v2h14V4h-3.5l-1-1zM18 7H6v12c0 1.1.9 2 2 2h8c1.1 0 2-.9 2-2V7z',
  open: 'M19 19H5V5h7V3H5c-1.11 0-2 .9-2 2v14c0 1.1.89 2 2 2h14c1.1 0 2-.9 2-2v-7h-2v7zM14 3v2h3.59l-9.83 9.83 1.41 1.41L19 6.41V10h2V3h-7z',
  close: 'M19 6.41 17.59 5 12 10.59 6.41 5 5 6.41 10.59 12 5 17.59 6.41 19 12 13.41 17.59 19 19 17.59 13.41 12z',
} as const;

function Icon({ name }: { name: keyof typeof ICON }) {
  return (
    <svg className="hc-icon" viewBox="0 0 24 24" aria-hidden="true" focusable="false">
      <path d={ICON[name]} />
    </svg>
  );
}

/** A 48px icon button; its label shows beside the icon when there is room. */
function ToolButton({
  icon,
  label,
  name,
  onClick,
  pressed,
  danger,
  badge,
}: {
  icon: keyof typeof ICON;
  label: string;
  name: string;
  onClick: () => void;
  pressed?: boolean;
  danger?: boolean;
  badge?: number;
}) {
  return (
    <button
      type="button"
      className={`hc-ib${danger ? ' hc-ib-danger' : ''}`}
      aria-label={name}
      aria-pressed={pressed}
      title={label}
      onClick={onClick}
    >
      <Icon name={icon} />
      <span className="hc-ib-label">{label}</span>
      {badge ? (
        <span className="hc-ib-badge" aria-hidden="true">
          {badge}
        </span>
      ) : null}
    </button>
  );
}

/** Room for labels in the floating toolbar, beside what the app covers. */
function useToolLabels(state: CanvasState): boolean {
  const [width, setWidth] = useState(() => (typeof window === 'undefined' ? 0 : window.innerWidth));
  useEffect(() => {
    const onResize = () => setWidth(window.innerWidth);
    window.addEventListener('resize', onResize);
    return () => window.removeEventListener('resize', onResize);
  }, []);
  return width - state.insets.left - state.insets.right >= 560;
}

export function App({ controller }: { controller: Controller }) {
  const state = useCanvasState(controller);
  const engineRef = useRef<HTMLDivElement | null>(null);
  const [dialog, setDialog] = useState<Dialog>(null);
  const [selectMore, setSelectMore] = useState(false);
  const labels = useToolLabels(state);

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

  // System Back in the app closes an open dialog first (CONTRACT section 3).
  useEffect(
    () =>
      controller.store.subscribe((event) => {
        if (event.type === 'back') setDialog(null);
      }),
    [controller],
  );

  const byId = new Map(state.document.elements.map((el) => [el.id, el] as const));
  const editing = dialog?.kind === 'edit' ? byId.get(dialog.id) : undefined;
  const dialogOpen = canEdit && (editing !== undefined || dialog?.kind === 'card' || dialog?.kind === 'images');

  // The app is told while a dialog is open, so Back closes it before the
  // chat drawer or the workspace.
  const sentDialog = useRef(false);
  useEffect(() => {
    if (sentDialog.current === dialogOpen) return;
    sentDialog.current = dialogOpen;
    controller.bridge?.send({ type: 'ui_state', dialog: dialogOpen });
  }, [controller, dialogOpen]);

  const selected = state.selection.map((id) => byId.get(id)).filter((el): el is CanvasElement => !!el);
  const single = selected.length === 1 ? selected[0] : undefined;
  const connectable = selected.filter((el) => el.kind !== 'edge');
  const unplaced = controller.unplacedImages().length;
  const selectMoreButton = (
    <ToolButton
      icon="multi"
      label="Select more"
      name="Select more than one"
      pressed={selectMore}
      onClick={() => setSelectMore((on) => !on)}
    />
  );

  return (
    <div
      className="hc-app"
      data-mode={state.mode}
      data-engine={controller.engine.name}
      data-editing={state.initialized && canEdit ? 'true' : 'false'}
    >
      {!controller.channel ? (
        <header className="hc-status">
          <span className="hc-badge">Open this canvas from the Hermes app</span>
        </header>
      ) : !state.initialized ? (
        <header className="hc-status">
          <span className="hc-badge">Loading</span>
        </header>
      ) : null}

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

      {state.initialized ? (
        <div className="hc-fit-slot">
          <button
            type="button"
            className="hc-ib hc-fit"
            aria-label="Show the whole canvas"
            title="Show the whole canvas"
            onClick={() => controller.engine.fitView()}
          >
            <Icon name="fit" />
          </button>
          {state.unsaved > 0 ? <span className="hc-badge hc-badge-quiet">Saving</span> : null}
        </div>
      ) : null}

      {state.initialized && selected.length > 0 ? (
        <div className="hc-float hc-selbar" role="toolbar" aria-label="Selection">
          <div className="hc-selhead">
            <span className="hc-selname">
              {selected.length === 1
                ? controller.store.labelOf(selected[0]?.id ?? '') || selected[0]?.id
                : `${selected.length} selected`}
            </span>
            {selectMoreButton}
            <ToolButton icon="close" label="Clear" name="Clear selection" onClick={() => controller.store.select([])} />
          </div>
          <div className="hc-selacts">
            {single?.kind === 'card' ? (
              <ToolButton
                icon="open"
                label="Open"
                name="Open what this card shows"
                onClick={() => controller.store.action('open_ref', single.id)}
              />
            ) : null}
            {single && single.kind !== 'edge' ? (
              <>
                <button
                  type="button"
                  className="hc-tonal"
                  aria-label={single.kind === 'card' ? 'Ask about this card' : 'Ask about this'}
                  onClick={() => controller.store.action('ask_about', single.id)}
                >
                  <Icon name="chat" />
                  Ask
                </button>
                <ToolButton
                  icon="thread"
                  label="Thread"
                  name={single.kind === 'card' ? 'Start a thread from this card' : 'Start a thread from this'}
                  onClick={() => controller.store.action('start_thread', single.id)}
                />
              </>
            ) : null}
            {canEdit && single ? (
              <ToolButton icon="edit" label="Edit" name="Edit" onClick={() => setDialog({ kind: 'edit', id: single.id })} />
            ) : null}
            {canEdit && connectable.length === 2 && selected.length === 2 ? (
              <ToolButton icon="link" label="Connect" name="Connect" onClick={() => controller.connectSelection()} />
            ) : null}
            {canEdit && single?.kind === 'image' ? (
              <ToolButton
                icon="note"
                label="Attach note"
                name="Attach a note to this image"
                onClick={() => controller.attachNote(single.id)}
              />
            ) : null}
            <span className="hc-spacer" />
            {canEdit ? (
              <ToolButton icon="del" label="Delete" name="Delete" danger onClick={() => controller.deleteSelection()} />
            ) : null}
          </div>
        </div>
      ) : null}

      {state.initialized && selected.length === 0 ? (
        <div className={`hc-float hc-tools${labels ? ' hc-labels' : ''}`} role="toolbar" aria-label="Canvas tools">
          {canEdit ? (
            <>
              <ToolButton icon="node" label="Node" name="Add node" onClick={() => controller.addNode()} />
              <ToolButton icon="note" label="Note" name="Add note" onClick={() => controller.addNote()} />
              <ToolButton icon="group" label="Group" name="Add group" onClick={() => controller.addGroup()} />
              <ToolButton icon="card" label="Card" name="Add live card" onClick={() => setDialog({ kind: 'card' })} />
              <ToolButton
                icon="image"
                label="Image"
                name={`Place an image, ${unplaced} waiting`}
                badge={unplaced}
                onClick={() => setDialog({ kind: 'images' })}
              />
              <span className="hc-vdiv" aria-hidden="true" />
            </>
          ) : null}
          {selectMoreButton}
        </div>
      ) : null}
    </div>
  );
}

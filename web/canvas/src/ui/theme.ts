/**
 * Maps the app's theme to CSS variables. Before `init` the page only has
 * neutral greys; every brand colour comes from the `theme` message.
 */
import { type Insets, THEME_COLOR_KEYS, type Theme, type ThemeColorKey } from '../model/types';

export type ResolvedColors = Record<ThemeColorKey, string>;

const NEUTRAL_LIGHT: ResolvedColors = {
  surface: '#ffffff',
  surface_container: '#f0f0f0',
  on_surface: '#1c1c1c',
  on_surface_variant: '#4a4a4a',
  outline: '#7a7a7a',
  primary: '#3a3a3a',
  on_primary: '#ffffff',
  ok: '#4a4a4a',
  warn: '#4a4a4a',
  bad: '#4a4a4a',
  info: '#4a4a4a',
  surface_container_high: '#e6e6e6',
  primary_container: '#dedede',
  on_primary_container: '#1c1c1c',
  secondary_container: '#e0e0e0',
  on_secondary_container: '#1c1c1c',
};

const NEUTRAL_DARK: ResolvedColors = {
  surface: '#121212',
  surface_container: '#242424',
  on_surface: '#ececec',
  on_surface_variant: '#bdbdbd',
  outline: '#8e8e8e',
  primary: '#d6d6d6',
  on_primary: '#1c1c1c',
  ok: '#bdbdbd',
  warn: '#bdbdbd',
  bad: '#bdbdbd',
  info: '#bdbdbd',
  surface_container_high: '#2e2e2e',
  primary_container: '#3a3a3a',
  on_primary_container: '#ececec',
  secondary_container: '#383838',
  on_secondary_container: '#ececec',
};

export function resolveColors(theme: Theme): ResolvedColors {
  const base = theme.dark ? NEUTRAL_DARK : NEUTRAL_LIGHT;
  const out = { ...base };
  for (const key of THEME_COLOR_KEYS) {
    const value = theme.colors[key];
    if (typeof value === 'string') out[key] = value;
  }
  return out;
}

export function cssVariableName(key: ThemeColorKey): string {
  return `--c-${key.replace(/_/g, '-')}`;
}

/**
 * What the app covers of the page, as CSS variables for the floating
 * toolbars and Fit (`insets`, openspec android-canvas-chat-drawer).
 */
export function applyInsets(root: HTMLElement, insets: Insets): void {
  root.style.setProperty('--inset-top', `${insets.top}px`);
  root.style.setProperty('--inset-right', `${insets.right}px`);
  root.style.setProperty('--inset-bottom', `${insets.bottom}px`);
  root.style.setProperty('--inset-left', `${insets.left}px`);
}

/** Writes the theme onto the root element through the CSS object model. */
export function applyTheme(root: HTMLElement, theme: Theme): void {
  const colors = resolveColors(theme);
  for (const key of THEME_COLOR_KEYS) {
    root.style.setProperty(cssVariableName(key), colors[key]);
  }
  root.style.setProperty('--text-scale', String(theme.text_scale));
  root.dataset.dark = theme.dark ? 'true' : 'false';
  root.dataset.reduceMotion = theme.reduce_motion ? 'true' : 'false';
  root.style.colorScheme = theme.dark ? 'dark' : 'light';
}

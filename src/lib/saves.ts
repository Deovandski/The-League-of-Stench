// Everything the site saves in the browser. One list, read by src/pages/debug.astro: /debug/ shows each one, and the
// build stops if a key below isn't named in PRIVACY.md. How it works: .claude/rules/site-parts.md, "What the browser saves".
// From Deovandski/Deovandski (src/lib/saves.ts).
import { STORAGE_KEY } from './site';
import { WELCOME, WELCOME_KEY } from './welcome';

export interface SaveInfo {
  /** The local storage key; with `prefix`, every key that starts with it. */
  key: string;
  /** What it belongs to, as /debug/ shows it. */
  label: string;
  /** What's in it, in a few words. */
  holds: string;
  prefix?: boolean;
}

/** Every key starts with STORAGE_KEY: Settings > Master reset removes whatever does and nothing else, because other sites
 *  can share the address (every GitHub Pages site of an account does). The build checks it. */
export const SAVES: SaveInfo[] = [
  { key: STORAGE_KEY, label: 'Settings', holds: 'language and text size' },
  ...(WELCOME.lines.length ? [{ key: WELCOME_KEY, label: 'Welcome', holds: 'that you have seen it' }] : []),
];

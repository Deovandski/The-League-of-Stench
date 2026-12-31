// What a first-time visitor reads in a small window, once (src/components/reusable/WelcomeDialog.astro, from vraki-atlas).
// It's off while `lines` is empty. The words are the author's: don't make them up.
// Turning it on saves one more thing in the browser (WELCOME_KEY), so the build asks for its name in PRIVACY.md.
import { SITE_NAME, STORAGE_KEY } from './site';

/** The local storage key that remembers the welcome was seen. */
export const WELCOME_KEY = `${STORAGE_KEY}-welcome`;

export const WELCOME: {
  title: string;
  /** One paragraph each. None: no welcome. */
  lines: string[];
  /** The button that closes it. */
  button: string;
  /** Big links under the text, with a small second line. */
  links: { href: string; label: string; note?: string }[];
} = {
  title: `Welcome to ${SITE_NAME}`,
  lines: [],
  button: 'Look around',
  links: [],
};

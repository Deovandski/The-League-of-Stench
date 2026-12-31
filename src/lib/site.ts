// Shared helpers for pages and components.
import config from '../../site.config.json' with { type: 'json' };
// The app's name, story and credits, and the heroes: one source for the game and the website.
import creditsJson from '../../game/data/credits.json' with { type: 'json' };
import heroesJson from '../../game/data/heroes.json' with { type: 'json' };
import loreJson from '../../game/data/lore.json' with { type: 'json' };

export const credits = creditsJson;
export const heroes = heroesJson.heroes;
/** The team, the Mount Trashmore hideout, the villains and the backup heroes (Deo's mother's words). */
export const lore = loreJson;

export const site = config;

// One source for what the site says about itself. Pages, the layout and the app manifest read these; don't type them
// again anywhere (see "One source" in CLAUDE.md). `npm run init -- <repo> --name "…"` fills in SITE_NAME.
/** The site's name: header, home page, browser tab and installed app. */
export const SITE_NAME = credits.name;
/** One or two sentences: the home page's description for search engines and link previews, and the app's. */
export const SITE_DESCRIPTION = `${credits.tagline} A goofy superhero story Deovandski and his mother made up when he was a kid, brought to life as a game you can play in the browser.`;
/** What a shared link shows (LinkedIn, WhatsApp, Discord…): a 1200 × 630 picture in public/, made from
 *  tools/link-preview.html, and its description. */
export const LINK_PREVIEW = { src: 'link-preview.jpg', alt: SITE_NAME };
/** Browser bar and app colour: the icon's background. CSS can't import this, so --night in site.css repeats it. */
export const THEME_COLOR = '#14260a';
/** localStorage key for Settings. Base.astro puts it on <html data-store>, where its inline script and
 *  src/scripts/settings.ts both read it. */
export const STORAGE_KEY = 'The-League-of-Stench-site';

/** The base path without a trailing slash: "/The-League-of-Stench", or "" at a domain root. */
export const BASE = (config.base || '').replace(/\/$/, '');

/** A link inside the site: url('play/') -> "/The-League-of-Stench/play/". tools/i18n.ts moves these into each language. */
export function url(path = ''): string {
  return `${BASE}/${path.replace(/^\//, '')}`;
}

/** The repository on GitHub, for "source" and "issues" links. */
export const REPO_URL = 'https://github.com/Deovandski/The-League-of-Stench';

/** The header menu (NavMenu in Base.astro): a row of links on wide screens, a drop-down on phones. Add a page by adding
 *  a file under src/pages/ and, if it belongs in the menu, a line here. An empty list shows no menu at all. */
export const NAV: { href: string; label: string }[] = [
  { href: url('#heroes'), label: 'Heroes' },
  { href: url('#villains'), label: 'Villains' },
  { href: url('#story'), label: 'Story' },
  { href: REPO_URL, label: 'GitHub' },
];

/** The game (the Godot web export at play/, built once, not per language: link with data-lang-keep). */
export const PLAY_URL = url('play/');
/** Is this menu link the page you're on? A link to a page matches that page and the pages under it (Notes is current
 *  on /notes/first-note/); the home link only matches the home page. Links to a #section or another site never do. */
export function isCurrent(href: string, pathname: string): boolean {
  if (href.includes('#') || /^[a-z]+:/i.test(href)) return false;
  const path = (p: string) => p.replace(/\/?$/, '/');
  return path(href) === url() ? path(pathname) === url() : path(pathname).startsWith(path(href));
}

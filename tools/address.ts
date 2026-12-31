// Gives the website another address, everywhere its own address is written.
//
//   node tools/address.ts                                     says where the site lives
//   node tools/address.ts https://my-site.example.com       moves it
//
// The address is site.config.json's site and base together. Every other file that has it written out is in FILES, plus
// the translations. Those have the base path in their links inside the site too, and are stored under a hash of their
// English, so they are re-keyed.
// The Website workflow runs it on its build copy with the address GitHub Pages has at that moment, so the site is right
// before, during and after a move. With the address it already has, it changes nothing.
// From The-Lenders-of-Vraki (tools/address.ts).
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const CONFIG = path.join(ROOT, 'site.config.json');
/** Files with the whole address written out. Add yours here; a file that isn't there is left out. */
const FILES = ['CLAUDE.md', 'PRIVACY.md', 'README.md', 'TERMS.md'];

const config = fs.readFileSync(CONFIG, 'utf8');
const { site, base } = JSON.parse(config) as { site: string; base: string };
const now = `${site}${base}/`;
const asked = process.argv[2];
if (!asked) {
  console.log(now);
  process.exit(0);
}
const url = new URL(asked);
if (!/^https?:$/.test(url.protocol) || url.search || url.hash) throw new Error(`Not a website's address: ${asked}`);
const newSite = `https://${url.host}`; // GitHub says http until the certificate of a new domain is there
const newBase = url.pathname.replace(/\/+$/, '');
const next = `${newSite}${newBase}/`;
if (next === now) {
  console.log(`The site is at ${now} already.`);
  process.exit(0);
}

/** Changes a file, and says so when there was something to change. */
function change(file: string, edit: (text: string) => string): boolean {
  const before = fs.readFileSync(file, 'utf8'),
    after = edit(before);
  if (after === before) return false;
  fs.writeFileSync(file, after);
  return true;
}

change(CONFIG, (text) =>
  text
    .replace(`"site": ${JSON.stringify(site)}`, () => `"site": ${JSON.stringify(newSite)}`)
    .replace(`"base": ${JSON.stringify(base)}`, () => `"base": ${JSON.stringify(newBase)}`),
);
const written = JSON.parse(fs.readFileSync(CONFIG, 'utf8')) as { site: string; base: string };
if (`${written.site}${written.base}/` !== next)
  throw new Error('site.config.json could not be changed: is "site" or "base" laid out differently?');

const stores = path.join(ROOT, 'content', 'i18n');
const translations = (fs.existsSync(stores) ? (fs.readdirSync(stores, { recursive: true }) as string[]) : [])
  .filter((f) => f.endsWith('.json'))
  .map((f) => path.join(stores, f));
/** The links inside the site, as a translation keeps them (href=\"/privacy/\"): from the old base path to the new one. */
const inside = (text: string): string =>
  text.replace(/((?:href|src)=\\")(\/[^"\\]*)/g, (all: string, attr: string, to: string) =>
    to.startsWith(`${base}/`) && !to.startsWith('//') ? attr + newBase + to.slice(base.length) : all,
  );
const changed = [
  ...FILES.map((f) => path.join(ROOT, f)).filter(
    (f) => fs.existsSync(f) && change(f, (text) => text.replaceAll(now, next)),
  ),
  ...translations.filter((f) => change(f, (text) => inside(text.replaceAll(now, next)))),
];
console.log(`${now} -> ${next} in site.config.json and ${changed.length} other files.`);
execFileSync(process.execPath, [path.join(ROOT, 'tools', 'i18n.ts'), 'rehash'], { stdio: 'inherit' });

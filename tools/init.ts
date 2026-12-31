// First step in a repo made from the template: `npm run init -- <repo-name> [--name "Display name"] [--parts paper,game]`.
// Replaces the REPO-NAME placeholder in every text file (links, base path, storage key), optionally the
// "Project name" placeholder, then re-keys the stored translations so they still match the new English.
// --parts adds the optional parts you name (tools/parts.ts), and the rest of parts/ is deleted either way.
// The workflows keep the placeholder: they look for it, to tell whether this step was done.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { fillNames, isText, keepsPlaceholder, type Names } from './names.ts';
import { addParts, printSteps } from './parts.ts';

const ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const SKIP_DIRS = new Set(['.git', 'node_modules', 'dist', '_site', '.astro']);

const args = process.argv.slice(2);
function option(name: string): string | undefined {
  const at = args.indexOf(name);
  return at < 0 ? undefined : args.splice(at, 2)[1];
}
const display = option('--name');
const picked = (option('--parts') ?? '').split(',').filter(Boolean);
const repo = args[0];
if (args.length !== 1 || !/^[A-Za-z0-9._-]+$/.test(repo)) {
  console.error('usage: npm run init -- <repo-name> [--name "Display name"] [--parts paper,game]');
  process.exit(2);
}
const names: Names = { repo, site: display };

// The parts first, so what they bring gets the names too. Whatever wasn't picked goes: the template keeps it.
const parts = path.join(ROOT, 'parts');
const todo = picked.length ? await addParts(ROOT, parts, picked, names) : [];
for (const f of ['parts', '.github/workflows/nightly.yml', '.github/workflows/parts.yml']) {
  fs.rmSync(path.join(ROOT, f), { recursive: true, force: true });
}

function* files(dir: string): Generator<string> {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP_DIRS.has(e.name)) continue;
    const p = path.join(dir, e.name);
    if (e.isDirectory()) yield* files(p);
    else if (isText(e.name)) yield p;
  }
}

let changed = 0;
for (const p of files(ROOT)) {
  const rel = path.relative(ROOT, p).split(path.sep).join('/');
  if (keepsPlaceholder(rel)) continue;
  const before = fs.readFileSync(p, 'utf8');
  const after = fillNames(rel, before, names);
  if (after !== before) {
    fs.writeFileSync(p, after);
    changed++;
    console.log(`  ${rel}`);
  }
}

// The npm package carries the repo's name too.
for (const f of ['package.json', 'package-lock.json']) {
  const p = path.join(ROOT, f),
    before = fs.readFileSync(p, 'utf8');
  const after = before.replaceAll('"name": "deovandski-repo-template-site"', `"name": "${repo.toLowerCase()}-site"`);
  if (after !== before) {
    fs.writeFileSync(p, after);
    changed++;
    console.log(`  ${f}`);
  }
}

// The stored translations hold "Project name" too, in English and as each language says it. The project's own name goes
// in both, so the page titles stay translated.
const stores = path.join(ROOT, 'content', 'i18n');
if (display && fs.existsSync(stores)) {
  type Store = Record<string, { en: string; t: string }>;
  for (const lang of fs.readdirSync(stores)) {
    const dir = path.join(stores, lang);
    if (!fs.statSync(dir).isDirectory()) continue;
    const shards = (fs.readdirSync(dir, { recursive: true }) as string[])
      .filter((f) => f === '_shared.json' || /^pages[/\\].*\.json$/.test(f))
      .map((f) => ({ p: path.join(dir, f), store: JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8')) as Store }));
    const word =
      shards.flatMap(({ store }) => Object.values(store)).find((v) => v.en === 'Project name')?.t ?? 'Project name';
    for (const { p, store } of shards) {
      const named = Object.values(store).filter((v) => v.en?.includes('Project name'));
      if (!named.length) continue;
      for (const v of named) {
        v.en = v.en.replaceAll('Project name', () => display);
        v.t = v.t.replaceAll(word, () => display).replaceAll('Project name', () => display);
      }
      fs.writeFileSync(p, JSON.stringify(store, null, 1) + '\n');
      changed++;
    }
  }
}
console.log(`Replaced the placeholders in ${changed} files.`);
execFileSync(process.execPath, [path.join(ROOT, 'tools', 'i18n.ts'), 'rehash'], { stdio: 'inherit' });
console.log(
  "Next: rewrite src/pages/ with the project's content, then `npm run check` and `npm run build`. See README.md.",
);
printSteps(todo);

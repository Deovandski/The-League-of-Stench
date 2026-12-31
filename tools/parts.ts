// Parts of the template that not every repo needs: a white paper, a game, a daily copy of another repo's data and so on.
// Each is a folder in the template's parts/ (parts/README.md says how one is made).
//
//   npm run init -- <repo> --parts paper,game      picks them when the repo is new; init then deletes parts/
//   npm run parts                                  lists them
//   npm run parts -- paper                         adds one later, from the template on GitHub
//   npm run parts -- paper --template <folder>     the same, from a copy of the template you already have
//
// It never overwrites a file that is there already, and says what it couldn't do, so you can do it by hand.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { fillNames, isText, namesOf, type Names } from './names.ts';

const TEMPLATE = 'https://github.com/Deovandski/Deovandski-repo-template';
const ROOT = path.join(import.meta.dirname, '..');

/** One change to a file the repo already has. A line is named by how it starts, spaces included. */
type Edit = { file: string } & ({ after: string; add: string[] } | { cut: string } | { swap: string; with: string });
interface Part {
  about: string;
  /** Lines for package.json's "scripts". */
  scripts?: Record<string, string>;
  /** Its rows for the table of rules in CLAUDE.md. */
  rules?: string[];
  edits?: Edit[];
  /** Files and folders of the template that this repo won't have. */
  remove?: string[];
  /** Files with a home in another of Deovandski's repos. */
  fetch?: { from: string; to: string }[];
  /** What is left to do, in words. */
  next: string[];
}

const inOrder = (dir: string): string[] =>
  fs
    .readdirSync(dir, { withFileTypes: true })
    .filter((e) => e.isDirectory())
    .map((e) => e.name)
    .sort();
const readPart = (parts: string, name: string): Part =>
  JSON.parse(fs.readFileSync(path.join(parts, name, 'part.json'), 'utf8')) as Part;

function edited(text: string, edit: Edit): string | undefined {
  if ('swap' in edit) return text.split(edit.swap).length === 2 ? text.replace(edit.swap, () => edit.with) : undefined;
  const lines = text.split('\n');
  const start = 'cut' in edit ? edit.cut : edit.after;
  const at = lines.findIndex((l) => l.startsWith(start));
  if (at < 0 || lines.findLastIndex((l) => l.startsWith(start)) !== at) return undefined;
  if ('after' in edit && text.includes(edit.add.join('\n'))) return text; // added before
  if ('after' in edit) lines.splice(at + 1, 0, ...edit.add);
  // A paragraph goes with the empty line under it.
  else lines.splice(at, lines[at - 1] === '' && lines[at + 1] === '' ? 2 : 1);
  return lines.join('\n');
}

/** A row in CLAUDE.md's table of rules, in its place A to Z. */
function withRow(text: string, row: string): string | undefined {
  if (text.includes(row)) return text;
  const lines = text.split('\n');
  const isRow = (l: string): boolean => /^\| \[[\w-]+\.md\]\(\.claude\/rules\//.test(l);
  const last = lines.findLastIndex(isRow);
  if (last < 0) return undefined;
  const before = lines.findIndex((l) => isRow(l) && l > row);
  lines.splice(before < 0 ? last + 1 : before, 0, row);
  return lines.join('\n');
}

/** Adds parts to the repo at `root`, and returns what is left to do by hand. */
export async function addParts(root: string, parts: string, names: string[], fill: Names): Promise<string[]> {
  const have = inOrder(parts);
  const unknown = names.filter((n) => !have.includes(n));
  if (unknown.length) throw new Error(`No part called ${unknown.join(', ')}. There are: ${have.join(', ')}`);
  const todo: string[] = [];
  for (const name of names) {
    const part = readPart(parts, name);
    const say = (what: string): number => todo.push(`${name}: ${what}`);
    const files = path.join(parts, name, 'files');
    const own = fs.existsSync(files) ? (fs.readdirSync(files, { recursive: true }) as string[]) : [];
    for (const f of own.filter((f) => fs.statSync(path.join(files, f)).isFile()).sort()) {
      const file = f.replaceAll('\\', '/');
      const to = path.join(root, file);
      if (fs.existsSync(to)) {
        say(`${file} is here already, so it was left alone.`);
        continue;
      }
      const content = fs.readFileSync(path.join(files, f));
      fs.mkdirSync(path.dirname(to), { recursive: true });
      fs.writeFileSync(to, isText(file) ? fillNames(file, content.toString(), fill) : content);
    }
    const change = (file: string, how: string, edit: (text: string) => string | undefined): void => {
      const at = path.join(root, file);
      const before = fs.existsSync(at) ? fs.readFileSync(at, 'utf8') : undefined;
      const after = before === undefined ? undefined : edit(before);
      if (after === undefined) say(`${file} isn't as the template has it. By hand: ${how}`);
      else fs.writeFileSync(at, after);
    };
    for (const raw of part.edits ?? []) {
      const edit = JSON.parse(fillNames(raw.file, JSON.stringify(raw), fill)) as Edit;
      const how =
        'swap' in edit
          ? `change "${edit.swap}" to "${edit.with}"`
          : 'cut' in edit
            ? `delete the line that starts with "${edit.cut.trim()}"`
            : `add "${edit.add.join('\n').trim()}"`;
      change(edit.file, how, (text) => edited(text, edit));
    }
    for (const row of part.rules ?? []) change('CLAUDE.md', `add the row ${row}`, (text) => withRow(text, row));
    if (part.scripts) {
      const file = path.join(root, 'package.json');
      const pkg = JSON.parse(fs.readFileSync(file, 'utf8')) as { scripts: Record<string, string> };
      pkg.scripts = { ...pkg.scripts, ...part.scripts };
      fs.writeFileSync(file, `${JSON.stringify(pkg, null, 2)}\n`);
    }
    for (const gone of part.remove ?? []) fs.rmSync(path.join(root, gone), { recursive: true, force: true });
    for (const { from, to } of part.fetch ?? []) {
      const res = await fetch(from).catch(() => undefined);
      if (res?.ok) fs.writeFileSync(path.join(root, to), Buffer.from(await res.arrayBuffer()));
      else say(`couldn't get ${from} (${res ? `HTTP ${res.status}` : 'no connection'}). Save it as ${to}.`);
    }
    for (const step of part.next) say(fillNames('', step, fill));
    console.log(`Added: ${name}`);
  }
  return todo;
}

/** What is left to do, for the terminal. */
export const printSteps = (todo: string[]): void => {
  if (todo.length) console.log(`\nLeft to do:\n${todo.map((t) => `  - ${t}`).join('\n')}`);
};

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  const at = args.indexOf('--template');
  const given = at < 0 ? undefined : args.splice(at, 2)[1];
  const names = args.flatMap((a) => a.split(',')).filter(Boolean);
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'parts-'));
  process.on('exit', () => fs.rmSync(temp, { recursive: true, force: true, maxRetries: 5 }));
  let parts = path.join(ROOT, 'parts');
  const isTemplate = fs.existsSync(parts);
  if (given) parts = path.join(path.resolve(given), 'parts');
  else if (!isTemplate) {
    execFileSync('git', ['clone', '--quiet', '--depth', '1', TEMPLATE, path.join(temp, 'template')]);
    parts = path.join(temp, 'template', 'parts');
  }
  if (!names.length) {
    for (const name of inOrder(parts)) console.log(`${name.padEnd(10)} ${readPart(parts, name).about}`);
    console.log('\nAdd some: npm run parts -- <name>, or in a new repo npm run init -- <repo> --parts <name>,<name>');
  } else if (isTemplate) {
    throw new Error(
      'This repo has not been set up yet. Pick parts there: npm run init -- <repo> --parts <name>,<name>',
    );
  } else {
    printSteps(await addParts(ROOT, parts, names, namesOf(ROOT)));
  }
}

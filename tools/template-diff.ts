// What this repo's copies of the template's shared files look like next to the template today, so a fix made there finds
// its way here (and one made here can go back). It changes nothing unless you say --take.
//
//   npm run template:diff                          lists the shared files that differ
//   npm run template:diff -- <file>                shows what differs in one
//   npm run template:diff -- --take <file> ...     puts the template's copy here: look at `git diff` before committing
//   --repo <folder>                                looks at another repo's folder instead of this one
//   --template <folder>                            a copy of the template you already have (its last commit), not GitHub's
//
//   behind    this copy is an older one of the template's, unchanged: safe to take
//   changed   it was changed here, so compare the two before taking anything
//   missing   the template has it and this repo doesn't: a newer part, or one this repo removed on purpose
//
// The names `npm run init` fills in, and how the code is laid out, don't count as differences.
import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import * as prettier from 'prettier';
import { fillNames, isText, keepsPlaceholder, namesOf } from './names.ts';

const TEMPLATE = 'https://github.com/Deovandski/Deovandski-repo-template';
/** Files every repo keeps the same. A repo's own pages, words, menu, colours and translations aren't here. */
const SHARED = [
  /^\.claude\/rules\//,
  /^\.github\//,
  /^\.(editorconfig|gitattributes|prettierrc\.json)$/,
  /^docs\/(ARCHITECTURE|GAME-ENGINE|GOOGLE-SEARCH-CONSOLE)\.md$/,
  /^public\/sw\.js$/,
  /^src\/components\//,
  /^src\/layouts\//,
  /^src\/pages\/(404|debug|privacy)\.astro$/,
  /^src\/scripts\//,
  /^tools\/(?!link-preview\.html$)/,
  /^tsconfig\.json$/,
];

const args = process.argv.slice(2);
function option(name: string): string | undefined {
  const at = args.indexOf(name);
  return at < 0 ? undefined : args.splice(at, 2)[1];
}
const repo = path.resolve(option('--repo') ?? path.join(import.meta.dirname, '..'));
const given = option('--template');
const take = args.includes('--take');
const asked = args.filter((a) => a !== '--take').map((f) => f.replaceAll('\\', '/').replace(/^\.\//, ''));
if (take && !asked.length) throw new Error('Say which files: npm run template:diff -- --take tools/i18n.ts');

const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'template-diff-'));
process.on('exit', () => fs.rmSync(temp, { recursive: true, force: true, maxRetries: 5 }));
const template = given ? path.resolve(given) : path.join(temp, 'template');
if (!given) execFileSync('git', ['clone', '--quiet', '--no-checkout', TEMPLATE, template]);
const git = (...a: string[]): Buffer =>
  execFileSync('git', a, { cwd: template, maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] });

const names = namesOf(repo);
/** The template's file as `npm run init` would have left it here. */
const filled = (file: string, content: Buffer): Buffer =>
  isText(file) && !keepsPlaceholder(file) ? Buffer.from(fillNames(file, content.toString(), names)) : content;
/** Only what matters for "is it the same?": TypeScript is laid out the same way first. */
async function plain(file: string, content: Buffer): Promise<string> {
  if (!isText(file)) return content.toString('base64');
  const text = content.toString().replaceAll('\r\n', '\n').trimEnd();
  if (!file.endsWith('.ts')) return text;
  return prettier.format(text, { parser: 'typescript', singleQuote: true, printWidth: 120 }).catch(() => text);
}

const here = (file: string): string => path.join(repo, file);
const latest = (file: string): Buffer => filled(file, git('show', `HEAD:${file}`));
/** The file as one commit had it; nothing when that commit deleted it. */
function version(commit: string, file: string): Buffer | undefined {
  try {
    return git('show', `${commit}:${file}`);
  } catch {
    return undefined;
  }
}
async function state(file: string): Promise<'same' | 'behind' | 'changed' | 'missing'> {
  if (!fs.existsSync(here(file))) return 'missing';
  const mine = await plain(file, fs.readFileSync(here(file)));
  if (mine === (await plain(file, latest(file)))) return 'same';
  const commits = git('log', '--format=%H', 'HEAD', '--', file).toString().split('\n').filter(Boolean);
  for (const commit of commits.slice(1)) {
    const older = version(commit, file);
    if (older && mine === (await plain(file, filled(file, older)))) return 'behind';
  }
  return 'changed';
}

const files = git('ls-tree', '-r', '-z', '--name-only', 'HEAD').toString().split('\0').filter(Boolean);
for (const file of asked) if (!files.includes(file)) throw new Error(`The template has no ${file}`);

if (take) {
  for (const file of asked) {
    fs.mkdirSync(path.dirname(here(file)), { recursive: true });
    fs.writeFileSync(here(file), latest(file));
    console.log(`${file}: the template's copy is here now`);
  }
} else if (asked.length) {
  for (const file of asked) {
    // Both laid out the same way, so only real differences show: - is this repo, + is the template.
    const [mine, theirs] = [path.join(temp, 'here', file), path.join(temp, 'template-copy', file)];
    for (const [to, content] of [
      [mine, fs.existsSync(here(file)) ? fs.readFileSync(here(file)) : Buffer.alloc(0)],
      [theirs, latest(file)],
    ] as const) {
      fs.mkdirSync(path.dirname(to), { recursive: true });
      fs.writeFileSync(to, isText(file) ? `${await plain(file, content)}\n` : content);
    }
    const diff = ['diff', '--no-index', '--', path.relative(temp, mine), path.relative(temp, theirs)];
    spawnSync('git', diff, { cwd: temp, stdio: 'inherit' });
  }
} else {
  const found = { same: [], behind: [], changed: [], missing: [] } as Record<
    Awaited<ReturnType<typeof state>>,
    string[]
  >;
  for (const file of files.filter((f) => SHARED.some((s) => s.test(f)))) found[await state(file)].push(file);
  for (const kind of ['behind', 'changed', 'missing'] as const) {
    if (found[kind].length) console.log(`${kind}\n${found[kind].map((f) => `  ${f}`).join('\n')}\n`);
  }
  const { same, behind, changed, missing } = found;
  console.log(
    `${names.repo}: ${same.length} the same, ${behind.length} behind, ${changed.length} changed here, ${missing.length} missing.`,
  );
  if (behind.length + changed.length + missing.length) {
    console.log('See one: npm run template:diff -- <file>. Take it: npm run template:diff -- --take <file>.');
  }
}

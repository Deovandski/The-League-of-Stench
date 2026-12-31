// What a new repo goes through: `npm run init`, a move to another address and back, and `npm run template:diff`, each in a
// copy in the temp folder. Run with `npm test`.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, test } from 'node:test';

const ROOT = path.join(import.meta.dirname, '..');
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'new-repo-'));
// While coverage is measured (npm run test:report) the copies stay: Node reads them again once every test is done.
if (!process.env.NODE_V8_COVERAGE) after(() => fs.rmSync(temp, { recursive: true, force: true, maxRetries: 5 }));

const repoFiles = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard'], { cwd: ROOT })
  .toString()
  .split('\0')
  .filter((f) => f && fs.lstatSync(path.join(ROOT, f), { throwIfNoEntry: false })?.isFile());
function copy(name: string): string {
  const to = path.join(temp, name);
  for (const f of repoFiles) fs.cpSync(path.join(ROOT, f), path.join(to, f));
  fs.symlinkSync(path.join(ROOT, 'node_modules'), path.join(to, 'node_modules'), 'junction');
  return to;
}
const run = (dir: string, tool: string, ...args: string[]): string =>
  execFileSync(process.execPath, [path.join(dir, 'tools', tool), ...args], { cwd: dir, encoding: 'utf8' });
const read = (dir: string, file: string): string => fs.readFileSync(path.join(dir, file), 'utf8');

/** Every stored translation of one copy, as one text. */
const translations = (dir: string): string =>
  repoFiles
    .filter((f) => /^content\/i18n\/.*\.json$/.test(f))
    .map((f) => read(dir, f))
    .join('\n');

/** The new repo's own `npm test`. */
function passesItsTests(dir: string): void {
  execFileSync('git', ['init', '--quiet'], { cwd: dir });
  const env = { ...process.env, NODE_TEST_CONTEXT: undefined }; // so this run doesn't count as part of the one it's in
  execFileSync(process.execPath, ['--test', 'tools/test-*.ts'], { cwd: dir, env, encoding: 'utf8' });
}

/** Only the template has the placeholders: a repo made from it has nothing left to fill in. */
const isTemplate = JSON.parse(read(ROOT, 'site.config.json')).base === '/REPO-NAME';

test('init fills in the names everywhere, translations included', { skip: !isTemplate }, () => {
  const dir = copy('init');
  run(dir, 'init.ts', 'My-New-Site', '--name', 'My New Site');
  // The files that talk about the placeholder on purpose (the same list as in ci.yml).
  const about = /^(README\.md|\.github\/workflows\/.*|tools\/(init|names|test-new-repo)\.ts|parts\/.*)$/;
  for (const file of repoFiles) {
    if (!about.test(file)) assert.ok(!read(dir, file).includes('REPO-NAME'), `${file} still says REPO-NAME`);
  }
  assert.equal(JSON.parse(read(dir, 'site.config.json')).base, '/My-New-Site');
  assert.equal(JSON.parse(read(dir, 'package.json')).name, 'my-new-site-site');
  assert.match(read(dir, 'src/lib/site.ts'), /SITE_NAME = 'My New Site'/);
  assert.ok(!translations(dir).includes('Project name'));
  assert.equal(translations(dir).match(/"t":/g)?.length, translations(ROOT).match(/"t":/g)?.length);
  passesItsTests(dir);
});

for (const parts of ['paper,game,store', 'internal']) {
  test(`a new repo with ${parts}`, { skip: !isTemplate }, () => {
    const dir = copy(parts);
    const said = run(dir, 'init.ts', 'My-New-Site', '--name', 'My New Site', '--parts', parts);
    assert.doesNotMatch(said, /By hand|left alone/, 'a part no longer fits the template: see its part.json');
    assert.ok(!fs.existsSync(path.join(dir, 'parts')));
    for (const file of ['TERMS.md', 'docs/white-paper/README.md', 'game/project.godot']) {
      if (!fs.existsSync(path.join(dir, file))) continue;
      assert.match(read(dir, file), /My New Site/);
      assert.doesNotMatch(read(dir, file), /Project name|REPO-NAME/);
    }
    passesItsTests(dir);
  });
}

test('a part added later keeps what is there, and adds nothing twice', { skip: !isTemplate }, () => {
  const dir = copy('later');
  run(dir, 'init.ts', 'My-New-Site', '--name', 'My New Site');
  fs.writeFileSync(path.join(dir, 'TERMS.md'), 'My own terms\n');
  const add = (): string => run(dir, 'parts.ts', 'store', '--template', ROOT);
  assert.match(add(), /TERMS\.md is here already, so it was left alone/);
  assert.equal(read(dir, 'TERMS.md'), 'My own terms\n');
  const footer = read(dir, 'src/layouts/Base.astro');
  assert.match(footer, /terms\//);
  add();
  assert.equal(read(dir, 'src/layouts/Base.astro'), footer);
});

test('a move to another address and back leaves everything as it was', () => {
  const dir = copy('address');
  const { site, base } = JSON.parse(read(dir, 'site.config.json')) as { site: string; base: string };
  const before = translations(dir);
  run(dir, 'address.ts', 'https://somewhere.example.com');
  const moved = JSON.parse(read(dir, 'site.config.json')) as { site: string; base: string };
  assert.deepEqual([moved.site, moved.base], ['https://somewhere.example.com', '']);
  assert.ok(!read(dir, 'PRIVACY.md').includes(`${site}${base}/`));
  if (base) assert.ok(!translations(dir).includes(`href=\\"${base}/`));
  run(dir, 'address.ts', `${site}${base}/`);
  assert.equal(translations(dir), before);
  assert.equal(read(dir, 'PRIVACY.md'), read(ROOT, 'PRIVACY.md'));
});

test('template:diff tells an older copy from a changed one, and takes the new one', () => {
  const template = path.join(temp, 'template'),
    repo = path.join(temp, 'My-Repo');
  const write = (dir: string, file: string, text: string): void => {
    fs.mkdirSync(path.dirname(path.join(dir, file)), { recursive: true });
    fs.writeFileSync(path.join(dir, file), text);
  };
  const git = (...a: string[]): void => {
    execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.com', ...a], { cwd: template });
  };
  write(template, 'tools/old.ts', "const repo = 'REPO-NAME';\n");
  write(template, 'tools/own.ts', 'const a = 1;\n');
  write(template, 'tools/same.ts', "export const word = 'REPO-NAME';\n");
  git('init', '--quiet');
  git('add', '-A');
  git('-c', 'commit.gpgsign=false', 'commit', '--quiet', '-m', 'first');
  write(template, 'tools/old.ts', "const repo = 'REPO-NAME'; // fixed\n");
  write(template, 'tools/new.ts', 'const b = 2;\n');
  git('add', '-A');
  git('-c', 'commit.gpgsign=false', 'commit', '--quiet', '-m', 'second');

  write(repo, 'src/lib/site.ts', "export const REPO_URL = 'https://github.com/Someone/My-Repo';\n");
  write(repo, 'tools/old.ts', "const repo = 'My-Repo';\n");
  write(repo, 'tools/own.ts', 'const a = 100;\n');
  write(repo, 'tools/same.ts', 'export const word = "My-Repo"'); // laid out another way
  const diff = (...args: string[]): string =>
    run(ROOT, 'template-diff.ts', '--repo', repo, '--template', template, ...args);
  assert.match(diff(), /behind\n {2}tools\/old\.ts\n\nchanged\n {2}tools\/own\.ts\n\nmissing\n {2}tools\/new\.ts\n/);
  assert.match(diff(), /My-Repo: 1 the same, 1 behind, 1 changed here, 1 missing\./);
  diff('--take', 'tools/old.ts');
  assert.equal(read(repo, 'tools/old.ts'), "const repo = 'My-Repo'; // fixed\n");
});

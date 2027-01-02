// Every job in the workflows has a time limit, so a stuck one stops after minutes and not after GitHub's 6 hours
// (.claude/rules/workflows.md). Run with `npm test`.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

const ROOT = path.join(import.meta.dirname, '..');
/** The repo's own, and in the template those of its parts. */
const files = ['.github/workflows/*.{yml,yaml}', 'parts/*/files/.github/workflows/*.{yml,yaml}'].flatMap((glob) =>
  fs.globSync(glob, { cwd: ROOT }),
);

for (const file of files) {
  test(`${file.replaceAll('\\', '/')}: every job has a time limit`, () => {
    const text = fs.readFileSync(path.join(ROOT, file), 'utf8').replaceAll('\r\n', '\n');
    const [, ...jobs] = (text.split(/^jobs:.*\n/m)[1] ?? '').split(/^ {2}(?=[\w-]+:)/m);
    assert.ok(jobs.length, 'no jobs found');
    for (const job of jobs) {
      // A job that runs another workflow can't have one: the jobs over there do.
      assert.match(job, /^ {4}(timeout-minutes|uses): /m, `"${job.split(':')[0]}" has no timeout-minutes`);
    }
  });
}

// Its owner can move a version number to other code; a commit stays what it is (docs/SECURITY-STANDARD.md in the template).
test("an action that isn't GitHub's or Deovandski's is used by its full commit", () => {
  for (const file of files) {
    const text = fs.readFileSync(path.join(ROOT, file), 'utf8');
    for (const [, action] of text.matchAll(/^\s*(?:- )?uses: *["']?([^\s"'#]+)/gm)) {
      if (/^(\.|actions\/|github\/|Deovandski\/)/i.test(action)) continue;
      assert.match(action, /@[0-9a-f]{40}$/, `${file} uses ${action}: write its commit, with the version in a comment`);
    }
  }
});

// A job that has to write asks for it itself, so the others (npm ci runs other people's code) can't.
for (const file of files) {
  test(`${file.replaceAll('\\', '/')}: may only read, unless a job asks for more`, () => {
    const text = fs.readFileSync(path.join(ROOT, file), 'utf8').replaceAll('\r\n', '\n');
    const top = /^permissions:.*\n(?:[ #].*\n|\n)*/m.exec(text)?.[0];
    assert.ok(top, 'no permissions at the top of the file');
    assert.doesNotMatch(top.replaceAll(/#.*/g, ''), /write/, 'move this to the job that writes');
  });
}

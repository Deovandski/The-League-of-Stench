// The translations: what counts as the same English, and that every stored one can still be found. Run with `npm test`.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';
import { languages, norm, segHash } from './i18n.ts';

const STORE = path.join(import.meta.dirname, '..', 'content', 'i18n');

test('spaces, quote style and generated style ids leave a hash alone; a word changes it', () => {
  const hash = segHash('Don\'t <b>stop</b> "now"');
  assert.equal(segHash('Don’t  <b>stop</b>\n “now” '), hash);
  assert.equal(segHash('Don\'t <b data-astro-cid-abc123="">stop</b> "now"'), hash);
  assert.notEqual(segHash('Don\'t <b>go</b> "now"'), hash);
  assert.equal(norm(' a \n b '), 'a b');
});

test('every language has its name, its banner and its glossary', () => {
  assert.ok(
    languages().length ||
      !JSON.parse(fs.readFileSync(path.join(STORE, '../../site.config.json'), 'utf8')).languages.length,
  );
  for (const code of languages()) {
    const meta = JSON.parse(fs.readFileSync(path.join(STORE, code, 'meta.json'), 'utf8')) as Record<string, string>;
    assert.ok(meta.name && meta.banner, `${code}/meta.json`);
    assert.ok(fs.existsSync(path.join(STORE, code, 'glossary.json')), `${code}/glossary.json`);
  }
});

test('stored translations are under the hash of their English, in order', () => {
  for (const code of languages()) {
    const files = (fs.readdirSync(path.join(STORE, code), { recursive: true }) as string[])
      .map((f) => f.replaceAll('\\', '/'))
      .filter((f) => f === '_shared.json' || /^pages\/.*\.json$/.test(f));
    for (const file of files) {
      const stored = JSON.parse(fs.readFileSync(path.join(STORE, code, file), 'utf8')) as Record<
        string,
        { en: string }
      >;
      const keys = Object.keys(stored);
      for (const key of keys) assert.equal(segHash(stored[key].en), key, `${code}/${file}: npm run i18n -- rehash`);
      // In the order `apply` writes them, so two pull requests seldom touch the same lines.
      assert.deepEqual(
        keys,
        keys.toSorted((a, b) => a.localeCompare(b)),
        `${code}/${file}`,
      );
    }
  }
});

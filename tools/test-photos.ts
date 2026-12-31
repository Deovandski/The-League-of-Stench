// The two photo tools on made-up pictures in the temp folder: no location gets through, and big photos shrink. Run with
// `npm test`.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, test } from 'node:test';
import sharp, { type Sharp } from 'sharp';

const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'photos-'));
after(() => fs.rmSync(temp, { recursive: true, force: true, maxRetries: 5 }));

/** Runs a tool on one file. Gives back its exit code and everything it said. */
function run(tool: string, ...args: string[]): { code: number | null; said: string } {
  const r = spawnSync(process.execPath, [path.join(import.meta.dirname, tool), ...args], { encoding: 'utf8' });
  return { code: r.status, said: r.stdout + r.stderr };
}
const PLACE = { IFD0: { Make: 'Phone' }, IFD3: { GPSLatitudeRef: 'N', GPSLatitude: '44/1 58/1 0/1' } };
const picture = (width = 40, height = 30): Sharp =>
  sharp({ create: { width, height, channels: 3, background: '#357' } });
const save = (name: string, content: Buffer | string): string => {
  const file = path.join(temp, name);
  fs.writeFileSync(file, content);
  return file;
};

for (const kind of ['jpeg', 'png', 'webp', 'avif'] as const) {
  test(`a location in a ${kind} is found, then removed, and the picture stays the same`, async () => {
    const file = save(`海.${kind}`, await picture().withExif(PLACE).toFormat(kind).toBuffer());
    const size = fs.statSync(file).size;
    const before = await sharp(fs.readFileSync(file)).raw().toBuffer();
    assert.equal(run('strip-gps.ts', '--check', file).code, 1);
    assert.equal(run('strip-gps.ts', file).code, 0);
    assert.equal(run('strip-gps.ts', '--check', file).code, 0);
    assert.equal(fs.statSync(file).size, size);
    assert.ok((await sharp(fs.readFileSync(file)).raw().toBuffer()).equals(before));
    assert.ok(fs.readFileSync(file).includes('Phone'), 'the rest of what the phone wrote is still there');
  });
}

test('a location written as text (XMP) goes too', () => {
  const file = save('map.svg', '<svg xmlns="http://www.w3.org/2000/svg"><x exif:GPSLatitude="44,58N" a="1"/></svg>');
  assert.equal(run('strip-gps.ts', '--check', file).code, 1);
  assert.equal(run('strip-gps.ts', file).code, 0);
  assert.doesNotMatch(fs.readFileSync(file, 'utf8'), /GPS|44,58/);
});

test('what cannot be stripped safely is named, and fails', () => {
  const file = save('odd.jpg', Buffer.from('exif:GPSLatitude="44,58N"', 'utf16le'));
  const { code, said } = run('strip-gps.ts', file);
  assert.equal(code, 1);
  assert.match(said, /can't be stripped.*odd\.jpg/);
});

test('a picture without a location is left alone', async () => {
  const file = save('plain.png', await picture().png().toBuffer());
  const before = fs.readFileSync(file);
  assert.equal(run('strip-gps.ts', file).code, 0);
  assert.ok(fs.readFileSync(file).equals(before));
});

test('a photo over 2400 px shrinks to it, upright; a small one stays as it is', async () => {
  const big = save('big.jpg', await picture(3000, 1000).withMetadata({ orientation: 6 }).jpeg().toBuffer());
  const small = save('small.jpg', await picture(300, 100).jpeg().toBuffer());
  const before = fs.readFileSync(small);
  assert.equal(run('photos-resize.ts', '--check', big, small).code, 1);
  assert.equal(run('photos-resize.ts', big, small).code, 0);
  const { width, height, orientation } = await sharp(fs.readFileSync(big)).metadata();
  assert.deepEqual([width, height, orientation], [800, 2400, 1]);
  assert.ok(fs.readFileSync(small).equals(before));
  assert.equal(run('photos-resize.ts', '--check', big, small).code, 0);
});

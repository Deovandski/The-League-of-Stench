// Shrinks photos that are bigger than the site ever shows them, in place: a phone photo is 4000 px wide, and the photo
// viewer's biggest copy is about 1800. This keeps 2400 px on the long side.
//
//   npm run photos:resize                      every JPEG over 2400 px in src/, public/ and content/
//   npm run photos:resize -- <file or folder>  only those (an author's originals are never touched unless named here)
//   npm run photos:resize -- --check           changes nothing: lists them, and exits 1 if there are any
//
// JPEG stays JPEG (quality 88) and keeps its date taken; the picture is turned upright. PNGs (screenshots, pixel art) are
// left alone: resizing would blur them. Run it before `npm run photos:strip-gps`, and both before committing a photo:
// git keeps the big copy too. From Deovandski/Deovandski (scripts/photos-resize.mjs).
import fs from 'node:fs';
import path from 'node:path';
import sharp from 'sharp';

const ROOT = path.join(import.meta.dirname, '..');
const MAX = 2400;
const args = process.argv.slice(2);
const check = args.includes('--check');
const named = args.filter((a) => !a.startsWith('--')).map((a) => path.resolve(a));
const places = named.length ? named : ['src', 'public', 'content'].map((d) => path.join(ROOT, d));

// Windows won't let a file be overwritten while it's open, and sharp keeps files it read open. So each photo is read into
// memory first, and sharp only sees that copy.
sharp.cache(false);

const photos = places
  .filter((p) => named.length || fs.existsSync(p))
  .flatMap((p) =>
    fs.statSync(p).isDirectory()
      ? (fs.readdirSync(p, { recursive: true }) as string[]).map((f) => path.join(p, f))
      : [p],
  )
  .filter((f) => /\.jpe?g$/i.test(f))
  .sort();

const mb = (bytes: number): string => `${(bytes / 1e6).toFixed(1)} MB`;
let count = 0;
let failed = 0;
for (const file of photos) {
  const input = fs.readFileSync(file);
  const { width = 0, height = 0 } = await sharp(input).metadata();
  if (Math.max(width, height) <= MAX) continue;
  const name = path.relative(process.cwd(), file);
  count++;
  if (check) {
    console.log(`${name}: ${width} x ${height}, ${mb(input.length)}`);
    continue;
  }
  const output = await sharp(input)
    .rotate() // turned the way its EXIF says, so the note below says "upright"
    .resize({ width: MAX, height: MAX, fit: 'inside' })
    .keepExif()
    .withExifMerge({ IFD0: { Orientation: '1' } })
    .jpeg({ quality: 88, mozjpeg: true })
    .toBuffer();
  try {
    fs.writeFileSync(file, output);
    console.log(`${name}: ${mb(input.length)} -> ${mb(output.length)}`);
  } catch (e) {
    failed++; // still open somewhere: leave it as it was, say so, carry on
    console.error(`${name}: couldn't be written, left as it was (${(e as NodeJS.ErrnoException).code})`);
  }
}
if (!count) console.log(`No photo over ${MAX} px.`);
else if (check) console.log(`${count} over ${MAX} px. Run npm run photos:resize.`);
else console.log(`${count - failed} resized. Now run npm run photos:strip-gps.`);
if (failed || (check && count)) process.exitCode = 1;

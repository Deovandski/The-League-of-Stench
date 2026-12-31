// Takes the picture a shared link shows: opens tools/link-preview.html in Chrome and saves it as LINK_PREVIEW's file in
// public/ (src/lib/site.ts), 1200 x 630.
//
//   npm run link-preview
//   CHROME=/path/to/chrome npm run link-preview      when it doesn't find Chrome or Chromium by itself
//
// The page can use anything under tools/, src/ and public/ (a font, a picture of the project), with links like
// ../public/icon.svg. Shared links keep the old picture for a while: give a changed picture a new name in LINK_PREVIEW
// and delete the old file, so every app fetches the new one; LinkedIn's Post Inspector refreshes a page.
// From Wizard-Deo-Solutions (tools/link-preview.ts).
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import type { AddressInfo } from 'node:net';
import os from 'node:os';
import path from 'node:path';
import sharp from 'sharp';

const ROOT = path.join(import.meta.dirname, '..');
const MAX_KB = 300; // WhatsApp skips bigger ones
const TYPES: Record<string, string> = {
  '.css': 'text/css',
  '.html': 'text/html',
  '.jpg': 'image/jpeg',
  '.otf': 'font/otf',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.webp': 'image/webp',
  '.woff2': 'font/woff2',
};

// site.ts imports the site's settings the way Astro reads them, and Node can too.
const { LINK_PREVIEW } = await import('../src/lib/site.ts');
const out = path.join(ROOT, 'public', LINK_PREVIEW.src);

const chrome = [
  process.env.CHROME,
  'google-chrome',
  'chromium',
  'chromium-browser',
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
].find((c) => c && (/[\\/]/.test(c) ? fs.existsSync(c) : spawnSync(c, ['--version']).status === 0));
if (!chrome) throw new Error('No Chrome found. Say where it is: CHROME=/path/to/chrome npm run link-preview');

const server = http.createServer((req, res) => {
  const asked = path.normalize(decodeURIComponent(new URL(req.url ?? '/', 'http://localhost').pathname));
  const file = path.join(ROOT, asked);
  const type = TYPES[path.extname(file)];
  if (!type || !/^[\\/](tools|src|public)[\\/]/.test(asked) || !fs.existsSync(file)) {
    res.writeHead(404).end();
    return;
  }
  res.writeHead(200, { 'Content-Type': type }).end(fs.readFileSync(file));
});
await new Promise<void>((done) => server.listen(0, '127.0.0.1', done));
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'link-preview-'));
const shot = path.join(temp, 'shot.png');
try {
  // Taken at twice the size, then made smaller, so the edges are smooth.
  const args = [
    '--headless',
    '--hide-scrollbars',
    '--force-device-scale-factor=2',
    '--window-size=1200,630',
    '--virtual-time-budget=5000',
    `--user-data-dir=${path.join(temp, 'profile')}`,
    `--screenshot=${shot}`,
  ];
  if (process.getuid?.() === 0) args.push('--no-sandbox'); // Chrome refuses to start as root without it
  const page = `http://127.0.0.1:${(server.address() as AddressInfo).port}/tools/link-preview.html`;
  const code = await new Promise((done, fail) =>
    spawn(chrome, [...args, page], { stdio: 'ignore' })
      .on('error', fail)
      .on('exit', done),
  );
  if (code !== 0 || !fs.existsSync(shot)) throw new Error(`Chrome took no picture (exit code ${code}).`);
  await sharp(shot).resize(1200, 630).jpeg({ quality: 84, mozjpeg: true }).toFile(out);
} finally {
  server.close();
  fs.rmSync(temp, { recursive: true, force: true, maxRetries: 5 });
}
const kb = Math.round(fs.statSync(out).size / 1024);
console.log(`public/${LINK_PREVIEW.src}: ${kb} KB`);
if (kb > MAX_KB) {
  console.error(`Over ${MAX_KB} KB: WhatsApp would skip it.`);
  process.exitCode = 1;
}

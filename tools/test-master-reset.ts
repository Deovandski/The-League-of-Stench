// Master reset removes the site's own names, and a page that saves as it closes can't bring them back. Run with
// `npm test`.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parseHTML } from 'linkedom';
import { prepare } from '../src/components/reusable/master-reset.ts';

/** As much of the browser's Storage as the reset uses. Its names are its own properties, as in a browser. */
class FakeStorage {
  [name: string]: unknown;
  getItem(name: string): string | null {
    return Object.hasOwn(this, name) ? String(this[name]) : null;
  }
  setItem(name: string, value: string): void {
    this[name] = value;
  }
  removeItem(name: string): void {
    delete this[name];
  }
}

test('nothing is saved again after a master reset', async () => {
  const { document } = parseHTML(`<div data-master-reset="site-a site-b" data-scope="/site/" data-caches="">
    <p class="master-reset__said"></p><button class="master-reset__yes"></button></div>`);
  const local = new FakeStorage(),
    session = new FakeStorage();
  const save = () => local.setItem('site-a-game', 'level 9');
  save();
  local.setItem('site-b', 'settings');
  local.setItem('other-site', 'stays');
  session.setItem('site-a-tab', '1');

  let opened = '';
  const leave = (address: string) => {
    save(); // as the page closes
    opened = address;
  };
  const fakes = {
    document,
    Storage: FakeStorage,
    localStorage: local,
    sessionStorage: session,
    location: { href: 'https://example.com/site/page/', replace: leave },
    navigator: { onLine: true },
    window: {},
  };
  for (const [name, value] of Object.entries(fakes))
    Object.defineProperty(globalThis, name, { value, configurable: true });

  prepare(document.querySelector('div') as unknown as HTMLElement);
  await (document.querySelector('.master-reset__yes') as unknown as { onclick: () => Promise<void> }).onclick();

  assert.equal(opened, 'https://example.com/site/');
  assert.deepEqual(Object.keys(local), ['other-site']);
  assert.deepEqual(Object.keys(session), []);
});

// What MasterReset.astro does once its button is pressed. In a file of its own, so a visitor who never presses it
// doesn't download it. What it's for and its options are at the top of MasterReset.astro.

/** The names in a storage that are the site's own. */
const names = (store: Storage, prefixes: string[]): string[] =>
  Object.keys(store).filter((k) => prefixes.some((p) => k.startsWith(p)));

/** Downloads what is under a name in local storage, and returns the file's name. */
function copy(key: string, file: string): string {
  const d = new Date(),
    two = (n: number) => String(n).padStart(2, '0');
  const name = `${file}-${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())}-${two(d.getHours())}${two(d.getMinutes())}.json`;
  let text = localStorage.getItem(key) ?? '';
  try {
    text = JSON.stringify(JSON.parse(text), null, 1) + '\n';
  } catch {
    /* damaged: as it is */
  }
  const link = document.createElement('a');
  link.href = URL.createObjectURL(new Blob([text], { type: 'application/json' }));
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 10_000);
  return name;
}

/** Removes everything: the worker first, so it saves nothing more. */
async function wipe(prefixes: string[], scope: string, files: string): Promise<void> {
  if ('serviceWorker' in navigator)
    for (const r of await navigator.serviceWorker.getRegistrations()) if (r.scope === scope) await r.unregister();
  if (files && 'caches' in window) for (const c of await caches.keys()) if (c.startsWith(files)) await caches.delete(c);
  for (const store of [localStorage, sessionStorage]) for (const k of names(store, prefixes)) store.removeItem(k);
  // Tells the other tabs (the "storage" event in MasterReset.astro), and leaves nothing behind.
  localStorage.setItem(`${prefixes[0]}reset`, '1');
  localStorage.removeItem(`${prefixes[0]}reset`);
  // Some games save as the page closes, which would bring their old save back.
  Storage.prototype.setItem = () => {};
}

/** Gets the question ready: a button for each piece of work that is there now. */
export function prepare(box: HTMLElement): void {
  const { masterReset = '', caches: files = '' } = box.dataset,
    prefixes = masterReset.split(' '),
    scope = new URL(box.dataset.scope!, location.href).href;
  const work = box.querySelector<HTMLElement>('.master-reset__work'), // only there when the site named some
    said = box.querySelector<HTMLElement>('.master-reset__said')!,
    yes = box.querySelector<HTMLButtonElement>('.master-reset__yes')!;
  /** One of the messages the page has ready, in its own language. */
  const say = (what: string): string => box.querySelector(`[data-say="${what}"]`)!.textContent!;
  let all: string[] = [];
  try {
    all = names(localStorage, prefixes).sort();
  } catch {
    /* storage is off, so nothing is kept */
  }
  work?.querySelectorAll('[data-copy]').forEach((b) => b.remove());
  for (const b of work?.querySelectorAll<HTMLButtonElement>('[data-key]') ?? [])
    for (const key of all.filter((k) => k === b.dataset.key || k.startsWith(`${b.dataset.key}-`))) {
      const more = key.slice(b.dataset.key!.length),
        one = b.cloneNode(true) as HTMLButtonElement;
      delete one.dataset.key;
      one.dataset.copy = key;
      one.hidden = false;
      if (more) one.textContent += ` (${more.slice(1).replaceAll('-', ' ')})`;
      one.addEventListener('click', () => {
        said.textContent = say('saved').replace('{file}', copy(key, b.dataset.file! + more));
      });
      work!.append(one);
    }
  if (work) work.hidden = !work.querySelector('[data-copy]');
  yes.onclick = async () => {
    if (!navigator.onLine) {
      said.textContent = say('offline');
      return;
    }
    yes.disabled = true;
    try {
      await wipe(prefixes, scope, files);
      location.replace(scope);
    } catch {
      said.textContent = say('failed');
      yes.disabled = false;
    }
  };
}

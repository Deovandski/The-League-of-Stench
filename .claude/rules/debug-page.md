---
paths:
  - "src/pages/debug.astro"
  - "src/scripts/debug.ts"
  - "src/components/reusable/TerminalScreen.astro"
  - "tools/stats.ts"
---
# Stats for nerds (/debug/)

| You want to… | Do this |
|---|---|
| Show a build fact on the debug page | Add it to `tools/stats.ts` (it ends up in `stats.json`), then a line in `src/pages/debug.astro` and a `set()` in `src/scripts/debug.ts`. |

`src/pages/debug.astro` (#19): the header and footer stay, the page turns black, and a terminal (`src/components/reusable/TerminalScreen.astro`) types out, fast and one character at a time, green with amber section headings: **Code** (repository, build, branch, commit, pull request, workflow run, tool versions), **Site** (pages, files and size, languages, offline worker), **Runtime** (browser, CPU, memory, storage, cookies, screen, GPU, battery, time zone, live clock, uptime and frame rate), **Network** (connection, protocol, CDN headers, ping), **Performance** (page timings, paints, layout shift), **Saves** (everything the site keeps in this browser, from `src/lib/saves.ts`) and **Languages** (every language, % translated, pages indexed).
- **Build facts come from `stats.json`**, written by `tools/stats.ts` at the end of `npm run build` (after `tools/llms.ts`), so the browser never works them out. Commit, branch, pull request and repository are left out when the repo is private. The translation numbers come from `languageStats()` in `tools/i18n.ts`, the same counting as `npm run i18n -- status`.
- **Browser facts** are read by `src/scripts/debug.ts`, which fills every `[data-v]` value and then starts the typing. It saves nothing and sends nothing (it fetches `stats.json`, plus three timed HEAD requests for Ping). A browser that doesn't share something shows "n/a".
- **To add a line:** add `['Label', 'key']` to the section in `debug.astro`, then `set('key', value)` in `debug.ts`. Words the script writes go in `.debug-words` on the page.
- **Not indexed:** `<Base noindex>` adds `<meta name="robots" content="noindex, nofollow">`, and `tools/llms.ts` leaves noindex pages out of `sitemap.xml` and `llms.txt`. The terminal is `translate="no"` (it's machine output); the page's title and description are translated.

---
paths:
  - "content/i18n/**"
  - "site.config.json"
  - "src/scripts/**"
  - "src/styles/**"
  - "tools/i18n.ts"
---
# Translations

The website is also published at `/zh/`, `/ja/`, `/pt/`, `/es/`, `/ar/`, `/ko/`, `/ms/`, `/th/`, `/de/`, `/vi/`, `/it/`, `/fr/`, `/hi/` and `/id/`, the same way as HusbandOutWorld (HusbandOutWorld#50), the Deovandski site (Deovandski#87) and vraki-windows (vraki-windows#2). Translations are written ahead of time by Claude and committed in `content/i18n/<lang>/` (not to be confused with `src/content/`, which holds English content collections). `tools/i18n.ts` translates the **built** pages, so pages, components and collections need nothing special. See the top of [tools/i18n.ts](../../tools/i18n.ts) for how it works.
- **Translate only what changed.** Every segment is stored under a hash of its English, so unchanged English is never translated again. Never re-translate segments that already have a translation, and never "improve" one unless the author asks.
- **Astro's generated style ids don't count.** `data-astro-cid-…` is left out of a segment's hash and put back at build time, so moving a component or updating Astro keeps every translation (#58).
- **The loop:** `npx astro build`, then `npm run i18n -- status`, then for each language `npm run i18n --silent -- todo --lang ja > work.json` (add `--page notes/` or `--max-words 6000` to split a big batch). Fill in each item's `"t"`, then `npm run i18n -- apply work.json`. `npm run build` and `npm run preview` to check the pages. `npm run i18n -- prune` drops translations whose English is gone; `rehash` re-keys them after a find/replace that touched the English.
- **When to translate:** not on every commit. English changes never wait for translations (untranslated segments show in English, marked `lang="en"`; CI reports the gap and never blocks). Translate in batches, after a change merges or when asked. Each batch is its own PR; a small site can do every language in one PR, a big one goes one language (or one section) per PR.
- **Keep the HTML exactly.** Translate the visible text (and alt/title/aria-label text, plus the photo viewer's data-alt/data-date-label) only. Every tag, link and attribute in `"en"` must appear unchanged in `"t"` (`apply` warns when they differ). Don't translate URLs, file names, code, product names or `#HusbandOutWorld`.
- **Names are written by sound, never translated** (the author's rule): katakana in Japanese; the closest-sounding spelling in Chinese, Korean, Arabic, Thai and Hindi; unchanged in the Latin-script languages. Follow and extend `content/i18n/<lang>/glossary.json`, and keep spellings in step with HusbandOutWorld's glossaries so the series reads the same everywhere. Real people (Deovandski, Mitsukiven, Feiourm) and *A Husband Out of This World* stay in Latin letters.
- **Variants:** Simplified Chinese, Brazilian Portuguese, Spain Spanish, Malaysian Malay, German (Germany, informal *du*), French (France), standard Indonesian, standard Hindi. Arabic is right to left (`dir="rtl"`); fix anything placed with left/right in the RTL block of `src/styles/site.css`.
- **Anything that must not be translated** gets `translate="no"`: Vraki-typeface text, sample input/output, dates, names in a brand or logo.
- **Text a script shows** (button labels, status messages, tooltips) lives in the page: `<span data-k="key">English</span>` in the `ui-strings` slot of `<Base>`, read with `t("key")` from `src/scripts/i18n.ts`. Never hard-code visible English in TypeScript.
- **The banner** on translated pages comes from `content/i18n/<lang>/meta.json`: "AI-Translated to <language> from Original work by Deovandski". Repos with more authors list them, like HusbandOutWorld does.
- A language is offered to search engines (`hreflang`) and to the browser-language auto-select only once a page is 90% translated (`INDEX_COVERAGE` in tools/i18n.ts).
- **Adding a language:** create `content/i18n/<code>/meta.json` and `glossary.json` (copy another language's), add the code to `site.config.json`, then run the loop. Requests come in through the "Add a language" issue form, which the Settings menu's "Want a language added?" link opens.
- `npm run dev` shows English only, live. Translated pages exist only after `npm run build`.

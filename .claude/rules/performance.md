---
paths:
  - "src/**"
  - "public/sw.js"
  - "perf-budget.json"
  - "tools/perf-budget.ts"
---
# Performance

Every repo starts from this template, and whatever a page does at load, every visitor pays for, in all 15 languages.
`npm run perf` (`tools/perf-budget.ts`) measures each built page against `perf-budget.json` (HTML, blocking CSS, JS at
load, eager images); CI and the Website workflow write its table into the run's summary and warn when a page is over.
Run it after `npm run build` and before opening a PR. The same rules as the Deovandski site's:
- **Nothing heavy at load that a visitor hasn't opened.** A library only one part of a page needs (a map, confetti, a
  chart) is loaded with `import()` when it opens, never with a top-level `import`.
- **Games start when they're on screen.** A game's first round, its photos and its sounds wait for the first time its
  root is visible (an `IntersectionObserver`). Never start one at page load.
- **Nothing ticks for a hidden screen.** A timer or animation loop may keep its state, but it only writes to the page
  while the element is on screen (`if (!root.offsetParent) return`). A `requestAnimationFrame` loop runs only while
  something moves. Don't add scroll or resize listeners for layout: use CSS, or a `ResizeObserver` when something must be measured (NavMenu measures its links that way; it only runs when a size actually changes).
- **Pictures:** every `<img>` outside the first screen gets `loading="lazy"` (Astro's `<Image>` does it by default).
  Copy an image with `document.createElement('img')`, setting `loading` before `src`; `cloneNode` downloads at once.
- **Data:** more than a few KB of JSON doesn't go in an HTML attribute (it's copied into every language). Serve it from
  `src/pages/*.json.ts` and fetch it when needed.
- **Fonts:** a web font's faces each get a `unicode-range`, so a page only downloads the scripts it uses. The template
  uses system fonts and downloads none.
- **Shared pieces:** the loading screen, the offline worker, the photo viewer, the terminal screen and NavMenu are in
  several of Deo's repos. A performance fix in one goes to the others too (say which in the PR).
- **Raise a budget only on purpose,** in the same PR, saying why. A page over budget is a finding in review.

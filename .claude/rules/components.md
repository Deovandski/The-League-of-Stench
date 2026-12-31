---
paths:
  - "src/components/**"
  - "src/pages/**/*.astro"
  - "src/layouts/**"
---
# Build reusable components

If a piece of UI could be useful twice, in this repo or in another of Deovandski's repos, build it as a reusable component instead of one-off code in a page. Examples: a clock, a counter or score card, a board, a gallery, a map, a picker.
- **Where:** `src/components/reusable/`, one `.astro` file each (plus a folder for any font or image it needs), with no imports from the site, listed in a README in that folder.
- **Self-contained:** everything it needs comes in as options/props or data attributes, with no reliance on page-specific code. Its styles are scoped to its own class and themed with CSS custom properties (with fallbacks). It works when used several times on one page.
- **Accessible:** text for screen readers, keyboard-friendly, and it respects `prefers-reduced-motion`.
- **Documented:** a comment at the top with a usage example and its options, plus a row in the list of reusable components.
- **Look in the other repos before you build:** whenever a task needs UI that could be a shared component (or a ticket asks for something another site already has), check Deovandski's other repos *before* writing anything. The same rule is in all of them, so each has a `src/components/reusable/` folder (or similar) with a README listing what's there:
  - **Deovandski/Deovandski** (deovandski.com) has by far the biggest set, about 40: boards, clocks, meters, games, galleries, maps, menus, charts, `InstallApp`, `PhotoViewer`, `FastTab`, `PillSwitch`, `LinksMenu`, `YouTube`, `QrCode` and more. Read its `src/components/reusable/README.md` first.
  - **HusbandOutWorld**, **Vraki-West-March-Campaign-D-D**, **sinoi-the-fisherman** and **vraki-windows** have their own, and this template has the ones every new site starts with.
  - **vraki-atlas** has the ones for maps and tools: `ModelViewer` (a 3D model to turn round), `ReelPicker` (choices as cards in a window), `FlowChart`, `StatusBar`, and an editor on `pan-zoom.ts`. **Wizard-Deo-Solutions**, **The-Lenders-of-Vraki** and **Vraki-wanderer** are worth a look too.
  - The repos are public: `git clone --depth 1 https://github.com/Deovandski/<repo>` (read only) is enough to look and copy.
  - Copy and adapt an existing component instead of starting over. Say where it came from in its top comment, its README row and the PR, and if you fix a bug in a copy, say in the PR that the original needs the same fix.
  - If nothing fits, build it here to the rules above, so the other repos can copy it later.
- **Extract when you touch it:** when you change one-off UI that fits this rule, pull it out into a reusable component in the same PR.

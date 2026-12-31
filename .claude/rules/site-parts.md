---
paths:
  - "src/components/**"
  - "src/layouts/**"
  - "src/lib/**"
  - "src/pages/404.astro"
  - "src/scripts/settings.ts"
  - "src/styles/**"
  - "tools/link-preview*"
---
# The parts every page has: menu, Settings, loading screen, link preview, missing page

| You want to… | Do this |
|---|---|
| Change the header menu | The header menu is `NavMenu` (`src/components/reusable/NavMenu.astro`, from Deovandski/Deovandski, the standard for every site): a row of pills while the links fit, one drop-down button when they don't. It measures itself (no fixed breakpoint), so a narrow window, a long language or one link too many switches it, and it never wraps onto a second row; without JavaScript, 640px and narrower get the drop-down. Give it the room it may use (`flex: 1 1 0; min-width: 0` on `.site-nav`, already in `site.css`). Its links are `NAV` in `src/lib/site.ts`; the page you're on is filled in (`isCurrent`), and a page that isn't in `NAV` shows "Menu". An empty `NAV` shows no menu at all. Theme it with the `--nav-*` variables on `.site-nav` in `site.css`. |
| Change what a shared link shows (LinkedIn, WhatsApp, Discord…) | The picture: `public/link-preview.jpg` (1200 × 630, under 300 KB), made from `tools/link-preview.html` with `npm run link-preview`; the template's is a placeholder, so **every new repo makes its own**. Its description: `LINK_PREVIEW` in `src/lib/site.ts`. The title and text are each page's own. A page with its own picture passes `image={{ src: 'x.jpg', alt: '…' }}` to `<Base>`. The tags are in `Base.astro`. |
| Change the loading screen | The character and the bubble's words: `src/lib/loader.ts` (the one source). The component is `src/components/reusable/PixelLoader.astro`, first in `<body>` in `Base.astro`; its colour is `--loader-bg` in `site.css`. A new character must come from the author's art or say-so; new words need the translation loop. |
| Greet a first-time visitor | Write the words in `src/lib/welcome.ts` (they are the author's: don't make them up). A small window then opens once per browser (`WelcomeDialog`, from vraki-atlas), and the build asks you to name its key in PRIVACY.md. It's off while it has no words. |
| Change the page for a missing address | `src/pages/404.astro`: pixel Deo shrugging (`ShrugDeo`, from Deovandski/Deovandski) and the way home. GitHub Pages serves this one English file for every address that doesn't exist, so link with `url()` only. `tools/i18n.ts` writes `/<lang>/404.html` too, and the page swaps those words in for an address inside a language once it's 90% translated. |

## Website settings
The gear (top right, `src/components/Gear.astro`) opens Settings (`src/components/SettingsDialog.astro`): Language, "Want a language added?" and Text size, as on husbandoutworld.com, then **App**: the Install app button (`src/components/reusable/InstallApp.astro`, from Deovandski/Deovandski, #17). It shows only when the browser can install the site; otherwise it says how (links opened inside WhatsApp, Instagram or Gmail can't install), and inside the installed app it says so. Under it, **inside the installed app only**, comes **Share this page** (`src/components/reusable/SharePage.astro`, from Deovandski/Deovandski, #27): the device's share sheet with the page's title and its address as it is right now, or, where there's no share sheet, it copies the address ("Link copied. Paste it anywhere."), and shows it if the clipboard is refused. The installed app has no address bar, so this is how a page gets passed on. Both save nothing and send nothing. Last comes **Stats for nerds**: a black DEBUG button (green text) that opens `/debug/` (see [debug-page.md](debug-page.md)), and **Master reset** (`src/components/reusable/MasterReset.astro`, from vraki-atlas): it removes everything the site keeps in the browser, after asking, and a page that saves as it closes can't bring its save back. Work people make that only their browser has goes in its `work` option, so they can save a copy first. The × at the top right closes the dialog (there is no Done button), and so does Esc. `src/scripts/settings.ts` saves the choices in `localStorage` under `The-League-of-Stench-site` (`lang`, `size`); the inline script in `Base.astro` applies them before the page paints. Text size scales every font size through `--scale` (17px = 1). Add more settings (theme, a Vraki mode, …) to the same dialog and the same storage key, and list them in PRIVACY.md.

## What the browser saves
Everything the site saves in the browser is in one list, `SAVES` in `src/lib/saves.ts` (from Deovandski/Deovandski): Settings, and later a game's progress or a best score. `/debug/` shows each one, and **the build stops while a key in the list isn't named in PRIVACY.md**. Adding a save means a line in both.
- It goes in the browser's local storage, never in a cookie, and is never sent anywhere.
- **Its key starts with `STORAGE_KEY`** (`The-League-of-Stench-site-best-score`), because Master reset removes whatever does and leaves the author's other sites at the same address alone. The build checks this too.
- One key per part of the site. More settings go in the Settings key, not in a new one.

## The privacy page
`/privacy/` (`src/pages/privacy.astro`) shows PRIVACY.md itself, so the site and GitHub say the same. Change the words there, never in a page. Its address is given to app stores and shown in the footer, so it doesn't change.

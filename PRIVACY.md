# Privacy

## The website

The website at https://deovandski.github.io/The-League-of-Stench/ has no cookies, no analytics and no ads. Everything on it runs in your browser; nothing you type is sent anywhere. The site is hosted on GitHub Pages, so [GitHub](https://docs.github.com/site-policy/privacy-policies/github-general-privacy-statement) sees your IP address when it sends you the page.

The Settings menu (the gear, top right) saves your Language and Text size choices in your browser's local storage, under the key `The-League-of-Stench-site`, so they are remembered next time. They never leave your device; clearing the site's data removes them.

**Offline copies.** So the site (and the app, if you install it) opens without a connection, a service worker saves copies of the home page and of every page you open, with their styles, scripts and fonts, in your browser's Cache Storage. Images and anything from other websites are never saved. The copies stay on your device and are never sent anywhere; clearing the site's data removes them.

**Master reset.** Settings › **Master reset** removes everything above from the browser at once: your settings and the offline copies. It asks first. Your progress in the game stays: Settings › Clear my saves in the game removes that. It touches nothing that Deovandski's other websites saved, and nothing is sent anywhere.

**Stats for nerds.** The debug page (Settings › DEBUG, `/debug/`) shows what your browser tells the page about itself: browser and device, screen, storage use, connection, page timings. It reads this only to show it to you on that page. Nothing is saved and nothing is sent anywhere; the page only asks this website for its build file (`stats.json`) and times three small requests to it.

The website is also offered in other languages. Those versions were translated ahead of time by AI (Claude) from the English original and say so in a banner at the top.

## The game

The game (at `/play/`, or installed as an app) sends nothing anywhere: no account, no analytics, no ads. It saves your progress on your device, in this browser's own storage for the site (IndexedDB), in a file called `league_save.json`: the best score in each minigame, your best run, how many runs you finished, whether you beat the boss, which minigames you've played, the last hero you picked, your sound setting (Off, Quiet or Loud) and the language you picked in its Settings. Nothing else, and nothing about you. **Settings › Clear my saves** on the game's main menu wipes your scores, runs and last hero (it keeps the sound and language settings), and clearing the site's data wipes everything. Until you pick a language, the game starts in the language of the website page you came from (it reads that page's address, like `/ja/`) or your browser's language; it only reads them, on your device, and saves nothing until you pick one. To work offline, the game's own service worker saves a copy of the game's files (the page, the engine and the game data) in your browser's Cache Storage after your first visit. The copies stay on your device; clearing the site's data removes them.

Questions: open an [issue](https://github.com/Deovandski/The-League-of-Stench/issues).

Copyright (c) 2026, Deovandski Skibinski Junior.

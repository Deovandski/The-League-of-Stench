# Which game engine?

Deovandski's games are built in **Godot**, so a new one starts there unless its answers below point somewhere else. Go through the questions before writing any game code, because changing engine later means writing the game again.

Research by Deovandski and Claude, December 25, 2026, for [The Lenders of Vraki](https://github.com/Deovandski/The-Lenders-of-Vraki/blob/main/docs/white-paper/research/2026-12-25-game-engines.md), a 2D idle game. That game stayed with Godot.

## Ask these first

Ask Deovandski what the project's own notes don't answer. Write his answers down in the project, with the engine he picks and why.

1. **Where will people play it, and which place comes first?** Browser, Android, iPhone, Steam, Steam Deck, consoles.
2. **How much does the browser's first load matter?** Is the game a page people stumble on, or one they come for?
3. **Must it run well in an iPhone's browser?** That's Godot's shakiest spot.
4. **Is it 2D or 3D, and what fills the screen?** Mostly text and buttons, or mostly moving things?
5. **Which store features does it need?** Achievements, cloud saves, controllers.
6. **Which languages?** Arabic, Thai and Hindi need an engine that shapes their letters. Arabic also runs right to left.
7. **Which of his other games can it share code and builds with?** Sinoi the Fisherman and The Lenders of Vraki are both in Godot.
8. **Will it earn money, and how?** Some engines charge to sell a game, or above a yearly income.
9. **Must it build by itself in GitHub Actions?** The template's CI already does this for Godot.
10. **What would make us change our minds later?** Write it down now, so the choice isn't argued again without a reason.

## What the answers point to

| If… | Look at | Because |
| --- | --- | --- |
| It goes to the browser, phones and Steam | **Godot** | One project makes every build, it's free, and the other games' code can be reused |
| Only the browser counts, and it must open fast | **Phaser,** or plain TypeScript for something small | The lightest first load, and it fits this template's website |
| Every download must be tiny, on phones too | **Defold** | The smallest builds of the five |
| It has to go to consoles | None yet: research it first | Not looked into, beyond GameMaker asking for its Enterprise licence |
| It's a big 3D game | None yet: research it first | This comparison was for a 2D game |

## The engines compared

As of December 25, 2026. **Prices and versions change, so check them again before relying on them.**

| Engine | Browser | Phones | Steam | Cost | Language |
| --- | --- | --- | --- | --- | --- |
| **Godot** 4.7 | Yes. Heavy first download | Yes | With the [GodotSteam](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/) add-on | Free, open source | GDScript |
| **Phaser** 4 (web framework) | Its home. [345 KB compressed](https://github.com/phaserjs/phaser) | Wrapped with [Capacitor](https://www.capacitorjs.com/docs/guides/games) | Wrapped with [Electron or similar](https://www.summerengine.com/make-great-games/threejs-game-on-steam), achievements through steamworks.js | Free, open source | TypeScript or JavaScript |
| **Defold** | Very small: [0.83 MB for an empty project, against 6.68 MB for Godot](https://defold.com/product) (Defold's own figures) | Yes, also very small | With an add-on | Free | Lua |
| **Unity** 6 | Yes. [One big file that must load first](https://poki.com/blog/building-web-browser-games-2026) | Yes | With an [add-on](https://steamworks.github.io) | [Free under $200,000 a year](https://support.unity.com/hc/en-us/articles/30322080156692), then [from $2,310 a year](https://unity.com/en/products/pricing-updates) | C# |
| **GameMaker** | Yes | Yes | With [its maker's add-on](https://github.com/YoYoGames/GMEXT-Steamworks/wiki/guides) | [$99.99 once to sell a game](https://www.gamemaker.io/de/get). Its new version is [free from January 2027, still in beta](https://www.gamingonlinux.com/2026/10/gamemaker-announce-their-next-gen-runtime-gmrt-will-be-free-for-commercial-use/) | Its own, GML |

## What to know before picking Godot

- **The browser downloads about 10 MB of engine before the game itself,** compressed (measured with Godot 4.7.2). The Lenders of Vraki adds 2.8 MB. The browser game site Poki says each extra megabyte [loses "a couple percent of players"](https://poki.com/blog/building-web-browser-games-2026).
- **A smaller engine build is possible,** without 3D and other unused parts. One developer [went from 40 MB to 20 MB, and 4 MB compressed](https://forum.godotengine.org/t/wasm-de-compression-is-this-really-working-or-am-i-getting-it-wrong/71728). We haven't tried it. Keep the part that shapes letters if the game is in Arabic, Thai or Hindi.
- **iPhones:** Godot's documentation says [Safari has WebGL problems other browsers don't](https://docs.godotengine.org/fr/4.5/_sources/tutorials/export/exporting_for_web.rst.txt), and that the export without threads works very well there. So export without threads, and test on a real iPhone early. [iOS 15 couldn't open a Godot 4.7 game](https://forum.godotengine.org/t/html5-export-doesnt-work-on-ios-15-8/142529), in one report.
- **A hidden browser tab pauses the game.** A game that runs on a clock has to catch up when the tab comes back.

To start, see "Add a Godot game" in [.claude/rules/games.md](../.claude/rules/games.md).

## If the answer isn't clear

1. **Compare again for that game,** with today's prices and versions, and measure instead of guessing where you can.
2. **Recommend one, and let Deovandski decide.** His word makes it settled, not the comparison.
3. **Bring back what's new.** If the research turns up something every project should know, update this page too.

## How sure this is

Claude built and measured only the Godot game. The other engines were read about, not tried. The forum posts are single reports, and the page about Steam for web games is by a company that sells its own engine.

# The League of Stench

[![Group](https://raw.githubusercontent.com/Deovandski/The-League-of-Stench/badges/group.svg)](https://github.com/Deovandski/Repo-Badges#who-uses-it) [![Tests](https://raw.githubusercontent.com/Deovandski/The-League-of-Stench/badges/tests.svg)](https://github.com/Deovandski/The-League-of-Stench/actions/workflows/ci.yml) [![Coverage](https://raw.githubusercontent.com/Deovandski/The-League-of-Stench/badges/coverage.svg)](https://github.com/Deovandski/The-League-of-Stench/actions/workflows/ci.yml)

> [!WARNING]
> **Experimental stuff!** Deo is archiving his game dev learning in public: humble, failure-driven, and kept for good.

A vibe-coded, throwaway, simple gimmick-based game, made with Claude from a goofball story my mother and I made up when I was a kid. *A Liga da Inhaca*: a team of superheroes whose superpowers are bad smells. It's for fun (and for practising AI with my parents), not a polished product.

> The League of Stench is a goofball story my mother and I made up, and laughed over, when I was a kid. This app is just me bringing it to life.
> — Deovandski

**Play:** https://deovandski.github.io/The-League-of-Stench/play/ (landscape; turn your phone sideways) · **About:** https://deovandski.github.io/The-League-of-Stench/

## Why
Part of the point is coaching my mother and father on using AI, and polishing my own skills. My mother used Gemini to help jog her memory and write up the heroes' stories; I use Claude for the game development and to fill the gaps.

## The heroes
From the reference picture in [legacy/](legacy):

| Hero | Secret identity | Power |
|---|---|---|
| Super Bufa | Raul | The silent-but-deadly fart |
| Super Chulé | Jorge | Foot odor |
| Super Suvaco | Beto | Armpit stink |
| Super Bafo | Carlos | Bad breath |
| Super Arroto | Clara | The burp |
| Super Ramela | Afonso | Eye crust |
| Fifi | Mascote Gambá | The League's skunk mascot |

## What's here so far
- **The app:** a Godot 4.7 game, landscape only, that plays in the browser and installs as an app. Main menu → **Play** → pick your stinker (every hero idles; tap one and they do their move while their info card appears) → **Play** → a **Stink Run** (four of six minigames, then the **Mega Stink Combo** boss fight against Capitão Fragrância) or **Practice** any minigame on its own. Best scores and runs are saved in the browser. Settings has the sound (Off, Quiet, Loud), the language and "Clear my saves"; every minigame can be paused.
- **The minigames:** Soda Shake & Burp, Breath Freeze Tag, Sleepy Flick Target Practice and Room Clearer (my mother's ideas), Flex Laser Gallery and Handstand Snack Guard. Any hero can play any of them; each hero gets a bonus in their own, and Fifi runs by as a power-up.
- **The art:** every hero redrawn as a cartoon puppet from the reference picture (`tools/make_art.py`), so they can move. Sounds are synthesized (`tools/make_audio.py`).
- **The website:** Astro + TypeScript from [Deovandski-repo-template](https://github.com/Deovandski/Deovandski-repo-template), in "fart green", with the story, the heroes and a Play button. Translated into 14 languages in batches (see CLAUDE.md).
- **Languages:** the website and the game are in English and, AI-translated by Claude, Chinese, Japanese, Portuguese, Spanish, Arabic, Korean, Malay, Thai, German, Vietnamese, Italian, French, Hindi and Indonesian. The game starts in the language of the page you came from and has its own Language setting.

## Building
See [docs/BUILDING.md](docs/BUILDING.md). In short:
```sh
npm ci && npm run check && npm run build
godot --headless --path game --import
godot --headless --path game -- --scene=tests
mkdir -p _site/play && godot --headless --path game --export-release "Web" ../_site/play/index.html && python3 tools/web_postexport.py _site/play
npm run preview
```

## Layout
```
legacy/                the originals (reference picture), never edited
game/                  the Godot project: scenes/, scripts/, data/*.json, art/, audio/, fonts/, tests/
tools/make_art.py      draws the hero puppets (SVG) and the app icons
tools/make_audio.py    synthesizes the sound effects
tools/web_postexport.py finishes the web export (network-first worker, same app as the website)
tools/game_i18n.py     the game's translations (game/i18n/) and the Noto fonts for other scripts
src/                   the website (Astro)
content/i18n/          the website's translations (the game reuses them for the hero cards)
docs/                  BUILDING, ART, DESIGN, ARCHITECTURE
```

## Disclosure
The story and the heroes are Deovandski's and his mother's (her notes written up with Gemini's help). The code, puppet art, animation, sound effects and docs were made by Claude (Anthropic) under Deovandski's direction; see [AI-DISCLOSURE.md](AI-DISCLOSURE.md).

## License
Code: [MIT](LICENSE) © 2026 Deovandski Skibinski Junior. See LICENSE for what it doesn't cover.

# AI Disclosure

This repository was built with an AI assistant, **Claude** (by Anthropic), working from Deovandski's originals and direction. This page says plainly which parts are human work, which parts the AI wrote, and how the two fit together. Keep it up to date as the project grows.

## The short version
- **A vibe-coded throwaway.** This is a simple, gimmick-based game made for fun, mostly by prompting Claude and steering it, not a carefully engineered product.
- **The ideas are human-made.** The League of Stench, its heroes and their smelly powers come from a story Deovandski Skibinski Junior and his mother made up when he was a kid. His mother wrote down the heroes' personalities, powers, catchphrases, the team's origin, the Mount Trashmore hideout, the villains and four minigame ideas (`legacy/2026-11-29_character_and_story_notes.txt`), **using Gemini (Google) to help jog her memory and write them up**.
- **Why AI at all:** part of this project is Deovandski coaching his mother and father on using AI, and polishing his own skills. So AI help is part of the story, and this page says where.
- **The game itself is meant to be 100% AI-made, and says so.** That is the point of this project: Deovandski directs, and Claude makes the game from his and his mother's ideas. The reference picture in `legacy/` sets the heroes' names, looks and style.
- **AI-drawn art.** Claude drew the hero puppets, the clouds and the app icons as code (SVG written by `tools/make_art.py`), redrawing the heroes from the reference picture. No image-generation model was used for them.
- **AI-made sounds.** Claude synthesized every sound effect from plain waves and noise (`tools/make_audio.py`).
- **Some things are AI-written, and they're labeled.** The game's code and its interface text, the hero info lines (only what each Portuguese name means and what the picture shows), the website's code and its own text, the build and translation tools, and the docs.
- **The translations are AI-written, and every translated page says so.** The website is offered in Chinese, Japanese, Portuguese, Spanish, Arabic, Korean, Malay, Thai, German, Vietnamese, Italian, French, Hindi and Indonesian. Claude translated the English ahead of time (not machine translation on the fly), following the author's rules: names are written by sound, never translated. Each translated page carries a banner saying it was AI-translated from the original, with a link to the English. The game is translated into the same languages the same way (its main menu and Language setting say so). English is the source; if a translation and the English disagree, the English wins.
- **A human decides.** Deovandski directs the work, sets the rules and chooses what gets committed.

## Attribution statement
Modeled on the questions in IBM's [AI Attribution Toolkit](https://www.research.ibm.com/blog/AI-attribution-toolkit) (what AI was used, what it contributed, how much humans shaped it, and who is accountable):

> **AI systems:** Claude, a large language model by Anthropic, used as an assistant with access to the repository files (November 2026). Gemini, by Google, used by Deovandski's mother to help recall and write up her character and story notes (November 2026).
> **Human contribution:** the story and the heroes (Deovandski and his mother; her notes written with Gemini's help), the reference picture, the direction (landscape only, "fart green", a character select with idle and action animations, gimmick games like Rayman Raving Rabbids), and review of the work.
> **AI contribution:** designing and coding the Godot game; drawing the hero puppets, effects and icons as SVG; animating them; synthesizing the sound effects; designing and coding the website and its tools; writing the docs.
> **Human modification:** Deovandski reviews and requests changes.
> **Accountability:** Deovandski Skibinski Junior.

## File by file

| Path | Where it comes from | What the AI did |
|---|---|---|
| [legacy/](legacy) | The reference picture of the League, given by Deovandski, and his mother's character and story notes (written with Gemini's help). | Nothing: kept exactly as they came. |
| [game/](game) | Deovandski's and his mother's story and heroes; the reference picture. `router.gd`, `screen.gd`, the test runner and `audio.gd` are adapted from [gassy-donkey](https://github.com/Deovandski/gassy-donkey). | Designed and coded by the AI: the screens, the puppet system, the animations and effects, the "fart green" theme, the six minigames (four are Deo's mother's ideas, two are Claude's pitches that Deo approved, and Deo chose the rules for each from options Claude offered), the Stink Run and the boss fight, the saves, the tests and the test bots. |
| [game/data/heroes.json](game/data/heroes.json), [game/data/lore.json](game/data/lore.json) | Names, secret identities and colours come from the reference picture. Everything else (personalities, powers, day jobs, catchphrases, likes and hates, funny moments, sound words, the team, hideout, villains and backup heroes) is Deo's mother's, in her words (written up with Gemini's help), from `legacy/2026-11-29_character_and_story_notes.txt`. | Copied her words into the data files. The AI wrote only the "what the name means" lines. |
| [docs/DESIGN.md](docs/DESIGN.md) | Deo's decisions and his mother's four minigame ideas. | The AI wrote the pitches marked "Proposed" (Suvaco's and Fifi's minigames, the run, the boss, the bonus) for Deo to approve. |
| [game/art/](game/art), [tools/make_art.py](tools/make_art.py) | The reference picture. | **Drawn by the AI** as SVG code: every hero puppet part, the villains Capitão Fragrância and Doutor Sabonete (from Deo's mother's descriptions; there's no reference picture for them), the minigame art (drones, minions, toothbrushes, alarm clocks, fans and more), the clouds, stink lines, bean emblem and app icons. |
| [game/audio/](game/audio), [tools/make_audio.py](tools/make_audio.py) | | **Synthesized by the AI** from waves and noise. |
| [game/fonts/](game/fonts) | Comic Relief (SIL Open Font License), unaltered. | Nothing. |
| [src/](src) | The story note and the heroes (from `game/data/`). | Designed and coded the layout, components, pages, the Settings menu (Language, Text size) and the styles. The site's own interface text is AI-written. |
| [tools/](tools) | `i18n.ts` is a TypeScript port of [HusbandOutWorld's](https://github.com/Deovandski/HusbandOutWorld) `tools/i18n.py`. `web_postexport.py` comes from [Sinoi-the-fisherman](https://github.com/Deovandski/Sinoi-the-fisherman) by way of gassy-donkey. | Written by the AI. |
| [public/icons/](public/icons) | Rendered from `public/icon.svg` (the bean emblem). | Drawn and rendered by the AI. |
| [public/link-preview.jpg](public/link-preview.jpg) | The icon and the site's own name and description, with `tools/link-preview.html`. | Laid out by the AI in HTML and CSS. |
| [content/i18n](content/i18n) | The website's English. | **Translated by the AI**, segment by segment. Name spellings in each `glossary.json` follow the author's rule (by sound, never translated) and match HusbandOutWorld's. |
| [game/i18n](game/i18n) | The game's English. | **Translated by the AI**: the game's own text by Claude; the hero cards, lore and credits reuse the website's translations (`tools/game_i18n.py sync`). |
| [game/fonts/noto](game/fonts/noto) | Not AI: Noto Sans by The Noto Project Authors (SIL Open Font License). | Cut down by `tools/game_i18n.py fonts` to the characters the translations use. |
| [.github/](.github) | The workflows of Deovandski's other repositories. | Written by the AI. |
| [README.md](README.md), [CLAUDE.md](CLAUDE.md), [docs/](docs), [PRIVACY.md](PRIVACY.md), [SECURITY.md](SECURITY.md), this page | Patterns from Deovandski's other repositories. | Written by the AI, from [Deovandski-repo-template](https://github.com/Deovandski/Deovandski-repo-template). |

## Contributing
PRs are welcome, with or without AI help. If you used AI for a contribution, say so in the PR description and add a line to the table above.

Every issue, pull request or suggested code from anyone other than Deovandski is flagged (the `needs-deo-interview` label) for him to talk with you first. Nobody, human or agent, runs its code until he has reviewed and approved it.

© Deovandski Skibinski Junior.

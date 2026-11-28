# Art and sound

Everything here is a replaceable placeholder made by a script. A hand-made file with the same name and the same canvas drops straight in.

## The style
Cartoony, not pixel art, matching the reference picture (`legacy/photo_2026-11-15_12-30-11.jpg`): thick dark outlines (`#1b2410`), flat bright colours, green stink clouds and comic sound words. The UI is "fart green": night `#14260a`, swamp `#1f3b0e`, moss `#2e5a12`, lime `#9be22d`, toxic yellow-green `#e9ff6b`, cream text `#f4ffd9` (`game/scripts/ui/ui_theme.gd`; the website repeats them in `src/styles/site.css`).

## Hero puppets: `game/art/heroes/<id>/`
Drawn by `tools/make_art.py`. Every part is an SVG on the same **400 × 640** canvas with the feet on **y = 620**, so the parts line up by themselves and every hero stands on the same ground line. The pivots are in `game/data/rigs.json`.

| Part | What moves | Heroes |
|---|---|---|
| `body.svg` | breathes, squashes and hops (around the feet) | all |
| `head.svg` | bobs; the idle face | all |
| `head_action.svg` | the face during the move (shown instead of `head.svg`) | all |
| `cape.svg` | sways (around the shoulders) | all but Suvaco |
| `arm_l.svg`, `arm_r.svg` | the flex, pumping (around the shoulders) | Suvaco |
| `arm_r.svg` | rubbing his eye, then the flick | Ramela |
| `tail.svg` | wags, and goes up for the move | Fifi |
| `portrait.svg` | every idle part in one picture, for the website | all |

Where each hero's stink comes from (`fx.origin`, and `origin2` for Suvaco's second armpit) and which way it blows (`fx.dir`) are in `rigs.json` too.

## Effects: `game/art/fx/`
| File | Size | Used for |
|---|---|---|
| `cloud.svg` | 240 × 190 | every gas cloud, and the drifting clouds behind the menus |
| `stink.svg` | 120 × 160 | the stink lines rising off Super Chulé's boots |
| `bean.svg` | 200 × 200 | the League's bean emblem (The Story screen, the app icons) |

## App icons
`public/icon.svg` and `public/icons/*.png`, `game/web/icon_*.png` and `game/icon.png`: the bean emblem on fart green, rendered by `tools/make_art.py` with `rsvg-convert`.

## Sounds: `game/audio/sfx/`
Synthesized by `tools/make_audio.py` (numpy), 22 050 Hz mono WAV. One per hero, named in `heroes.json` (`"sound"`): `bufa` (a fart), `chule` (a rising whoosh), `suvaco` (a flexing grunt and a puff), `bafo` (a roar), `arroto` (a burp), `ramela` (a boom), `fifi` (pew, pew). Plus `click` and `select` for the menus.

## Fonts: `game/fonts/`
Comic Relief Regular and Bold (SIL Open Font License, `ComicRelief-OFL.txt`), unaltered, copied from Deovandski/gassy-donkey. The website uses the same files.

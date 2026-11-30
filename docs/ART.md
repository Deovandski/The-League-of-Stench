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

## Villain puppets: `game/art/villains/<id>/`
Drawn by `tools/make_art.py` from Deo's mother's descriptions (there's no reference picture for them), on the same 400 × 640 canvas and in the same style as the heroes, with `body`, `head`, `head_action` (and `cape` for Capitão Fragrância). Their rigs are under `"villains"` in `game/data/rigs.json`.

| Villain | Look |
|---|---|
| `fragrancia` (Capitão Fragrância) | Spotless white suit with a lilac sash, purple cape, a perfume-bottle emblem, a slick blond quiff and a curly moustache, chin up, holding a perfume sprayer. His action face is the shock of slipping on his own soap. |
| `sabonete` (Doutor Sabonete) | A short scientist in a lab coat with goggles, whose head is a bar of soap, holding a bubble blaster. |

## Effects: `game/art/fx/`
| File | Size | Used for |
|---|---|---|
| `cloud.svg` | 240 × 190 | every gas cloud, and the drifting clouds behind the menus |
| `stink.svg` | 120 × 160 | the stink lines rising off Super Chulé's boots |
| `bean.svg` | 200 × 200 | the League's bean emblem (The Story screen, the app icons) |
| `ring.svg` | 200 × 80 | Super Chulé's stink waves |
| `beam.svg` | 300 × 60 | Super Suvaco's armpit lasers (narrow end at the armpit) |
| `cone.svg` | 320 × 220 | Super Bafo's breath wave; tinted grape for Super Arroto's burp and the Soda Shake & Burp blast |
| `bottle.svg` | 70 × 160 | Super Arroto's grape soda bottle (her gulp, and the shake meter) |
| `crust.svg`, `splat.svg` | 48 × 48, 180 × 120 | Super Ramela's eye-crust bomb and the goo it splats into |
| `drone.svg` | 170 × 140 | Capitão Fragrância's perfume drones (Soda Shake & Burp) |
| `skyline.svg` | 1280 × 300 | the city at night behind the sky minigames |
| `minion.svg` | 140 × 140 | Doutor Sabonete's soap minions (Breath Freeze Tag) |
| `ice.svg` | 170 × 165 | the see-through ice block over a frozen villain |
| `toothbrush.svg` | 250 × 76 | the giant flying toothbrushes Super Bafo is scared of |
| `alarm.svg` | 122 × 124 | alarm clocks (Sleepy Flick: hit one for a big wake-up) |
| `eyedrop.svg` | 80 × 152 | eye drops (Sleepy Flick: they make his eyes water) |
| `fan.svg` | 160 × 216 | the standing fan that blows clouds away (Room Clearer) |
| `freshener.svg` | 80 × 160 | the air freshener that shrinks clouds (Room Clearer) |
| `bubble.svg` | 120 × 120 | soap bubbles (Flex Laser Gallery; tinted lilac for perfume bubbles) |
| `deodorant.svg` | 70 × 140 | deodorant sticks thrown at Super Suvaco |
| `shower.svg` | 140 × 80 | the shower head that comes down (Flex Laser Gallery) |
| `snacks.svg` | 240 × 170 | the League's snack pile at Mount Trashmore (Handstand Snack Guard) |

## App icons
`public/icon.svg` and `public/icons/*.png`, `game/web/icon_*.png` and `game/icon.png`: the bean emblem on fart green, rendered by `tools/make_art.py` with `rsvg-convert`.

## Sounds: `game/audio/sfx/`
Synthesized by `tools/make_audio.py` (numpy), 22 050 Hz mono WAV. One per hero, named in `heroes.json` (`"sound"`): `bufa` (a fart), `chule` (a rising whoosh), `suvaco` (a flexing grunt and a puff), `bafo` (a roar), `arroto` (a burp), `ramela` (a boom), `fifi` (pew, pew). Plus `click` and `select` for the menus.

## Fonts: `game/fonts/`
Comic Relief Regular and Bold (SIL Open Font License, `ComicRelief-OFL.txt`), unaltered, copied from Deovandski/gassy-donkey. The website uses the same files.

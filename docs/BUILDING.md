# Building

## What you need
- [Godot 4.7.2](https://godotengine.org/download) (standard build, not .NET) and its export templates.
- Node 22 for the website.
- Python 3 for the tools; `rsvg-convert` (librsvg) to remake the app icons, numpy to remake the sounds.

## The game
```
godot --headless --path game --import          # once, and after adding files
godot --path game                               # play (or open game/project.godot in the editor and press F5)
godot --headless --path game -- --scene=tests   # tests; exit code 1 on failure
```
Developer options go after `--` (see `game/scripts/autoload/router.gd`):
- `--scene=<name>`: start on a screen (`main_menu`, `character_select`, `minigames`, `minigame_soda`, `minigame_freeze`, `minigame_flick`, `minigame_room`, `minigame_laser`, `minigame_snack`, `minigame_boss`, `run_next` (a Stink Run: with `--param=autoplay:1 --param=quit:1` the bot plays a whole run and prints a `RUN` line per game), `story`, `tests`).
- `--param=hero:<id>`: open character select, the minigames or a minigame with that hero picked (`bufa`, `chule`, `suvaco`, `bafo`, `arroto`, `ramela`, `fifi`). `--param=page:story` opens the info card on its Story page; `--param=scroll:<px>` scrolls The Story screen.
- `--param=autoplay:1 --param=quit:1 [--param=seed:4]`: a bot plays the minigame (it never touches your save) and, with `quit:1`, prints `MINIGAME <id> hero=<id> score=<n>`. Add `--param=lose:1` and the bot loses the boss fight on purpose (`boss=lose`), so CI checks the losing ending too.
- `--param=open:<name>`: open a pop-up straight away, for a screenshot: `settings` (main menu), `help` (how to play, on the minigames screen) or `pause` (a minigame's pause menu).
- `--fixed-fps 60` (before `--`): every frame is exactly 1/60 s. Use it for screenshots at a given moment and for the bot.
- `--screenshot=shot.png --frames=90`: save a picture after 90 frames and quit (needs a display; on a server use `xvfb-run`, and `--audio-driver Dummy` before `--path`).
- `--mute=1`: no sound.

The project is **landscape only**: `display/window/handheld/orientation=4` (sensor landscape, either way up) in `project.godot`, `progressive_web_app/orientation=1` in the Web preset, and `orientation: 'landscape'` in the website's app manifest.

## The website and the web build
```
npm ci
npm run check                                   # TypeScript, .astro files
npm run build                                   # dist/ -> _site/ with every language
mkdir -p _site/play
godot --headless --path game --export-release "Web" ../_site/play/index.html
python3 tools/web_postexport.py _site/play      # network-first worker, same app as the website, versioned index.js
npm run preview                                 # serves _site/ at /The-League-of-Stench/
```
The game is exported once into `_site/play/` and every language links to it (`data-lang-keep`). The website's worker (`public/sw.js`) leaves `play/` to the game's own worker.

## Android
The "Android" preset builds an APK (package `com.wizarddeo.leagueofstench`, landscape). For a release build: install the Android SDK and JDK 17, point Godot at them, create a release keystore **outside the repository**, and pass its path and passwords through `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Never commit the keystore or its passwords.

## Remaking the art and sounds
```
python3 tools/make_art.py     # game/art/heroes/, game/art/fx/, game/data/rigs.json, the app icons
python3 tools/make_audio.py   # game/audio/sfx/
```
They give the same files every time. Run `godot --headless --path game --import` afterwards.

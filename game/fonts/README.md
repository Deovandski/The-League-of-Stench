# Fonts

| File | Used for | License |
|---|---|---|
| `ComicRelief-Regular.ttf`, `ComicRelief-Bold.ttf` | Every screen of the game, and the website's headings and buttons. | SIL Open Font License 1.1, see `ComicRelief-OFL.txt` |
| `noto/NotoSans*.ttf` | The translated game: letters Comic Relief doesn't have (Vietnamese, Arabic, Thai, Hindi, Japanese, Chinese, Korean). Godot falls back to them letter by letter (`game/scripts/autoload/lang.gd`). | SIL Open Font License 1.1, see `noto/OFL.txt` |

Comic Relief is included unaltered, copied from Deovandski/gassy-donkey.

The Noto Sans fonts come from [google/fonts](https://github.com/google/fonts) (The Noto Project Authors). `python3 tools/game_i18n.py fonts` makes these files: it pins the weight (regular and bold) and keeps only the characters the game's translations use, so each is a few hundred KB instead of several MB. Re-run it after a batch of translations.

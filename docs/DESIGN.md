# Design

What the game is, where each idea came from, and why. Add a row to the ideas log whenever an idea is proposed, kept, cut or changed. Mark reasons you worked out yourself *(inferred)*; if you can't tell, write **Why: ask Deo**.

## From Deo
- A vibe-coded, throwaway, simple gimmick-based game (Deo, 2026-11-30): for fun, not a polished product.
- The League of Stench (*A Liga da Inhaca*) is a story Deo and his mother made up when he was a kid.
- A gimmick-based game, like Rayman Raving Rabbids.
- Godot, like Sinoi the Fisherman, Superb Hawk and Gassy Donkey, with the same website-plus-app setup.
- The game itself is 100% AI-made, from his and his mother's ideas.
- Every asset in the same cartoony (not pixel-art) style as the reference picture.
- Landscape only. "Fart green" colours.
- A Play button into a character select screen. Every hero in the reference picture can be picked, has an idle animation, and when pressed does another animation while their info appears. Play then goes to the gimmick games.
- The app says it's just bringing to life something he and his mother laughed over while making up this goofball story.

### Answers, 2026-11-29 (issue #2)
- **Suvaco and Fifi minigames:** Claude pitches ideas (below, waiting for Deo's OK).
- **Any hero can play any minigame;** a hero playing their own minigame gets a bonus.
- **Structure:** a run of minigames that ends in a **Mega Stink Combo** boss fight against Capitão Fragrância.
- **Fifi's power-up:** yes, in every minigame ("amplifies everyone's powers").
- **Backup heroes** (Super Meleca, Super Suor): only in the story for now, not playable.
- **Solo** play.
- **Saved progress** in the browser's own storage, on the player's device.
- **Music:** none for now. Deo will make songs with Suno.
- **Everything proposed below was approved by Deo the same day** ("Agreed with all of it").

### Why this game exists (Deo, 2026-11-29)
Part of the point is to coach his mother and father on using AI, and for Deo to keep polishing his own skills. His mother used Gemini (Google) to help jog her memory and write up her notes; Deo uses Claude for the game development and to fill the gaps.

## From Deo's mother (2026-11-29)
Her notes are kept unchanged in `legacy/2026-11-29_character_and_story_notes.txt`. The heroes' details are in `game/data/heroes.json`; the team, Mount Trashmore, the villains and the backup heroes in `game/data/lore.json`. Her four minigame ideas:

| Minigame | Hero | Goal (her words) |
|---|---|---|
| **Room Clearer** | Super Bufa / Super Chulé | Clear a crowded room of villains before the timer runs out while dodging fans and air fresheners. |
| **Soda Shake & Burp** | Super Arroto | Rapidly tap to shake Super Arroto's soda bottle, then time the release to blast Capitão Fragrância's perfume drones out of the sky. |
| **Sleepy Flick Target Practice** | Super Ramela | Aim and flick eye-crust bombs to glue running villains to the ground before Super Ramela falls asleep. |
| **Breath Freeze Tag** | Super Bafo | Use Super Bafo's breath cone to freeze villains in place while avoiding giant flying toothbrushes. |

## The plan (approved by Deo, 2026-11-29)
Claude proposed everything in this section from Deo's answers and his mother's notes; Deo approved all of it.

### Suvaco's minigame: Flex Laser Gallery
Capitão Fragrância's perfume drones and Doutor Sabonete's slippery bubbles drift across a hall of mirrors. Tap the left or right side of the screen to flex that arm and fire an armpit-stink laser from that side; hold both sides for a double flex. Lasers bounce off the mirrors for trick shots (mirrors make him laugh). Dodge the flying deodorant sticks and shower-head sprays: a hit makes him "fresh" and powerless for a few seconds (they're his kryptonite).

### Fifi's minigame: Handstand Snack Guard
Doutor Sabonete's soap minions sneak into Mount Trashmore to scrub the team's snack pile clean. Fifi holds a handstand (drag left and right to keep her balanced) and taps to fire rainbow-green spray at the minions. Wobble too much and she gets dizzy, and the spray goes everywhere, snacks included (her funny moment).

### Fifi's power-up (in every minigame)
Now and then Fifi scurries across the screen. Tap her: she does a handstand, sprays, and the hero's power is amplified (bigger, stronger) for a few seconds, with an "AMPLIFIED!" pop-up.

### Own-minigame bonus
A hero playing their own minigame scores 1.5 times the points ("home turf"). Room Clearer counts as home turf for both Bufa and Chulé.

### The run: Stink Run
After picking a hero, **PLAY ›** starts a Stink Run: four of the six minigames in a random order (about a minute each), then the boss. Points from the run make the boss easier (they start the combo meter). Minigames you've played in a run unlock in a Practice menu, so you can replay one on its own.

### The boss: the Mega Stink Combo
Capitão Fragrância fires lilac-perfume bubbles from his cannons over the city. The whole League shows up. Hero icons light up one at a time; tap each in time to fire that hero's power and fill the combo meter, while popping the perfume bubbles before they land. Fill the meter and the League unleashes the **Mega Stink Combo**: the cannons overload and he slips on his own soap (her story).

### Saved progress
Godot's web export keeps saves in the browser's own storage for the site (IndexedDB, the same idea as local storage). Saved: the best score in each minigame, the best run, runs finished, whether the boss was beaten, the unlocked Practice minigames and the last hero picked. Nothing leaves the device; PRIVACY.md and the site's Privacy section get updated when this is built.

### Music
No music yet. When Deo's Suno songs are ready, the game gets a place for them (`data/music.json`, like Gassy Donkey; not built yet, see issue #11). They'll be credited, and AI-DISCLOSURE.md will get a row for AI-made music.

### New art (drawn from her descriptions, in the same style, unless Deo sends a reference picture)
Capitão Fragrância, Doutor Sabonete, perfume drones and cannons, soap bubbles and minions, fans, air fresheners, giant toothbrushes, deodorant sticks, shower heads, Super Arroto's soda bottle, Mount Trashmore, a city skyline, a hall of mirrors.

### Build order (status 2026-11-29)
1. ✅ **Animation pass:** each hero's move matches her description (table below). The minigames reuse these moves.
2. ✅ **Minigame framework** (intro card, countdown, timer, score, Fifi's power-up, the home-turf bonus, results card, saved best scores, a minigame picker) and **Soda Shake & Burp**: tap the left side to shake, the right side to burp along a swinging arrow; more fizz means a longer, wider burp; several drones in one burp score more each; a drone that gets past costs 2 seconds.
3. ✅ **Breath Freeze Tag** (#4), ✅ **Sleepy Flick Target Practice** (#5), ✅ **Room Clearer** (#6).
4. ✅ **Flex Laser Gallery** (#7), ✅ **Handstand Snack Guard** (#8).
5. ✅ **Stink Run** (#9) and saved progress.
6. ✅ **The Mega Stink Combo** boss (#10).
Each minigame gets a bot that can play it headless in the tests, like Gassy Donkey's.

### Animation pass (from her power descriptions)
| Hero | Her description | Today | Change |
|---|---|---|---|
| Bufa | Faint-inducing cloud, doubles as a jetpack bounce | Cloud behind, small hop | Bigger "jetpack" hop on the cloud |
| Chulé | Unlaces his boots, stink waves, kicks stink bombs | Hop, clouds rise from boots | Wavy stink rings instead of puffs |
| Suvaco | Flex fires armpit stink like a laser | Puffs sideways | Two tight beams from the armpits |
| Bafo | Breath wave freezes villains | Cloud burst | A cone-shaped wave |
| Arroto | Gulps soda first, then a hurricane burp | Burp only | A sip of the soda bottle, then the blast |
| Ramela | Flicks crust that explodes into goo | Eye rub and flick | Add a flying crust and a splat |
| Fifi | Handstand, rainbow-green spray | Tail up and hop | A handstand flip and rainbow-tinted spray |

## Ideas log
| Date | Idea | Status | Why |
|---|---|---|---|
| 2026-11-28 | Heroes are cut-out puppets (SVG parts + pivots), not frame-by-frame sprite sheets | Kept | Every hero gets smooth idle and action animations from one drawing, and a part can be redrawn on its own. *(inferred)* |
| 2026-11-28 | Each hero's move: squash, hop, action face, a burst of gas clouds from where their stink comes from, their sound and one of their words | Kept | Matches the picture's stink clouds and sound words. |
| 2026-11-28 | Hero names stay in Portuguese | Kept | Names are written by sound, never translated (Deo's rule in every repo). |
| 2026-11-28 | Gimmick screen is a placeholder where the hero practises their move, with a "Stink-o-meter" counter | Placeholder | Until the minigames are built. |
| 2026-11-29 | Hero details, team, hideout, villains and backup heroes come from Deo's mother's notes, in her words | Kept | They're her and Deo's story. Placeholder words for Bufa, Chulé and Suvaco replaced by hers. |
| 2026-11-29 | Info card has two pages: Power (what it does, catchphrase) and Story (personality, day job, likes and hates, funniest moment) | Kept | Her notes are too long for one card above the heroes. *(inferred)* |
| 2026-11-29 | Super Ramela's move: rub his eye and flick the crust | Kept | Her notes confirm it: he flicks eye-crust bombs. |
| 2026-11-29 | Any hero plays any minigame; own minigame gets a bonus | Kept | Deo's choice (issue #2). |
| 2026-11-29 | A run of minigames ending in the Mega Stink Combo boss | Kept | Deo's choice; it's her story about the team beating Capitão Fragrância. |
| 2026-11-29 | Fifi as a power-up in every minigame | Kept | Deo said yes; her notes say Fifi's spray "amplifies everyone else's powers". |
| 2026-11-29 | Backup heroes in the story only | Kept | Deo's choice. |
| 2026-11-29 | Solo; saves in browser storage; no music until Deo's Suno songs | Kept | Deo's choice. |
| 2026-11-29 | Soda Shake & Burp controls: left side shakes, right side burps along a swinging arrow; escaped drones cost 2 seconds | Kept | Two big touch zones work with thumbs in landscape, and the swinging arrow is the "time the release" in her idea. The time penalty keeps drones worth stopping without ending the round. *(inferred)* |
| 2026-11-30 | Breath Freeze Tag: soap minions and perfume drones, mixed; tap where to breathe; "tag" rules (villains run at the hero, frozen ones thaw after 4 s, an unfrozen one reaching the hero stuns 2 s); tap a toothbrush to swat it, a hit makes the hero panic 2 s | Kept | Deo's choices on issue #4 (from 2-3 options each). |
| 2026-11-30 | Breath Freeze Tag scoring: 50 a freeze; 75 for topping up ice with under 2 s left; nothing for breathing on fresh ice; 25 a swat | Kept | Keeps the "keep them all frozen" idea without rewarding spamming one block, and keeps scores in the same range as Soda Shake & Burp for the Stink Run total. *(inferred)* |
| 2026-11-30 | Sleepy Flick: slingshot (drag back and let go); a sleep meter that drains, refills a bit with every hit, and ends the round if it runs out; soap minions on three lanes, goggles (head) hits score double; alarm clocks for a big wake-up, eye drops that take the aiming guide away for 3 s | Kept | Deo's choices on issue #5. |
| 2026-11-30 | Room Clearer: side view of a perfume shop, the hero stands in the middle; tap to puff (three puffs that recharge); a minion in a cloud for 1 s faints; fans blow clouds away and air fresheners shrink them, tap to break; five waves with a time bonus; Bufa's clouds ignore fans (jetpack), Chulé's are low rolling rings | Kept | Deo's choices on issue #6. |
| 2026-11-30 | Room Clearer waves of 5, 7, 9, 11 and 13 minions | Kept | The test bot clears them with about 28 s left, so a person can finish too. *(inferred)* |
| 2026-11-30 | Flex Laser Gallery: fixed laser angles (up-left, up-right); mirror walls bounce a beam once, a bounced hit scores double; tap both sides together for a double flex that uses the pump meter; deodorant sticks thrown at him (a laser knocks them away, a hit = "fresh" for 3 s) and a shower head that comes down (flexing under it = fresh) | Kept | Deo's choices on issue #7. The lasers fire at 25° so they reach the mirrors. |
| 2026-11-30 | Handstand Snack Guard: drag to balance; tap a minion to spray it; a snack meter (scrubbed clean = round over); lean too far = dizzy 3 s, the spray goes everywhere, snacks included; in Fifi's own game Super Bufa runs by as the power-up | Kept | Deo's choices on issue #8. Any hero can play, so every hero can do a handstand. |
| 2026-11-30 | Stink Run: four of the six minigames at random, no repeats; a "Next up" card with the running total between them; one hero for the whole run; every minigame stays open in Practice; the minigames screen has a big STINK RUN button above the Practice list | Kept | Deo's choices on issue #9. |
| 2026-11-30 | Boss fight: Capitão Fragrância and Doutor Sabonete drawn by Claude from her descriptions; generous timing (about 0.6 s to tap a lit icon, a miss takes a little off the meter); a landed bubble traps a hero for 3 s; three heroes trapped at once and he wins | Kept | Deo's choices on issue #10. |
| 2026-11-30 | The run's points give the boss's combo meter a head start (total ÷ 250,000, at most 35%) | Kept | From the approved plan ("points from the run make the boss easier"). The numbers are Claude's. *(inferred)* |
| 2026-11-29 | Flex Laser Gallery (Suvaco), Handstand Snack Guard (Fifi), Stink Run of 4, 1.5× home-turf bonus, boss design, new art drawn from her descriptions | Kept | Claude's pitches from her notes; Deo approved them all. |
| 2026-11-30 | Game polish (issue #11): a sound setting (Off / Quiet / Loud) in Settings on the main menu and in the pause menu, saved on the device; "Clear my saves" in Settings (asks first, keeps the sound setting); a pause menu in every minigame (the corner button, Escape or Start, and by itself when the game goes to the background) showing how to play; a "?" on each Practice card for how to play; a CI bot that loses to the boss on purpose | Kept | From the list Deo approved on #11 ("finish the game based on the open tickets"). Three sound levels instead of a slider are big enough to tap on a phone; the details are Claude's. *(inferred)* |
| 2026-11-30 | Translate the whole game into the website's 14 languages: menus, cards, rules, results, The Story and the hero cards, with a Language setting (each language in its own script) and an "AI-translated" line on the main menu. The first language follows the website page the player came from (or the browser) until they pick one | Kept | Deo's pick on #11 (option 1 of 3: the whole game). The hero cards reuse the website's translations so each sentence has one source. The heroes' comic sound words stay in English, as on the website. *(inferred: the details)* |
| 2026-11-30 | Arabic keeps the left-to-right screen layout; each line of Arabic text still reads right to left | Kept | The screens are placed by hand, and Godot's mirroring broke them. *(inferred)* |
| 2026-11-30 | The web build includes Godot's text data (ICU), about 4.8 MB more on the first download | Kept | Without it, Thai, Japanese, Chinese and Korean lines wrap in the middle of words. *(inferred: Claude's call; easy to turn off in project.godot if size matters more)* |
| 2026-12-05 | An "Experimental stuff!" warning on the game's main menu (a toxic-yellow, caution-tape box under the story note) and at the top of the README, in all 14 languages (#13) | Kept | Deo's words, the same as Gassy Donkey (gassy-donkey#16). To fit it without covering the buttons, the menu is a little tighter, the title shrinks only when Settings would cover it, and the heroes along the bottom shrink a bit when a language needs the room. *(inferred: the look and the layout)* |

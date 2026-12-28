# Joc Rally

*[Llegeix-lo en català](README.md)*

A typing race game for learning to type, in Catalan, Spanish and English,
made with Flutter. It opens in Catalan; the button at the top right steps
through the languages. You ride an animal down a sunset road: every correct key moves you
forward. It teaches touch typing step by step, practises mental maths, and
is played online with everyone who opens the link, all in the same race,
which each player sees as an endless road or as a circuit with laps.

It is built to teach, not to punish: mistakes slow you down but never stop
you, gift boxes help along the way, and whoever falls behind gets a rocket
back to the front.

## Contents

- [Run it](#run-it)
- [How to play](#how-to-play)
- [What to practise](#what-to-practise)
- [The finger course and hand guide](#the-finger-course-and-hand-guide)
- [Objects on the road](#objects-on-the-road)
- [Your rider](#your-rider)
- [The menu and the race](#the-menu-and-the-race)
- [Changing the game](#changing-the-game)
- [Where things are](#where-things-are)

## Run it

You need Flutter 3.10 or newer (https://docs.flutter.dev/get-started/install).
Check your setup with `flutter doctor`.

Open a terminal in this folder. The first time only, add the platform folders:

    flutter create .

This keeps the existing code. Then:

    flutter pub get
    flutter run -d chrome

For other devices, list them with `flutter devices` and use the name shown,
such as `flutter run -d windows`, `-d macos`, `-d linux` or your phone's id.
On Windows, a desktop build also needs Developer Mode turned on.

To publish it as a web page, build it and upload the `build/web` folder to
any static host (GitHub Pages, Cloudflare Pages, Netlify...):

    flutter build web --release

On GitHub this is automatic: `.github/workflows/pages.yml` tests, builds and
publishes the game at every push to `main`. Turn it on once in the
repository under Settings → Pages → Source: **GitHub Actions**. The game is
then at `https://<your-user>.github.io/<repository>/`. For the online race,
add the repository variables `SUPABASE_URL` and `SUPABASE_ANON_KEY` (Settings
→ Secrets and variables → Actions → Variables) and run the workflow again.

Run the tests with `flutter test`.

## How to play

| Key | What it does |
| --- | --- |
| Letters (or digits in maths) | Type the word shown. Each correct key moves you one step |
| Space | Fires the turbo once its bar is full |
| Enter | Fires the rocket, when you have one |

The on-screen keyboard works the same on phones and tablets, by touch. With
a mouse it does nothing: letters, turbo and rocket only work from the
keyboard.

- **Turbo**: 25 correct keys in a row fill the bar. Space gives 5 seconds where
  each key moves you 1.6 steps. A mistake halves the bar and ends the turbo.
- **Mistakes**: the rider skids for a moment and your streak resets. Nothing
  is ever taken away from the distance you have made.
- **Missed letters**: the letters you miss most come up more often in later
  words.
- **Accents**: by default `a` counts for `á` or `à`, and `c` for `ç`. Tick
  "Require accents, ñ and ç" to practise the accent key (`´`, or `` ` `` for
  the Catalan à è ò) followed by the vowel.

## What to practise

Choose in the menu under **Practice**:

- **Words**: real words in Catalan, Spanish or English, of 3 to 8 letters or all
  lengths mixed.
- **Maths**: a sum appears, such as `7 + 5 = ?`, and you type the answer with
  the digits. The keyboard switches to digits and, unlike in words, never
  lights up the next key, so the answer is not given away. Levels: addition
  (up to 10 + 10), subtraction (no negative answers), times tables (2 to 10)
  and mixed, which adds exact divisions.
- **Finger course**: see the next section.

## The finger course and hand guide

Ten lessons that start with one finger on one key and add a few keys at a
time. Each lesson only asks for keys already learnt, so you never have to
look for an unknown key.

| Lesson | New keys | Fingers |
| --- | --- | --- |
| 1 | F J | Index fingers at home |
| 2 | D K | Middle fingers |
| 3 | S L | Ring fingers |
| 4 | A Ñ | Little fingers: full home row |
| 5 | E I | Middle fingers reach up |
| 6 | R U | Index fingers reach up |
| 7 | G H | Index fingers reach in |
| 8 | O T Y | Right ring and index fingers up |
| 9 | N M C V | Bottom row |
| 10 | P B W Q X Z | The last letters |

(In English there is no Ñ; lesson 4 adds A. Catalan is typed on the Spanish
keyboard, so it keeps Ñ as the home key of the right little finger, and
lesson 10 adds Ç.)

**What you type**: half the time a real word made only of the lesson's keys
(`sala`, `falda`, `salad`...), and half the time a short drill weighted
towards the newest keys (`fjjf`, `dkfd`...). Early lessons are mostly drills,
since few words use only those letters.

**The hand guide** opens by itself before the first lesson. Besides, the
race page always shows, whatever you practise, a keyboard with both hands
in place and the message "Use all your fingers, champ!"; tapping it opens
the guide. It shows a keyboard coloured by finger, two
hands resting on the home row with a coloured fingertip on each key, the
thumbs on the space bar, and four steps:

1. Find the little bumps on F and J: your index fingers rest there.
2. The other fingers rest one per key on the middle row.
3. Thumbs rest on the space bar (the turbo).
4. Each finger presses only the keys of its colour, then goes back home.

**During a lesson** the on-screen keyboard is coloured by finger (little pink,
ring yellow, middle green, index blue), keys not in the lesson are greyed out,
the next key is filled with its finger's colour, and the line above names
the finger to use ("F: left index finger").

## Objects on the road

Gift boxes with a `?` stand on the road every 35 letters, in the same places
for everyone. Drive through one to open it:

- **Shield**: a bubble around you. Your next 2 mistakes cause no skid and
  keep your streak and turbo. They still count for accuracy, so the figure
  stays honest.
- **Lightning**: the turbo bar fills at once. Press space to use it.
- **Rocket**: only for whoever is at the tail (see below).

### The rocket: nobody stays at the back

You are "at the tail" when you are 12 or more letters behind the leader and
also behind everyone else. At the tail:

- every gift box gives you a rocket, and
- if you stay there for 8 seconds, a rocket arrives by itself.

Press **Enter** or tap the flashing rocket button. In 2 seconds it flies you to
just ahead of the leader, over any boxes on the way. Your typing keeps
counting during the flight. Words per minute and accuracy only count what
you typed, so the rocket never inflates your speed.

## Your rider

The first time someone opens the game, a box asks their name (others see it
online). The name, and everything below, can be changed in the menu under
**Your rider**, and is kept on the device.

- **Animal**: fox, frog, rabbit, owl, cat, bear, panda or mouse.
- **Vehicle**: scooter, bike (the legs pedal) or skateboard. Only the look
  changes; all go at the same speed.
- **Colour**: 10 colours for the vehicle, one tap each.

## The menu and the race

The menu is two pages, one after the other:

1. **Your rider**: name, animal, vehicle and colour.
2. **The race**: what to practise (words, maths or the finger course) and,
   below, two pictures to pick the track. Tapping one starts the race.

There is a single race, shared by everyone connected at that moment. The
track you pick only changes how you see it:

- **Endless road** (a long line with the ∞ sign): the straight road, with no
  finish line. A minimap at the top shows every driver, from the last to
  the first.
- **Lap circuit** (a closed circuit): the same road wound into a loop of 100
  letters. It is shown from above with a dot for each player and the lap
  you are on, you gain a lap each time you cross the line ("Lap done!"),
  the ranking shows everyone's laps, and players who are laps ahead still
  ride next to you.

What you practise does not split anyone up either: words, maths and lessons
all ride the same race, and only how each player speeds up changes.

- Each new player joins just behind the last driver (6 letters behind), or
  at the start if alone.
- A live ranking in a corner lists the top 8 (top 3 on phones), with your row
  highlighted and added at the bottom if you are further back.
- Your place is shown at the top (for example 3 / 6).
- The other players ride on the road with their name, animal, vehicle and
  colour. Closing the tab or going back to the menu takes you off the road.
- Gift boxes and the rocket help latecomers catch up.
- The `−` and `+` above the keyboard (or the down and up arrows) change the
  level without leaving the race.

It runs on Supabase Realtime (free plan), with no database tables:

1. Create a free project at https://supabase.com.
2. Copy `supabase.example.json` to `supabase.json` and fill in the
   Project URL and the anon (or publishable) key from Project Settings → API.
   That key is meant to be public; `supabase.json` is git-ignored anyway.
3. In Realtime → Settings, make sure public channels are allowed.
4. Run or build with the keys:

       flutter run -d chrome --dart-define-from-file=supabase.json
       flutter build web --release --dart-define-from-file=supabase.json

Without keys the game works the same, but you ride the road alone. To try
the race with bots and no Supabase:

    flutter run -d chrome -t tool/preview_online.dart

That preview also takes settings from the address, for example
`?practice=lessons&lesson=3` or `?practice=math&math=2`.

**Limits of the free plan**: 200 players connected at once and 2 million
messages a month. To stay well within them, each player sends its position
at most once a second and only while moving; the other drivers are animated
in between. Positions come from each player's own device, so this suits
classes and friends rather than competitive play.

## Changing the game

| To change | Edit |
| --- | --- |
| Words | `lib/words.dart`; add words anywhere |
| Turbo | constants at the top of `lib/game.dart` |
| Box spacing, tail gap, rocket, shield | `boxGap`, `tailGap`, `tailSeconds`, `rocketSeconds`, `shieldHits` in `lib/game.dart` |
| Lessons and their extra words | `lessons` and `lessonWords` in `lib/lessons.dart` |
| Maths levels | `mathProblem` in `lib/lessons.dart` |
| Animals and colours | `allLooks` and `scooterColors` in `lib/painter.dart` |
| Finger colours | `fingerColors` in `lib/hands.dart` |
| Any text | `lib/strings.dart`, every language |
| Online update rate and spawn gap | `sendEvery` and `spawnGap` in `lib/online.dart` |
| Length of a circuit lap | `lapLength` in `lib/game.dart` |

## Where things are

| File | What it holds |
| --- | --- |
| `lib/main.dart` | Menu, keyboard, guide dialog and ranking |
| `lib/game.dart` | Race rules: typing, turbo, boxes, shield, rocket |
| `lib/lessons.dart` | Finger course lessons, drills and maths problems |
| `lib/hands.dart` | The hand guide drawing and the finger colours |
| `lib/painter.dart` | Animals, vehicles, gift boxes, rocket and scenery |
| `lib/online.dart` | The shared online road: Supabase link, positions, ranking |
| `lib/settings.dart` | Saved choices, records, name and rider |
| `lib/strings.dart` | On-screen text in every language |
| `lib/words.dart` | Word lists |
| `tool/preview_online.dart` | The online road with bots, for trying it out |
| `test/widget_test.dart` | Tests for the rules, the course, maths and online |

The fonts, Lilita One and Rubik, are under the licences in `assets/fonts`.

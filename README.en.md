# Joc Rally

*[Llegeix-lo en català](README.md)*

A team board game to play in class, made with Flutter. The teacher opens a
room, the pupils join from their own computers and pick a character, and
when the teacher gives the start two teams are made at random. Each round is
a minigame (typing, sums, memory, reflexes...) that everyone plays on their
own screen; the team with the better average keeps the square it was
played for. The first team to reach the end wins; a game usually has about
19 short minigames and lasts about an hour.

The game opens in Catalan. The flag button changes the language:
Català → Español → English.

## Contents

- [How a game goes](#how-a-game-goes)
- [The teacher's page](#the-teachers-page)
- [The board](#the-board)
- [The minigames](#the-minigames)
- [Running and publishing](#running-and-publishing)
- [Supabase](#supabase)
- [Changing the game](#changing-the-game)
- [Where things are](#where-things-are)

## How a game goes

1. **The teacher** opens `https://<user>.github.io/<repository>/admin`,
   types the key and sees the address the pupils must open.
2. **The pupils** open `https://<user>.github.io/<repository>/`, type their
   name, pick a character, a ride and a colour, and press **Join!**. They
   wait in the room, where they see who else is there and, meanwhile, make
   a dinosaur in a space suit jump across a moon with the space bar.
3. The teacher chooses the most rounds there can be, the minutes per
   minigame and the level (age 9 or 13) and presses **Start the game**.
4. **Two teams** come out at random, as even as the numbers allow. The
   teacher can shuffle them again.
5. The board says welcome and shows the Enter key: when everyone has pressed
   it (or clicked on it), the game starts. The teacher can start it anyway.
6. A short **opening minigame**, a minute at most, decides which team rolls
   first.
7. In each round **one team rolls the die** (a team each time) and moves to
   a square: **that square's minigame** is played. Whoever wins it keeps
   the square.
8. The first team to reach the **END** with the exact number, and win its
   minigame, wins. If the rounds run out first, the team ahead wins. At
   the end the best players are shown.

From step 5 on **the game runs by itself**: the results, the board, the
instructions and the minigames follow one another, and the die rolls by
itself if somebody takes too long. The teacher only gives the start; the
big button stays for going faster or ending a minigame early. Whoever
arrives late joins the smaller team; whoever leaves stays on their team,
marked as away.

## The teacher's page

It is the pupils' page, at the `/admin` address, with a control bar at the
bottom. The teacher **can play too**: type a name and pick a character like
everyone else, get a team and show up in the ranking. To only run the game,
press **Just run the game**.

- **Key**: the page asks for the key set when building
  (`--dart-define=ADMIN_PIN=1234`, or the `ADMIN_PIN` repository variable).
  With no key set it opens straight away. It is a simple key to keep pupils
  out, not strong protection.
- **If the page reloads** in the middle of a game, the game carries on where
  it was: it is kept in the teacher's browser.
- **New game** sends everyone back to the waiting room.

## The board

A meadow with a path of 40 stones, from START to END, and three wooden
wheels that turn. The pieces are characters of the game: the top hat for the
red team and the teapot for the blue team. Every stone holds a minigame. In
each round:

- a player of the team whose turn it is rolls the die (1 to 6); the teams
  roll once each in turn, and on a team everyone rolls once before anyone
  rolls again. Before the roll you can see which minigame each face of the
  die would bring, under the board and on little numbered flags over the
  stones;
- the team moves to the square that came up and **that square's minigame
  is played**;
- **whoever wins the minigame keeps the square**: if the team that rolled
  wins, it stays; if it loses, it goes back where it was and the other team
  jumps to the square (if it is ahead of its own). A draw goes to the team
  that rolled;
- the END is only reached with the **exact number**: if the die goes past
  it, the team stays where it is and the other one rolls. Once on the END,
  its minigame still has to be won;
- a square that has been played gets a new minigame, so none repeats while
  there are others left.

The number is decided on the teacher's page. The teacher can roll for
someone, and the die rolls by itself after 25 seconds (4 if that player is
disconnected). The rounds are a **maximum** (30 by default): a game usually
has about 19 minigames of a minute and a half, close to an hour.

A team's score in each minigame is the **average** of its players, so
having one more player is no advantage.

## The minigames

In each round, the square where the last pawn stops decides the minigame,
so every game plays different ones in a different order, with no repeats
while there are others left. Most are played with the
keyboard and a few with the mouse. They have two levels: age 9 and age 13.

### Each on their own screen

| Minigame | How to play |
| --- | --- |
| Typing race | Type the words; every right letter moves you on. Space: turbo |
| Lightning sums | Type the answer to each sum |
| Letter rain | Press each letter before it falls: those that land splash and fill the screen with water |
| Log jump | Space to jump. The others ride beside you as ghosts: ahead with more points, behind with fewer |
| The pagoda | Space when the floor is right above: it has no roof, climb for as long as it holds |
| Arrow memory | Repeat the sequence with the arrow keys |
| Sun catcher | ← → arrows: catch suns, keep away from thorny stones |
| Jumbled letters | Type the hidden word |
| Quick question | Questions on nine topics with four answers: pick with 1, 2, 3 or 4. The faster, the more points, and streaks of right answers give more |

| Falling blocks | Fit the wooden bricks: every full row is cleared away. ← → move, ↑ turns, ↓ lowers, Space drops |
| Find your friend | Somebody from the class hides in the crowd: find them and click on them |
| Stop the clock | The clock hides: count in your head and press Space on the second you are asked for |

There are eight more in `lib/minigames_extra.dart`. Everyone gets exactly
the same game (the same sums, words and obstacles), so the game is fair.

### The questions

"Quick question" mixes nine topics and changes topic with every question:
maths, time (with clocks to read), shapes (with drawings), maps (continents
on a world map, the compass, a plan in squares), flags, geography
(capitals, rivers, mountains, Catalonia), nature and science, language and
English. Many are made on the spot (sums, clocks, the flags of 33
countries...) and the rest come from a bank of over a hundred facts, each
marked for age 9, for age 13 or for everyone. No question repeats while
there are new ones.

To add more, edit the lists at the end of `lib/quiz_bank.dart`: each fact
is one line per language, with the question, the right answer and the
wrong ones separated by `|`.

### The whole class at once

In these, all the players share one game: the pupils send their moves and
the rules run on the teacher's page (`lib/group.dart`). Each needs a least
number of players.

| Minigame | How to play | Players |
| --- | --- | --- |
| The hot bomb | Type words together to throw the bomb to the other team before it goes off | 2 |
| Tug of war | Press ← and → to the beat, all together | 2 |
| Battleships | Attack the other team's sea together: type a square, like B4, or click on it | 2 |
| Team blocks | The whole team fills the same box: everyone moves a brick of their own at once and the rows are everybody's | 2 |
| Treasure thieves | Pick a chest in secret; if two or more pick the same one, you share the treasure | 3 |
| Think alike | Pick what you think most of your team will pick, no talking | 4 |
| Draw it! | One player of each team draws with the mouse and the others type what it is | 4 |
| Finger circuit | Everyone on the same circuit, a new one each time: two or four keys that take turns, with the hands on the keyboard in view | 2 |
| Obstacle course | You run into the screen along a track in the sky: ← → change lane, Space jumps, ↓ ducks. There are blocks, walls, bars, holes and swinging balls, and the others run there as ghosts | 1 |

## Running and publishing

You need Flutter 3.10 or newer
(https://docs.flutter.dev/get-started/install).

    flutter pub get
    flutter test

To try a whole game on one computer, with bots as pupils and no server:

    flutter run -d chrome -t tool/preview_party.dart

To play for real you need the Supabase keys (see below):

    flutter run -d chrome --dart-define-from-file=supabase.json

and the teacher's page opens by adding `#admin` or `?admin` to the address.

On GitHub publishing is automatic: `.github/workflows/pages.yml` tests,
builds and publishes the game on every push to `main`, and adds the `/admin`
page. Turn it on once in Settings → Pages → Source: **GitHub Actions**, and
set the repository variables (Settings → Secrets and variables → Actions →
Variables):

| Variable | What for |
| --- | --- |
| `SUPABASE_URL` | The Supabase project's address |
| `SUPABASE_ANON_KEY` | The project's public key |
| `ADMIN_PIN` | The key of the teacher's page (optional) |

## Supabase

The game uses Supabase Realtime (free plan), with no database tables:

1. Create a free project at https://supabase.com.
2. Copy `supabase.example.json` to `supabase.json` and fill in the Project
   URL and the anon (or publishable) key from Project Settings → API. That
   key is meant to be public; git ignores `supabase.json` all the same.
3. In Realtime → Settings, check that public channels are allowed.

There is one room: everyone who opens the page is in it. The teacher's page
runs the game and sends it to everyone; the pupils send it their score every
2 seconds on a channel only the teacher listens to, so a class of 30 uses
few messages. **Free plan limits**: 200 connections at once and 2 million
messages a month.

Scores come from each pupil's own computer, so this suits a class, not a
serious competition.

## Changing the game

| To change | Edit |
| --- | --- |
| Board squares and special squares | `boardSquares` and `squareKind` in `lib/party.dart` |
| How far each team moves and who keeps the square | `roll` and `_settle` in `lib/party.dart` |
| How long the results and the board stay before going on | `resultsSeconds` and `boardSeconds` in `lib/party.dart` |
| Minigames that last less than the others | `shortGames` in `lib/party.dart` |
| The minigame that always opens the board (now Battleships) | `firstGame` in `lib/party.dart`; empty for none |
| Opening minigames and how long they last | `openers` and `openingSeconds` in `lib/party.dart` |
| Time to roll the die | `rollSeconds` and `awaySeconds` in `lib/party.dart` |
| Seconds of instructions before each minigame | `introSeconds` in `lib/party.dart` |
| Add questions, countries, flags or English words | the lists at the end of `lib/quiz_bank.dart` |
| Add a minigame | a class that extends `MiniGame` and a line in `minis`, in `lib/minigames.dart`, plus the texts `m_name` and `h_name` |
| Board game texts | `lib/party_strings.dart`, in every language |
| Words | `lib/words.dart` |
| Characters and colours | `allLooks` and `scooterColors` in `lib/painter.dart` |
| Board and team colours | `Vint` in `lib/minigames.dart` |

## Where things are

| File | What is in it |
| --- | --- |
| `lib/main.dart` | The screens: joining, waiting room, teams, board, results and the teacher's controls |
| `lib/party.dart` | The rules of the game: room, teams, rounds, board, and how teacher and pupils talk |
| `lib/party_supabase.dart` | The link to Supabase Realtime |
| `lib/board.dart`, `lib/board_scene.dart` | The board: the path and the pieces, and the meadow with its wooden wheels |
| `lib/minigames.dart`, `lib/minigames_extra.dart` | The minigames each player plays on their own screen |
| `lib/group.dart`, `lib/minigames_group.dart`, `lib/group_strings.dart` | The whole-class minigames: the rules, the screens and the texts |
| `lib/minigames_live.dart`, `lib/runner.dart` | The finger circuit (a new circuit every time, with two or four keys that take turns) and the obstacle course, where everyone sees the others run, and the runner seen from behind |
| `lib/tryout.dart` | Trying the minigames out from the teacher's page (the "Try the games" button in the waiting room): one by one, on this computer only, with computer players in the games played together |
| `lib/sea_art.dart` | What Battleships is painted with: the steel board, the water and the radar, the ships, fire, splashes and the keys of the coordinates lesson |
| `lib/board_space.dart` | The board out in space: every square is a planet on an orbit of light, from the Earth to the sun. `spaceBoard = false` in `lib/board.dart` brings back the meadow of `board_scene.dart` |
| `lib/minigames_blocks.dart` | Falling blocks |
| `lib/minigames_wall.dart` | Team blocks: one box for each team, where everyone moves a brick of their own at once |
| `lib/quiz_bank.dart` | The questions of "Quick question": topics, levels and drawings |
| `lib/group_art.dart` | The backgrounds of the whole-class minigames |
| `lib/party_strings.dart` | The board game's texts |
| `lib/game.dart`, `lib/painter.dart` | The typing race (now a minigame) and the animals |
| `lib/characters.dart` | The characters that are things (hat, boot, teapot, robot, cactus, train) and the drawing styles |
| `lib/welcome.dart` | The welcome on the board and the picture of the Enter key |
| `lib/space.dart` | The galaxy of the first screens and the waiting room's dinosaur |
| `lib/lessons.dart`, `lib/words.dart` | Sums and word lists |
| `lib/settings.dart` | What each computer keeps: name, character, language |
| `tool/preview_party.dart` | A test game with bots |
| `test/` | Tests of the game, the minigames and the race |

The fonts, Lilita One and Rubik, have their licences in `assets/fonts`.

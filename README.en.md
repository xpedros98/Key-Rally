# Joc Rally

*[Llegeix-lo en català](README.md)*

A team board game to play in class, made with Flutter. The teacher opens a
room, the pupils join from their own computers and pick a character, and
when the teacher gives the start two teams are made at random. Each round is
a minigame (typing, sums, memory, reflexes...) that everyone plays on their
own screen; the team with the better average moves further on the board. A
game of 8 rounds lasts about an hour.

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
   wait in the room, where they see who else is there.
3. The teacher chooses the rounds, the minutes per minigame and the level
   (age 9 or 13) and presses **Start the game**.
4. **Two teams** come out at random, as even as the numbers allow. The
   teacher can shuffle them again.
5. In each round: the board says which minigame is next, the instructions
   show with a countdown, everyone plays at once, the results show and the
   pawns move on the board.
6. After the last round the team that got furthest wins, and the best
   players are shown.

The teacher moves each step on with one big button, and can end a minigame
early. Whoever arrives late joins the smaller team; whoever leaves stays on
their team, marked as away.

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

50 squares, from START to END, on an old-looking sheet. After each minigame:

- the team that wins the round moves 4 to 6 squares and the other 2 to 4
  (in a draw, 3 to 5 each);
- a **star** square (a tail wind) gives 2 more squares;
- a **puddle** square takes 2 away.

A team's score in each round is the **average** of its players, so having
one more player is no advantage.

## The minigames

Each game picks a few at random from all there are, with no repeats, and
tries not to repeat those of the game before. All are played with the
keyboard and all have two levels: age 9 and age 13.

| Minigame | How to play |
| --- | --- |
| Typing race | Type the words; every right letter moves you on. Space: turbo |
| Lightning sums | Type the answer to each sum |
| Letter rain | Press each letter before it lands |
| Log jump | Space to jump |
| Arrow memory | Repeat the sequence with the arrow keys |
| Sun catcher | ← → arrows: catch suns, keep away from thorny stones |
| Jumbled letters | Type the hidden word |
| Quick question | Pick the answer with 1, 2, 3 or 4; the faster, the more points |

There are eight more in `lib/minigames_extra.dart`. Everyone gets exactly
the same game (the same sums, words and obstacles), so the game is fair.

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
| How far each team moves | `_settle` in `lib/party.dart` |
| Seconds of instructions before each minigame | `introSeconds` in `lib/party.dart` |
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
| `lib/board.dart` | The drawing of the board |
| `lib/minigames.dart`, `lib/minigames_extra.dart` | The minigames |
| `lib/party_strings.dart` | The board game's texts |
| `lib/game.dart`, `lib/painter.dart` | The typing race (now a minigame) and the characters |
| `lib/lessons.dart`, `lib/words.dart` | Sums and word lists |
| `lib/settings.dart` | What each computer keeps: name, character, language |
| `tool/preview_party.dart` | A test game with bots |
| `test/` | Tests of the game, the minigames and the race |

The fonts, Lilita One and Rubik, have their licences in `assets/fonts`.

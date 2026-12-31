# Joc Rally

*[Llegeix-lo en català](README.md)*

A team board game to play in class, made with Flutter. The teacher opens a
room, the pupils join from their own computers and pick a character, and
when the teacher gives the start two teams are made at random. Each round is
a minigame (typing, sums, memory, reflexes...) that everyone plays on their
own screen; the team with the better average keeps the square it was
played for. The first team to reach the end wins; a game usually has about
30 short minigames and lasts a little over an hour.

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
   name, say **how old they are**, pick a character, a ride and a colour,
   and press **Join!**. They wait in the room, where they see who else is
   there and, meanwhile, make a dinosaur in a space suit jump across a moon
   with the space bar.
3. The teacher presses **Start the game**. The level comes from each
   pupil's age; at the very bottom the teacher can fix the one for the
   games played together (9 or 13).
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

A path of 40 planets out in space, from the Earth (START) to a golden sun
(END), with the galaxy drifting behind, planets that sway slowly and an
astronaut floating about (who answers back when clicked). Each team is on
it whole: all its players, small, hopping in a line from planet to planet.
Every planet holds a minigame. In each round:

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
- only the **exact number** stays on the END: if the die goes past it, the
  team reaches the END and comes back by what is left over, and plays the
  minigame of the square it lands on. Once on the END, its minigame still
  has to be won;
- a square that has been played gets a new minigame, so none repeats while
  there are others left.

The number is decided on the teacher's page. The teacher can roll for
someone, and the die rolls by itself after 25 seconds; whoever misses a
turn that way gets another one later. If that player is disconnected, a
teammate rolls after 4 seconds. **Everyone rolls at least once**: there cannot be
fewer rounds than that takes, and more are added if someone comes late or
misses a turn (whoever misses two is no longer waited for). The rounds are set in the waiting room, from 2 to 40 (30
by default, a little over an hour). Each is a minigame, and the END can
only be reached in the last one.

A team's score in each minigame is the **average** of its players, so
having one more player is no advantage.

## The minigames

In each round, the square where the team stops decides the minigame, so
every game plays different ones in a different order, with no repeats while
there are others left. With 35 rounds or more they all come up; in a shorter
game, the ones left out go first in the next. Most are played with the
keyboard and a few with the mouse.

They all have **two levels**, easy and hard. In the ones each player plays
on their own screen, every pupil plays at the level of their own age: easy
up to 10, hard from 11 (`easyUpTo` in `lib/party.dart`). In the ones for the
whole class the youngest in the room decides: with anyone of 10 or under,
they are played at the easy level.

From the waiting room the teacher can go through all of them with the
**Try the games** button: one by one, on that computer only, with computer
players in the games played together.

### Each on their own screen

| Minigame | How to play |
| --- | --- |
| Lightning sums | A path of stones: each answer is where the next sum starts. Your character hops from stone to stone, and the stone you are on and the sum to do stand out |
| Letter rain | Press each letter before it falls. It opens with the hands on the keyboard and only two letters (F and J), and adds more; the ones that land fill the screen with water |
| Log jump | Space to jump. There are hanging planks to climb, some with a log on them, and birds flying over: land on one and it sends you up again. At 13 there are also ponds, stacks of logs and low birds (↓ to duck). The others ride beside you as ghosts |
| The pagoda | Space when the floor is right above: it has no roof, climb for as long as it holds |
| Sun catcher | ← → arrows: catch suns, keep away from thorny stones |
| Jumbled letters | Type the hidden word |
| Quick question | Questions on nine topics with four answers: pick with 1, 2, 3 or 4. The faster, the more points, and streaks of right answers give more |
| Fill in the gaps | A picture without its names (the body, the hand, the face, the organs, the world, the compass): pick with 1–4 the name of the part pointed at. Each right answer says in a sentence what it is or what it is for, and each mistake shows where the name you picked really goes |
| How many? | Count what moves across the sky before it disappears and type how many there were: on answering, they are ringed and numbered, in green or in red |
| Colour lanterns | What colour is the word painted in? All the lanterns hang from a rope and each option is the colour it stands for. Press 1, 2, 3 or 4 |
| The maze of the sun | Take your character to the sun with the arrows; the others show as ghosts along the way. Every new maze changes colours |
| Snake | Eat the letters of a word in order. The bar at the edge sets the speed with the mouse, and the arrow of the way it is already going makes it dash |
| Pairs | Turn cards over and find the pairs |
| The lost letter | Which letter is missing from the word? |
| Park the car | A car park seen from above: drive to the green bay and stop straight. ↑ speeds up, ↓ brakes and reverses, ← → turn, Space stops |
| The water bucket | Draw guides with the mouse so the water of the big bucket fills the small one: half of it is enough. The water comes out when the pencil is let go of. The R key, or the red button, starts the same level again, and so does losing too much water |
| Light the bulbs | Click the cables to turn them and take the current from the batteries to every bulb. It opens with an example that plays itself; later there are switches, cables that split and pieces of wood and plastic, which stop the current |
| The colour workshop | Click the pots to mix paint drop by drop, and paint each part of the picture the colour it asks for. It starts with the rainbow and the three primaries; then come other pictures, with white and black. A wrong mix says what is missing or left over, and the right ones are kept in a notebook |
| The endless tunnel | A futuristic tunnel that never ends, with eight lanes in a circle: ← → goes round the floor, the walls and the ceiling. All there is to do is dodge what comes (blocks, blocks that slide and lasers, sometimes in a spiral), faster and faster. The others show as ghosts |
| Tin shooting | Click the tins as they fall: they are blown away. Golden ones drop coins that pile up on the floor; bombs go off and dirty the screen for a while |
| The feather | Keep it up: move the bellows with ← → or the mouse and squeeze them with Space to blow |
| Find your friend | Somebody from the class hides in the crowd: find them and click on them. With each friend found the place changes (park, beach, snow, a fair at night) and so does the way people move |
| Stop the clock | The clock blurs and hides: count in your head and press Space on the second you are asked for. Three goes |

Everyone gets exactly the same game (the same sums, words and obstacles), so
the game is fair. Some minigames last less than others: Stop the clock and
the questions are shorter.

**Keyboard or mouse.** Most minigames are there to practise the keyboard.
Whoever clicks twice in a row with the mouse in one of those gets a notice:
"This game is played on the keyboard, not with the mouse!". The ones that do
use the mouse are in `mouseGames`, in `lib/minigames.dart`.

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
| Battleships | First each player places a ship in the team's sea; then attack the other team's sea by typing a square, like B4. The mouse names the square but does not fire. At age 9 the sea goes from A to F. It is always the first minigame on the board | 2 |
| Team blocks | The whole team fills the same box: everyone moves a brick of their own at once and the rows are everybody's | 2 |
| Draw it! | One player of each team draws with the mouse and the others type what it is. Each turn opens by saying whether you draw or guess, nothing stops between drawings and a gallery of them all comes at the end | 4 |
| Typing race | Everyone on the same circuit seen from above, a new one each time, that goes round the word and the hands on the keyboard: type words to lap it and see where the others are | 1 |
| Obstacle course | You glide into the screen along a track in the sky in a pod of your colour with your face on it: ← → change lane (the track tips), Space jumps, ↓ goes flat. There are blocks, walls, bars, holes and swinging balls, turbos on the floor that give you a push, and the others go there as ghosts | 1 |

### Learning games and fun games

The length is the most each minigame can last, without the 12 seconds of
instructions: 90 seconds unless it says otherwise. The ones marked 🏁 end
sooner if someone finishes: Tic-Toc, when a player has had their three
goes; Battleships, when a team sinks the whole of the other's fleet. The
first minigame of a game lasts 60 seconds at most.

**Learning games**

| Game | What it practises | Length, about |
|---|---|---|
| Typing race | typing words | 1 min 30 s |
| Letter rain | typing, letter by letter | 1 min 30 s |
| Lightning sums | mental arithmetic | 1 min 30 s |
| How many? | counting and visual memory | 1 min 30 s |
| Jumbled letters | spelling and vocabulary | 1 min 30 s |
| The lost letter | spelling | 1 min |
| Snake | spelling a word in order | 1 min 30 s |
| Quick question | general knowledge | 1 min |
| Fill in the gaps | vocabulary, naming the parts of a picture | 1 min 30 s |
| The balance | density and weight | 2 min 15 s |
| Light the bulbs | electricity: circuits, switches, conductors and insulators | 2 min |
| The colour workshop | mixing colours: primaries, secondaries, proportions, white and black | 1 min 30 s |
| The water bucket | gravity (borderline: also a game of drawing paths) | 2 min |
| Colour lanterns | attention, colour against word (borderline) | 1 min 30 s |
| Pairs | memory (borderline) | 1 min 30 s |

**Fun games**

| Game | Kind | Length, about |
|---|---|---|
| Log jump | reflexes | 1 min 30 s |
| Fire fighter | reflexes | 1 min 30 s |
| Obstacle course | reflexes, everyone at once | 1 min 30 s |
| The endless tunnel | reflexes | 1 min 30 s |
| Tin shooting | aiming with the mouse | 1 min 30 s |
| The feather | skill | 1 min |
| The pagoda | precision | 1 min |
| The team pagoda | precision, in teams | 1 min |
| Tic-Toc 🏁 | counting seconds in your head | 46 s |
| The maze of the sun | maze | 1 min |
| Park the car | driving | 1 min 30 s |
| Team blocks | fitting pieces, in teams | 1 min 30 s |
| Wreck it all | free play; played at the very end, once the winner is known, for no points | 1 min 30 s |
| Find your friend | searching the crowd (sometimes with a clue to read) | 1 min |
| Battleships 🏁 | team strategy (coordinates like B4) | 3 min 40 s (easy level) or 3 min 45 s (hard) |
| Draw it! | drawing and guessing | 1 min 30 s |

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
| Minigames that last less or more than the others | `shortGames`, `extraSeconds` and `olderExtra` in `lib/party.dart` |
| Up to what age the easy level is played | `easyUpTo` in `lib/party.dart` |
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
| `lib/board.dart`, `lib/board_scene.dart` | The board: the path and the teams hopping along it, and the old meadow with its wooden wheels |
| `lib/minigames.dart`, `lib/minigames_extra.dart` | The minigames each player plays on their own screen |
| `lib/group.dart`, `lib/minigames_group.dart`, `lib/group_strings.dart` | The whole-class minigames: the rules, the screens and the texts |
| `lib/minigames_live.dart` | The games where everyone sees the others move: the circuit (with words or with finger drills) and the obstacle course |
| `lib/minigames_labels.dart` | Fill in the gaps: the pictures, where each name goes, the names and the sentence about each part (`labelFacts`) in each language |
| `lib/minigames_air.dart` | Tin shooting and The feather |
| `lib/minigames_park.dart` | Park the car |
| `lib/minigames_water.dart` | The water bucket |
| `lib/minigames_wires.dart` | Light the bulbs |
| `lib/minigames_paints.dart` | The colour workshop |
| `lib/minigames_tunnel.dart` | The endless tunnel |
| `lib/runner.dart` | A runner seen from behind that is no longer used |
| `lib/tryout.dart` | Trying the minigames out from the teacher's page (the "Try the games" button in the waiting room): one by one, on this computer only, with computer players in the games played together |
| `lib/sea_art.dart` | What Battleships is painted with: the steel board, the water and the radar, the ships, fire, splashes and the keys of the coordinates lesson |
| `lib/board_space.dart` | The board out in space: every square is a planet on an orbit of light, from the Earth to the sun. `spaceBoard = false` in `lib/board.dart` brings back the meadow of `board_scene.dart` |
| `lib/minigames_blocks.dart` | The bricks of Team blocks: shapes and colours |
| `lib/minigames_wall.dart` | Team blocks: one box for each team, where everyone moves a brick of their own at once |
| `lib/quiz_bank.dart` | The questions of "Quick question": topics, levels and drawings |
| `lib/group_art.dart` | The backgrounds of the whole-class minigames |
| `lib/party_strings.dart` | The board game's texts |
| `lib/game.dart`, `lib/painter.dart` | The old typing race, along a single road, and the animals |
| `lib/characters.dart` | The characters that are things (hat, boot, teapot, robot, cactus, train) and the drawing styles |
| `lib/welcome.dart` | The welcome on the board and the picture of the Enter key |
| `lib/space.dart` | The galaxy of the first screens and the waiting room's dinosaur |
| `lib/lessons.dart`, `lib/words.dart` | Sums and word lists |
| `lib/settings.dart` | What each computer keeps: name, age, character, language |
| `tool/preview_party.dart` | A test game with bots |
| `test/` | Tests of the game, the minigames and the race |

The fonts, Lilita One and Rubik, have their licences in `assets/fonts`.

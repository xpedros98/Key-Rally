import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'lessons.dart';
import 'settings.dart';
import 'words.dart';

enum Mode { menu, countdown, running, paused, finished }

class Rival {
  const Rival(this.id, this.lettersPerMinute);
  final String id;
  final int lettersPerMinute;
  int get wpm => lettersPerMinute ~/ 5;
}

/// A player on the shared online road.
class Rider {
  Rider(this.id, this.name, this.look);
  final String id;
  final String name;
  final String look; // a key of allLooks
  int? color; // vehicle colour, 0xAARRGGBB
  String vehicle = 'scooter';
  double pos = 0;
  int wpm = 0;
}

/// The computer rivals. One comes out at random and rides at about the
/// player's own pace, so their speeds here only matter as a look.
const rivals = [Rival('frog', 80), Rival('rabbit', 140), Rival('owl', 230)];
const distances = [90, 160, 260];
const lettersForTurbo = 25;

/// Letters a second the scenery rolls by on its own during a race, typing
/// or not, so the ride never stands still.
const cruiseSpeed = 3.0;
const turboSeconds = 5.0;
const turboBoost = 1.6;

/// Gift boxes stand on the road every [boxGap] letters, the same for
/// everyone. Whoever is at the tail always gets a rocket from one.
const boxGap = 35.0;
const boxStart = 20.0;
double boxAt(int i) => boxStart + i * boxGap;

/// How far behind counts as "at the tail", and how long there before a
/// rocket arrives by itself.
const tailGap = 12.0;
const tailSeconds = 8.0;
const rocketSeconds = 2.0;

/// A plane from a gift box: you take off and fly ahead by yourself, this
/// long and this many letters a second, on top of what you type.
const planeSeconds = 4.0;
const planeSpeed = 3.0;
const shieldHits = 2;

/// One lap of the online circuit, in letters.
const lapLength = 100.0;

const _plainLetters = {
  'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n', //
  'à': 'a', 'è': 'e', 'ò': 'o', 'ï': 'i', 'ç': 'c', //
};

/// What each accent key, pressed before a vowel, turns it into. Catalan
/// uses both: the acute ´ (é í ó ú) and the grave ` (à è ò).
const _accents = {
  '´': {'a': 'á', 'e': 'é', 'i': 'í', 'o': 'ó', 'u': 'ú'},
  '`': {'a': 'à', 'e': 'è', 'o': 'ò'},
};

String plain(String c) => _plainLetters[c] ?? c;

/// All the rules of the race, with no drawing code.
/// [notifyListeners] fires on events (a key, a new mode); [frame] fires every
/// animation frame.
class Game extends ChangeNotifier {
  Game(this.settings, {math.Random? random})
      : _random = random ?? math.Random();

  final Settings settings;
  final math.Random _random;
  final ValueNotifier<int> frame = ValueNotifier(0);

  Mode mode = Mode.menu;
  double clock = 0; // drives the scenery
  double cruise = 0; // scenery scroll behind the menu
  double countdown = 0;

  int length = distances[1];
  Rival rival = rivals[0];
  double position = 0; // where the scooter is drawn
  double target = 0; // where typing has taken it
  double speed = 0; // letters a second, smoothed: how fast it feels
  double travel = 0; // how far the scenery has rolled, in letters
  double _roll = 0; // 0 standing at the line, 1 cruising

  /// How fast it feels: a little when just cruising, 1 at a good typing
  /// pace, more with a turbo or a rocket.
  double get feel => ((speed + _roll * 1.2) / 3.5).clamp(0.0, 2.0).toDouble();
  double plane = 0; // seconds of flight left
  double _pace = 0; // letters a second lately, typed or flown
  double _lastTarget = 0;
  double sinceBox = 99; // seconds since the last gift box opened
  String prize = ''; // what it gave: rocket, shield, turbo or plane

  /// How far off the ground the plane is, 0 to 1: it climbs and lands
  /// gently.
  double get flight => plane <= 0
      ? 0
      : math.min(1.0, math.min((planeSeconds - plane) / .4, plane / .4));
  double rivalPosition = 0;
  double time = 0;

  String word = ''; // what to type; in maths, the answer
  String nextWord = '';
  String question = ''; // in maths, the sum the word answers
  String nextQuestion = '';
  List<String> _recent = [];
  int index = 0;
  int correct = 0;
  int wrong = 0;
  int streak = 0;
  int bestStreak = 0;
  double charge = 0; // 0 to 1
  double turbo = 0; // seconds left
  double skid = 0; // seconds left
  String accentPressed = ''; // the accent key waiting for its vowel
  Map<String, int> missedNow = {};

  bool won = false;
  bool isRecord = false;
  double _sinceFinish = 0;

  // Objects on the road.
  int nextBox = 0; // the first box still ahead
  bool hasRocket = false; // waiting for Enter
  double rocket = 0; // seconds of flight left
  double _rocketLeft = 0; // letters the rocket still has to add
  int shield = 0; // mistakes it will still forgive
  double _tail = 0; // seconds spent at the tail
  String flash = ''; // a strings key for what just happened
  double flashTime = 0;
  bool usedRocket = false;

  /// The endless shared road: no rival, no finish line.
  bool online = false;

  /// The circuit view: the same shared road, drawn as a loop of [lapLength]
  /// letters with the laps counted. Only this player's screen changes.
  bool circuit = false;
  int _lapsSeen = 0;

  /// Laps completed on the circuit.
  int get laps => circuit ? math.max(0, (target / lapLength).floor()) : 0;
  Iterable<Rider> others = const [];

  bool get racing =>
      mode == Mode.countdown || mode == Mode.running || mode == Mode.paused;
  int get wpm => time > 1 ? (correct / 5 / (time / 60)).round() : 0;
  int get accuracy =>
      correct + wrong == 0 ? 100 : (100 * correct / (correct + wrong)).round();
  int? get record => settings.best[settings.raceKey];
  bool get turboReady => charge >= 1 && turbo == 0;

  /// The Spanish keyboard, with its ñ key; Catalan is typed on it too.
  bool get spanish => settings.wordLang != 'en';
  bool get catalan => settings.wordLang == 'ca';
  bool get maths => settings.practice == 'math';
  bool get course => settings.practice == 'lessons';

  /// The keys the current lesson uses; null outside the finger course.
  Set<String>? get lessonSet =>
      course ? lessonKeys(settings.lesson, settings.wordLang) : null;

  String get currentLetter => index < word.length ? word[index] : '';

  /// The accent key the current letter needs first, or '' for none.
  String get neededAccent {
    if (!settings.strict) return '';
    for (final e in _accents.entries) {
      if (e.value.containsValue(currentLetter)) return e.key;
    }
    return '';
  }

  /// The key to highlight on the on-screen keyboard.
  String get nextKey {
    final c = currentLetter;
    final accent = neededAccent;
    if (accent.isNotEmpty && accentPressed != accent) return accent;
    return c == 'ñ' || c == 'ç' ? c : plain(c);
  }

  List<String> get topMissed {
    final e = missedNow.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return e.take(4).map((x) => x.key.toUpperCase()).toList();
  }

  /// Call after changing a setting, so the menu redraws and it is saved.
  void settingsChanged() {
    settings.save();
    notifyListeners();
  }

  /// The word lengths, from the easiest to all of them mixed.
  static const wordLengths = [3, 4, 5, 6, 7, 8, 0];

  /// How many levels the current practice has, and which one is on.
  int get levels => maths
      ? 4
      : course
          ? lessons.length
          : wordLengths.length;
  int get level => maths
      ? settings.mathLevel
      : course
          ? settings.lesson
          : math.max(0, wordLengths.indexOf(settings.wordLength));

  /// Moves to a harder (+1) or easier (-1) level, even in the middle of a
  /// race: the roads that never end would get dull otherwise. The word
  /// being typed is swapped for one of the new level. False at either end.
  bool changeLevel(int step) {
    final to = (level + step).clamp(0, levels - 1).toInt();
    if (to == level) return false;
    if (maths) {
      settings.mathLevel = to;
    } else if (course) {
      settings.lesson = to;
    } else {
      settings.wordLength = wordLengths[to];
    }
    if (racing) {
      index = 0;
      accentPressed = '';
      _recent = [];
      final first = _pick();
      word = first.$1;
      question = first.$2;
      _recent = [word];
      _queueNext();
    }
    settingsChanged();
    return true;
  }

  void start() {
    // Ignore keys still being hammered as the race ends.
    if (mode == Mode.finished && _sinceFinish < .6) return;
    online = circuit = false;
    others = const [];
    _reset();
  }

  /// Joins the shared road, seen as a straight line or, with [circuit], as
  /// a loop. The countdown runs while it connects.
  void startOnline({bool circuit = false}) {
    online = true;
    this.circuit = circuit;
    _reset();
  }

  /// Puts the scooter at [p] on the road, as if typing had taken it there.
  void placeAt(double p) {
    position = target = _lastTarget = p;
    speed = _pace = 0;
    nextBox = ((p - boxStart) / boxGap).floor() + 1;
    _lapsSeen = laps;
    notifyListeners();
  }

  /// Where the first rider is: the rival, or the best player online.
  double get leader {
    if (!online) return rivalPosition;
    return others.fold<double>(target, (m, r) => math.max(m, r.pos));
  }

  /// Well behind the leader, and (online) behind everyone.
  bool get atTail {
    if (leader - target < tailGap) return false;
    return !online || others.every((r) => r.pos >= target);
  }

  void _say(String key) {
    flash = key;
    flashTime = 2.2;
  }

  void _openBox() {
    sinceBox = 0;
    if (atTail) {
      hasRocket = true;
      prize = 'rocket';
    } else {
      switch (_random.nextInt(3)) {
        case 0:
          shield = shieldHits;
          prize = 'shield';
        case 1:
          charge = 1;
          prize = 'turbo';
        default:
          plane = planeSeconds;
          prize = 'plane';
      }
    }
    _say('got$prize');
  }

  /// Flies to just ahead of the leader.
  void fireRocket() {
    if (mode != Mode.running || !hasRocket) return;
    hasRocket = false;
    usedRocket = true;
    plane = 0; // the rocket takes over
    rocket = rocketSeconds;
    _rocketLeft = math.max(0.0, leader + 2 - target);
    _tail = 0;
    notifyListeners();
  }

  void _reset() {
    length = distances[settings.distance];
    rival = rivals[_random.nextInt(rivals.length)];
    speed = _pace = _lastTarget = travel = _roll = 0;
    position = target = rivalPosition = time = charge = turbo = skid = 0;
    index = correct = wrong = streak = bestStreak = 0;
    accentPressed = '';
    missedNow = {};
    nextBox = 0;
    hasRocket = usedRocket = false;
    rocket = _rocketLeft = _tail = flashTime = plane = 0;
    sinceBox = 99;
    shield = 0;
    _lapsSeen = 0;
    flash = '';
    _recent = [];
    final first = _pick();
    word = first.$1;
    question = first.$2;
    _recent = [word];
    _queueNext();
    countdown = 3;
    mode = Mode.countdown;
    notifyListeners();
  }

  void toMenu() {
    mode = Mode.menu;
    online = circuit = false;
    others = const [];
    turbo = skid = plane = 0;
    notifyListeners();
  }

  void pause() {
    // The shared road never stops; you just stand still.
    if (mode != Mode.running || online) return;
    mode = Mode.paused;
    notifyListeners();
  }

  void resume() {
    if (mode != Mode.paused) return;
    mode = Mode.running;
    notifyListeners();
  }

  void tick(double dt) {
    if (mode != Mode.paused) clock += dt;
    switch (mode) {
      case Mode.menu:
        cruise += dt * 150;
        break;
      case Mode.countdown:
        countdown -= dt;
        if (countdown <= 0) {
          mode = Mode.running;
          notifyListeners();
        }
        break;
      case Mode.running:
        _race(dt);
        break;
      case Mode.finished:
        _sinceFinish += dt;
        speed *= math.max(0.0, 1 - dt * 3); // rolls to a stop
        _roll *= math.max(0.0, 1 - dt * 1.5);
        travel += (_roll * cruiseSpeed + speed) * dt;
        break;
      case Mode.paused:
        break;
    }
    frame.value++;
  }

  void _race(double dt) {
    time += dt;
    final hadTurbo = turbo > 0;
    turbo = math.max(0.0, turbo - dt);
    skid = math.max(0.0, skid - dt);
    sinceBox += dt;
    if (plane > 0) {
      target += planeSpeed * math.min(dt, plane);
      plane = math.max(0.0, plane - dt);
    }
    if (rocket > 0) {
      final step = _rocketLeft * math.min(1.0, dt / rocket);
      target += step;
      _rocketLeft -= step;
      rocket = math.max(0.0, rocket - dt);
      position = _lastTarget = target; // no lag: it is a rocket
      if (dt > 0) speed = math.min(40.0, step / dt);
    } else if (dt > 0) {
      // The ride glides at your typing pace instead of lurching forward on
      // every letter: a right key is a gentle push that builds up and fades,
      // never a jump.
      _pace += ((target - _lastTarget) / dt - _pace) * math.min(1.0, dt / 1.8);
      _lastTarget = target;
      final want =
          (_pace + (target - position) * .8).clamp(0.0, 40.0).toDouble();
      speed += (want - speed) * math.min(1.0, dt * 2.5);
      position += speed * dt;
    }
    // The scenery keeps rolling at a steady pace, and typing adds to it.
    _roll += (1 - _roll) * math.min(1.0, dt * 1.2);
    travel += (_roll * cruiseSpeed + speed) * dt;
    flashTime = math.max(0.0, flashTime - dt);
    while (target >= boxAt(nextBox)) {
      nextBox++;
      if (rocket == 0) _openBox(); // a rocket flies over them
      notifyListeners();
    }
    if (laps > _lapsSeen) {
      _lapsSeen = laps;
      _say('lapdone');
      notifyListeners();
    }
    // Nobody stays stuck at the back.
    if (atTail && !hasRocket && rocket == 0) {
      _tail += dt;
      if (_tail >= tailSeconds) {
        hasRocket = true;
        _tail = 0;
        _say('gotrocket');
        notifyListeners();
      }
    } else {
      _tail = 0;
    }
    if (online) {
      if (hadTurbo && turbo == 0) notifyListeners();
      return;
    }
    // The rival rides at about your own pace, whoever you are: half what
    // you usually do, half what you are doing now. It eases off when it
    // leads and pushes when it trails, so the race stays close.
    final now = time > 0 ? correct / time : 0.0;
    final live = math.min(1.0, time / 8);
    final mine = settings.pace * (1 - live * .5) + now * live * .5;
    final band = ((target - rivalPosition) * .015).clamp(-.25, .25);
    rivalPosition += dt *
        math.max(.5, mine * .97) *
        (1 + band) *
        (1 + .15 * math.sin(time * .9));
    if (target >= length || rivalPosition >= length) {
      _finish();
    } else if (hadTurbo && turbo == 0) {
      notifyListeners();
    }
  }

  /// A key from the on-screen or the physical keyboard.
  void press(String key) {
    if (mode != Mode.running) return;
    var c = key.toLowerCase();
    if (c == ' ') {
      fireTurbo();
      return;
    }
    if (_accents.containsKey(c)) {
      accentPressed = c;
      notifyListeners();
      return;
    }
    if (accentPressed.isNotEmpty) {
      c = _accents[accentPressed]![c] ?? c;
      accentPressed = '';
    }
    if (!RegExp(r'^[a-záéíóúàèòüïñç0-9]$').hasMatch(c)) return;

    final want = currentLetter;
    final ok = c == want || (!settings.strict && plain(c) == plain(want));
    ok ? _right() : _wrong(want);
    notifyListeners();
  }

  void fireTurbo() {
    if (mode != Mode.running || !turboReady) return;
    turbo = turboSeconds;
    charge = 0;
    notifyListeners();
  }

  void _right() {
    correct++;
    index++;
    streak++;
    bestStreak = math.max(bestStreak, streak);
    target += turbo > 0 ? turboBoost : 1;
    if (turbo == 0) {
      charge += 1 / lettersForTurbo;
      if (charge > .999) charge = 1;
    }
    if (index >= word.length) {
      word = nextWord;
      question = nextQuestion;
      index = 0;
      _queueNext();
      if (_recent.length > 8) _recent.removeAt(0);
    }
  }

  void _wrong(String want) {
    wrong++;
    missedNow[want] = (missedNow[want] ?? 0) + 1;
    if (shield > 0) {
      // The shield takes the knock: no skid, nothing lost.
      shield--;
      return;
    }
    streak = 0;
    charge *= .5;
    turbo = 0;
    skid = .4;
  }

  void _finish() {
    mode = Mode.finished;
    _sinceFinish = 0;
    won = target >= rivalPosition;
    // Remember how fast this player goes, for the next rival.
    if (time > 5) settings.pace = settings.pace * .5 + correct / time * .5;
    isRecord = won && wpm > (record ?? 0);
    if (isRecord) settings.best[settings.raceKey] = wpm;
    settings.missed.updateAll((_, v) => v * .8);
    missedNow
        .forEach((k, v) => settings.missed[k] = (settings.missed[k] ?? 0) + v);
    settings.save();
    notifyListeners();
  }

  void _queueNext() {
    final next = _pick();
    nextWord = next.$1;
    nextQuestion = next.$2;
    _recent.add(nextWord);
  }

  /// The next thing to type, and in maths the question it answers.
  (String, String) _pick() {
    if (maths) {
      // Avoid the same answer twice in a row.
      for (var i = 0;; i++) {
        final p = mathProblem(_random, settings.mathLevel);
        if (i > 5 || !_recent.contains(p.$1)) return p;
      }
    }
    if (course) return (_lessonWord(), '');
    return (_word(), '');
  }

  /// Half real words, when there are any with only the lesson's keys, and
  /// half drills on the newest keys.
  String _lessonWord() {
    final lang = settings.wordLang;
    final keys = lessonSet!;
    final pool = '${wordLists[lang]} ${lessonWords[lang]}'
        .trim()
        .split(RegExp(r'\s+'))
        .toSet()
        .where((w) =>
            w.length < 9 &&
            !_recent.contains(w) &&
            w.split('').every((c) => keys.contains(c)))
        .toList();
    if (pool.length >= 3 && _random.nextBool()) {
      return pool[_random.nextInt(pool.length)];
    }
    return drill(_random, keys, newKeys(settings.lesson, lang));
  }

  /// Words with letters you often miss come up more.
  String _word() {
    final n = settings.wordLength;
    final pool = wordLists[settings.wordLang]!
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) =>
            !w.contains(RegExp('[üï·]')) &&
            !_recent.contains(w) &&
            (n == 0 ? w.length > 2 && w.length < 9 : w.length == n))
        .toList();
    double weight(String w) => w.split('').fold(
        1.0, (s, c) => s + math.min(settings.missed[c] ?? 0.0, 6.0) * .25);
    var r = _random.nextDouble() * pool.fold(0.0, (s, w) => s + weight(w));
    for (final w in pool) {
      r -= weight(w);
      if (r <= 0) return w;
    }
    return pool.last;
  }

  @override
  void dispose() {
    frame.dispose();
    super.dispose();
  }
}

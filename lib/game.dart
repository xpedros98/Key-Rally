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

/// Tune the difficulty here.
const rivals = [Rival('frog', 80), Rival('rabbit', 140), Rival('owl', 230)];
const distances = [90, 160, 260];
const lettersForTurbo = 25;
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

  /// The online circuit: the road closed into a loop of [lapLength] letters,
  /// where what counts is the laps.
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

  void start() {
    // Ignore keys still being hammered as the race ends.
    if (mode == Mode.finished && _sinceFinish < .6) return;
    online = circuit = false;
    others = const [];
    _reset();
  }

  /// Joins the endless road, or the circuit. The countdown runs while it
  /// connects.
  void startOnline({bool circuit = false}) {
    online = true;
    this.circuit = circuit;
    _reset();
  }

  /// Puts the scooter at [p] on the road, as if typing had taken it there.
  void placeAt(double p) {
    position = target = p;
    speed = 0;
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
    if (atTail) {
      hasRocket = true;
      _say('gotrocket');
    } else if (_random.nextBool()) {
      shield = shieldHits;
      _say('gotshield');
    } else {
      charge = 1;
      _say('gotturbo');
    }
  }

  /// Flies to just ahead of the leader.
  void fireRocket() {
    if (mode != Mode.running || !hasRocket) return;
    hasRocket = false;
    usedRocket = true;
    rocket = rocketSeconds;
    _rocketLeft = math.max(0.0, leader + 2 - target);
    // On the circuit a rocket is worth one lap at most.
    if (circuit) _rocketLeft = math.min(_rocketLeft, lapLength);
    _tail = 0;
    notifyListeners();
  }

  void _reset() {
    length = distances[settings.distance];
    rival = rivals[settings.rival];
    position = target = rivalPosition = time = charge = turbo = skid = 0;
    index = correct = wrong = streak = bestStreak = 0;
    accentPressed = '';
    missedNow = {};
    nextBox = 0;
    hasRocket = usedRocket = false;
    rocket = _rocketLeft = _tail = flashTime = 0;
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
    turbo = skid = 0;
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
        break;
      case Mode.paused:
        break;
    }
    frame.value++;
  }

  void _race(double dt) {
    time += dt;
    final from = position;
    final hadTurbo = turbo > 0;
    turbo = math.max(0.0, turbo - dt);
    skid = math.max(0.0, skid - dt);
    if (rocket > 0) {
      final step = _rocketLeft * math.min(1.0, dt / rocket);
      target += step;
      _rocketLeft -= step;
      rocket = math.max(0.0, rocket - dt);
      position = target; // no lag: it is a rocket
    }
    position += (target - position) * math.min(1.0, dt * 7);
    if (dt > 0) {
      final now = ((position - from) / dt).clamp(0.0, 40.0).toDouble();
      speed += (now - speed) * math.min(1.0, dt * 5);
    }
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
    // The rival speeds up and slows down a little, like a real rider.
    rivalPosition +=
        dt * rival.lettersPerMinute / 60 * (1 + .22 * math.sin(time * .9));
    if (position >= length - .05 || rivalPosition >= length) {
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
    won = position >= rivalPosition;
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

import 'dart:math' as math;

/// One step of the finger course: the keys it adds, and a key into [strings]
/// that says which fingers press them.
class Lesson {
  const Lesson(this.keys, this.fingers);
  final String keys;
  final String fingers;
}

/// The course starts with one finger on one key and adds keys a few at a
/// time, so each lesson only asks for letters already learnt.
const lessons = [
  Lesson('fj', 'l0'), // index fingers on their bumps
  Lesson('dk', 'l1'),
  Lesson('sl', 'l2'),
  Lesson('añ', 'l3'), // the whole home row
  Lesson('ei', 'l4'),
  Lesson('ru', 'l5'),
  Lesson('gh', 'l6'),
  Lesson('oty', 'l7'),
  Lesson('nmcv', 'l8'),
  Lesson('pbwqxzç', 'l9'),
];

/// Where each finger rests. The keyboard drawn in English has no ñ.
const homeRow = 'asdfjklñ';

/// Whether [key] is on the keyboard for [lang]. Catalan is typed on the
/// Spanish keyboard, so it keeps the ñ key (home of the right little finger)
/// and adds ç.
bool _onKeyboard(String key, String lang) => switch (key) {
      'ñ' => lang != 'en',
      'ç' => lang == 'ca',
      _ => true,
    };

/// The keys of lesson [n] (from 0) and all those before it.
Set<String> lessonKeys(int n, String lang) => {
      for (var i = 0; i <= n && i < lessons.length; i++)
        ...newKeys(i, lang).split(''),
    };

/// The keys lesson [n] adds.
String newKeys(int n, String lang) =>
    lessons[n].keys.split('').where((k) => _onKeyboard(k, lang)).join();

/// Real words for the first lessons, which the main lists have few of.
const lessonWords = {
  'ca': 'ala sal sala salsa falda fals falsa fada dada dalla falla alfa '
      'alfals all alls las lassa fas sals',
  'es': 'ala alas sal sala salas salsa falda faldas las das asa asas dada '
      'daña saña jala jalas',
  'en': 'as ask asks add adds all fall falls dad dads sad lad lads flask '
      'salad alfalfa',
};

/// A practice string from the lesson's keys, mostly the new ones:
/// "fjjf", "dkfd"...
String drill(math.Random r, Set<String> keys, String fresh) {
  final all = keys.toList()..sort();
  final news = fresh.split('').where(keys.contains).toList();
  final n = 3 + r.nextInt(3);
  return List.generate(
      n,
      (_) => news.isNotEmpty && r.nextDouble() < .6
          ? news[r.nextInt(news.length)]
          : all[r.nextInt(all.length)]).join();
}

/// A sum for maths mode: (answer, question). Levels: 0 addition,
/// 1 subtraction, 2 times tables, 3 a mix with division too.
(String, String) mathProblem(math.Random r, int level) {
  final kind = level >= 3 ? r.nextInt(4) : level;
  switch (kind) {
    case 0:
      final a = 1 + r.nextInt(10), b = 1 + r.nextInt(10);
      return ('${a + b}', '$a + $b');
    case 1:
      final a = 2 + r.nextInt(19), b = 1 + r.nextInt(a);
      return ('${a - b}', '$a − $b');
    case 2:
      final a = 2 + r.nextInt(9), b = 2 + r.nextInt(9);
      return ('${a * b}', '$a × $b');
    default:
      final b = 2 + r.nextInt(9), q = 1 + r.nextInt(10);
      return ('$q', '${b * q} ÷ $b');
  }
}

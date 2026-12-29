import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'strings.dart';
import 'words.dart';

/// The player's choices, records and most-missed letters, kept on the device.
class Settings {
  Settings({this.uiLang = 'ca'});

  int wordLength = 4; // 3 to 8, or 0 for all lengths
  String wordLang = 'ca';
  int rival = 0;
  int distance = 1;
  bool strict = false; // require accents and ñ
  String uiLang;
  String name = ''; // shown to others on the online road
  int age = 9; // what the player says at the door: it sets the level
  String animal = 'fox';
  int? color; // vehicle colour as 0xAARRGGBB; null for the animal's own
  String vehicle = 'scooter'; // scooter, bike or skate
  String practice = 'words'; // words, math or lessons
  int mathLevel = 3; // 0 addition, 1 subtraction, 2 times tables, 3 mixed
  int lesson = 0; // finger course lesson, from 0
  bool guideSeen = false; // the hand guide opens before the first lesson
  double pace = 1; // letters a second in past races: the rival rides at it
  Map<String, int> best = {};
  Map<String, double> missed = {};

  String get raceKey => switch (practice) {
        'math' => 'math$mathLevel-$rival-$distance',
        'lessons' => 'lesson$lesson-$wordLang-$rival-$distance',
        _ => '$wordLang-$wordLength-$rival-$distance',
      };

  static const _key = 'rally';

  /// The game opens in Catalan until the player picks another language.
  static Future<Settings> load() async {
    final s = Settings();
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_key);
      if (text == null) return s;
      final j = jsonDecode(text) as Map<String, dynamic>;
      s.wordLength = j['wordLength'] as int;
      s.wordLang = j['wordLang'] as String;
      if (!wordLists.containsKey(s.wordLang)) s.wordLang = 'ca';
      s.rival = j['rival'] as int;
      s.distance = j['distance'] as int;
      s.strict = j['strict'] as bool;
      s.uiLang = j['uiLang'] as String;
      if (!strings.containsKey(s.uiLang)) s.uiLang = 'ca';
      s.name = (j['name'] as String?) ?? '';
      s.age = ((j['age'] as num?)?.toInt() ?? 9).clamp(5, 18);
      s.animal = (j['animal'] as String?) ?? 'fox';
      s.color = j['color'] as int?;
      s.vehicle = (j['vehicle'] as String?) ?? 'scooter';
      s.practice = (j['practice'] as String?) ?? 'words';
      s.mathLevel = (j['mathLevel'] as int?) ?? 0;
      s.lesson = (j['lesson'] as int?) ?? 0;
      s.guideSeen = (j['guideSeen'] as bool?) ?? false;
      s.pace = (j['pace'] as num?)?.toDouble() ?? 1;
      s.best = Map<String, int>.from(j['best'] as Map);
      s.missed = (j['missed'] as Map)
          .map((k, v) => MapEntry(k as String, (v as num).toDouble()));
    } catch (_) {
      // Unreadable data: carry on with whatever loaded.
    }
    return s;
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'wordLength': wordLength,
          'wordLang': wordLang,
          'rival': rival,
          'distance': distance,
          'strict': strict,
          'uiLang': uiLang,
          'name': name,
          'age': age,
          'animal': animal,
          'color': color,
          'vehicle': vehicle,
          'practice': practice,
          'mathLevel': mathLevel,
          'lesson': lesson,
          'guideSeen': guideSeen,
          'pace': pace,
          'best': best,
          'missed': missed,
        }),
      );
    } catch (_) {
      // The game still works without saving.
    }
  }
}

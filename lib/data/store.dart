// 기기 안 저장소: 손님 프로필, 열린 장, 알림 설정 (shared_preferences 에 JSON 으로)
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/reading.dart';
import '../engine/saju.dart';

class Profile {
  final String id;
  String name;
  BirthInput birth;
  String placeLabel;
  final DateTime createdAt;

  /// 서버 saju_subjects.id (동기화되면 채워짐)
  String? remoteId;

  Profile({required this.id, required this.name, required this.birth, required this.placeLabel, required this.createdAt, this.remoteId});

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'birth': birth.toJson(), 'placeLabel': placeLabel,
        'createdAt': createdAt.toIso8601String(), 'remoteId': remoteId,
      };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'], name: j['name'] ?? '', birth: BirthInput.fromJson(j['birth']), placeLabel: j['placeLabel'] ?? '서울',
        createdAt: DateTime.parse(j['createdAt']), remoteId: j['remoteId'],
      );

  static String newId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}

class AppStore extends ChangeNotifier {
  final SharedPreferences _p;
  AppStore(this._p) {
    _load();
  }

  static Future<AppStore> load() async => AppStore(await SharedPreferences.getInstance());

  final List<Profile> profiles = [];

  /// profileId → {'personality', 'wealth', 'relations', 'name', 'yearly:2027'}
  final Map<String, Set<String>> _unlocks = {};
  int? notifyHour;
  bool seenIntro = false;

  /// profileId → 고른 이야기 번호 (공감 대사 묶음·사연). 다시 열면 같은 이야기가 나온다.
  final Map<String, int> _variants = {};

  int variantOf(String profileId) => _variants[profileId] ?? 0;

  /// '다른 이야기 듣기': 다음 번호로 바꾸고 저장
  Future<void> nextVariant(String profileId) async {
    _variants[profileId] = variantOf(profileId) + 1;
    await _save();
  }

  /// profileId → 손님이 고른 선택지 답 (열쇠 → 답 id). 다시 열면 같은 흐름이 나온다.
  final Map<String, Map<String, String>> _choices = {};

  Map<String, String> choicesOf(String profileId) => Map.unmodifiable(_choices[profileId] ?? const {});

  Future<void> setChoice(String profileId, String key, String value) async {
    _choices.putIfAbsent(profileId, () => {})[key] = value;
    await _save();
  }

  void _load() {
    final raw = _p.getString('profiles');
    if (raw != null) {
      profiles.addAll((jsonDecode(raw) as List).map((e) => Profile.fromJson(e)));
    }
    final u = _p.getString('unlocks');
    if (u != null) {
      (jsonDecode(u) as Map<String, dynamic>).forEach((k, v) => _unlocks[k] = (v as List).cast<String>().toSet());
    }
    final v = _p.getString('variants');
    if (v != null) {
      (jsonDecode(v) as Map<String, dynamic>).forEach((k, n) => _variants[k] = n as int);
    }
    final ch = _p.getString('choices');
    if (ch != null) {
      (jsonDecode(ch) as Map<String, dynamic>).forEach((k, m) => _choices[k] = (m as Map).cast<String, String>());
    }
    notifyHour = _p.getInt('notifyHour');
    seenIntro = _p.getBool('seenIntro') ?? false;
  }

  Future<void> _save() async {
    await _p.setString('profiles', jsonEncode(profiles.map((e) => e.toJson()).toList()));
    await _p.setString('unlocks', jsonEncode(_unlocks.map((k, v) => MapEntry(k, v.toList()))));
    await _p.setString('variants', jsonEncode(_variants));
    await _p.setString('choices', jsonEncode(_choices));
    if (notifyHour == null) {
      await _p.remove('notifyHour');
    } else {
      await _p.setInt('notifyHour', notifyHour!);
    }
    await _p.setBool('seenIntro', seenIntro);
    notifyListeners();
  }

  Profile? byId(String id) => profiles.where((p) => p.id == id).firstOrNull;

  Future<void> upsert(Profile p) async {
    final i = profiles.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      profiles[i] = p;
    } else {
      profiles.insert(0, p);
    }
    await _save();
  }

  Future<void> remove(String id) async {
    profiles.removeWhere((p) => p.id == id);
    _unlocks.remove(id);
    _choices.remove(id);
    await _save();
  }

  static String _key(ChapterKey k, int year) => k == ChapterKey.yearly ? 'yearly:$year' : k.name;

  bool isOpen(String profileId, ChapterKey k, int year) => _unlocks[profileId]?.contains(_key(k, year)) ?? false;

  int openCount(String profileId, int year) => ChapterKey.values.where((k) => isOpen(profileId, k, year)).length;

  bool allOpen(String profileId, int year) => openCount(profileId, year) == ChapterKey.values.length;

  Future<void> open(String profileId, Iterable<ChapterKey> keys, int year) async {
    final s = _unlocks.putIfAbsent(profileId, () => <String>{});
    for (final k in keys) {
      s.add(_key(k, year));
    }
    await _save();
  }

  /// 서버에서 받은 열린 장 목록으로 덮어쓰기 (구매 복원)
  Future<void> replaceFromServer(String profileId, List<({String chapter, int? year})> rows) async {
    final s = <String>{};
    for (final r in rows) {
      s.add(r.chapter == 'yearly' ? 'yearly:${r.year}' : r.chapter);
    }
    _unlocks[profileId] = {...?_unlocks[profileId], ...s};
    await _save();
  }

  Future<void> setNotifyHour(int? h) async {
    notifyHour = h;
    await _save();
  }

  Future<void> markIntroSeen() async {
    seenIntro = true;
    await _save();
  }

  /// 기기 바꿀 때: 프로필 내보내기/가져오기 (문자열 한 줄)
  String exportProfiles() => base64Url.encode(utf8.encode(jsonEncode(
      profiles.map((e) => {...e.toJson(), if (_choices[e.id] != null) 'choices': _choices[e.id]}).toList())));

  Future<int> importProfiles(String code) async {
    final raw = (jsonDecode(utf8.decode(base64Url.decode(code.trim()))) as List).cast<Map<String, dynamic>>();
    var n = 0;
    for (final j in raw) {
      final p = Profile.fromJson(j);
      if (byId(p.id) == null) {
        profiles.add(p);
        if (j['choices'] is Map) _choices[p.id] = (j['choices'] as Map).cast<String, String>();
        n++;
      }
    }
    await _save();
    return n;
  }
}

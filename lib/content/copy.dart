// 풀이 문구 로더: assets/copy/yeonhwa_copy.json (무이 말투 기본 문구) + mui_extra.json (장별 추가 문구)
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Line {
  final String expression;
  final String text;
  const Line(this.expression, this.text);
  factory Line.fromJson(Map<String, dynamic> j) => Line(j['expression'] ?? 'calm', j['text'] ?? '');
}

class Copy {
  final Map<String, dynamic> base;
  final Map<String, dynamic> extra;
  Copy(this.base, this.extra);

  static Copy? _cached;
  static Copy get instance => _cached!;

  static Future<Copy> load() async {
    if (_cached != null) return _cached!;
    final b = jsonDecode(await rootBundle.loadString('assets/copy/yeonhwa_copy.json')) as Map<String, dynamic>;
    final e = jsonDecode(await rootBundle.loadString('assets/copy/mui_extra.json')) as Map<String, dynamic>;
    try {
      // v0.7 보강 문구: 같은 키 구조에 새 필드만 더한다
      final plus = jsonDecode(await rootBundle.loadString('assets/copy/mui_extra_plus.json')) as Map<String, dynamic>;
      mergeInto(e, plus);
    } catch (_) {}
    return _cached = Copy(b, e);
  }

  /// 테스트용
  static void setForTest(Copy c) => _cached = c;

  List<Line> lines(List<dynamic> raw) => raw.map((x) => Line.fromJson(x as Map<String, dynamic>)).toList();

  /// dialogue.<key> 배열에서 seed 로 하나 고름
  Line dialogue(String key, {int seed = 0}) {
    final list = base['dialogue'][key] as List;
    return Line.fromJson(list[seed % list.length]);
  }

  List<Line> chapterIntro(String key) => lines(base['chapter_intro'][key] as List);
}

/// {name} 같은 자리 표시를 채운다
String fill(String s, Map<String, String> v) {
  var out = s;
  v.forEach((k, val) => out = out.replaceAll('{$k}', val));
  return out;
}

/// 보강 문구를 기존 문구에 깊게 합친다 (기존 값은 그대로, 없는 필드만 더함)
void mergeInto(Map<String, dynamic> to, Map<String, dynamic> from) {
  from.forEach((k, v) {
    if (k == 'meta') return;
    final cur = to[k];
    if (cur is Map<String, dynamic> && v is Map<String, dynamic>) {
      mergeInto(cur, v);
    } else if (cur == null) {
      to[k] = v;
    }
  });
}

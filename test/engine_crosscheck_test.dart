import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:muisaju/engine/calendar.dart';
import 'package:muisaju/engine/constants.dart';
import 'package:muisaju/engine/saju.dart';
import 'package:muisaju/engine/time.dart';

/// TypeScript 원본 엔진(saju-engine)이 만든 3,000건과 Dart 포팅 결과를 대조한다.
void main() {
  final cases = (jsonDecode(File('test/fixtures/ts_engine_cases.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  test('TS 엔진과 팔자·음양력·대운·오행·십신 일치 (${cases.length}건)', () {
    var checked = 0;
    final fails = <String>[];
    for (final c in cases) {
      final i = c['input'] as Map<String, dynamic>;
      final input = BirthInput(
        lunar: i['calendar'] == 'lunar', year: i['year'], month: i['month'], day: i['day'],
        hour: i['hour'], minute: i['minute'], gender: i['gender'] == 'male' ? Gender.male : Gender.female,
        longitude: (i['longitude'] as num).toDouble(),
        ziHour: ZiHourMode.values.byName(i['ziHour']),
        timeCorrection: TimeCorrection.values.byName(i['timeCorrection']),
      );
      if (c['error'] == true) {
        expect(() => calculateSaju(input), throwsA(anything));
        continue;
      }
      final r = calculateSaju(input);
      checked++;
      final s = c['solar'];
      final l = c['lunar'];
      final problems = <String>[
        if (r.eightChars != c['eight']) 'eight ${r.eightChars} != ${c['eight']}',
        if (r.solarDate.year != s['year'] || r.solarDate.month != s['month'] || r.solarDate.day != s['day']) 'solar',
        if (l != null && (r.lunarDate == null || r.lunarDate!.month != l['month'] || r.lunarDate!.day != l['day'] || r.lunarDate!.isLeapMonth != l['isLeapMonth'])) 'lunar ${r.lunarDate} vs $l',
        if (r.daeunNumber != c['daeunNumber']) 'daeun ${r.daeunNumber} vs ${c['daeunNumber']}',
        if ((r.daeunForward ? 'forward' : 'backward') != c['dir']) 'dir',
        if (r.correctedLocalTime != c['corrected']) 'corrected ${r.correctedLocalTime} vs ${c['corrected']}',
        if (r.warnings.length != c['warnings']) 'warnings ${r.warnings} vs ${c['warnings']}',
        for (final e in elements)
          if (r.count[e] != c['count'][e.name] || (r.percent[e]! - (c['percent'][e.name] as num)).abs() > 0.05) 'element ${e.name}',
        for (final t in tenGods) if (r.tenGodCount[t] != c['tg'][t]) 'tengod $t',
      ];
      if (problems.isNotEmpty) fails.add('${jsonEncode(i)} → ${problems.join(', ')}');
    }
    expect(fails, isEmpty, reason: fails.take(10).join('\n'));
    expect(checked, greaterThan(2900));
  });

  test('음력 표: 양력→음력→양력 왕복 (1900~2050 매일)', () {
    var jdn = julianDayNumber(1900, 1, 31);
    final end = julianDayNumber(2050, 12, 31);
    for (; jdn <= end; jdn++) {
      final (y, m, d) = fromJulianDayNumber(jdn);
      final l = solarToLunar(y, m, d);
      if (l == null) continue;
      expect(lunarToJdn(l), jdn);
    }
  });

  test('알려진 값: 1990-05-15 14:30 여성 = 庚辰일, 2027년은 丁未', () {
    final r = calculateSaju(const BirthInput(year: 1990, month: 5, day: 15, hour: 14, minute: 30, gender: Gender.female));
    expect(r.day.pillar.hanja, '庚辰');
    expect(yearPillarOf(2027).hanja, '丁未');
  });
}

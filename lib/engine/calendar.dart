// 만세력 기초: 율리우스 일수, 60갑자, 절기 조회, 음양력 변환(한국천문연구원 기준)
import 'constants.dart';
import 'lunar_data.dart';
import 'solar_terms.dart';

int mod(int n, int m) => ((n % m) + m) % m;

/// 그레고리력 날짜의 율리우스 일수(JDN, 정오 기준 정수)
int julianDayNumber(int y, int m, int d) {
  final a = (14 - m) ~/ 12;
  final yy = y + 4800 - a;
  final mm = m + 12 * a - 3;
  return d + (153 * mm + 2) ~/ 5 + 365 * yy + _fdiv(yy, 4) - _fdiv(yy, 100) + _fdiv(yy, 400) - 32045;
}

int _fdiv(int a, int b) => (a / b).floor();

/// JDN → 그레고리력 (y, m, d)
(int, int, int) fromJulianDayNumber(int jdn) {
  final a = jdn + 32044;
  final b = (4 * a + 3) ~/ 146097;
  final c = a - 146097 * b ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - 1461 * d ~/ 4;
  final m = (5 * e + 2) ~/ 153;
  final day = e - (153 * m + 2) ~/ 5 + 1;
  final month = m + 3 - 12 * (m ~/ 10);
  final year = 100 * b + d - 4800 + m ~/ 10;
  return (year, month, day);
}

/// 천간·지지 인덱스로 60갑자 인덱스(0 갑자 ~ 59 계해)
int sexagenaryIndex(int stem, int branch) => mod(6 * stem - 5 * branch, 60);

/// 일진 60갑자 인덱스. 2000-01-01 = 戊午(54)
int dayCycleIndex(int y, int m, int d) => mod(julianDayNumber(y, m, d) + 49, 60);

/// 해당 연도의 60갑자 인덱스 (입춘 기준 연도)
int yearCycleIndex(int sajuYear) => mod(sajuYear - 4, 60);

class SolarTerm {
  /// 0 소한 ~ 23 동지
  final int index;
  final String name;
  final int year;
  final int utcMs;
  bool get isJie => index % 2 == 0;
  const SolarTerm(this.index, this.name, this.year, this.utcMs);
}

SolarTerm _termAt(int flat) {
  final year = termFirstYear + flat ~/ 24;
  final index = flat % 24;
  return SolarTerm(index, solarTermKo[index], year, termUtcSeconds[flat] * 1000);
}

List<SolarTerm> solarTermsOfYear(int year) {
  if (year < termFirstYear || year > termLastYear) {
    throw RangeError('절기 데이터 범위($termFirstYear~$termLastYear) 밖: $year');
  }
  final base = (year - termFirstYear) * 24;
  return List.generate(24, (i) => _termAt(base + i));
}

/// utcMs 시점 직전(같은 시각 포함)의 절(節)과 직후의 절
({SolarTerm prev, SolarTerm next}) surroundingJie(int utcMs) {
  final sec = utcMs / 1000;
  var lo = 0;
  var hi = termUtcSeconds.length - 1;
  if (sec < termUtcSeconds[0] || sec >= termUtcSeconds[hi]) {
    throw RangeError('절기 데이터 범위(1900~2100) 밖의 시각입니다');
  }
  while (lo < hi) {
    final mid = (lo + hi + 1) >> 1;
    if (termUtcSeconds[mid] <= sec) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  final p = lo % 2 == 0 ? lo : lo - 1;
  if (p < 0) throw RangeError('절기 데이터 범위 밖의 시각입니다');
  final n = p + 2;
  if (n >= termUtcSeconds.length) throw RangeError('절기 데이터 범위 밖의 시각입니다');
  return (prev: _termAt(p), next: _termAt(n));
}

class LunarDate {
  final int year;
  final int month;
  final int day;
  final bool isLeapMonth;
  const LunarDate(this.year, this.month, this.day, {this.isLeapMonth = false});
  Map<String, dynamic> toJson() => {'year': year, 'month': month, 'day': day, 'isLeapMonth': isLeapMonth};
  @override
  String toString() => '$year-$month-$day${isLeapMonth ? '(윤)' : ''}';
}

/// 음력 → 양력 JDN (한국천문연구원 기준, 1899~2050년). 올바르지 않으면 null
int? lunarToJdn(LunarDate l) {
  final yi = l.year - lunarFirstYear;
  if (yi < 0 || yi >= lunarYears.length) return null;
  final row = lunarYears[yi];
  var jdn = row[0];
  for (var i = 1; i < row.length; i++) {
    final code = row[i];
    final m = code ~/ 1000;
    final leap = (code % 1000) >= 100;
    final days = code % 100;
    if (m == l.month && leap == l.isLeapMonth) {
      if (l.day < 1 || l.day > days) return null;
      return jdn + l.day - 1;
    }
    jdn += days;
  }
  return null;
}

/// 음력 → 양력. 올바르지 않은 날짜면 RangeError
({int year, int month, int day}) lunarToSolar(LunarDate l) {
  final j = lunarToJdn(l);
  if (j == null) {
    throw RangeError('올바르지 않은 음력 날짜입니다: ${l.year}-${l.month}-${l.day}${l.isLeapMonth ? ' (윤달)' : ''}');
  }
  final (y, m, d) = fromJulianDayNumber(j);
  return (year: y, month: m, day: d);
}

/// 양력 → 음력 (한국천문연구원 기준). 범위 밖이면 null
LunarDate? solarToLunar(int year, int month, int day) {
  final j = julianDayNumber(year, month, day);
  for (var yi = lunarYears.length - 1; yi >= 0; yi--) {
    final row = lunarYears[yi];
    if (j < row[0]) continue;
    var start = row[0];
    for (var i = 1; i < row.length; i++) {
      final code = row[i];
      final days = code % 100;
      if (j < start + days) {
        return LunarDate(lunarFirstYear + yi, code ~/ 1000, j - start + 1, isLeapMonth: (code % 1000) >= 100);
      }
      start += days;
    }
    return null;
  }
  return null;
}

/// 그 음력 해에 윤달이 있으면 그 월, 없으면 null
int? leapMonthOf(int lunarYear) {
  final yi = lunarYear - lunarFirstYear;
  if (yi < 0 || yi >= lunarYears.length) return null;
  for (final code in lunarYears[yi].skip(1)) {
    if ((code % 1000) >= 100) return code ~/ 1000;
  }
  return null;
}

bool isValidSolarDate(int y, int m, int d) {
  if (m < 1 || m > 12 || d < 1) return false;
  final t = DateTime.utc(y, m, d);
  return t.year == y && t.month == m && t.day == d;
}

// 시간 처리: 한국 표준시 변천(UTC+8:30 시기, 서머타임) 반영, 지방평균시·진태양시 보정
import 'dart:math' as math;

const int _min = 60000;
const int _h = 60 * _min;

int _utc(int y, int m0, int d, int h, int mi) => DateTime.utc(y, m0 + 1, d, h, mi).millisecondsSinceEpoch;

/// Asia/Seoul 의 UTC 오프셋 변천 (IANA tzdata 기준). [이 UTC 시각부터(ms), 오프셋(분)]
final List<(int, double)> _seoulTransitions = [
  (-8640000000000000, 8 * 60 + 27 + 52 / 60), // 1908년 이전: 서울 지방평균시 +8:27:52
  (_utc(1908, 2, 31, 15, 30), 510),
  (_utc(1911, 11, 31, 15, 30), 540),
  (_utc(1948, 4, 31, 15, 0), 600), (_utc(1948, 8, 12, 14, 0), 540),
  (_utc(1949, 3, 2, 15, 0), 600), (_utc(1949, 8, 10, 14, 0), 540),
  (_utc(1950, 2, 31, 15, 0), 600), (_utc(1950, 8, 9, 14, 0), 540),
  (_utc(1951, 4, 5, 15, 0), 600), (_utc(1951, 8, 8, 14, 0), 540),
  (_utc(1954, 2, 20, 15, 0), 510),
  (_utc(1955, 4, 4, 15, 30), 570), (_utc(1955, 8, 8, 14, 30), 510),
  (_utc(1956, 4, 19, 15, 30), 570), (_utc(1956, 8, 29, 14, 30), 510),
  (_utc(1957, 4, 4, 15, 30), 570), (_utc(1957, 8, 21, 14, 30), 510),
  (_utc(1958, 4, 3, 15, 30), 570), (_utc(1958, 8, 20, 14, 30), 510),
  (_utc(1959, 4, 2, 15, 30), 570), (_utc(1959, 8, 19, 14, 30), 510),
  (_utc(1960, 3, 30, 15, 30), 570), (_utc(1960, 8, 17, 14, 30), 510),
  (_utc(1961, 7, 9, 15, 30), 540),
  (_utc(1987, 4, 9, 17, 0), 600), (_utc(1987, 9, 10, 17, 0), 540),
  (_utc(1988, 4, 7, 17, 0), 600), (_utc(1988, 9, 8, 17, 0), 540),
];

final Set<double> _dstOffsets = {600, 570};

double seoulOffsetAt(int utcMs) {
  var off = _seoulTransitions[0].$2;
  for (final (from, o) in _seoulTransitions) {
    if (utcMs >= from) {
      off = o;
    } else {
      break;
    }
  }
  return off;
}

class LocalToUtcResult {
  final int utcMs;
  final double offsetMinutes;
  final bool dst;
  final bool ambiguous;
  final bool nonexistent;
  const LocalToUtcResult(this.utcMs, this.offsetMinutes, this.dst, this.ambiguous, this.nonexistent);
}

/// 벽시계 시각을 UTC 로. tzFixedMinutes 가 null 이면 한국 표준시 변천 반영.
LocalToUtcResult localToUtc(int y, int mo, int d, int h, int mi, {double? tzFixedMinutes}) {
  final wall = DateTime.utc(y, mo, d, h, mi).millisecondsSinceEpoch;
  if (tzFixedMinutes != null) {
    return LocalToUtcResult(wall - (tzFixedMinutes * _min).round(), tzFixedMinutes, false, false, false);
  }
  final candidates = _seoulTransitions.map((t) => t.$2).toSet();
  final matches = candidates
      .map((off) => (off: off, utc: wall - (off * _min).round()))
      .where((c) => (seoulOffsetAt(c.utc) - c.off).abs() < 1e-9)
      .toList()
    ..sort((a, b) => a.utc.compareTo(b.utc));
  if (matches.isNotEmpty) {
    final m = matches.first;
    return LocalToUtcResult(m.utc, m.off, _dstOffsets.contains(m.off), matches.length > 1, false);
  }
  final off = seoulOffsetAt(wall - 10 * _h);
  return LocalToUtcResult(wall - (off * _min).round(), off, _dstOffsets.contains(off), false, true);
}

/// 균시차(분). NOAA 근사식
double equationOfTimeMinutes(int utcMs) {
  final date = DateTime.fromMillisecondsSinceEpoch(utcMs, isUtc: true);
  final start = DateTime.utc(date.year, 1, 1).millisecondsSinceEpoch;
  final dayOfYear = ((utcMs - start) / (24 * _h)).floor() + 1;
  final hour = date.hour + date.minute / 60;
  final g = (2 * math.pi / 365) * (dayOfYear - 1 + (hour - 12) / 24);
  return 229.18 *
      (0.000075 + 0.001868 * math.cos(g) - 0.032077 * math.sin(g) - 0.014615 * math.cos(2 * g) -
          0.040849 * math.sin(2 * g));
}

enum TimeCorrection { none, longitude, trueSolar }

/// 시주·일주 판단에 쓰는 보정된 현지 시각 (UTC 필드에 현지 벽시계 값을 담은 ms)
int correctedLocalMs(int utcMs, TimeCorrection mode, double longitude, double standardOffsetMinutes) {
  if (mode == TimeCorrection.none) return utcMs + (standardOffsetMinutes * _min).round();
  final lmt = utcMs + longitude * 4 * _min;
  return (mode == TimeCorrection.trueSolar ? lmt + equationOfTimeMinutes(utcMs) * _min : lmt).truncate();
}

double standardOffset(double offsetMinutes, bool dst) => dst ? offsetMinutes - 60 : offsetMinutes;

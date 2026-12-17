// 사주팔자 계산의 진입점 (saju-engine/src/saju.ts 를 Dart 로 옮김)
import 'calendar.dart';
import 'constants.dart';
import 'time.dart';

const int _min = 60000;
const int _day = 86400000;

enum Gender { male, female }

/// 자시 처리: unified(통자시, 기본) / split(야자시)
enum ZiHourMode { unified, split }

class BirthInput {
  final bool lunar;
  final int year, month, day;
  final bool isLeapMonth;

  /// 0~23. 모르면 null
  final int? hour;
  final int minute;
  final Gender gender;
  final double longitude;
  final TimeCorrection timeCorrection;
  final ZiHourMode ziHour;

  /// null 이면 Asia/Seoul (표준시 변천 반영), 숫자면 고정 오프셋(분)
  final double? tzFixedMinutes;

  const BirthInput({
    this.lunar = false,
    required this.year,
    required this.month,
    required this.day,
    this.isLeapMonth = false,
    this.hour,
    this.minute = 0,
    required this.gender,
    this.longitude = seoulLongitude,
    this.timeCorrection = TimeCorrection.longitude,
    this.ziHour = ZiHourMode.unified,
    this.tzFixedMinutes,
  });

  Map<String, dynamic> toJson() => {
        'calendar': lunar ? 'lunar' : 'solar',
        'year': year, 'month': month, 'day': day, 'isLeapMonth': isLeapMonth,
        'hour': hour, 'minute': minute, 'gender': gender.name, 'longitude': longitude,
        'timeCorrection': timeCorrection.name, 'ziHour': ziHour.name, 'tzFixedMinutes': tzFixedMinutes,
      };

  factory BirthInput.fromJson(Map<String, dynamic> j) => BirthInput(
        lunar: j['calendar'] == 'lunar',
        year: j['year'], month: j['month'], day: j['day'],
        isLeapMonth: j['isLeapMonth'] ?? false,
        hour: j['hour'], minute: j['minute'] ?? 0,
        gender: j['gender'] == 'male' ? Gender.male : Gender.female,
        longitude: (j['longitude'] as num?)?.toDouble() ?? seoulLongitude,
        timeCorrection: TimeCorrection.values.byName(j['timeCorrection'] ?? 'longitude'),
        ziHour: ZiHourMode.values.byName(j['ziHour'] ?? 'unified'),
        tzFixedMinutes: (j['tzFixedMinutes'] as num?)?.toDouble(),
      );
}

class Pillar {
  final int stem, branch;
  const Pillar(this.stem, this.branch);
  int get cycle => sexagenaryIndex(stem, branch);
  String get ko => stemKo[stem] + branchKo[branch];
  String get hanja => stemHanja[stem] + branchHanja[branch];
  Element get stemElement => stemElementOf(stem);
  Element get branchElement => branchElementOf(branch);
  @override
  String toString() => hanja;
}

Element stemElementOf(int s) => stemElement[s];
Element branchElementOf(int b) => branchElement[b];

Pillar pillarFromCycle(int cycle) {
  final c = mod(cycle, 60);
  return Pillar(c % 10, c % 12);
}

/// 일간 기준 다른 천간의 십신
String tenGodOf(int dayStem, int otherStem) {
  final de = stemElement[dayStem].index;
  final oe = stemElement[otherStem].index;
  final same = dayStem % 2 == otherStem % 2;
  final k = mod(oe - de, 5);
  return tenGods[k * 2 + (same ? 0 : 1)];
}

/// 지지의 십신: 정기(본기) 천간 기준
String branchTenGodOf(int dayStem, int branch) {
  final hs = hiddenStems[branch];
  return tenGodOf(dayStem, hs.last[0]);
}

String twelveStageOf(int stem, int branch) {
  final start = longLifeBranch[stem];
  final step = stem % 2 == 0 ? mod(branch - start, 12) : mod(start - branch, 12);
  return twelveStages[step];
}

/// 특정 연도(입춘 기준)의 세운 간지
Pillar yearPillarOf(int sajuYear) => pillarFromCycle(yearCycleIndex(sajuYear));

class HiddenStem {
  final int stem;
  final int days;
  final String role;
  final String tenGod;
  const HiddenStem(this.stem, this.days, this.role, this.tenGod);
  Element get element => stemElement[stem];
}

class PillarDetail {
  final Pillar pillar;
  final String? stemTenGod; // 일간 자신은 null
  final String branchTenGod;
  final List<HiddenStem> hidden;
  final String twelveStage;
  const PillarDetail(this.pillar, this.stemTenGod, this.branchTenGod, this.hidden, this.twelveStage);
  int get stem => pillar.stem;
  int get branch => pillar.branch;
}

PillarDetail _detail(Pillar p, int dayStem, bool isDay) {
  final hs = hiddenStems[p.branch];
  final roles = hs.length == 2 ? ['여기', '정기'] : ['여기', '중기', '정기'];
  return PillarDetail(
    p,
    isDay ? null : tenGodOf(dayStem, p.stem),
    branchTenGodOf(dayStem, p.branch),
    [for (var i = 0; i < hs.length; i++) HiddenStem(hs[i][0], hs[i][1], roles[i], tenGodOf(dayStem, hs[i][0]))],
    twelveStageOf(dayStem, p.branch),
  );
}

class DaeunPeriod {
  final int age;
  final DateTime startsAt;
  final Pillar pillar;
  final String stemTenGod, branchTenGod, twelveStage;
  const DaeunPeriod(this.age, this.startsAt, this.pillar, this.stemTenGod, this.branchTenGod, this.twelveStage);
}

class SajuResult {
  final BirthInput input;
  final ({int year, int month, int day}) solarDate;
  final LunarDate? lunarDate;
  final DateTime birthInstantUtc;
  final String? correctedLocalTime;
  final double utcOffsetMinutes;
  final bool dst;
  final PillarDetail year, month, day;
  final PillarDetail? hour;
  final Map<Element, int> count;
  final Map<Element, double> weighted;
  final Map<Element, double> percent;
  final Map<String, int> tenGodCount;
  final bool daeunForward;
  final int daeunNumber;
  final List<DaeunPeriod> daeun;
  final SolarTerm prevJie, nextJie;
  final List<String> warnings;

  SajuResult({
    required this.input, required this.solarDate, required this.lunarDate, required this.birthInstantUtc,
    required this.correctedLocalTime, required this.utcOffsetMinutes, required this.dst,
    required this.year, required this.month, required this.day, required this.hour,
    required this.count, required this.weighted, required this.percent, required this.tenGodCount,
    required this.daeunForward, required this.daeunNumber, required this.daeun,
    required this.prevJie, required this.nextJie, required this.warnings,
  });

  int get dayStem => day.stem;
  Element get dayElement => stemElement[day.stem];
  String get zodiacAnimal => branchAnimalKo[year.branch];
  List<PillarDetail> get all => [year, month, day, if (hour != null) hour!];
  List<Element> get missing => elements.where((e) => count[e] == 0).toList();

  /// 디버깅용: 시 일 월 년
  String get eightChars => '${hour?.pillar.hanja ?? '??'} ${day.pillar.hanja} ${month.pillar.hanja} ${year.pillar.hanja}';
}

String _pad(int n) => n.toString().padLeft(2, '0');

String _fmtOffset(double min) {
  final s = min >= 0 ? '+' : '-';
  final a = min.abs();
  return '$s${a ~/ 60}:${_pad((a % 60).round())}';
}

SajuResult calculateSaju(BirthInput input) {
  final warnings = <String>[];
  final hour = input.hour;
  if (hour != null && (hour < 0 || hour > 23)) throw RangeError('hour 는 0~23 이어야 합니다');
  if (input.minute < 0 || input.minute > 59) throw RangeError('minute 은 0~59 이어야 합니다');

  // 1) 양력 날짜 확정
  final ({int year, int month, int day}) solar;
  if (input.lunar) {
    solar = lunarToSolar(LunarDate(input.year, input.month, input.day, isLeapMonth: input.isLeapMonth));
  } else {
    if (!isValidSolarDate(input.year, input.month, input.day)) throw RangeError('존재하지 않는 양력 날짜입니다');
    solar = (year: input.year, month: input.month, day: input.day);
  }
  if (solar.year < 1900 || solar.year > 2100) throw RangeError('1900~2100년 출생만 지원합니다');
  final lunarDate = input.lunar
      ? LunarDate(input.year, input.month, input.day, isLeapMonth: input.isLeapMonth)
      : solarToLunar(solar.year, solar.month, solar.day);

  // 2) 출생 순간(UTC). 시를 모르면 정오로 가정
  final hourKnown = hour != null;
  final conv = localToUtc(solar.year, solar.month, solar.day, hourKnown ? hour : 12, hourKnown ? input.minute : 0,
      tzFixedMinutes: input.tzFixedMinutes);
  if (conv.dst) warnings.add('서머타임 기간 출생입니다. 입력 시각에서 1시간을 빼서(UTC${_fmtOffset(conv.offsetMinutes)}) 계산했습니다.');
  if (conv.ambiguous) warnings.add('서머타임 해제로 같은 시각이 두 번 있었던 시간대입니다. 서머타임 시각으로 해석했습니다.');
  if (conv.nonexistent) warnings.add('서머타임 시작으로 실제로는 없었던 시각입니다. 표준시로 해석했습니다.');
  if (input.tzFixedMinutes == null && conv.offsetMinutes == 510) {
    warnings.add('1954~1961년(또는 1908~1911년) 한국 표준시는 UTC+8:30 이었습니다. 이를 반영했습니다.');
  }
  final birthUtc = conv.utcMs;

  // 3) 연주·월주: 절입 시각 기준
  final sj = surroundingJie(birthUtc);
  final prev = sj.prev, next = sj.next;
  final monthBranch = mod(prev.index ~/ 2 + 1, 12);
  final sajuYear = prev.year - (prev.index == 0 ? 1 : 0);
  final yearCycle = yearCycleIndex(sajuYear);
  final yearStem = yearCycle % 10;
  final monthOffset = mod(monthBranch - 2, 12);
  final monthStem = mod(((yearStem % 5) * 2 + 2) + monthOffset, 10);
  final yearP = pillarFromCycle(yearCycle);
  final monthP = Pillar(monthStem, monthBranch);

  // 4) 일주·시주: 보정된 현지 시각 기준
  final stdOff = standardOffset(conv.offsetMinutes, conv.dst);
  Pillar dayP;
  Pillar? hourP;
  String? corrected;
  if (hourKnown) {
    final local = DateTime.fromMillisecondsSinceEpoch(
        correctedLocalMs(birthUtc, input.timeCorrection, input.longitude, stdOff),
        isUtc: true);
    final ly = local.year, lm = local.month, ld = local.day, lh = local.hour, lmin = local.minute;
    corrected = '$ly-${_pad(lm)}-${_pad(ld)} ${_pad(lh)}:${_pad(lmin)}';
    final baseDayCycle = dayCycleIndex(ly, lm, ld);
    final hourBranch = ((lh + 1) ~/ 2) % 12;
    final isLateZi = lh == 23;
    final dayCycle = isLateZi && input.ziHour == ZiHourMode.unified ? baseDayCycle + 1 : baseDayCycle;
    dayP = pillarFromCycle(dayCycle);
    final stemDay = isLateZi ? mod(baseDayCycle + 1, 60) % 10 : dayP.stem;
    hourP = Pillar(mod((stemDay % 5) * 2 + hourBranch, 10), hourBranch);
    if (isLateZi) {
      warnings.add(input.ziHour == ZiHourMode.unified
          ? '23시 이후(보정 시각) 출생이라 다음 날 일주로 보았습니다 (통자시). 야자시 학설을 쓰면 일주가 하루 앞당겨집니다.'
          : '23시 이후(보정 시각) 출생이라 야자시를 적용해 당일 일주를 유지했습니다.');
    }
    final minuteInHour = lh * 60 + lmin;
    final toBoundary = [-60, 60, 180, 300, 420, 540, 660, 780, 900, 1020, 1140, 1260, 1380, 1500]
        .map((b) => (minuteInHour - b).abs())
        .reduce((a, b) => a < b ? a : b);
    if (toBoundary <= 5) warnings.add('시주 경계(보정 시각 홀수 정시) 5분 이내 출생입니다. 출생 시각 오차에 따라 시주가 달라질 수 있습니다.');
  } else {
    dayP = pillarFromCycle(dayCycleIndex(solar.year, solar.month, solar.day));
  }

  final nearMin = [(birthUtc - prev.utcMs).abs(), (next.utcMs - birthUtc).abs()].reduce((a, b) => a < b ? a : b) / _min;
  if (hourKnown && nearMin <= 30) {
    warnings.add('절입 시각과 ${nearMin.round()}분 차이입니다. 출생 시각 오차에 따라 월주${prev.index == 2 || next.index == 2 ? '·연주' : ''}가 바뀔 수 있습니다.');
  }
  if (!hourKnown) {
    final dayStart = DateTime.utc(solar.year, solar.month, solar.day).millisecondsSinceEpoch - (stdOff * _min).round();
    bool inDay(int t) => t >= dayStart && t < dayStart + _day;
    if (inDay(prev.utcMs) || inDay(next.utcMs)) {
      warnings.add('출생일에 절입이 있어, 출생 시각을 모르면 월주가 확정되지 않습니다. 정오 출생으로 가정했습니다.');
    }
  }

  // 5) 상세
  final dayStem = dayP.stem;
  final y = _detail(yearP, dayStem, false);
  final m = _detail(monthP, dayStem, false);
  final d = _detail(dayP, dayStem, true);
  final h = hourP == null ? null : _detail(hourP, dayStem, false);
  final all = [y, m, d, if (h != null) h];

  final count = {for (final e in elements) e: 0};
  final weighted = {for (final e in elements) e: 0.0};
  final tenGodCount = {for (final t in tenGods) t: 0};
  for (final p in all) {
    count[stemElement[p.stem]] = count[stemElement[p.stem]]! + 1;
    count[branchElement[p.branch]] = count[branchElement[p.branch]]! + 1;
    weighted[stemElement[p.stem]] = weighted[stemElement[p.stem]]! + 1;
    final total = p.hidden.fold<int>(0, (a, x) => a + x.days);
    for (final x in p.hidden) {
      weighted[x.element] = weighted[x.element]! + x.days / total;
    }
    if (p.stemTenGod != null) tenGodCount[p.stemTenGod!] = tenGodCount[p.stemTenGod!]! + 1;
    tenGodCount[p.branchTenGod] = tenGodCount[p.branchTenGod]! + 1;
  }
  final wsum = weighted.values.fold<double>(0, (a, b) => a + b);
  final percent = <Element, double>{};
  for (final e in elements) {
    weighted[e] = (weighted[e]! * 1000).round() / 1000;
    percent[e] = (weighted[e]! / wsum * 1000).round() / 10;
  }

  // 6) 대운
  final forward = (stemYinYang(yearStem) == YinYang.yang) == (input.gender == Gender.male);
  final diffMs = forward ? next.utcMs - birthUtc : birthUtc - prev.utcMs;
  final diffDays = diffMs / _day;
  final daeunNumber = (diffDays / 3).round() < 1 ? 1 : (diffDays / 3).round();
  final exactStartMs = birthUtc + (diffDays / 3) * 365.2422 * _day;
  final periods = <DaeunPeriod>[];
  for (var k = 1; k <= 10; k++) {
    final p = pillarFromCycle(monthP.cycle + (forward ? k : -k));
    periods.add(DaeunPeriod(
      daeunNumber + 10 * (k - 1),
      DateTime.fromMillisecondsSinceEpoch((exactStartMs + 10 * (k - 1) * 365.2422 * _day).round(), isUtc: true),
      p,
      tenGodOf(dayStem, p.stem),
      branchTenGodOf(dayStem, p.branch),
      twelveStageOf(dayStem, p.branch),
    ));
  }

  return SajuResult(
    input: input,
    solarDate: solar,
    lunarDate: lunarDate,
    birthInstantUtc: DateTime.fromMillisecondsSinceEpoch(birthUtc, isUtc: true),
    correctedLocalTime: corrected,
    utcOffsetMinutes: conv.offsetMinutes,
    dst: conv.dst,
    year: y, month: m, day: d, hour: h,
    count: count, weighted: weighted, percent: percent, tenGodCount: tenGodCount,
    daeunForward: forward, daeunNumber: daeunNumber, daeun: periods,
    prevJie: prev, nextJie: next, warnings: warnings,
  );
}

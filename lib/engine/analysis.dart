// 사주 해석에 쓰는 2차 계산: 오행 상태, 신강·신약, 용신, 세운·월운·일진
//
// 학파마다 갈리는 부분이라 앱 안에서 '간이 판단'으로 고지한다.
// - 신강·신약: 일간을 돕는 글자(비겁·인성)의 자리 가중 비율(지지는 지장간 비율로 나눔).
//   월지 3, 일지 1.5, 나머지 지지 1, 천간 1. 46% 이상 신강, 34% 이하 신약, 그 사이 중화.
// - 용신: 억부(抑扶) 기준. 신강이면 식상·재성·관성 중 가장 약한 기운, 신약이면 인성·비겁 중 하나,
//   중화면 가장 부족한 기운.
import 'calendar.dart';
import 'constants.dart';
import 'saju.dart';

enum ElementState { excess, balanced, weak, none }

enum Strength { strong, weak, balanced }

/// 생(生): 나무→불→흙→쇠→물→나무
Element producedBy(Element e) => Element.values[(e.index + 1) % 5];

/// 극(剋): 나무→흙, 불→쇠, 흙→물, 쇠→나무, 물→불
Element controlledBy(Element e) => Element.values[(e.index + 2) % 5];

Element producerOf(Element e) => Element.values[(e.index + 4) % 5];

Element controllerOf(Element e) => Element.values[(e.index + 3) % 5];

/// 십신 그룹 (비겁·식상·재성·관성·인성) 이 가리키는 오행
Element elementOfGroup(Element day, int group) => Element.values[(day.index + group) % 5];

const List<String> tenGodGroups = ['비겁', '식상', '재성', '관성', '인성'];

class SajuAnalysis {
  final SajuResult saju;
  final Map<Element, ElementState> states;
  final double supportRatio;
  final Strength strength;
  final Element yongsin;

  /// 용신을 극하는 기운 (조심할 기운)
  final Element gisin;
  final List<Element> strongest; // 가장 많은 오행 (동률이면 여러 개)
  final List<Element> weakest; // 가장 적은 오행
  final String topTenGod;

  SajuAnalysis._(this.saju, this.states, this.supportRatio, this.strength, this.yongsin, this.gisin, this.strongest,
      this.weakest, this.topTenGod);

  factory SajuAnalysis.of(SajuResult r) {
    // 1) 오행 상태: 가중 분포 기준(8글자 = 8점). 0.5 미만 none, 1.2 미만 weak, 3 이상 excess
    final states = <Element, ElementState>{};
    final scale = 8 / r.weighted.values.fold<double>(0, (a, b) => a + b);
    for (final e in elements) {
      final w = r.weighted[e]! * scale;
      final c = r.count[e]!;
      states[e] = c == 0 && w < 0.5
          ? ElementState.none
          : (w < 1.2 ? ElementState.weak : (w >= 3.0 || c >= 4 ? ElementState.excess : ElementState.balanced));
    }

    // 2) 신강·신약
    final day = r.dayElement;
    final support = {day, producerOf(day)};
    double total = 0, sup = 0;
    void add(Element e, double w) {
      total += w;
      if (support.contains(e)) sup += w;
    }

    for (final p in r.all) {
      if (!identical(p, r.day)) add(stemElement[p.stem], 1.0);
      final w = identical(p, r.month) ? 3.0 : (identical(p, r.day) ? 1.5 : 1.0);
      // 지지는 지장간 비율로 나눠 반영
      final sum = p.hidden.fold<int>(0, (a, h) => a + h.days);
      for (final h in p.hidden) {
        add(h.element, w * h.days / sum);
      }
    }
    final ratio = total == 0 ? 0.5 : sup / total;
    // 무작위 5천 명 기준 대략 신강 35%, 중화 20%, 신약 45% 가 되도록 맞춘 경계
    final strength = ratio >= 0.46 ? Strength.strong : (ratio <= 0.34 ? Strength.weak : Strength.balanced);

    // 3) 용신
    double presence(Element e) => r.weighted[e]!;
    Element pickWeakest(List<Element> cands) =>
        cands.reduce((a, b) => presence(b) < presence(a) - 1e-9 ? b : a);
    final Element yong;
    switch (strength) {
      case Strength.strong:
        yong = pickWeakest([producedBy(day), controlledBy(day), controllerOf(day)]);
      case Strength.weak:
        // 재성이 가장 큰 짐이면 비겁, 그 외(관성·식상 과다)면 인성
        final drains = {
          producedBy(day): presence(producedBy(day)),
          controlledBy(day): presence(controlledBy(day)),
          controllerOf(day): presence(controllerOf(day)),
        };
        final heaviest = drains.entries.reduce((a, b) => b.value > a.value ? b : a).key;
        yong = heaviest == controlledBy(day) ? day : producerOf(day);
      case Strength.balanced:
        yong = pickWeakest(elements.toList());
    }

    final maxW = elements.map(presence).reduce((a, b) => a > b ? a : b);
    final minW = elements.map(presence).reduce((a, b) => a < b ? a : b);
    final top = tenGods.reduce((a, b) => (r.tenGodCount[b]! > r.tenGodCount[a]!) ? b : a);

    return SajuAnalysis._(
      r, states, ratio, strength, yong, controllerOf(yong),
      elements.where((e) => (presence(e) - maxW).abs() < 1e-9).toList(),
      elements.where((e) => (presence(e) - minW).abs() < 1e-9).toList(),
      top,
    );
  }

  Element get dayElement => saju.dayElement;

  /// 십신 그룹별 개수 (비겁, 식상, 재성, 관성, 인성)
  int groupCount(int g) => saju.tenGodCount[tenGods[g * 2]]! + saju.tenGodCount[tenGods[g * 2 + 1]]!;

  /// 지장간까지 본 십신 그룹 가중치
  double groupWeight(int g) => saju.weighted[elementOfGroup(dayElement, g)]!;

  /// 배우자 별: 남성은 재성, 여성은 관성
  int get spouseGroup => saju.input.gender == Gender.male ? 2 : 3;

  /// 일지(배우자 자리) 십신
  String get spousePalaceTenGod => saju.day.branchTenGod;

  /// 지금 나이에 해당하는 대운 (없으면 null)
  DaeunPeriod? currentDaeun(DateTime now) {
    DaeunPeriod? cur;
    for (final p in saju.daeun) {
      if (!p.startsAt.isAfter(now)) cur = p;
    }
    return cur;
  }

  /// 그 해의 세운 십신 (천간 기준)
  String yearTenGod(int year) => tenGodOf(saju.dayStem, yearPillarOf(year).stem);
}

/// 사주 연도(입춘 기준)의 월별 간지. 인월(입춘)부터 축월(다음 해 소한)까지 12개.
List<({Pillar pillar, DateTime startsAt, String jieName})> monthPillarsOf(int sajuYear) {
  final yearStem = yearPillarOf(sajuYear).stem;
  final terms = solarTermsOfYear(sajuYear);
  final nextTerms = solarTermsOfYear(sajuYear + 1);
  final out = <({Pillar pillar, DateTime startsAt, String jieName})>[];
  for (var k = 0; k < 12; k++) {
    final branch = (2 + k) % 12;
    final stem = mod((yearStem % 5) * 2 + 2 + k, 10);
    // 인월=입춘(2), 묘월=경칩(4) ... 자월=대설(22), 축월=다음 해 소한(0)
    final t = k < 11 ? terms[2 + 2 * k] : nextTerms[0];
    out.add((
      pillar: Pillar(stem, branch),
      startsAt: DateTime.fromMillisecondsSinceEpoch(t.utcMs, isUtc: true),
      jieName: t.name,
    ));
  }
  return out;
}

/// 그 날짜(한국 날짜)의 일진
Pillar dayPillarOf(DateTime localDate) => pillarFromCycle(dayCycleIndex(localDate.year, localDate.month, localDate.day));

/// 지지 충(冲) 상대
int clashBranch(int b) => (b + 6) % 12;

/// 시진 지지의 시간대 표시 (통상 표기)
String hourRangeOfBranch(int b) {
  final start = (b * 2 + 23) % 24;
  final end = (start + 2) % 24;
  String f(int h) => '${h.toString().padLeft(2, '0')}:30';
  return '${f(start)}~${f(end)}';
}

/// 오늘 한국 날짜 (기기 시간대와 무관하게 KST)
DateTime todayKst([DateTime? now]) {
  final t = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 9));
  return DateTime(t.year, t.month, t.day);
}

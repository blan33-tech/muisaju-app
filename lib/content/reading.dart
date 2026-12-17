// 계산 결과 + 문구 → 이야기책(다섯 장)과 무료 풀이 화면에 쓸 블록을 조합한다.
//
// 무료/유료 원칙 (사용자 요청: 무료로 최대한 많이 보여 주기)
// - 무료: 팔자표, 오행 그래프, 신강·신약과 용신 판정, 대운 흐름, 오늘의 운세(매일),
//         다섯 장 모두의 도입 대사 + 핵심 요약 + 첫 문단, 용신 개운법, 배우자 자리, 이름 소리표, 월별 한 단어
// - 유료(한 번 결제 1,900원으로 다섯 장 모두): 각 장의 나머지 문단, 무이의 비유(예를 들면), 한마디,
//         재물·인연이 트이는 대운 시기, 별명 첫소리, 달마다 풀이와 '힘이 실리는 달/쉬어 갈 달'
import '../engine/analysis.dart';
import '../engine/constants.dart';
import '../engine/saju.dart';
import 'copy.dart';

enum ChapterKey { personality, wealth, relations, name, yearly }

/// 원스토어 상품: 한 번 결제로 그 손님의 다섯 장(1년 운세는 결제한 해)이 모두 열린다 (2026-12-17 사용자 결정)
const String fullProductId = 'reading_full';
const int fullPriceKrw = 1900;

enum BlockKind { dialogue, heading, paragraph, example, advice, facts, months, note, empathy, tale, comfort }

class Block {
  final BlockKind kind;
  final String text;
  final String expression;
  final bool locked;
  final List<(String, String)> facts;
  final List<MonthInfo> months;

  /// 제목 블록에서 이어질 장면 그림 (웹툰 연출용, 없으면 장의 그림을 돌려 씀)
  final String? scene;

  /// 장을 여는 개념 소개 대사 (다음 소제목에 붙는다)
  final bool intro;
  const Block(this.kind, this.text,
      {this.expression = 'calm', this.locked = false, this.facts = const [], this.months = const [], this.scene, this.intro = false});
}

/// 한 장 안의 소제목 하나 (상세 화면의 탭 하나)
class Section {
  final String title;
  final List<Block> blocks;
  const Section(this.title, this.blocks);
  bool get hasLocked => blocks.any((b) => b.locked);
}

/// 장을 소제목 단위로 나눈다. 개념 소개 대사는 바로 뒤 소제목에 붙인다.
List<Section> sectionsOf(Chapter ch) {
  final out = <Section>[];
  var cur = <Block>[];
  String? title;
  final pending = <Block>[];
  void close() {
    if (cur.isNotEmpty) out.add(Section(title ?? ch.title, cur));
    cur = <Block>[];
  }

  for (final b in ch.blocks) {
    if (b.intro) {
      pending.add(b);
    } else if (b.kind == BlockKind.heading) {
      close();
      title = b.text;
      cur = [...pending, b];
      pending.clear();
    } else {
      if (pending.isNotEmpty) {
        cur.addAll(pending);
        pending.clear();
      }
      cur.add(b);
    }
  }
  cur.addAll(pending);
  close();
  return out;
}

class MonthInfo {
  final int index; // 0 = 인월(양력 2월 무렵)
  final int solarYear; // 그달이 시작하는 양력 연도
  final int solarMonth; // 대략 양력 월
  final String ganji;
  final String tenGod;
  final String keyword;
  final String text;
  final String? mark; // 'good' | 'rest' | null
  final String? markNote;
  const MonthInfo(this.index, this.solarYear, this.solarMonth, this.ganji, this.tenGod, this.keyword, this.text, this.mark, this.markNote);
}

class Chapter {
  final ChapterKey key;
  final String title;
  final String teaser;
  final String scene;
  final List<Block> blocks;

  /// 요약 장면에 쓰는 한 줄과 비유 한 줄
  final String recap;
  final String exampleLine;
  const Chapter(this.key, this.title, this.teaser, this.scene, this.blocks, this.recap, this.exampleLine);
}

class FreeReading {
  final String ilganLabel;
  final Line ilganLine;
  final String ilganDetail;
  final Map<Element, String> elementSummaries;
  final String strengthLabel;
  final String strengthSummary;
  final Element yongsin;
  final String yongsinText;
  final String yearlySummary;
  final List<String> shortVersion;
  const FreeReading(this.ilganLabel, this.ilganLine, this.ilganDetail, this.elementSummaries, this.strengthLabel,
      this.strengthSummary, this.yongsin, this.yongsinText, this.yearlySummary, this.shortVersion);
}

class TodayFortune {
  final DateTime date;
  final String ganji;
  final String tenGod;
  final String keyword;
  final String text;
  final String expression;
  final Element helpful;
  final String cautionTime;
  const TodayFortune(this.date, this.ganji, this.tenGod, this.keyword, this.text, this.expression, this.helpful,
      this.cautionTime);
}

/// 풀이 대상 연도: 12월이면 다음 해, 그 외엔 올해 (KST)
int targetYearOf(DateTime now) {
  final t = todayKst(now);
  return t.month == 12 ? t.year + 1 : t.year;
}

String yearGanjiKo(int year) => '${yearPillarOf(year).ko}년';

class ReadingBuilder {
  final Copy c;
  final SajuResult saju;
  final SajuAnalysis a;
  final String name;
  final int year;

  /// 이야기 번호: 문구 v0.4의 empathy_sets(5묶음)·tales(5편) 가운데 무엇을 고를지
  final int variant;

  ReadingBuilder(this.c, this.saju, {required this.name, required this.year, this.variant = 0})
      : a = SajuAnalysis.of(saju);

  int _slot = 0; // 같은 화면 안에서 항목마다 다른 번호가 나오게

  Map<String, dynamic> get b => c.base;
  Map<String, dynamic> get x => c.extra;

  String get displayName => name.trim().isEmpty ? '손님' : name.trim();

  String f(String s) => fill(s, {
        'name': displayName,
        'year': '$year',
        'year_ganji': yearGanjiKo(year),
      });

  Map<String, dynamic> get ilgan => b['ilgan'][stemHanja[saju.dayStem]];
  Map<String, dynamic> get strengthCopy => b['strength'][a.strength.name];
  Map<String, dynamic> get yongCopy => b['yongsin'][a.yongsin.name];
  String get yearTenGod => a.yearTenGod(year);
  Map<String, dynamic> get yearlyCopy => b['yearly_by_sipsin'][yearTenGod];

  Map<String, dynamic> ohaengCopy(Element e) => b['ohaeng'][e.name][a.states[e]!.name];

  List<Block> _intro(List<Line> lines) =>
      [for (final l in lines) Block(BlockKind.dialogue, f(l.text), expression: l.expression, intro: true)];

  /// summary(무료) + detail[0](무료) + 나머지 detail·example·advice(유료)
  List<Block> _story(Map<String, dynamic> m, {String? heading, String? exampleOverride, String? scene}) {
    final detail = (m['detail'] as List?)?.cast<String>() ?? const [];
    return [
      if (heading != null) Block(BlockKind.heading, f(heading), scene: scene),
      if (m['summary'] != null) Block(BlockKind.dialogue, f(m['summary']), expression: m['expression'] ?? 'calm'),
      ..._empathy(m),
      if (detail.isNotEmpty) Block(BlockKind.paragraph, f(detail.first)),
      for (final p in detail.skip(1)) Block(BlockKind.paragraph, f(p), locked: true),
      if ((exampleOverride ?? m['example']) != null)
        Block(BlockKind.example, f(exampleOverride ?? m['example']), locked: true),
      ..._tales(m),
      if (m['advice'] != null) Block(BlockKind.advice, f(m['advice']), locked: true),
      if (m['comfort'] != null) Block(BlockKind.comfort, f(m['comfort']), expression: 'smile'),
    ];
  }

  /// '이런 적 있지요?' 공감 대사 (무료). 줄마다 말풍선 하나.
  /// 예전 손님 사연 (유료). v0.4의 tales가 있으면 주제가 다른 두 편, 없으면 tale 한 편.
  List<Block> _tales(Map<String, dynamic> m) {
    final ts = (m['tales'] as List?)?.cast<Map<String, dynamic>>();
    if (ts != null && ts.isNotEmpty) {
      final first = (variant + _slot++) % ts.length;
      final picks = [ts[first]]; // 지루하지 않게 한 편만
      return [
        for (final t in picks)
          Block(BlockKind.tale, (t['lines'] as List).map((l) => f(l as String)).join('\n'), locked: true),
      ];
    }
    if (m['tale'] is List) {
      return [Block(BlockKind.tale, (m['tale'] as List).map((t) => f(t as String)).join('\n'), locked: true)];
    }
    return const [];
  }

  List<Block> _empathy(Map<String, dynamic> m) {
    final sets = (m['empathy_sets'] as List?)?.map((s) => (s as List).cast<String>()).toList();
    final e = sets != null && sets.isNotEmpty ? sets[(variant + _slot++) % sets.length] : (m['empathy'] as List?)?.cast<String>();
    if (e == null || e.isEmpty) return const [];
    return [Block(BlockKind.empathy, e.take(3).map(f).join('\n'), expression: 'wink')];
  }

  String _firstSentence(String s) {
    final i = s.indexOf(RegExp(r'[.?!]\s'));
    return i < 0 ? s : s.substring(0, i + 1);
  }

  // ─── 무료 풀이 ─────────────────────────────────────────

  FreeReading free() {
    final sv = (b['summary_scene']['short_version']['lines'] as List).cast<String>();
    return FreeReading(
      ilgan['label'],
      Line(ilgan['expression'], f(ilgan['summary'])),
      f((ilgan['detail'] as List).first),
      {for (final e in elements) e: f(ohaengCopy(e)['summary'])},
      strengthCopy['label'],
      f(strengthCopy['summary']),
      a.yongsin,
      f(yongCopy['text']),
      f(yearlyCopy['summary']),
      [for (final l in sv) fill(f(l), _recaps())],
    );
  }

  Map<String, String> _recaps() => {
        'ilgan_recap': ilgan['recap'],
        'yongsin_recap': yongCopy['recap'],
        'yearly_recap': yearlyCopy['recap'],
        'yongsin_color': yongCopy['color_phrase'],
        'yongsin_direction': yongCopy['direction'],
        'yearly_advice': yearlyCopy['advice'],
        'strength_recap': strengthCopy['recap'],
      };

  TodayFortune today(DateTime now) {
    final d = todayKst(now);
    final p = dayPillarOf(d);
    final tg = tenGodOf(saju.dayStem, p.stem);
    final m = x['daily'][tg];
    return TodayFortune(d, '${p.ko}일', tg, m['keyword'], f(m['text']), m['expression'], a.yongsin,
        hourRangeOfBranch(clashBranch(p.branch)));
  }

  // ─── 다섯 장 ───────────────────────────────────────────

  List<Chapter> chapters() {
    _slot = 0;
    return [personality(), wealth(), relations(), nameChapter(), yearly()];
  }

  Map<String, dynamic> _meta(ChapterKey k) => x['chapters'][k.name];

  Chapter _chapter(ChapterKey k, List<Block> blocks, String recap, String example) {
    final m = _meta(k);
    return Chapter(k, f(m['title']), f(m['teaser']), m['scene'], blocks, recap, example);
  }

  Chapter personality() {
    final ordered = elements.toList()..sort((p, q) => saju.weighted[q]!.compareTo(saju.weighted[p]!));
    final blocks = <Block>[
      ..._intro(c.chapterIntro('ilgan')),
      ..._story(ilgan, heading: ilgan['label'], scene: 'ep_p1'),
      ..._intro(c.chapterIntro('ohaeng')),
      // 다섯 기운은 한 소제목으로: 기운마다 한 줄, 가장 센 기운과 가장 약한 기운만 자세히
      Block(BlockKind.heading, '다섯 기운 · 손님 찌개의 맛', scene: 'ep_p2'),
      for (final e in ordered) Block(BlockKind.paragraph, f(ohaengCopy(e)['summary'])),
      for (final e in [ordered.first, ordered.last]) ...[
        Block(BlockKind.heading, '${e == ordered.first ? '가장 진한 맛' : '가장 싱거운 맛'} · ${b['ohaeng'][e.name]['label']}'),
        ..._empathy(ohaengCopy(e)),
        for (final p in (ohaengCopy(e)['detail'] as List).cast<String>()) Block(BlockKind.paragraph, f(p), locked: true),
        if (e == ordered.first) Block(BlockKind.example, f(ohaengCopy(e)['example']), locked: true),
        Block(BlockKind.advice, f(ohaengCopy(e)['advice']), locked: true),
      ],
      ..._intro(c.chapterIntro('strength')),
      ..._story(strengthCopy, heading: strengthCopy['label'], scene: 'ep_p3'),
      ..._intro(c.chapterIntro('yongsin')),
      Block(BlockKind.heading, '손님의 보약, ${elementPlain[a.yongsin]} 기운', scene: 'ep_p4'),
      Block(BlockKind.dialogue, f(yongCopy['text']), expression: yongCopy['expression']),
      Block(BlockKind.facts, '', facts: [
        ('색', yongCopy['color']),
        ('방향', yongCopy['direction']),
        ('숫자', (yongCopy['numbers'] as List).join(', ')),
        ('계절', yongCopy['season']),
      ]),
      Block(BlockKind.example, f(yongCopy['example']), locked: true),
      Block(BlockKind.note, '신강·신약과 용신은 억부법으로 본 간이 판단이에요. 학파에 따라 다르게 볼 수 있어요.'),
    ];
    return _chapter(ChapterKey.personality, blocks, '손님은 ${ilgan['recap']}이에요.', _firstSentence(f(ilgan['example'])));
  }

  String _periods(bool Function(DaeunPeriod) hit) {
    final now = DateTime.now();
    final list = saju.daeun.where((p) => hit(p) && p.startsAt.add(const Duration(days: 3653)).isAfter(now)).take(3);
    return list.map((p) => '${p.age}~${p.age + 9}세 (${p.pillar.ko} 대운)').join(', ');
  }

  Chapter wealth() {
    final w = x['wealth'];
    final jae = a.groupCount(2), sik = a.groupCount(1), bi = a.groupCount(0);
    final jaeW = a.groupWeight(2);
    final String type;
    if (jae == 0 && jaeW < 0.5) {
      type = 'none';
    } else if (bi >= 3 && bi > jae) {
      type = 'bigeop';
    } else if (sik >= 2 && sik >= jae) {
      type = 'siksang';
    } else if (saju.tenGodCount['편재']! > saju.tenGodCount['정재']!) {
      type = 'pyeonjae';
    } else {
      type = 'jeongjae';
    }
    final t = w['types'][type];
    bool isJae(String g) => g == '편재' || g == '정재';
    final periods = _periods((p) => isJae(p.stemTenGod) || isJae(p.branchTenGod));

    Block sipsinBlock(String god) {
      final s = b['sipsin'][god];
      final n = saju.tenGodCount[god]!;
      final text = n >= 2 ? s['many']['text'] : (n == 0 ? s['none']['text'] : s['basic']);
      return Block(BlockKind.paragraph, '${s['label']}: ${f(text)}', locked: true);
    }

    final blocks = <Block>[
      ..._intro(c.lines(w['intro'] as List)),
      ..._story(t, heading: t['label'], scene: 'ep_w1'),
      Block(BlockKind.heading, '돈을 만들고, 쥐고, 지키는 기운', scene: 'ep_w3'),
      Block(BlockKind.facts, '', facts: [
        ('재주 (식신·상관)', '$sik개'),
        ('재물 (편재·정재)', '$jae개'),
        ('벗 (비견·겁재)', '$bi개'),
      ]),
      sipsinBlock('정재'),
      sipsinBlock('편재'),
      sipsinBlock(saju.tenGodCount['식신']! >= saju.tenGodCount['상관']! ? '식신' : '상관'),
      if (bi >= 2) sipsinBlock('겁재'),
      Block(BlockKind.heading, '재물이 트이는 때', scene: 'ep_w2'),
      Block(
        BlockKind.dialogue,
        periods.isEmpty
            ? f(w['flow_none'])
            : '앞으로의 대운 가운데 재물 글자가 들어오는 때가 ${periods.split(', ').length}번 보여요.',
        expression: 'calm',
      ),
      if (periods.isNotEmpty) Block(BlockKind.paragraph, f(fill(w['flow_good'], {'periods': periods})), locked: true),
      Block(
        BlockKind.advice,
        fill(w['lucky'], {
          'color': yongCopy['color_phrase'],
          'direction': yongCopy['direction'],
          'numbers': (yongCopy['numbers'] as List).join('·'),
        }),
      ),
    ];
    return _chapter(ChapterKey.wealth, blocks, '재물은 ${t['recap']}이에요.', _firstSentence(f(t['example'])));
  }

  Chapter relations() {
    final r = x['relations'];
    final male = saju.input.gender == Gender.male;
    final star = r['spouse_star_name'][male ? 'male' : 'female'] as String;
    final n = a.groupCount(a.spouseGroup);
    final state = n == 0 ? 'none' : (n >= 3 ? 'many' : 'some');
    final s = Map<String, dynamic>.from(r['spouse_star'][state]);
    s['summary'] = fill(s['summary'], {'star': star});
    final palace = r['palace'][a.spousePalaceTenGod] as String;
    final spouseGods = male ? ['편재', '정재'] : ['편관', '정관'];
    final periods = _periods((p) => spouseGods.contains(p.stemTenGod) || spouseGods.contains(p.branchTenGod));

    Block group(String a1, String a2, int count) {
      final s1 = b['sipsin'][a1];
      final text = count >= 2 ? s1['many']['text'] : (count == 0 ? s1['none']['text'] : s1['basic']);
      return Block(BlockKind.paragraph, f(text), locked: true);
    }

    final blocks = <Block>[
      ..._intro(c.lines(r['intro'] as List)),
      Block(BlockKind.heading, '배우자 자리 (일지 ${branchHanja[saju.day.branch]})', scene: 'ep_r2'),
      Block(BlockKind.dialogue, f(palace), expression: 'smile'),
      ..._story(s, heading: '짝의 별, $star', scene: 'ep_r1'),
      Block(BlockKind.heading, r['friends_title'], scene: 'ep_g1'),
      Block(BlockKind.dialogue, f(b['sipsin']['비견']['basic']), expression: 'calm'),
      group('비견', '겁재', a.groupCount(0)),
      Block(BlockKind.example, f(b['sipsin']['비견']['example']), locked: true),
      Block(BlockKind.heading, r['mentors_title']),
      Block(BlockKind.dialogue, f(b['sipsin']['정인']['basic']), expression: 'calm'),
      group(saju.tenGodCount['정인']! >= saju.tenGodCount['편인']! ? '정인' : '편인', '', a.groupCount(4)),
      Block(BlockKind.example, f(b['sipsin']['정인']['example']), locked: true),
      Block(BlockKind.heading, '인연이 다가오는 때', scene: 'ep_r3'),
      Block(
        BlockKind.dialogue,
        periods.isEmpty ? f(r['flow_none']) : '앞으로의 대운 가운데 짝의 별이 들어오는 때가 ${periods.split(', ').length}번 보여요.',
      ),
      if (periods.isNotEmpty) Block(BlockKind.paragraph, fill(r['flow_good'], {'periods': periods}), locked: true),
    ];
    final palaceShort = '${a.spousePalaceTenGod}의 기운을 배우자 자리에';
    return _chapter(ChapterKey.relations, blocks, '인연은 $palaceShort 둔 모습이에요.', _firstSentence(f(s['example'])));
  }

  /// 한글 음절의 초성 → 발음오행 (훈민정음 해례본 분류)
  static Element? soundElement(String ch) {
    final code = ch.codeUnitAt(0);
    if (code < 0xAC00 || code > 0xD7A3) return null;
    final initial = (code - 0xAC00) ~/ 588;
    // ㄱ ㄲ ㄴ ㄷ ㄸ ㄹ ㅁ ㅂ ㅃ ㅅ ㅆ ㅇ ㅈ ㅉ ㅊ ㅋ ㅌ ㅍ ㅎ
    const map = [
      Element.wood, Element.wood, Element.fire, Element.fire, Element.fire, Element.fire, Element.water,
      Element.water, Element.water, Element.metal, Element.metal, Element.earth, Element.metal, Element.metal,
      Element.metal, Element.wood, Element.fire, Element.water, Element.earth,
    ];
    return map[initial];
  }

  static const Map<Element, String> soundsOf = {
    Element.wood: 'ㄱ, ㅋ', Element.fire: 'ㄴ, ㄷ, ㄹ, ㅌ', Element.earth: 'ㅇ, ㅎ', Element.metal: 'ㅅ, ㅈ, ㅊ', Element.water: 'ㅁ, ㅂ, ㅍ',
  };

  Chapter nameChapter() {
    final n = x['name'];
    final chars = displayName.split('').where((ch) => soundElement(ch) != null).toList();
    final blocks = <Block>[..._intro(c.lines(n['intro'] as List))];
    var recap = '이름은 아직 비어 있어요.';
    var example = '';
    if (displayName == '손님' || chars.isEmpty) {
      blocks.add(Block(BlockKind.dialogue, f(n['need_name']), expression: 'calm'));
    } else {
      final els = chars.map((ch) => soundElement(ch)!).toList();
      blocks.add(Block(BlockKind.heading, '$displayName, 소리의 오행', scene: 'ep_n1'));
      blocks.add(Block(BlockKind.facts, '', facts: [
        for (var i = 0; i < chars.length; i++) (chars[i], '${elementPlain[els[i]]} (${elementHanja[els[i]]})'),
      ]));
      final overflow = els.where((e) => a.states[e] == ElementState.excess || a.strongest.contains(e)).length;
      final verdict = els.contains(a.yongsin) ? 'helps' : (overflow * 2 >= els.length ? 'clashes' : 'neutral');
      final v = Map<String, dynamic>.from(n['verdict'][verdict]);
      v['summary'] = fill(v['summary'], {'yong': elementPlain[a.yongsin]!});
      blocks.addAll(_story(v, heading: '사주와의 어울림', scene: 'ep_n2'));

      // 소리 흐름
      String? flowGood;
      String? clashPair;
      var allProduce = els.length > 1;
      for (var i = 0; i + 1 < els.length; i++) {
        final p = els[i], q = els[i + 1];
        if (producedBy(p) != q && p != q) allProduce = false;
        if (controlledBy(p) == q || controlledBy(q) == p) {
          clashPair ??= '${chars[i]}(${elementPlain[p]})·${chars[i + 1]}(${elementPlain[q]})';
        }
      }
      if (allProduce) flowGood = els.map((e) => elementPlain[e]).join('→');
      blocks.add(Block(BlockKind.heading, '소리의 흐름'));
      blocks.add(Block(
        BlockKind.paragraph,
        flowGood != null
            ? fill(n['flow_good'], {'flow': flowGood})
            : (clashPair != null ? fill(n['flow_clash'], {'pair': clashPair}) : n['flow_plain']),
        locked: true,
      ));
      blocks.add(Block(BlockKind.advice, fill(n['nickname'], {'sounds': soundsOf[a.yongsin]!}), locked: true));
      blocks.add(Block(BlockKind.note, n['school_note']));
      recap = '이름은 ${verdict == 'helps' ? '불릴 때마다 보약이 되는 소리' : verdict == 'clashes' ? '별명으로 균형을 맞추면 좋은 소리' : '사주와 무난하게 어울리는 소리'}예요.';
      example = _firstSentence(f(v['example']));
    }
    return _chapter(ChapterKey.name, blocks, recap, example);
  }

  /// 열두 달: 이번 달부터 열두 달 (예: 2026년 12월 ~ 2027년 11월).
  /// 보는 날이 운세 해를 지나 버렸으면 그해 1월부터.
  List<MonthInfo> months({DateTime? now}) {
    final out = <MonthInfo>[];
    var anchor = (now ?? DateTime.now());
    if (anchor.year > year) anchor = DateTime(year, 1, 1);
    final all = [for (var y = anchor.year - 1; y <= anchor.year + 1; y++) ...monthPillarsOf(y)];
    DateTime kst(DateTime d) => d.toUtc().add(const Duration(hours: 9));
    final startIdx = all.indexWhere((e) {
      final s = kst(e.startsAt);
      return s.year * 12 + s.month >= anchor.year * 12 + anchor.month;
    });
    final list = all.sublist(startIdx, startIdx + 12);
    for (var i = 0; i < list.length; i++) {
      final p = list[i].pillar;
      final tg = tenGodOf(saju.dayStem, p.stem);
      final m = x['monthly'][tg];
      final marks = x['month_marks'];
      final good = p.stemElement == a.yongsin || p.branchElement == a.yongsin;
      final rest = !good && (p.stemElement == a.gisin && p.branchElement == a.gisin);
      final start = list[i].startsAt.toUtc().add(const Duration(hours: 9));
      final solarMonth = start.month;
      out.add(MonthInfo(
        i, start.year, solarMonth, '${p.ko}월', tg, m['keyword'], m['text'],
        good ? 'good' : (rest ? 'rest' : null),
        good
            ? fill(marks['good_note'], {'yong': elementPlain[a.yongsin]!})
            : (rest ? fill(marks['rest_note'], {'gi': elementPlain[a.gisin]!}) : null),
      ));
    }
    return out;
  }

  Chapter yearly() {
    final y = yearlyCopy;
    final blocks = <Block>[
      ..._intro(c.chapterIntro('yearly')),
      ..._story(y, heading: '${yearGanjiKo(year)} (${yearPillarOf(year).hanja}) · ${a.yearTenGod(year)}의 해', scene: 'ep_y3'),
      Block(BlockKind.heading, '열두 달의 바람', scene: 'ep_y1'),
      Block(BlockKind.dialogue, '달을 누르면 그달의 풀이가 펼쳐져요. 한 단어는 누구나 볼 수 있고, 달마다 풀이는 봉인을 풀면 보여요.'),
      Block(BlockKind.months, '', months: months()),
    ];
    return _chapter(ChapterKey.yearly, blocks, '$year년은 ${y['recap']}예요.', _firstSentence(f(y['example'])));
  }

  // ─── 정리 장면 ─────────────────────────────────────────

  ({String strength, String caution, String yearNote}) threeGifts() {
    final top = b['sipsin'][a.topTenGod];
    final weakEl = a.weakest.first;
    final weakCopy = ohaengCopy(weakEl);
    return (
      strength: '${top['label'].toString().split(' · ').last}: ${_firstSentence(f(top['many']['text']))}',
      caution: f(weakCopy['advice']),
      yearNote: f(yearlyCopy['advice']),
    );
  }

  List<Line> summaryPanels({required bool allPaid}) {
    final panels = (b['summary_scene']['panels'] as List).cast<Map<String, dynamic>>();
    final ordered = elements.toList()..sort((p, q) => saju.weighted[q]!.compareTo(saju.weighted[p]!));
    final strongE = ordered.first;
    final weakE = ordered.last;
    final strongState = a.states[strongE] == ElementState.excess ? 'excess' : 'balanced';
    final weakState = a.states[weakE] == ElementState.none ? 'none' : 'weak';
    final hasWeak = a.states[weakE] == ElementState.none || a.states[weakE] == ElementState.weak;
    final v = {
      ..._recaps(),
      'ohaeng_strong_recap': b['ohaeng'][strongE.name][strongState]['recap'] as String,
      'ohaeng_weak_recap': b['ohaeng'][weakE.name][weakState]['recap'] as String,
      'sipsin_top_recap': b['sipsin'][a.topTenGod]['recap'] as String,
      'sipsin_top_name': a.topTenGod,
    };
    final out = <Line>[];
    for (final p in panels) {
      if (p['when'] == 'paid==false' && allPaid) continue;
      var text = p['text'] as String;
      if (p.containsKey('when_no_weak') && !hasWeak) text = p['when_no_weak'];
      out.add(Line(p['expression'], f(fill(text, v))));
    }
    return out;
  }
}

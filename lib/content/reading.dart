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

enum BlockKind { dialogue, heading, paragraph, example, advice, facts, months, note, empathy, tale, comfort, pair, conclusion, choice, prescription, deep }

/// 손님이 버튼으로 답하는 선택지 하나 (문구 v0.6 choices)
class ChoiceOpt {
  final String id;
  final String label;
  final String reply;
  const ChoiceOpt(this.id, this.label, this.reply);
}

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

  /// 선택지 블록: 저장 열쇠, 버튼들, 이미 고른 답(id, 'skip'이면 건너뜀)
  final String? choiceKey;
  final List<ChoiceOpt> options;
  final String? picked;

  /// 공감 블록 뒤에 선택지가 오면 손님 자동 맞장구를 넣지 않는다
  final bool quiet;

  /// 깊은 해설(deep) 블록의 소제목 이름 ('무이만 아는 속마음' 등)
  final String? title;
  const Block(this.kind, this.text,
      {this.expression = 'calm', this.locked = false, this.facts = const [], this.months = const [], this.scene, this.intro = false,
      this.choiceKey, this.options = const [], this.picked, this.quiet = false, this.title});

  ChoiceOpt? get pickedOpt => options.where((o) => o.id == picked).firstOrNull;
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

  /// 보강 문구 (잠금): 상세, 해 볼 것, 피할 것, 나이대 한마디
  final String? detail;
  final List<String> doList;
  final String? dont;
  final String? ageTip;
  const MonthInfo(this.index, this.solarYear, this.solarMonth, this.ganji, this.tenGod, this.keyword, this.text, this.mark, this.markNote,
      {this.detail, this.doList = const [], this.dont, this.ageTip});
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

  /// 손님이 고른 선택지 답 (열쇠 → 답 id). 보관함 저장본에 같이 저장된다.
  final Map<String, String> picks;

  ReadingBuilder(this.c, this.saju, {required this.name, required this.year, this.variant = 0, this.picks = const {}})
      : a = SajuAnalysis.of(saju);

  int _slot = 0; // 같은 화면 안에서 항목마다 다른 번호가 나오게

  Map<String, dynamic> get b => c.base;
  Map<String, dynamic> get x => c.extra;

  String get displayName => name.trim().isEmpty ? '손님' : name.trim();

  String f(String s) => fill(fill(s, _vars), _vars);

  // ─── v0.5: 나이대·성별·화 흐름 ──────────────────────────

  /// 나이대: teen(19 이하) / twenties / adult(30~49) / fifties / senior(60 이상)
  String get band {
    final age = DateTime.now().year - saju.solarDate.year;
    if (age <= 19) return 'teen';
    if (age < 30) return 'twenties';
    if (age < 50) return 'adult';
    if (age < 60) return 'fifties';
    return 'senior';
  }

  int get age => DateTime.now().year - saju.solarDate.year;
  bool get isMale => saju.input.gender == Gender.male;
  Map<String, dynamic> get flow => (b['chapter_flow'] as Map<String, dynamic>?) ?? const {};
  String _elName(Element e) => (b['combo']?['element_names']?[e.name] as String?) ?? '${elementPlain[e]} 기운';
  List<Element> get _ordered => elements.toList()..sort((p, q) => saju.weighted[q]!.compareTo(saju.weighted[p]!));

  Map<String, String>? _varsCache;
  Map<String, String> get _vars => _varsCache ??= _buildVars();
  Map<String, String> _buildVars() {
    final sd = saju.solarDate;
    final ord = _ordered;
    final strongState = a.states[ord.first] == ElementState.excess ? 'excess' : 'balanced';
    final weakState = a.states[ord.last] == ElementState.none ? 'none' : 'weak';
    String str(dynamic v) => v is String ? v : '';
    final hanja = stemHanja[saju.dayStem];
    return {
      'name': displayName,
      'year': '$year',
      'year_ganji': yearGanjiKo(year),
      'gender_word': isMale ? '남성' : '여성',
      'grandparent': isMale ? '할아버지' : '할머니',
      'birth_year': '${sd.year}',
      'birth_month': '${sd.month}',
      'birth_day': '${sd.day}',
      'ilgan_name': str(flow['ilgan_names']?[hanja]),
      'ilgan_short_strength': str(flow['ilgan_short_strength']?[hanja]),
      'strong_element': _elName(ord.first),
      'weak_element': _elName(ord.last),
      'sipsin_top': a.topTenGod,
      'sipsin_top_name': a.topTenGod,
      'sipsin_top_recap': str(b['sipsin'][a.topTenGod]?['recap']),
      'strength_label': str(strengthCopy['label']),
      'yongsin_name': _elName(a.yongsin),
      'yearly_keyword': str(yearlyCopy['keyword']),
      'money_path': str(b['sipsin'][a.topTenGod]?['money_path']),
      'spouse_star_name': isMale ? '재성' : '관성',
      'ohaeng_strong_recap': str(b['ohaeng'][ord.first.name][strongState]?['recap']),
      'ohaeng_weak_recap': str(b['ohaeng'][ord.last.name][weakState]?['recap']),
      'weak_color': str(b['yongsin'][ord.last.name]?['color']),
      'weak_direction': str(b['yongsin'][ord.last.name]?['direction']),
      'weak_habit': str(choices['ohaeng_habits']?[ord.last.name]),
      ..._recaps(),
    };
  }

  /// 변형 고르기 (다른 이야기 듣기 버튼으로 바뀜)
  T _vary<T>(List<T> l) => l[(variant + _slot++) % l.length];

  List<String> _flowList(String kind, String key) => [
        for (final t in ((flow[kind] as Map?)?[key] as List?) ?? const [])
          if (t is String)
            _renumber(t)
          else if (t is Map && _when(t['when'] as String?))
            _renumber(t['text'] as String),
      ];

  /// v0.5.1 조건: 'age>=20 && age<=59', 'strong_state==excess', 'strength==weak'
  bool _when(String? cond) {
    if (cond == null || cond.trim().isEmpty) return true;
    for (final part in cond.split('&&')) {
      final m = RegExp(r'^\s*(\w+)\s*(>=|<=|==|!=|>|<)\s*(\w+)\s*$').firstMatch(part);
      if (m == null) continue;
      final key = m[1]!, op = m[2]!, val = m[3]!;
      if (key == 'age') {
        final n = int.parse(val);
        final ok = switch (op) { '>=' => age >= n, '<=' => age <= n, '>' => age > n, '<' => age < n, '==' => age == n, _ => age != n };
        if (!ok) return false;
      } else {
        final cur = switch (key) {
          'strong_state' => a.states[_ordered.first]!.name,
          'strength' => a.strength.name,
          'band' => band,
          'gender' => isMale ? 'male' : 'female',
          _ => '',
        };
        if ((op == '==') != (cur == val)) return false;
      }
    }
    return true;
  }

  /// 문구의 'N화' 번호는 앱의 화 구성과 달라서 번호 없이 말한다.
  static String _renumber(String t) => t
      .replaceAll(RegExp(r'\d화에서 보여 드릴게요'), '이어서 보여 드릴게요')
      .replaceAll(RegExp(r'\d화에서'), '앞에서')
      .replaceAll(RegExp(r'\d화의 결론이에요\.\s*'), '정리할게요. ');

  /// 화를 여는 질문 (앞 화 이어 받기가 있으면 그 뒤에)
  List<Block> _opening(String key) => [
        if (_flowList('callbacks', key).isNotEmpty)
          Block(BlockKind.dialogue, f(_vary(_flowList('callbacks', key))), expression: 'smile', intro: true),
        if (_flowList('hooks', key).isNotEmpty)
          Block(BlockKind.dialogue, f(_vary(_flowList('hooks', key))), expression: 'wink', intro: true),
      ];

  /// 손님·무이 주고받기 한 쌍
  List<Block> _pair(String key) {
    final l = [
      for (final p in ((flow['dialogue_pairs'] as Map?)?[key] as List?) ?? const [])
        if (p is Map<String, dynamic> && _when(p['when'] as String?)) p,
    ];
    if (l.isEmpty) return const [];
    final p = _vary(l);
    return [Block(BlockKind.pair, '${_renumber(f(p['guest']))}\n${_renumber(f(p['mui']))}')];
  }

  /// 무료 구간 마지막 컷 (궁금증 남기기)
  List<Block> _cliff(String key) {
    final l = _flowList('cliffhangers', key);
    return l.isEmpty ? const [] : [Block(BlockKind.dialogue, f(_vary(l)), expression: 'wink')];
  }

  /// 소제목을 닫는 한 줄 결론. 'N화의 결론' 번호는 앱 화 번호와 달라서 뺀다.
  List<Block> _conclude(String key) {
    final l = _flowList('conclusions', key);
    if (l.isEmpty) return const [];
    // 올해 운은 키워드 쪽 결론(에필로그와 조언이 겹치지 않게)
    final t = f(key == 'yearly' && l.length > 1 ? l[1] : _vary(l));
    return [Block(BlockKind.conclusion, t, expression: 'smile')];
  }

  /// 나이대별 풀이 (무료)
  List<Block> _byAge(Map<String, dynamic> m) {
    final t = (m['by_age'] as Map?)?[band] as String?;
    return t == null ? const [] : [Block(BlockKind.paragraph, f(t))];
  }

  /// 일간 × 오행 조합 문장
  String? _combo(String frame, Element e) {
    final same = b['combo']?['same_as_year'] as Map?;
    if (frame == 'yearly' && e == _ordered.first && same != null) {
      final fr = (same['frames'] as List).cast<String>();
      return _renumber('${fill(f(_vary(fr)), {'element': _elName(e)})} ${f(same['tail'] as String)}');
    }
    final frames = (b['combo']?['frames']?[frame] as List?)?.cast<String>();
    final text = b['combo']?['text']?[stemHanja[saju.dayStem]]?[e.name] as String?;
    if (frames == null || frames.isEmpty || text == null) return null;
    return '${fill(f(_vary(frames)), {'element': _elName(e)})} ${f(text)}';
  }

  /// 십신 문구: 10대에겐 _teen 판이 있으면 그것을
  String _sip(String god, String field) {
    final m = b['sipsin'][god] as Map<String, dynamic>;
    if (band == 'teen' && m['${field}_teen'] is String) return m['${field}_teen'];
    return m[field] as String;
  }

  String _sipCount(String god, int n) {
    final m = b['sipsin'][god] as Map<String, dynamic>;
    if (n >= 2) return m['many']['text'];
    if (n == 0) return (band == 'teen' ? m['none']['text_teen'] : null) ?? m['none']['text'];
    return _sip(god, 'basic');
  }

  Map<String, dynamic> get ilgan => b['ilgan'][stemHanja[saju.dayStem]];
  Map<String, dynamic> get strengthCopy => b['strength'][a.strength.name];
  Map<String, dynamic> get yongCopy => b['yongsin'][a.yongsin.name];
  String get yearTenGod => a.yearTenGod(year);
  Map<String, dynamic> get yearlyCopy => b['yearly_by_sipsin'][yearTenGod];

  Map<String, dynamic> ohaengCopy(Element e) => b['ohaeng'][e.name][a.states[e]!.name];

  List<Block> _intro(List<Line> lines) =>
      [for (final l in lines) Block(BlockKind.dialogue, f(l.text), expression: l.expression, intro: true)];

  /// summary(무료) + detail[0](무료) + 나머지 detail·example·advice(유료)
  List<Block> _story(Map<String, dynamic> m,
      {String? heading, String? exampleOverride, String? scene, String? flowKey, List<Block> extraLocked = const [], String? choiceKey, String? taleTopic,
      bool ageTip = false, Map? deep}) {
    final teenOrSenior = band == 'teen' || band == 'senior';
    final rawDetail = m['detail_$band'] ?? m['detail'];
    var detail = rawDetail is String ? [rawDetail] : (rawDetail as List?)?.cast<String>() ?? const <String>[];
    // 10대·60세 이상에겐 일간의 '일하는 모습'(detail[1])을 빼고 나이대 풀이로 대신
    if (identical(m, ilgan) && teenOrSenior && detail.length > 1) detail = [detail[0], ...detail.skip(2)];
    final ex = exampleOverride ?? (m['example_$band'] ?? m['example']) as String?;
    // ageTip: 나이대 문장을 첫 해설 대신 쓰지 않고, 조언 앞의 나이대 한마디로 쓴다 (재물·인연·이름 보강 문구)
    final byAge = ageTip ? const <Block>[] : _byAge(m);
    final String? tip = ageTip ? ((m['by_age'] as Map?)?[band] as String?) : null;
    return [
      if (heading != null) Block(BlockKind.heading, f(heading), scene: scene),
      if (m['summary'] != null) Block(BlockKind.dialogue, f(m['summary']), expression: m['expression'] ?? 'calm'),
      ..._empathy(m, check: choiceKey == 'ilgan' || choiceKey == 'yearly' ? choiceKey : null),
      if (flowKey != null) ..._pair(flowKey),
      // 나이대 풀이가 있으면 그게 무료 첫 해설, 없으면 detail 첫 문단
      if (byAge.isNotEmpty) ...byAge else if (detail.isNotEmpty) Block(BlockKind.paragraph, f(detail.first)),
      if (choiceKey != null) ..._chapterChoice(choiceKey),
      if (flowKey != null) ..._cliff(flowKey),
      ..._deepHead(deep),
      // 깊은 해설이 있으면 예전 잠긴 해설은 한 문단만 (길지 않게)
      for (final p in detail.skip(byAge.isNotEmpty ? 0 : 1).take(deep != null ? 1 : 99)) Block(BlockKind.paragraph, f(p), locked: true),
      ...extraLocked,
      if (ex != null) Block(BlockKind.example, f(ex), locked: true),
      ..._tales(m, topic: taleTopic),
      if (tip != null) Block(BlockKind.paragraph, f(tip), locked: true),
      if (_deepRx(deep) case final rx?) rx else if (m['advice'] != null) Block(BlockKind.advice, f(m['advice']), locked: true),
      if (m['comfort'] != null) Block(BlockKind.comfort, f(m['comfort']), expression: 'smile'),
      if (flowKey != null) ..._conclude(flowKey),
    ];
  }

  /// '이런 적 있지요?' 공감 대사 (무료). 줄마다 말풍선 하나.
  /// 예전 손님 사연 (유료). v0.4의 tales가 있으면 주제가 다른 두 편, 없으면 tale 한 편.
  List<Block> _tales(Map<String, dynamic> m, {String? topic}) {
    final all = (m['tales'] as List?)?.cast<Map<String, dynamic>>();
    final fit = all?.where((t) => t['ages'] is! List || (t['ages'] as List).contains(band)).toList();
    var ts = fit != null && fit.isNotEmpty ? fit : all;
    // 손님이 고른 주제(방문 이유, 1년 운세는 올해 바람)의 사연을 먼저
    final want = topic ?? focus;
    final same = want == null ? null : ts?.where((t) => t['topic'] == want).toList();
    if (same != null && same.isNotEmpty) ts = same;
    if (ts != null && ts.isNotEmpty) {
      final first = (variant + _slot++) % ts.length;
      final chosen = [ts[first]]; // 지루하지 않게 한 편만
      return [
        for (final t in chosen)
          Block(BlockKind.tale, (t['lines'] as List).map((l) => f(l as String)).join('\n'), locked: true),
      ];
    }
    if (m['tale'] is List) {
      return [Block(BlockKind.tale, (m['tale'] as List).map((t) => f(t as String)).join('\n'), locked: true)];
    }
    return const [];
  }

  /// 공감 대사. check가 있으면 바로 뒤에 [맞아요/반은 맞아요/좀 달라요] 확인 버튼을 붙이고,
  /// '좀 달라요'를 고르면 같은 항목의 다른 공감 묶음을 하나 더 보여 준다.
  List<Block> _empathy(Map<String, dynamic> m, {String? check}) {
    final sets = (m['empathy_sets'] as List?)?.map((s) => (s as List).cast<String>()).toList();
    final idx = sets != null && sets.isNotEmpty ? (variant + _slot++) % sets.length : 0;
    final e = sets != null && sets.isNotEmpty ? sets[idx] : (m['empathy'] as List?)?.cast<String>();
    if (e == null || e.isEmpty) return const [];
    final spec = choices['empathy_check'] as Map<String, dynamic>?;
    if (check == null || spec == null) return [Block(BlockKind.empathy, e.take(3).map(f).join('\n'), expression: 'wink')];
    final key = 'empathy_$check';
    final out = [
      Block(BlockKind.empathy, e.take(3).map(f).join('\n'), expression: 'wink', quiet: true),
      _choice(key, spec),
    ];
    if (picks[key] == 'no' && sets != null && sets.length > 1) {
      out.add(Block(BlockKind.empathy, sets[(idx + 1) % sets.length].take(3).map(f).join('\n'), expression: 'wink'));
    }
    return out;
  }

  // ─── v0.6: 손님이 버튼으로 답하는 선택지 ─────────────────────

  Map<String, dynamic> get choices => (b['choices'] as Map<String, dynamic>?) ?? const {};
  bool get hasChoices => b['choices'] is Map;

  /// 같은 손님에겐 늘 같은 문장 (고른 뒤 다른 대사가 바뀌지 않게 _slot을 쓰지 않는다)
  String _pickStable(dynamic v, String key) {
    if (v is String) return v;
    if (v is Map) return (v[a.strength.name] ?? v.values.first) as String;
    final l = (v as List).cast<String>();
    return l[(variant + key.hashCode.abs()) % l.length];
  }

  /// 나이대에 맞는 버튼만, 최대 4개
  List<Map<String, dynamic>> _opts(Map<String, dynamic> spec, {Set<String> drop = const {}}) => [
        for (final o in (spec['options'] as List).cast<Map<String, dynamic>>())
          if ((o['ages'] is! List || (o['ages'] as List).contains(band)) && !drop.contains(o['id'])) o,
      ].let((l) => l.length <= 4 ? l : [...l.take(3), l.last]); // 넘치면 앞 셋 + 마지막('그냥 나를 알고 싶어요' 같은 열린 답)

  Block _choice(String key, Map<String, dynamic> spec, {Set<String> drop = const {}}) {
    final ask = spec['ask'] == null ? '' : f(_pickStable(spec['ask'], key));
    return Block(BlockKind.choice, ask,
        expression: 'smile',
        choiceKey: key,
        picked: picks[key],
        options: [
          for (final o in _opts(spec, drop: drop))
            ChoiceOpt(o['id'] as String, o['label'] as String, f(_pickStable(o['reply'], '$key.${o['id']}'))),
        ]);
  }

  Map<String, dynamic>? _effect(String specKey, String key, {Map<String, dynamic>? spec}) {
    final sp = spec ?? choices[specKey] as Map<String, dynamic>?;
    final id = picks[key];
    if (sp == null || id == null) return null;
    return (sp['options'] as List).cast<Map<String, dynamic>>().where((o) => o['id'] == id).firstOrNull?['effect'] as Map<String, dynamic>?;
  }

  /// 프롤로그 끝: 오늘 찾아온 이유
  Block? visitChoice() {
    final spec = choices['visit_reason'] as Map<String, dynamic>?;
    return spec == null ? null : _choice('visit_reason', spec);
  }

  /// 방문 이유로 고른 주제 (일/관계/연애/돈/나돌보기)
  String? get focus => _effect('visit_reason', 'visit_reason')?['focus'] as String?;

  List<Block> _chapterChoice(String k) {
    final spec = choices['chapter_choices']?[k] as Map<String, dynamic>?;
    return spec == null ? const [] : [_choice('chapter_$k', spec)];
  }

  String? get yearlyFocus => _effect('', 'chapter_yearly', spec: choices['chapter_choices']?['yearly'])?['yearly_focus'] as String?;

  /// 에필로그: 가장 마음에 남은 것 (손님 사연이 없는 손님에게도 4개까지)
  Block? epilogueChoice() {
    final spec = choices['epilogue_choice'] as Map<String, dynamic>?;
    if (spec == null) return null;
    return _choice('epilogue', spec, drop: {if (picks['chapter_ohaeng'] == null) 'ohaeng'});
  }

  /// 에필로그 작별 앞 한 줄: 처음에 말한 방문 이유로 돌아가기
  String? focusClose() {
    final fc = focus;
    final m = choices['focus_close'] as Map<String, dynamic>?;
    return fc == null || m?[fc] == null ? null : f(m![fc] as String);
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
    _leadDone = false;
    final ordered = elements.toList()..sort((p, q) => saju.weighted[q]!.compareTo(saju.weighted[p]!));
    final blocks = <Block>[
      ..._opening('ilgan'),
      ..._intro(c.chapterIntro('ilgan')),
      ..._story(ilgan, heading: ilgan['label'], scene: 'ep_p1', flowKey: 'ilgan', choiceKey: 'ilgan', deep: _deepAll['ilgan']?[stemHanja[saju.dayStem]] as Map?),
      ..._opening('ohaeng'),
      ..._intro(c.chapterIntro('ohaeng')),
      // 다섯 기운은 한 소제목으로: 기운마다 한 줄, 가장 센 기운과 가장 약한 기운만 자세히
      Block(BlockKind.heading, '다섯 기운 · 손님 찌개의 맛', scene: 'ep_p2'),
      if (_combo('strongest', ordered.first) case final t?) Block(BlockKind.dialogue, t, expression: 'surprise'),
      for (final e in ordered) Block(BlockKind.paragraph, f(ohaengCopy(e)['summary'])),
      ..._pair('ohaeng'),
      ..._cliff('ohaeng'),
      for (final e in [ordered.first, ordered.last]) ...[
        Block(BlockKind.heading, '${e == ordered.first ? '가장 진한 맛' : '가장 싱거운 맛'} · ${b['ohaeng'][e.name]['label']}'),
        ..._empathy(ohaengCopy(e)),
        if (e == ordered.last) ..._chapterChoice('ohaeng'),
        if (_deepAll['ohaeng']?[e.name]?[a.states[e]!.name] case final Map d) ...[
          ..._deepHead(d),
          for (final p in (ohaengCopy(e)['detail'] as List).cast<String>().take(1)) Block(BlockKind.paragraph, f(p), locked: true),
          if (e == ordered.first) Block(BlockKind.example, f(ohaengCopy(e)['example']), locked: true),
          if (_deepRx(d) case final rx?) rx,
        ] else ...[
          for (final p in (ohaengCopy(e)['detail'] as List).cast<String>()) Block(BlockKind.paragraph, f(p), locked: true),
          if (e == ordered.first) Block(BlockKind.example, f(ohaengCopy(e)['example']), locked: true),
          Block(BlockKind.advice, f(ohaengCopy(e)['advice']), locked: true),
        ],
        if (e == ordered.last) ..._conclude('ohaeng'),
      ],
      ..._opening('strength'),
      ..._intro(c.chapterIntro('strength')),
      // 신강·신약: summary → 공감 → 주고받기 → (봉인) example → detail[1] → advice → 결론
      Block(BlockKind.heading, f(strengthCopy['label']), scene: 'ep_p3'),
      Block(BlockKind.dialogue, f(strengthCopy['summary']), expression: strengthCopy['expression'] ?? 'calm'),
      ..._empathy(strengthCopy),
      ..._pair('strength'),
      ..._chapterChoice('strength'),
      ..._cliff('strength'),
      ..._deepHead(_deepAll['strength']?[a.strength.name] as Map?),
      if (strengthCopy['example'] != null) Block(BlockKind.example, f(strengthCopy['example']), locked: true),
      for (final d in ((strengthCopy['detail'] as List?)?.cast<String>() ?? const <String>[]).skip(1).take(_deepAll['strength'] != null ? 1 : 99))
        Block(BlockKind.paragraph, f(d), locked: true),
      if (_deepRx(_deepAll['strength']?[a.strength.name] as Map?) case final rx?)
        rx
      else if (strengthCopy['advice'] != null)
        Block(BlockKind.advice, f(strengthCopy['advice']), locked: true),
      ..._conclude('strength'),
      ..._opening('yongsin'),
      ..._intro(c.chapterIntro('yongsin')),
      Block(BlockKind.heading, '손님의 보약, ${elementPlain[a.yongsin]} 기운', scene: 'ep_p4'),
      // 보약: 비유(example)를 말풍선으로, 색·방향·숫자는 카드로
      Block(BlockKind.dialogue, f(yongCopy['example']), expression: yongCopy['expression'] ?? 'smile'),
      Block(BlockKind.facts, '', facts: [
        ('색', yongCopy['color']),
        ('방향', yongCopy['direction']),
        ('숫자', (yongCopy['numbers'] as List).join(', ')),
        ('계절', yongCopy['season']),
      ]),
      ..._deepHead(_deepAll['yongsin']?[a.yongsin.name] as Map?),
      if (_deepRx(_deepAll['yongsin']?[a.yongsin.name] as Map?) case final rx?) rx,
      ..._pair('yongsin'),
      Block(BlockKind.note, '신강·신약과 용신은 억부법으로 본 간이 판단이에요. 학파에 따라 다르게 볼 수 있어요.'),
      ..._conclude('yongsin'),
      ..._rxPersonality(),
    ];
    return _chapter(ChapterKey.personality, blocks, '손님은 ${ilgan['recap']}이에요.', _firstSentence(f(ilgan['example'])));
  }

  String _periods(bool Function(DaeunPeriod) hit) {
    final now = DateTime.now();
    final list = saju.daeun.where((p) => hit(p) && p.startsAt.add(const Duration(days: 3653)).isAfter(now)).take(3);
    return list.map((p) => '${p.age}~${p.age + 9}세 (${p.pillar.ko} 대운)').join(', ');
  }

  Chapter wealth() {
    _leadDone = false;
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
      return Block(BlockKind.paragraph, '${s['label']}: ${f(_sipCount(god, n))}', locked: true);
    }

    final blocks = <Block>[
      ..._intro(c.lines(w['intro'] as List)),
      ..._story(t, heading: t['label'], scene: 'ep_w1', ageTip: true, deep: _deepAll['wealth']?[type] as Map?),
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
      if (_vars['money_path']!.isNotEmpty)
        Block(BlockKind.conclusion, f(band == 'teen'
            ? '정리할게요. {name}님은 {money_path} 쪽으로 힘이 모이는 분이에요. 지금은 용돈 기록부터 시작해 보면 충분해요.'
            : '정리할게요. {name}님의 돈길은 \'{money_path}\' 길이에요. 그 길에 맞게 벌고 지키시면 돼요.'), expression: 'smile'),
      ..._rxWealth(),
    ];
    return _chapter(ChapterKey.wealth, blocks, '재물은 ${t['recap']}이에요.', _firstSentence(f(t['example'])));
  }

  /// 개수 0=none, 1~2=some, 3+=many 문장
  String? _countLine(dynamic m, int n) => m is Map ? m[n == 0 ? 'none' : (n >= 3 ? 'many' : 'some')] as String? : null;

  Chapter relations() {
    _leadDone = false;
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
      return Block(BlockKind.paragraph, f(_sipCount(a1, count)), locked: true);
    }

    // v0.5: 배우자 별(20세 이상), 성별 연애 풀이(20~59세). 10대에겐 배우자 이야기를 하지 않는다.
    final spouseV5 = b['spouse_star']?[male ? 'male' : 'female'] as Map?;
    final spouseKey = n == 0 ? 'absent' : (n >= 3 ? 'many' : 'present');
    final love = ilgan['love']?[male ? 'male' : 'female'] as String?;
    final teen = band == 'teen';
    final blocks = <Block>[
      ..._opening('sipsin'),
      ..._intro(c.lines(r['intro'] as List)),
      if (!teen) ...[
        Block(BlockKind.heading, '배우자 자리 (일지 ${branchHanja[saju.day.branch]})', scene: 'ep_r2'),
        Block(BlockKind.dialogue, f(palace), expression: 'smile'),
        if (r['palace_example']?[a.spousePalaceTenGod] case final String ex) Block(BlockKind.example, f(ex)),
        ..._chapterChoice('sipsin'),
        ..._story(s, heading: '짝의 별, $star', scene: 'ep_r1', ageTip: true, deep: _deepAll['spouse_star']?[state] as Map?, extraLocked: [
          if (spouseV5?[spouseKey] is String) Block(BlockKind.paragraph, f(spouseV5![spouseKey]), locked: true),
          if (love != null && age < 60) Block(BlockKind.paragraph, f(love), locked: true),
        ]),
      ],
      // 10대: 배우자 이야기 대신 '친구와 마음'
      if (teen && r['teen'] is Map) ...[
        Block(BlockKind.heading, '친구와 마음', scene: 'ep_r2'),
        Block(BlockKind.dialogue, f(r['teen']['friends_intro']), expression: 'smile'),
        if (r['teen']['palace_teen']?[a.spousePalaceTenGod] case final String t) Block(BlockKind.dialogue, f(t), expression: 'calm'),
        if (r['teen']['empathy'] is List) Block(BlockKind.empathy, (r['teen']['empathy'] as List).cast<String>().map(f).join('\n'), expression: 'wink'),
        ..._chapterChoice('sipsin'),
        if (r['teen']['advice'] is String) Block(BlockKind.advice, f(r['teen']['advice']), locked: true),
      ],
      Block(BlockKind.heading, r['friends_title'], scene: 'ep_g1'),
      Block(BlockKind.dialogue, f(_sip('비견', 'basic')), expression: 'calm'),
      if (teen && r['teen'] is! Map) ..._chapterChoice('sipsin'),
      if (_countLine(r['friends_lines'], a.groupCount(0)) case final t?) Block(BlockKind.dialogue, f(t), expression: 'smile'),
      group('비견', '겁재', a.groupCount(0)),
      Block(BlockKind.example, f(_sip('비견', 'example')), locked: true),
      Block(BlockKind.heading, r['mentors_title']),
      Block(BlockKind.dialogue, f(_sip('정인', 'basic')), expression: 'calm'),
      if (_countLine(r['mentors_lines'], a.groupCount(4)) case final t?) Block(BlockKind.dialogue, f(t), expression: 'smile'),
      group(saju.tenGodCount['정인']! >= saju.tenGodCount['편인']! ? '정인' : '편인', '', a.groupCount(4)),
      Block(BlockKind.example, f(_sip('정인', 'example')), locked: true),
      if (!teen) ...[
        Block(BlockKind.heading, '인연이 다가오는 때', scene: 'ep_r3'),
        Block(
          BlockKind.dialogue,
          periods.isEmpty ? f(r['flow_none']) : '앞으로의 대운 가운데 짝의 별이 들어오는 때가 ${periods.split(', ').length}번 보여요.',
        ),
        if (periods.isNotEmpty) Block(BlockKind.paragraph, fill(r['flow_good'], {'periods': periods}), locked: true),
      ],
      ..._conclude('sipsin'),
      // 가장 많은 십신(드라마의 주연) 깊은 해설: 잠긴 소제목 하나
      if (_deepAll['sipsin_many']?[a.topTenGod] case final Map d) ...[
        Block(BlockKind.heading, '드라마의 주연, ${a.topTenGod}', scene: 'ep_g2', locked: true),
        ..._deepHead(d),
        if (_deepRx(d) case final rx?) rx,
      ],
      ..._rxRelations(),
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
    _leadDone = false;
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
      // 보강 문구: 예시를 번갈아, 이름 사연은 판정에 맞는 것만
      final exs = [if (v['example'] is String) v['example'] as String, ...((v['examples'] as List?)?.cast<String>() ?? const [])];
      final ex = exs.isEmpty ? null : fill(exs[variant % exs.length], {'yong': elementPlain[a.yongsin]!});
      final tales = (n['tales'] as List?)?.cast<Map<String, dynamic>>().where((t) => (t['verdict'] as List).contains(verdict)).toList();
      if (tales != null && tales.isNotEmpty) v['tales'] = tales;
      blocks.addAll(_story(v, heading: '사주와의 어울림', scene: 'ep_n2', exampleOverride: ex, ageTip: true, deep: _deepAll['name']?[verdict] as Map?));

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
      final nickEx = n['nickname_examples']?[a.yongsin.name] as String?;
      blocks.add(Block(BlockKind.advice, '${fill(n['nickname'], {'sounds': soundsOf[a.yongsin]!})}${nickEx == null ? '' : ' ${f(nickEx)}'}', locked: true));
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
    final seenGod = <String, int>{};
    final seenMark = <String, int>{};
    String? rot(dynamic l, int k) => l is List && l.isNotEmpty ? l[k % l.length] as String : null;
    for (var i = 0; i < list.length; i++) {
      final p = list[i].pillar;
      final tg = tenGodOf(saju.dayStem, p.stem);
      final m = x['monthly'][tg];
      final marks = x['month_marks'];
      final good = p.stemElement == a.yongsin || p.branchElement == a.yongsin;
      final rest = !good && (p.stemElement == a.gisin && p.branchElement == a.gisin);
      final start = list[i].startsAt.toUtc().add(const Duration(hours: 9));
      final solarMonth = start.month;
      // 같은 십신이 두 번째 나오면 alt 문장, 같은 표시가 되풀이되면 alt 메모로 돌려 쓴다
      final godSeen = seenGod[tg] ?? 0;
      seenGod[tg] = godSeen + 1;
      final text = godSeen > 0 ? (rot(m['alt'], godSeen - 1) ?? m['text']) : m['text'];
      final mk = good ? 'good' : (rest ? 'rest' : 'plain');
      final markSeen = seenMark[mk] ?? 0;
      seenMark[mk] = markSeen + 1;
      final String? note = switch (mk) {
        'good' => fill((markSeen > 0 ? rot(marks['good_note_alt'], markSeen - 1) : null) ?? marks['good_note'], {'yong': elementPlain[a.yongsin]!}),
        'rest' => fill((markSeen > 0 ? rot(marks['rest_note_alt'], markSeen - 1) : null) ?? marks['rest_note'], {'gi': elementPlain[a.gisin]!}),
        _ => rot(marks['plain_note'], markSeen),
      };
      out.add(MonthInfo(
        i, start.year, solarMonth, '${p.ko}월', tg, m['keyword'], f(text),
        good ? 'good' : (rest ? 'rest' : null),
        note == null ? null : f(note),
        detail: m['detail'] is String ? f(m['detail']) : null,
        doList: [for (final d in (m['do'] as List?) ?? const []) f(d as String)],
        dont: m['dont'] is String ? f(m['dont']) : null,
        ageTip: (m['by_age'] as Map?)?[band] is String ? f(m['by_age'][band]) : null,
      ));
    }
    return out;
  }

  Chapter yearly() {
    _leadDone = false;
    final y = yearlyCopy;
    final combo = _combo('yearly', yearPillarOf(year).stemElement);
    final blocks = <Block>[
      ..._opening('yearly'),
      ..._intro(c.chapterIntro('yearly')),
      ..._story(y,
          heading: '${yearGanjiKo(year)} (${yearPillarOf(year).hanja}) · ${a.yearTenGod(year)}의 해',
          scene: 'ep_y3',
          flowKey: 'yearly',
          choiceKey: 'yearly',
          taleTopic: yearlyFocus,
          deep: _deepAll['yearly']?[a.yearTenGod(year)] as Map?,
          extraLocked: [if (combo != null) Block(BlockKind.paragraph, combo, locked: true)]),
      ..._clashCombine(),
      Block(BlockKind.heading, '열두 달의 바람', scene: 'ep_y1'),
      Block(BlockKind.dialogue, '달을 누르면 그달의 풀이가 펼쳐져요. 한 단어는 누구나 볼 수 있고, 달마다 풀이는 봉인을 풀면 보여요.'),
      Block(BlockKind.months, '', months: months()),
      ..._rxYearly(),
    ];
    return _chapter(ChapterKey.yearly, blocks, '$year년은 ${y['recap']}예요.', _firstSentence(f(y['example'])));
  }

  // ─── v0.8 유료 깊은 해설 (deep): 속마음 → 되풀이되는 일 → 처방 ─────────
  Map<String, dynamic> get _deepAll => (x['deep'] as Map<String, dynamic>?) ?? const {};
  bool _leadDone = false;

  Block _deepBlock(String labelKey, String text) =>
      Block(BlockKind.deep, f(text), title: (_deepAll['labels']?[labelKey] as String?) ?? labelKey, expression: labelKey == 'heart' ? 'calm' : 'wink', locked: true);

  /// 잠긴 부분 맨 앞: (장마다 한 번) 여는 말 → heart → pattern / why
  List<Block> _deepHead(Map? d) {
    if (d == null) return const [];
    final out = <Block>[];
    if (!_leadDone && _deepAll['lead_in'] is List) {
      _leadDone = true;
      out.add(Block(BlockKind.dialogue, f(_pickStable(_deepAll['lead_in'], 'lead_$_slot')), expression: 'wink', locked: true));
    }
    for (final k in ['heart', 'pattern', 'why']) {
      if (d[k] is String) out.add(_deepBlock(k, d[k] as String));
    }
    return out;
  }

  /// 처방: 번호 목록 (예전 advice 자리)
  Block? _deepRx(Map? d) {
    final l = (d?['prescription'] as List?)?.cast<String>();
    if (l == null || l.isEmpty) return null;
    return _deepBlock('prescription', [for (var i = 0; i < l.length; i++) '${i + 1}. ${l[i]}'].join('\n'));
  }

  // ─── 유료: 손님 사주에만 맞춘 '무이의 맞춤 처방' ─────────────────
  // 무료는 '어떤 사람인지'까지, 유료 처방은 '언제·무엇을·조심할 것'을 그 사람의 해와 달로 짚는다.

  static const _jae = {'편재', '정재'};
  static const _sik = {'식신', '상관'};
  static const _bi = {'비견', '겁재'};

  /// 앞으로 10년 가운데 세운 십신이 맞는 해
  List<int> _yearsWhere(bool Function(String god) hit, {int span = 10}) =>
      [for (var y = year; y < year + span; y++) if (hit(a.yearTenGod(y))) y];

  String _years(List<int> ys, {int max = 3}) => ys.isEmpty ? '' : ys.take(max).map((y) => '$y년').join(', ');

  List<MonthInfo>? _monthsCache;
  List<MonthInfo> get _ms => _monthsCache ??= months();
  String _monthNames(Iterable<MonthInfo> ms, {int max = 3}) => ms.take(max).map((m) => '${m.solarYear}년 ${m.solarMonth}월').join(', ');

  List<Block> _prescription(String lead, List<(String, String)> items) {
    final rows = [for (final it in items) if (it.$2.trim().isNotEmpty) (f(it.$1), it.$2)];
    if (rows.isEmpty) return const [];
    return [
      Block(BlockKind.heading, '무이의 맞춤 처방', scene: 'adv_1', locked: true),
      Block(BlockKind.dialogue, f(lead), expression: 'wink', locked: true),
      Block(BlockKind.prescription, '', facts: rows, locked: true),
    ];
  }

  List<Block> _rxPersonality() {
    final weak = _ordered.last;
    final habit = choices['ohaeng_habits']?[a.yongsin.name] as String?;
    final good = _ms.where((m) => m.mark == 'good');
    final rest = _ms.where((m) => m.mark == 'rest');
    final top = b['sipsin'][a.topTenGod];
    return _prescription('{name}님 여덟 글자에만 맞춘 처방이에요. 성격 이야기에서 끝내지 않고, 언제 무엇을 하면 좋은지까지 적어 드릴게요.', [
      ('타고난 무기', '${a.topTenGod} · ${_firstSentence(f(top['many']['text'] as String))}'),
      ('채울 기운', '${_elName(a.yongsin)} (${elementPlain[weak]} 기운이 가장 옅어요)'),
      ('매일 할 일', habit ?? ''),
      ('곁에 둘 색·방향', '${yongCopy['color']} · ${yongCopy['direction']}'),
      ('행운의 숫자', (yongCopy['numbers'] as List).join(', ')),
      ('힘이 실리는 달', _monthNames(good)),
      ('쉬어 갈 달', _monthNames(rest)),
    ]);
  }

  List<Block> _rxWealth() {
    final inYears = _yearsWhere(_jae.contains);
    final skillYears = _yearsWhere(_sik.contains);
    final guardYears = _yearsWhere((g) => g == '겁재');
    final goodMonths = _ms.where((m) => _jae.contains(m.tenGod) || m.tenGod == '식신');
    final guardMonths = _ms.where((m) => m.tenGod == '겁재');
    final teen = band == 'teen';
    return _prescription(
        teen ? '{name}님 사주로 본 용돈과 꿈의 달력이에요. 언제 모으고 언제 아끼면 좋은지 짚어 드릴게요.' : '{name}님 사주로 본 돈의 달력이에요. 어느 해에 들어오고, 어느 해에 지켜야 하는지 짚어 드릴게요.', [
      ('돈이 들어오는 해', _years(inYears)),
      ('재주가 돈이 되는 해', _years(skillYears)),
      ('지갑을 단속할 해', _years(guardYears)),
      ('돈이 잘 도는 달', _monthNames(goodMonths)),
      ('큰 지출을 피할 달', _monthNames(guardMonths)),
      ('{name}님 돈길', f('{money_path}')),
      ('지금 할 일', teen ? '용돈 기록장 만들기' : f(_vars['money_path']!.isEmpty ? '자동이체 저축 하나 만들기' : '이 길에 맞는 일에 한 시간 더 쓰기')),
    ]);
  }

  List<Block> _rxRelations() {
    final teen = band == 'teen';
    final starGods = isMale ? _jae : const {'편관', '정관'};
    final loveYears = _yearsWhere(starGods.contains);
    final friendYears = _yearsWhere(_bi.contains);
    final warmMonths = _ms.where((m) => (teen ? _bi : starGods).contains(m.tenGod) || m.tenGod == '정인');
    final careMonths = _ms.where((m) => m.tenGod == '상관' || m.tenGod == '겁재');
    return _prescription('{name}님 곁의 사람들을 달력에 옮겨 봤어요. 인연이 가까워지는 때와 말을 아낄 때를 짚어 드릴게요.', [
      if (!teen && age < 60) ('인연이 다가오는 해', _years(loveYears)),
      ('벗이 힘이 되는 해', _years(friendYears)),
      ('마음이 잘 통하는 달', _monthNames(warmMonths)),
      ('말을 아낄 달', _monthNames(careMonths)),
      ('{name}님께 맞는 사람', '${a.spousePalaceTenGod}의 결을 가진 사람 (배우자 자리)'),
    ]);
  }

  List<Block> _rxYearly() {
    final good = _ms.where((m) => m.mark == 'good').toList();
    final rest = _ms.where((m) => m.mark == 'rest').toList();
    final dos = <String>[for (final m in good) ...m.doList];
    final donts = <String>[for (final m in rest) if (m.dont != null) m.dont!];
    final next = year + 1;
    return _prescription('$year년을 {name}님 사주에 맞춰 달별로 쪼갰어요. 언제 밀고 언제 쉬면 되는지 한눈에 보세요.', [
      ('힘을 쏟을 달', _monthNames(good, max: 4)),
      ('쉬어 갈 달', _monthNames(rest, max: 4)),
      ('올해 꼭 해 볼 일', dos.toSet().take(3).join(' / ')),
      ('올해 피할 일', donts.toSet().take(2).join(' / ')),
      ('$next년 미리 보기', '${a.yearTenGod(next)}의 해 · ${b['yearly_by_sipsin'][a.yearTenGod(next)]?['keyword'] ?? ''}'),
    ]);
  }

  /// 올해 지지와 손님 사주 네 기둥 지지의 충·육합·삼합 (보강 문구 clash_combine).
  /// 여러 개면 일지>월지>년지>시지 순으로 하나만 자세히, 나머지는 여는 말만.
  List<Block> _clashCombine() {
    final cc = x['clash_combine'] as Map<String, dynamic>?;
    if (cc == null) return const [];
    final yb = yearPillarOf(year).branch;
    String? relOf(int b) {
      if ((b + 6) % 12 == yb) return 'clash';
      if ((b + yb) % 12 == 1) return 'six';
      if (b != yb && b % 4 == yb % 4) return 'three';
      return null;
    }

    final spots = <(String, int)>[
      ('day', saju.day.branch),
      ('month', saju.month.branch),
      ('year', saju.year.branch),
      if (saju.hour != null) ('hour', saju.hour!.branch),
    ];
    final hits = [for (final (pos, b) in spots) if (relOf(b) case final r?) (pos, r)];
    final animal = branchAnimalKo[saju.year.branch];
    final v = {'birth_animal': animal};
    final out = <Block>[Block(BlockKind.heading, '올해 바람과 손님 사주', scene: 'ep_y2')];
    if (hits.isEmpty) {
      out.add(Block(BlockKind.dialogue, f(cc['none'] as String), expression: 'calm'));
    } else {
      final (pos, rel) = hits.first;
      final m = cc[rel] as Map<String, dynamic>;
      final pw = {'pos_word': cc['position_word'][pos] as String};
      out.add(Block(BlockKind.dialogue, f(fill(m['intro'] as String, pw)), expression: rel == 'clash' ? 'calm' : 'smile'));
      // 10대·60세 이상은 나이에 맞는 문장으로
      final spec = (band == 'teen' || band == 'senior') && m[band] is Map
          ? m[band] as Map
          : (m[pos] is Map ? m[pos] as Map : m);
      if (spec['text'] is String) out.add(Block(BlockKind.paragraph, f(fill(spec['text'], pw))));
      for (final (p2, r2) in hits.skip(1)) {
        final w2 = {'pos_word': cc['position_word'][p2] as String};
        out.add(Block(BlockKind.paragraph, f(fill(cc[r2]['intro'] as String, w2)), locked: true));
      }
      if (m['example'] is String) out.add(Block(BlockKind.example, f(m['example']), locked: true));
      if (spec['advice'] is String) out.add(Block(BlockKind.advice, f(fill(spec['advice'], pw)), locked: true));
    }
    final ddi = cc['ddi'] as Map?;
    if (ddi != null) {
      final b = saju.year.branch;
      final t = (b + 6) % 12 == yb ? ddi['clash'] : (b == yb ? ddi['same'] : null);
      if (t is String) out.add(Block(BlockKind.dialogue, f(fill(t, v)), expression: 'wink'));
    }
    return out;
  }

  /// 지금 대운 이야기 (보강 문구 daeun_detail·daeun_phase·daeun_transition). 무료.
  ({List<String> lines, String? example, List<String> transition})? daeunStory(DateTime now) {
    final cur = a.currentDaeun(now);
    final dd = x['daeun_detail'] as Map?;
    if (cur == null || dd == null || dd[cur.stemTenGod] == null) return null;
    final d = dd[cur.stemTenGod] as Map;
    final labels = x['daeun'] as Map;
    final tr = x['daeun_transition'] as Map?;
    final phaseKey = cur.age < 20 ? 'early' : (cur.age < 40 ? 'young' : (cur.age < 60 ? 'mid' : 'late'));
    final phase = x['daeun_phase']?[phaseKey]?[cur.stemTenGod] as String?;
    final i = saju.daeun.indexOf(cur);
    final next = i >= 0 && i + 1 < saju.daeun.length ? saju.daeun[i + 1] : null;
    final near = next != null && next.startsAt.difference(now).inDays <= 730;
    final vars = {
      'cur_label': '${labels[cur.stemTenGod]}',
      if (next != null) 'next_label': '${labels[next.stemTenGod]}',
      if (next != null) 'next_years': '${next.startsAt.toUtc().add(const Duration(hours: 9)).year}',
    };
    return (
      lines: [
        if (tr?['current_open'] is List) f(fill(_pickStable(tr!['current_open'], 'daeun_open'), vars)),
        f(d['summary'] as String),
        if ((d['detail'] as List?)?.isNotEmpty ?? false) f((d['detail'] as List).first as String),
        if (phase != null) f(phase),
      ],
      example: d['example'] is String ? f(d['example']) : null,
      transition: [
        if (near && tr?['near'] is List) ...[for (final l in tr!['near'] as List) f(fill(l as String, vars))],
        if (near && tr?['advice'] is String) f(tr!['advice']),
        if (!near && d['advice'] is String) f(d['advice']),
      ],
    );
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

  /// v0.5 에필로그: 여는 말 → 장별 되짚기(요약 2~7컷) → 나이대 총평 → 올해 딱 하나 → 작별 인사(마지막)
  /// v0.5 문구가 없으면 null.
  ({Line open, List<Line> recaps, Line verdict, String? oneThing, Line farewell})? epilogue() {
    final e = b['epilogue'] as Map<String, dynamic>?;
    if (e == null) return null;
    Line line(dynamic m) => m is Map ? Line(m['expression'] ?? 'calm', f(m['text'])) : Line('calm', f(m as String));
    final all = summaryPanels(allPaid: true, raw: true);
    final recaps = all.length > 6 ? all.sublist(1, 7) : all;
    final verdicts = (e['verdict'][band] as List).cast<String>();
    final fare = (band == 'senior' && e['senior_farewell'] != null ? e['senior_farewell'] : e['farewell']) as List;
    final one = yearlyCopy['one_thing'] as String?;
    return (
      open: line(_vary(e['open'] as List)),
      recaps: recaps,
      verdict: Line('smile', f(_vary(verdicts))),
      oneThing: one == null ? null : f(one),
      farewell: line(_vary(fare)),
    );
  }

  List<Line> summaryPanels({required bool allPaid, bool raw = false}) {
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
      if (!raw && p['when'] == 'paid==false' && allPaid) continue;
      var text = p['text'] as String;
      if (p.containsKey('when_no_weak') && !hasWeak) text = p['when_no_weak'];
      out.add(Line(p['expression'], f(fill(text, v))));
    }
    return out;
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

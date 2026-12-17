import 'package:material_ui/material_ui.dart' hide Element;

import '../../billing/billing.dart';
import '../../content/episode.dart';
import '../../content/reading.dart';
import '../../engine/constants.dart';
import '../theme.dart';
import '../webtoon.dart';
import '../widgets.dart';
import 'farewell.dart';
import 'gate_input.dart';
import 'reading.dart';
import 'storybook.dart';

/// 풀이 탭: 대제목 목록. 눌러서 상세(소제목 탭)로 들어간다.
class WebtoonView extends StatefulWidget {
  final String profileId;
  final ChapterKey? jumpTo;
  const WebtoonView({super.key, required this.profileId, this.jumpTo});
  @override
  State<WebtoonView> createState() => WebtoonViewState();
}

class WebtoonViewState extends State<WebtoonView> {
  @override
  void initState() {
    super.initState();
    if (widget.jumpTo != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => jump(widget.jumpTo!));
    }
  }

  void open(int part, {int section = 0}) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PartScreen(profileId: widget.profileId, part: part, initialSection: section)),
      );

  void jump(ChapterKey k) => open(k.index);

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, widget.profileId);
    final chapters = rb.chapters();
    final store = s.store;
    final year = rb.year;
    final fr = rb.free();
    return Scaffold(
      appBar: AppBar(
        title: Text('${rb.displayName}님의 사주 풀이'),
        actions: [
          IconButton(
            tooltip: '다른 이야기 듣기',
            icon: const Icon(Icons.autorenew),
            onPressed: () async {
              await store.nextVariant(widget.profileId);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('무이가 다른 공감 이야기와 예전 손님 사연을 꺼내 왔어요. 풀이 자체는 그대로예요.'),
              ));
            },
          ),
        ],
      ),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            paperPanel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PillarTable(rb.saju),
              const SizedBox(height: 8),
              for (final l in fr.shortVersion) Text(l, style: const TextStyle(height: 1.65)),
            ]), title: '${rb.displayName}님 한눈에'),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
              child: Text('궁금한 이야기를 골라 보세요', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
            PartCard(
              scene: 'cut05',
              lead: '기본 풀이',
              title: '여덟 글자 펼쳐 보기',
              line: '내 사주의 생김새, 다섯 기운, 인생의 계절, 올해 한 줄',
              badge: '무료',
              open: true,
              sections: [for (final t in prologueTitles) t],
              onTap: (i) => open(-1, section: i),
            ),
            for (final ch in chapters)
              PartCard(
                scene: coverScene[ch.key]!,
                lead: '제${ch.key.index + 1}화',
                title: ch.title,
                line: ch.recap,
                badge: store.isOpen(widget.profileId, ch.key, year) ? '열림' : '앞부분 무료',
                open: store.isOpen(widget.profileId, ch.key, year),
                sections: [for (final sec in sectionsOf(ch)) shortTitle(sec.title)],
                onTap: (i) => open(ch.key.index, section: i),
              ),
            PartCard(
              scene: 'cut15',
              lead: '마무리',
              title: '무이의 정리',
              line: '다섯 화를 손꼽아 한 줄씩 정리해 드려요.',
              badge: '',
              open: true,
              sections: const [],
              onTap: (_) => Navigator.push(context, MaterialPageRoute(builder: (_) => SummaryScreen(profileId: widget.profileId))),
            ),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarewellScreen())),
              child: const Text('오늘은 여기까지 들을게요'),
            ),
            const Disclaimer(),
          ],
        ),
      ),
    );
  }
}

const prologueTitles = ['여덟 글자', '다섯 기운', '인생의 계절', '올해 한 줄'];

/// 탭에 들어갈 짧은 소제목: '기토 (己土) · 기름진 논밭' → '기토 (己土)'
String shortTitle(String t) => t.split(' · ').first;

/// 목록의 대제목 카드. 소제목 칩을 누르면 그 부분으로 바로 간다.
class PartCard extends StatelessWidget {
  final String scene, lead, title, line, badge;
  final bool open;
  final List<String> sections;
  final void Function(int section) onTap;
  const PartCard({super.key, required this.scene, required this.lead, required this.title, required this.line,
      required this.badge, required this.open, required this.sections, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onTap(0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 92, height: 112,
                  child: Image.asset('assets/images/scenes/$scene.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -0.4),
                      errorBuilder: (_, _, _) => Image.asset('assets/images/scenes/cut09.jpg', fit: BoxFit.cover)),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(lead, style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700, fontSize: 12.5)),
                        const Spacer(),
                        if (badge.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: open ? Palette.paper3 : Palette.night,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              if (!open) const Icon(Icons.lock_outline, size: 11, color: Palette.gold),
                              if (!open) const SizedBox(width: 2),
                              Text(badge, style: TextStyle(fontSize: 11, color: open ? Palette.ink : Palette.gold)),
                            ]),
                          ),
                      ]),
                      const SizedBox(height: 2),
                      Text(title, style: serif.copyWith(fontSize: 18)),
                      const SizedBox(height: 4),
                      Text(line, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: Palette.muted, height: 1.45)),
                    ]),
                  ),
                ),
                const Padding(padding: EdgeInsets.only(top: 44, right: 6), child: Icon(Icons.chevron_right, color: Palette.muted)),
              ]),
              if (sections.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (var i = 0; i < sections.length; i++)
                      ActionChip(
                        label: Text(sections[i], style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: Palette.paper2,
                        side: const BorderSide(color: Palette.line),
                        onPressed: () => onTap(i),
                      ),
                  ]),
                ),
            ]),
          ),
        ),
      );
}

/// 상세 화면: 한 화(또는 기본 풀이)를 소제목 탭으로 나눠 골라 본다.
class PartScreen extends StatefulWidget {
  final String profileId;

  /// -1 = 기본 풀이, 0~4 = 제1~5화
  final int part;
  final int initialSection;
  const PartScreen({super.key, required this.profileId, required this.part, this.initialSection = 0});
  @override
  State<PartScreen> createState() => _PartScreenState();
}

class _PartScreenState extends State<PartScreen> {
  Map<String, String> prices = defaultPrices();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = await AppScope.of(context).billing.prices();
      if (mounted) setState(() => prices = p);
    });
  }

  Future<void> buy() async {
    final s = AppScope.of(context);
    final p = s.store.byId(widget.profileId)!;
    final year = targetYearOf(DateTime.now());
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.paper,
      builder: (_) => PaywallSheet(productId: fullProductId, price: prices[fullProductId]!, chapterTitle: '전체 풀이 (다섯 화)', fake: s.billing.isFake),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    final out = await s.billing.buy(s.store, p, fullProductId, year);
    if (!mounted) return;
    setState(() => busy = false);
    final thanks = s.copy.dialogue('paywall_thanks').text;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(out.ok ? '$thanks${out.message != null ? '\n${out.message}' : ''}' : (out.message ?? '결제를 마치지 않았어요.')),
    ));
  }

  /// 말풍선이 많으면 첫 컷은 장면, 나머지는 클로즈업으로 나눈다
  List<Widget> _beat(String scene, String caption, List<Bubble> bubbles) {
    final out = <Widget>[];
    for (var i = 0; i < bubbles.length; i += 3) {
      final chunk = bubbles.sublist(i, (i + 3).clamp(0, bubbles.length));
      out.add(i == 0 ? scenePanel(scene, chunk, caption: caption) : closeUpPanel(chunk));
    }
    return out;
  }

  /// 말풍선 세 개씩 클로즈업 컷으로
  List<Widget> _chunks(List<Bubble> bs) => [
        for (var i = 0; i < bs.length; i += 3) closeUpPanel(bs.sublist(i, (i + 3).clamp(0, bs.length))),
      ];

  List<Bubble> _mui(String text, {String expression = 'calm', int max = 100}) =>
      [for (final t in splitForBubbles(text, max: max)) Bubble(Speaker.mui, t, expression: expression)];

  List<List<Widget>> _prologue(ReadingBuilder rb) {
    final s = AppScope.of(context);
    final r = rb.saju;
    final fr = rb.free();
    final reveal = s.copy.dialogue('reveal_intro', seed: r.dayStem);
    final cur = rb.a.currentDaeun(DateTime.now());
    final ordered = elements.toList()..sort((p, q) => r.weighted[q]!.compareTo(r.weighted[p]!));
    final allPaid = s.store.allOpen(widget.profileId, rb.year);
    return [
      // 1. 여덟 글자
      [
        ..._beat('ep_g1', '신당 안, 촛불 앞', [
          ..._mui(rb.f(reveal.text), expression: reveal.expression),
          const Bubble(Speaker.guest, '제 사주는 어떻게 생겼나요?'),
        ]),
        paperPanel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PillarTable(r),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${r.solarDate.year}.${r.solarDate.month}.${r.solarDate.day} 양력'
              '${r.lunarDate != null ? ' · 음력 ${r.lunarDate!.month}.${r.lunarDate!.day}${r.lunarDate!.isLeapMonth ? '(윤)' : ''}' : ''}'
              ' · ${r.zodiacAnimal}띠${r.correctedLocalTime != null ? ' · 보정 시각 ${r.correctedLocalTime!.substring(11)}' : ''}',
              style: const TextStyle(fontSize: 12.5, color: Palette.muted),
            ),
          ),
        ]), title: '손님의 여덟 글자'),
        closeUpPanel([
          Bubble(Speaker.mui, '금테를 두른 글자가 바로 손님 자신, 일간이에요. 손님은 ${fr.ilganLabel}이랍니다.', expression: 'smile'),
          const Bubble(Speaker.mui, '어떤 사람인지는 제1화에서 자세히 들려드릴게요.', expression: 'wink'),
        ]),
        if (rb.visitChoice() case final c?)
          Padding(padding: const EdgeInsets.only(bottom: panelGap), child: ChoicePanel(c)),
      ],
      // 2. 다섯 기운
      [
        ..._beat('ep_p2', '다섯 기운의 균형', [
          const Bubble(Speaker.mui, '사주에는 나무, 불, 흙, 쇠, 물 다섯 기운이 섞여 있어요. 찌개 맛처럼 어느 맛이 진하고 싱거운지 볼게요.', expression: 'smile'),
        ]),
        paperPanel(ElementBars(r), title: '다섯 기운 그래프'),
        closeUpPanel([
          Bubble(Speaker.mui, fr.elementSummaries[ordered.first]!, expression: 'surprise'),
          Bubble(Speaker.mui, fr.elementSummaries[ordered.last]!, expression: 'calm'),
        ]),
      ],
      // 3. 인생의 계절
      [
        ..._beat('cut13', '인생의 계절 (대운)', [
          Bubble(Speaker.mui, '대운은 10년마다 바뀌는 인생의 계절이에요. 손님은 ${r.daeunNumber}살 무렵부터 계절이 바뀌기 시작했어요.'),
          if (cur != null) Bubble(Speaker.mui, '지금은 ${cur.pillar.ko} 대운, ${s.copy.extra['daeun'][cur.stemTenGod]}이에요.', expression: 'smile'),
        ]),
        paperPanel(SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final d in r.daeun)
                Container(
                  width: 92,
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: identical(d, cur) ? Palette.paper3 : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: identical(d, cur) ? Palette.red : Palette.line, width: identical(d, cur) ? 2 : 1),
                  ),
                  child: Column(children: [
                    Text('${d.age}세~', style: const TextStyle(fontSize: 12, color: Palette.muted)),
                    Text(d.pillar.hanja, style: serif.copyWith(fontSize: 18)),
                    Text(s.copy.extra['daeun'][d.stemTenGod], textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, height: 1.2)),
                  ]),
                ),
            ],
          ),
        ), title: '대운 두루마리 (옆으로 넘겨 보세요)'),
        if (rb.daeunStory(DateTime.now()) case final ds?) ...[
          ..._chunks([for (final l in ds.lines) ..._mui(l, max: 110)]),
          if (ds.example != null)
            ..._beat('ex_3', '예를 들면', [const Bubble(Speaker.guest, '예를 들면요?'), ..._mui(ds.example!, expression: 'smile')]),
          ..._chunks([for (final l in ds.transition) ..._mui(l, expression: 'wink')]),
        ],
      ],
      // 4. 올해 한 줄
      [
        ..._beat('ep_y2', '${rb.year}년 ${yearGanjiKo(rb.year)}', [
          const Bubble(Speaker.guest, '그럼 올해는요?'),
          ..._mui(fr.yearlySummary, expression: 'smile'),
        ]),
        if (!allPaid)
          ..._beat('cut12', '여기서부터는 이야기책', [
            const Bubble(Speaker.mui, '다섯 화의 앞부분은 그냥 보여 드릴게요. 봉인된 장면은 한 번, 1,900원이면 다섯 화가 모두 열려요.', expression: 'smile'),
          ]),
      ],
    ];
  }

  /// 한 화를 소제목별 컷 목록으로
  List<List<Widget>> _chapterPages(Chapter ch, List<Section> secs, {required bool open}) {
    final raw = (AppScope.of(context).copy.base['guest_reactions'] as Map?) ?? const {};
    final reactions = {for (final e in raw.entries) if (e.value is List) e.key as String: (e.value as List).cast<String>()};
    final used = <String>{};
    final pages = <List<Widget>>[];
    for (var i = 0; i < secs.length; i++) {
      final sub = Chapter(ch.key, ch.title, ch.teaser, ch.scene, secs[i].blocks, ch.recap, ch.exampleLine);
      final ep = EpisodeBuilder(sub, seed: ch.key.index * 3 + i, reactions: reactions, used: used).build();
      final out = <Widget>[];
      for (final g in groupPanels(ep.panels.skip(1).toList(), open: open)) {
        if (g.sealed) {
          out.add(SealedPanels(g.panels, onTap: buy));
        } else {
          for (final p in g.panels) {
            out.add(PanelView(p, infoBuilder: (p) => BlockView(p.info!, open: true)));
          }
        }
      }
      if (!open && secs[i].hasLocked) {
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: panelGap),
          child: SealBox(chapter: ch, price: prices[fullProductId]!, busy: busy, onBuy: buy),
        ));
      }
      pages.add(out);
    }
    return pages;
  }

  Widget _next(BuildContext context, TabController tc, List<String> titles, int i) {
    final last = i == titles.length - 1;
    final String label;
    VoidCallback onTap;
    if (!last) {
      label = '다음: ${titles[i + 1]}';
      onTap = () => tc.animateTo(i + 1);
    } else if (widget.part < ChapterKey.values.length - 1) {
      final n = widget.part + 1;
      label = n == 0 ? '제1화로 이어 보기' : '제${n + 1}화로 이어 보기';
      onTap = () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => PartScreen(profileId: widget.profileId, part: n)),
          );
    } else {
      label = '무이의 정리 듣기';
      onTap = () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => SummaryScreen(profileId: widget.profileId)),
          );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      EpisodeDivider('${titles[i]} 끝 · ${i + 1}/${titles.length}'),
      FilledButton.icon(onPressed: onTap, icon: const Icon(Icons.arrow_forward), label: Text(label)),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('목록으로')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, widget.profileId);
    final String title;
    final List<String> titles;
    final List<List<Widget>> pages;
    if (widget.part < 0) {
      title = '기본 풀이';
      titles = prologueTitles;
      pages = _prologue(rb);
    } else {
      final ch = rb.chapters()[widget.part];
      final secs = sectionsOf(ch);
      title = '제${widget.part + 1}화 · ${ch.title}';
      titles = [for (final x in secs) shortTitle(x.title)];
      pages = _chapterPages(ch, secs, open: s.store.isOpen(widget.profileId, ch.key, rb.year));
    }
    return DefaultTabController(
      length: titles.length,
      initialIndex: widget.initialSection.clamp(0, titles.length - 1),
      child: Builder(builder: (context) {
        final tc = DefaultTabController.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            bottom: titles.length < 2
                ? null
                : TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: Palette.red,
                    indicatorColor: Palette.red,
                    tabs: [for (final t in titles) Tab(text: t)],
                  ),
          ),
          body: PhoneFrame(
            child: ChoiceScope(
            onPick: (k, id) => s.store.setChoice(widget.profileId, k, id),
            child: TabBarView(children: [
              for (var i = 0; i < titles.length; i++)
                ListView(
                  key: PageStorageKey('part${widget.part}_$i'),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                  children: [...pages[i], _next(context, tc, titles, i)],
                ),
            ]),
          ),
          ),
        );
      }),
    );
  }
}

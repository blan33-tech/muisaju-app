import 'package:material_ui/material_ui.dart' hide Element;

import '../../billing/billing.dart';
import '../../content/episode.dart';
import '../../content/reading.dart';
import '../../engine/constants.dart';
import '../theme.dart';
import '../webtoon.dart';
import '../night.dart';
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
    final p = store.byId(widget.profileId)!;
    final r = rb.saju;
    final pillars = [r.year, r.month, r.day, if (r.hour != null) r.hour!].map((x) => stemHanja[x.stem] + branchHanja[x.branch]).join(' ');
    final birth = '${p.birth.year}.${p.birth.month}.${p.birth.day}${p.birth.lunar ? '(음)' : ''}'
        ' · ${p.birth.hour == null ? '시간 모름' : '${branchKo[r.hour!.branch]}시'} · ${p.placeLabel} · ${r.zodiacAnimal}띠';
    return Scaffold(
      body: PhoneFrame(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // 등불 켜진 신당 대문
            Stack(children: [
              SizedBox(
                height: 250,
                width: double.infinity,
                child: Image.asset('assets/images/scenes/cut01.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -0.2), semanticLabel: '등불이 켜진 밤, 신당 대문 앞의 무이'),
              ),
              const Positioned(left: 0, right: 0, bottom: 0, child: DancheongBand(height: 10)),
              Positioned(
                top: 0, left: 0, right: 0,
                child: SafeArea(
                  child: Row(children: [
                    if (Navigator.canPop(context)) const NightBack(),
                    const Spacer(),
                    IconButton(
                      tooltip: '다른 이야기 듣기',
                      icon: const LineIcon(LineIconKind.refresh, size: 22),
                      onPressed: () async {
                        await store.nextVariant(widget.profileId);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('무이가 다른 공감 이야기와 예전 손님 사연을 꺼내 왔어요. 풀이 자체는 그대로예요.'),
                        ));
                      },
                    ),
                  ]),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(birth, style: const TextStyle(fontSize: 12.5, color: Palette.muted)),
                const SizedBox(height: 2),
                Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 12, children: [
                  NightTitle('${rb.displayName}님의 사주', size: 30),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(pillars, style: const TextStyle(fontFamily: 'SongMyung', fontSize: 15, color: Palette.muted, letterSpacing: 2)),
                  ),
                ]),
                const SizedBox(height: 14),
                Hyeonpan(
                  onTap: () => open(-1),
                  child: Row(children: [
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('여덟 글자 펼쳐 보기', style: TextStyle(fontFamily: 'SongMyung', fontSize: 21, color: Palette.goldLight)),
                        SizedBox(height: 3),
                        Text('생김새 · 다섯 기운 · 인생의 계절 · 올해 한 줄', style: TextStyle(fontSize: 12.5, color: Color(0xFFC9BDA6))),
                      ]),
                    ),
                    const GoldTag('무료'),
                  ]),
                ),
                const SizedBox(height: 18),
                Text(store.allOpen(widget.profileId, year) ? '걸려 있는 다섯 장의 이야기 · 모두 열렸어요' : '걸려 있는 다섯 장의 이야기 · 앞부분은 무료',
                    style: const TextStyle(fontSize: 13, color: Palette.muted)),
                const SizedBox(height: 6),
                // 줄에 매달린 다섯 장의 부적
                Stack(children: [
                  Positioned(
                    left: 0, right: 0, top: 6,
                    child: Container(height: 3, decoration: BoxDecoration(color: const Color(0xFF6B4A2B), borderRadius: BorderRadius.circular(2))),
                  ),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final ch in chapters) ...[
                      if (ch.key.index > 0) const SizedBox(width: 10),
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(0, ch.key.index.isOdd ? 8 : 0),
                          child: Talisman(
                            number: ch.key.index + 1,
                            title: talismanTitles[ch.key.index],
                            open: store.isOpen(widget.profileId, ch.key, year),
                            onTap: () => open(ch.key.index),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ]),
                const SizedBox(height: 22),
                for (final l in fr.shortVersion)
                  Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(l, style: const TextStyle(height: 1.65, color: Palette.ink2))),
                const SizedBox(height: 10),
                _rowLink('무이의 정리 · 다섯 화를 한 줄씩',
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => SummaryScreen(profileId: widget.profileId)))),
                _rowLink('오늘은 여기까지 들을게요', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarewellScreen())), small: true),
                const Disclaimer(),
                const SizedBox(height: 20),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rowLink(String text, VoidCallback onTap, {bool small = false}) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line))),
          child: Row(children: [
            Expanded(
              child: Text(text,
                  style: small
                      ? const TextStyle(fontSize: 14, color: Palette.muted)
                      : const TextStyle(fontFamily: 'SongMyung', fontSize: 18, color: Palette.ink)),
            ),
            const LineIcon(LineIconKind.chevron, size: 18),
          ]),
        ),
      );
}

/// 부적에 쓰는 짧은 화 이름
const talismanTitles = ['타고난 성정', '재물', '인연', '이름', '올해 운세'];

const prologueTitles = ['여덟 글자', '다섯 기운', '인생의 계절', '올해 한 줄'];

/// 탭에 들어갈 짧은 소제목: '기토 (己土) · 기름진 논밭' → '기토 (己土)'
String shortTitle(String t) => t.split(' · ').first;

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
      useSafeArea: true,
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
                    color: identical(d, cur) ? Palette.wood : Palette.paper2,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: identical(d, cur) ? Palette.gold : Palette.line, width: identical(d, cur) ? 2 : 1),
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
      var inPaid = false;
      for (final g in groupPanels(ep.panels.skip(1).toList(), open: open)) {
        if (g.sealed) {
          out.add(SealedPanels(g.panels, onTap: buy));
        } else {
          for (final p in g.panels) {
            final view = PanelView(p, infoBuilder: (p) => BlockView(p.info!, open: true));
            // 결제로 열린 부분: '봉인 풀림' 표시 + 왼쪽 금 띠로 무료 부분과 구분
            if (p.locked && open) {
              if (!inPaid) out.add(const UnsealedTag());
              out.add(UnsealedFrame(child: view));
            } else {
              out.add(view);
            }
            inPaid = p.locked && open;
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
      FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(backgroundColor: Colors.transparent, foregroundColor: Palette.gold),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Text(label), const SizedBox(width: 6), const LineIcon(LineIconKind.chevron, size: 18)]),
      ),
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
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(titles.length < 2 ? 8 : 56),
              child: Column(children: [
                if (titles.length >= 2)
                  TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    indicatorWeight: 3,
                    tabs: [for (final t in titles) Tab(text: t)],
                  ),
                const DancheongBand(height: 8),
              ]),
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

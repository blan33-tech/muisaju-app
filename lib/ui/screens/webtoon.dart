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

/// 풀이 전체를 웹툰 한 편처럼: 프롤로그(무료 풀이) → 제1~5화(이야기책 다섯 장) → 에필로그(정리)
class WebtoonView extends StatefulWidget {
  final String profileId;
  final ChapterKey? jumpTo;
  const WebtoonView({super.key, required this.profileId, this.jumpTo});
  @override
  State<WebtoonView> createState() => WebtoonViewState();
}

class WebtoonViewState extends State<WebtoonView> {
  final _prologueKey = GlobalKey();
  final _epilogueKey = GlobalKey();
  final _chapterKeys = {for (final k in ChapterKey.values) k: GlobalKey()};
  Map<String, String> prices = defaultPrices();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.jumpTo != null) jump(widget.jumpTo!);
      final p = await AppScope.of(context).billing.prices();
      if (mounted) setState(() => prices = p);
    });
  }

  void _scrollTo(GlobalKey k) {
    final c = k.currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  void jump(ChapterKey k) => _scrollTo(_chapterKeys[k]!);

  Future<void> buy(String productId, String title) async {
    final s = AppScope.of(context);
    final p = s.store.byId(widget.profileId)!;
    final year = targetYearOf(DateTime.now());
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.paper,
      builder: (_) => PaywallSheet(productId: productId, price: prices[productId]!, chapterTitle: title, fake: s.billing.isFake),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    final out = await s.billing.buy(s.store, p, productId, year);
    if (!mounted) return;
    setState(() => busy = false);
    final thanks = s.copy.dialogue('paywall_thanks').text;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(out.ok ? '$thanks${out.message != null ? '\n${out.message}' : ''}' : (out.message ?? '결제를 마치지 않았어요.')),
    ));
  }

  void showToc(List<Chapter> chapters) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.paper,
      builder: (ctx) {
        final store = AppScope.of(context).store;
        final year = targetYearOf(DateTime.now());
        Widget item(String lead, String title, GlobalKey k, {bool? open}) => ListTile(
              leading: Text(lead, style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700)),
              title: Text(title),
              trailing: open == null ? null : Icon(open ? Icons.menu_book_outlined : Icons.lock_outline, size: 18),
              onTap: () {
                Navigator.pop(ctx);
                _scrollTo(k);
              },
            );
        return SafeArea(
          child: ListView(shrinkWrap: true, children: [
            const Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 4), child: Text('목차', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
            item('프롤로그', '무이가 펼친 여덟 글자', _prologueKey),
            for (final ch in chapters)
              item('제${ch.key.index + 1}화', ch.title, _chapterKeys[ch.key]!, open: store.isOpen(widget.profileId, ch.key, year)),
            item('에필로그', '이야기책을 덮으며', _epilogueKey),
          ]),
        );
      },
    );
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

  List<Bubble> _mui(String text, {String expression = 'calm', int max = 100}) =>
      [for (final t in splitForBubbles(text, max: max)) Bubble(Speaker.mui, t, expression: expression)];

  List<Widget> _prologue(ReadingBuilder rb) {
    final s = AppScope.of(context);
    final r = rb.saju;
    final a = rb.a;
    final fr = rb.free();
    final reveal = s.copy.dialogue('reveal_intro', seed: r.dayStem);
    final cur = a.currentDaeun(DateTime.now());
    final ordered = elements.toList()..sort((p, q) => r.weighted[q]!.compareTo(r.weighted[p]!));
    return [
      TitlePanel(
        key: _prologueKey,
        scene: 'cut05',
        episode: '프롤로그',
        title: '${rb.displayName}님의 여덟 글자',
        teaser: '촛불 아래, 무이가 손님의 사주를 펼칩니다. 여기까지는 모두 무료예요.',
      ),
      ..._beat('ep_g1', '신당 안, 촛불 앞', [
        ..._mui(rb.f(reveal.text), expression: reveal.expression),
        const Bubble(Speaker.guest, '제 사주는 어떻게 생겼나요?'),
        const Bubble(Speaker.mui, '자, 여덟 글자를 펼쳐 볼게요. 금테를 두른 글자가 바로 손님 자신, 일간이에요.', expression: 'smile'),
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
      ..._beat('ep_p1', '타고난 성정 · ${fr.ilganLabel}', [
        ..._mui(fr.ilganLine.text, expression: fr.ilganLine.expression),
        const Bubble(Speaker.guest, '제가 그런 사람이라고요?'),
        ..._mui(fr.ilganDetail),
      ]),
      ..._beat('ep_p2', '다섯 기운의 균형', [
        const Bubble(Speaker.mui, '사주에는 나무, 불, 흙, 쇠, 물 다섯 기운이 섞여 있어요. 찌개 맛처럼 어느 맛이 진하고 어느 맛이 싱거운지 볼게요.', expression: 'smile'),
        const Bubble(Speaker.guest, '제 찌개는 무슨 맛이 진해요?'),
        ..._mui(fr.elementSummaries[ordered.first]!, expression: 'surprise'),
      ]),
      paperPanel(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ElementBars(r),
        const SizedBox(height: 6),
        for (final e in ordered)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                margin: const EdgeInsets.only(top: 6, right: 8),
                width: 10, height: 10,
                decoration: BoxDecoration(color: elementColor(e), shape: BoxShape.circle),
              ),
              Expanded(child: Text(fr.elementSummaries[e]!, style: const TextStyle(height: 1.6))),
            ]),
          ),
      ]), title: '다섯 기운 그래프'),
      ..._beat('ep_p3', '배의 크기 · ${fr.strengthLabel}', [
        const Bubble(Speaker.guest, '배의 크기는 또 뭔가요?'),
        ..._mui('${fr.strengthLabel}. ${fr.strengthSummary}'),
      ]),
      ..._beat('ep_p4', '손님의 보약 · ${elementPlain[fr.yongsin]} 기운', [
        ..._mui(fr.yongsinText, expression: 'smile'),
        const Bubble(Speaker.guest, '보약이라니, 챙겨 먹어야겠네요.'),
      ]),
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
      ), title: '대운 두루마리'),
      ..._beat('ep_y2', '${rb.year}년 ${yearGanjiKo(rb.year)}', [
        const Bubble(Speaker.guest, '그럼 올해는요?'),
        ..._mui(fr.yearlySummary, expression: 'smile'),
      ]),
      paperPanel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final l in fr.shortVersion) Text(l, style: const TextStyle(height: 1.7)),
      ]), title: '세 줄로 말하면'),
      ..._beat('cut12', '여기서부터는 이야기책', [
        ..._mui(s.copy.dialogue('paywall_teaser', seed: r.dayStem).text, expression: 'wink'),
        const Bubble(Speaker.guest, '더 듣고 싶어요.'),
        const Bubble(Speaker.mui, '다섯 화의 앞부분은 그냥 보여 드릴게요. 봉인된 장면은 한 번, 1,900원이면 다섯 화가 모두 열려요.', expression: 'smile'),
      ]),
    ];
  }

  List<Widget> _episode(Chapter ch, {required bool open}) {
    final raw = (AppScope.of(context).copy.base['guest_reactions'] as Map?) ?? const {};
    final reactions = {for (final e in raw.entries) if (e.value is List) e.key as String: (e.value as List).cast<String>()};
    final ep = EpisodeBuilder(ch, seed: ch.key.index, reactions: reactions).build();
    final out = <Widget>[
      TitlePanel(
        key: _chapterKeys[ch.key],
        scene: coverScene[ch.key]!,
        episode: '제${ch.key.index + 1}화',
        title: ch.title,
        teaser: open ? '열린 이야기 · 처음부터 끝까지 볼 수 있어요' : ch.teaser,
      ),
    ];
    for (final g in groupPanels(ep.panels.skip(1).toList(), open: open)) {
      if (g.sealed) {
        out.add(SealedPanels(g.panels, onTap: () => buy(fullProductId, '전체 풀이 (다섯 화)')));
      } else {
        for (final p in g.panels) {
          out.add(PanelView(p, infoBuilder: (p) => BlockView(p.info!, open: true)));
        }
      }
    }
    if (!open) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: panelGap),
        child: SealBox(
          chapter: ch,
          price: prices[fullProductId]!,
          busy: busy,
          onBuy: () => buy(fullProductId, '전체 풀이 (다섯 화)'),
        ),
      ));
    }
    out.add(EpisodeDivider('제${ch.key.index + 1}화 끝'));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, widget.profileId);
    final chapters = rb.chapters();
    final store = s.store;
    final year = rb.year;
    final allPaid = store.allOpen(widget.profileId, year);
    final panels = rb.summaryPanels(allPaid: allPaid);
    return Scaffold(
      appBar: AppBar(
        title: Text('${rb.displayName}님의 사주 웹툰'),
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
          IconButton(tooltip: '목차', icon: const Icon(Icons.format_list_bulleted), onPressed: () => showToc(chapters)),
        ],
      ),
      body: PhoneFrame(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ..._prologue(rb),
            const EpisodeDivider('프롤로그 끝'),
            for (final ch in chapters)
              ..._episode(ch, open: store.isOpen(widget.profileId, ch.key, year)),
            TitlePanel(
              key: _epilogueKey,
              scene: 'cut15',
              episode: '에필로그',
              title: '이야기책을 덮으며',
              teaser: '무이가 다섯 화를 손꼽아 정리해 드려요.',
            ),
            closeUpPanel([
              for (final l in panels.take(2)) Bubble(Speaker.mui, l.text, expression: l.expression),
            ]),
            FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SummaryScreen(profileId: widget.profileId))),
              child: const Text('무이의 정리 듣기'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarewellScreen())),
              child: const Text('오늘은 여기까지 들을게요'),
            ),
            const Disclaimer(),
          ]),
        ),
      ),
    );
  }
}

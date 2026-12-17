import 'package:material_ui/material_ui.dart';

import '../../billing/billing.dart';
import '../../content/reading.dart';
import '../theme.dart';
import '../widgets.dart';
import 'farewell.dart';
import 'gate_input.dart';
import 'reading.dart';

/// 무이의 이야기책: 다섯 장 탭 (컷 9, 1년 운세는 컷 10)
class StorybookScreen extends StatefulWidget {
  final String profileId;
  final int initial;
  const StorybookScreen({super.key, required this.profileId, this.initial = 0});
  @override
  State<StorybookScreen> createState() => _StorybookScreenState();
}

class _StorybookScreenState extends State<StorybookScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 5, vsync: this, initialIndex: widget.initial);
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

  Future<void> _buy(String productId, Chapter ch) async {
    final s = AppScope.of(context);
    final p = s.store.byId(widget.profileId)!;
    final year = targetYearOf(DateTime.now());
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.paper,
      builder: (_) => PaywallSheet(
        productId: productId,
        price: prices[productId]!,
        chapterTitle: productId == bundleProductId ? '다섯 장 모두' : ch.title,
        fake: s.billing.isFake,
      ),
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

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, widget.profileId);
    final chapters = rb.chapters();
    final year = rb.year;
    final store = s.store;
    final openCount = store.openCount(widget.profileId, year);
    return Scaffold(
      appBar: AppBar(
        title: const Text('무이의 이야기책'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Palette.red,
          indicatorColor: Palette.red,
          unselectedLabelColor: Palette.muted,
          tabs: [
            for (final ch in chapters)
              Tab(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('${ch.key.index + 1} ${['성정', '재물', '인연', '이름', '1년 운세'][ch.key.index]}'),
                  if (!store.isOpen(widget.profileId, ch.key, year))
                    const Padding(padding: EdgeInsets.only(left: 3), child: Icon(Icons.lock_outline, size: 14)),
                ]),
              ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          for (final ch in chapters)
            PhoneFrame(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  SceneImage(ch.scene, aspect: 16 / 10),
                  const SizedBox(height: 10),
                  Text('제${ch.key.index + 1}장', style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700)),
                  Text(ch.title, style: serif.copyWith(fontSize: 24)),
                  const SizedBox(height: 8),
                  ...() {
                    final open = store.isOpen(widget.profileId, ch.key, year);
                    return [
                      for (final b in ch.blocks) BlockView(b, open: open),
                      if (!open)
                        SealBox(
                          chapter: ch,
                          price: prices[ch.key.productId]!,
                          bundlePrice: prices[bundleProductId]!,
                          lockedCount: 5 - openCount,
                          openedCount: openCount,
                          busy: busy,
                          onBuyOne: () => _buy(ch.key.productId, ch),
                          onBuyAll: () => _buy(bundleProductId, ch),
                        ),
                    ];
                  }(),
                  const SizedBox(height: 20),
                  if (ch.key.index < 4)
                    FilledButton(
                      onPressed: () => _tabs.animateTo(ch.key.index + 1),
                      child: Text('다음 장: ${chapters[ch.key.index + 1].title} →'),
                    )
                  else
                    FilledButton(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => SummaryScreen(profileId: widget.profileId))),
                      child: const Text('무이의 정리 듣기'),
                    ),
                  const Disclaimer(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 결제 확인 (컷 12)
class PaywallSheet extends StatelessWidget {
  final String productId, price, chapterTitle;
  final bool fake;
  const PaywallSheet({super.key, required this.productId, required this.price, required this.chapterTitle, required this.fake});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final teaser = s.copy.dialogue('paywall_teaser');
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 140, child: SceneImage('cut12', aspect: 16 / 9)),
            MuiSays(teaser.text, expression: 'wink'),
            const SizedBox(height: 6),
            Text(chapterTitle, textAlign: TextAlign.center, style: serif.copyWith(fontSize: 20)),
            Text(price, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, color: Palette.red, fontWeight: FontWeight.w700)),
            if (productId == bundleProductId)
              const Text('성정 · 재물 · 인연 · 이름 · 1년 운세 다섯 장 (장마다 990원 → 묶음 할인)',
                  textAlign: TextAlign.center, style: TextStyle(color: Palette.muted, fontSize: 13)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(fake ? '개발용 결제로 봉인 풀기 (돈 안 나감)' : '원스토어로 결제하고 봉인 풀기'),
            ),
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('다음에 할게요')),
            const Text('재미와 참고를 위한 풀이예요. 건강·투자·법률 판단에는 쓰지 마세요.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Palette.muted)),
          ],
        ),
      ),
    );
  }
}

/// 이야기책을 덮으며: 다섯 장 정리 (요약 장면)
class SummaryScreen extends StatelessWidget {
  final String profileId;
  const SummaryScreen({super.key, required this.profileId});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, profileId);
    final year = rb.year;
    final allPaid = s.store.allOpen(profileId, year);
    final chapters = rb.chapters();
    final panels = rb.summaryPanels(allPaid: allPaid);
    final gifts = rb.threeGifts();
    return Scaffold(
      appBar: AppBar(title: const Text('이야기책을 덮으며')),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            const SceneImage('cut15', aspect: 16 / 10),
            MuiSays(panels.first.text, expression: panels.first.expression),
            const SizedBox(height: 8),
            for (final ch in chapters)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 5),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Palette.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('제${ch.key.index + 1}장 ', style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700)),
                    Expanded(child: Text(ch.title, style: serif.copyWith(fontSize: 16))),
                    if (!s.store.isOpen(profileId, ch.key, year)) const Icon(Icons.lock_outline, size: 16, color: Palette.muted),
                  ]),
                  const SizedBox(height: 4),
                  Text(ch.recap, style: const TextStyle(height: 1.6)),
                  if (ch.exampleLine.isNotEmpty)
                    Text(
                      s.store.isOpen(profileId, ch.key, year) ? ch.exampleLine : '예를 들면… (봉인을 풀면 무이의 비유가 이어져요)',
                      style: const TextStyle(color: Palette.ink2, fontSize: 13.5, height: 1.6),
                    ),
                ]),
              ),
            const SectionTitle('손님께 드리는 세 가지'),
            _Gift(s.copy.extra['three_gifts']['strength_title'], gifts.strength),
            _Gift(s.copy.extra['three_gifts']['caution_title'], gifts.caution),
            _Gift((s.copy.extra['three_gifts']['year_title'] as String).replaceAll('{year}', '$year'), gifts.yearNote),
            const SizedBox(height: 12),
            for (final l in panels.skip(1)) MuiSays(l.text, expression: l.expression),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarewellScreen())),
              child: const Text('이야기책 덮기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Gift extends StatelessWidget {
  final String title, text;
  const _Gift(this.title, this.text);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Palette.paper2, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(height: 1.6)),
        ]),
      );
}

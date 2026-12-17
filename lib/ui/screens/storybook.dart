import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../webtoon.dart' show ChoicePanel;
import '../widgets.dart';
import 'farewell.dart';
import 'gate_input.dart';
import 'reading.dart';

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
            const Text('한 번 결제로 성정 · 재물 · 인연 · 이름 · 1년 운세 다섯 화가 모두 열려요',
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
    final epi = rb.epilogue();
    return Scaffold(
      appBar: AppBar(title: const Text('이야기책을 덮으며')),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            const SceneImage('cut15', aspect: 16 / 10),
            if (epi != null) ...[
              MuiSays(epi.open.text, expression: epi.open.expression),
              const SizedBox(height: 8),
              const SectionTitle('장마다 한 줄'),
              for (var i = 0; i < epi.recaps.length; i++)
                _RecapCard(
                  lead: '${i + 1}',
                  title: const ['타고난 성품', '다섯 기운', '곁의 등장인물', '배의 크기', '손님의 보약', '올해의 운'][i % 6],
                  text: epi.recaps[i].text,
                  locked: false,
                ),
              const SectionTitle('무이의 총평'),
              _Gift('${rb.displayName}님께', epi.verdict.text),
              if (rb.epilogueChoice() case final c?)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ChoicePanel(c, onPick: (id) async {
                    final o = c.options.where((o) => o.id == id).firstOrNull;
                    await s.store.setChoice(profileId, 'epilogue', id);
                    if (o != null) {
                      await s.store.setChoice(profileId, 'epilogue_label', o.label);
                      await s.store.setChoice(profileId, 'epilogue_line', o.reply);
                    }
                  }),
                ),
              if (epi.oneThing != null) _Gift('$year년, 딱 하나만', epi.oneThing!),
              const SizedBox(height: 12),
              if (rb.focusClose() case final fc?) MuiSays(fc, expression: 'calm'),
              MuiSays(epi.farewell.text, expression: epi.farewell.expression),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                child: const Text('이야기책 덮기'),
              ),
            ] else ...[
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
          ],
        ),
      ),
    );
  }
}

class _RecapCard extends StatelessWidget {
  final String lead, title, text;
  final bool locked;
  const _RecapCard({required this.lead, required this.title, required this.text, required this.locked});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Palette.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('$lead ', style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700)),
            Expanded(child: Text(title, style: serif.copyWith(fontSize: 15.5))),
            if (locked) const Icon(Icons.lock_outline, size: 15, color: Palette.muted),
          ]),
          const SizedBox(height: 3),
          Text(text, style: const TextStyle(height: 1.55)),
        ]),
      );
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

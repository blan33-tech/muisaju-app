import 'package:material_ui/material_ui.dart';

import '../../content/episode.dart';
import '../night.dart';
import '../theme.dart';
import '../webtoon.dart' show ChoicePanel, SpeechBubble;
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
    final now = DateTime.now();
    const names = ['성정', '재물', '인연', '이름', '열두 달'];
    return NightBackground(
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(children: [
                SizedBox(
                  height: 300,
                  width: double.infinity,
                  child: Image.asset('assets/images/scenes/cut12.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -0.4)),
                ),
                Positioned(left: 14, right: 60, bottom: 18, child: SpeechBubble(Bubble(Speaker.mui, teaser.text, expression: 'wink'))),
                const Positioned(left: 0, right: 0, bottom: 0, child: DancheongBand(height: 8)),
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    color: Colors.black54,
                    child: IconButton(
                      tooltip: '닫기',
                      onPressed: () => Navigator.pop(context, false),
                      icon: const LineIcon(LineIconKind.close, size: 20, color: Palette.ink),
                    ),
                  ),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('한 번만 풀면 다섯 화가 모두 열려요', style: TextStyle(fontSize: 13, color: Palette.muted)),
                  const NightTitle('봉인된 다섯 장면', size: 28),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    for (var i = 0; i < 5; i++)
                      Column(children: [
                        SealStamp(hanjaNumber(i + 1), size: 50),
                        const SizedBox(height: 6),
                        Text(names[i], style: const TextStyle(fontSize: 12.5, color: Palette.ink2)),
                      ]),
                  ]),
                  const SizedBox(height: 18),
                  for (final l in [
                    '각 화의 숨은 해설, 예전 손님 이야기, 무이의 조언',
                    '${now.year}년 ${now.month}월부터 열두 달 달별 흐름',
                    '보관함에서 언제든 다시 보기',
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('·  ', style: TextStyle(color: Palette.gold, fontWeight: FontWeight.w800)),
                        Expanded(child: Text(l, style: const TextStyle(fontSize: 14, height: 1.5))),
                      ]),
                    ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(border: Border.all(color: Palette.gold, width: 2)),
                    child: Material(
                      color: Palette.red,
                      child: InkWell(
                        onTap: () => Navigator.pop(context, true),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(fake ? '봉인 풀기 (개발용, 돈 안 나감)' : '봉인 풀기',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Palette.ink)),
                            const SizedBox(width: 10),
                            Text(price, style: const TextStyle(fontFamily: 'SongMyung', fontSize: 20, color: Palette.goldLight)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('다음에 할게요', style: TextStyle(decoration: TextDecoration.underline, decorationColor: Palette.muted)),
                  ),
                  if (!fake) const Text('원스토어로 결제돼요.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Palette.muted)),
                  const Text('재미와 참고를 위한 풀이예요. 건강·투자·법률 판단에는 쓰지 마세요.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Palette.muted)),
                ]),
              ),
            ],
          ),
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
                decoration: BoxDecoration(color: Palette.paper2, border: Border.all(color: Palette.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('제${ch.key.index + 1}장 ', style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700)),
                    Expanded(child: Text(ch.title, style: serif.copyWith(fontSize: 16))),
                    if (!s.store.isOpen(profileId, ch.key, year)) const LineIcon(LineIconKind.lock, size: 16, color: Palette.muted),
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
        decoration: BoxDecoration(color: Palette.paper2, border: Border.all(color: Palette.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${hanjaNumber(int.tryParse(lead) ?? 0)}  ', style: const TextStyle(fontFamily: 'SongMyung', color: Palette.gold, fontSize: 17)),
            Expanded(child: Text(title, style: serif.copyWith(fontSize: 15.5))),
            if (locked) const LineIcon(LineIconKind.lock, size: 16, color: Palette.muted),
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
        decoration: BoxDecoration(color: Palette.wood, border: Border.all(color: Palette.goldDim)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(height: 1.6)),
        ]),
      );
}

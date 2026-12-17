import 'package:material_ui/material_ui.dart' hide Element;

import '../../content/reading.dart';
import '../../engine/constants.dart';
import '../../engine/saju.dart';
import '../theme.dart';
import '../widgets.dart';
import 'farewell.dart';
import 'gate_input.dart';
import 'storybook.dart';

ReadingBuilder builderFor(BuildContext context, String profileId) {
  final s = AppScope.of(context);
  final p = s.store.byId(profileId)!;
  return ReadingBuilder(s.copy, calculateSaju(p.birth), name: p.name, year: targetYearOf(DateTime.now()));
}

/// 무료 웹툰 풀이 (컷 5~8). 무료로 최대한 많이 보여 준다.
class ReadingScreen extends StatelessWidget {
  final String profileId;
  const ReadingScreen({super.key, required this.profileId});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, profileId);
    final r = rb.saju;
    final a = rb.a;
    final fr = rb.free();
    final today = rb.today(DateTime.now());
    final chapters = rb.chapters();
    final reveal = s.copy.dialogue('reveal_intro', seed: r.dayStem);
    final now = DateTime.now();
    final cur = a.currentDaeun(now);
    final tdGood = today.expression == 'smile' || today.expression == 'wink';

    return Scaffold(
      appBar: AppBar(title: Text('${rb.displayName}님의 사주')),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            const SceneImage('cut05', aspect: 4 / 3),
            MuiSays(rb.f(reveal.text), expression: reveal.expression),
            MuiSays('자, 손님의 여덟 글자를 펼쳐 볼게요. 금테를 두른 글자가 바로 손님 자신, 일간이에요.', expression: 'smile'),
            const SizedBox(height: 6),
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

            // 일간
            const SectionTitle('타고난 성정'),
            MuiSays(fr.ilganLine.text, expression: fr.ilganLine.expression),
            Text(fr.ilganDetail, style: const TextStyle(fontSize: 15.5, height: 1.75)),

            // 오행
            const SectionTitle('다섯 기운의 균형'),
            ElementBars(r),
            const SizedBox(height: 6),
            for (final e in (elements.toList()..sort((p, q) => r.weighted[q]!.compareTo(r.weighted[p]!))))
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

            // 신강약·용신
            const SectionTitle('배의 크기와 손님의 보약'),
            MuiSays('${fr.strengthLabel}. ${fr.strengthSummary}', expression: 'calm'),
            MuiSays(fr.yongsinText, expression: 'smile'),

            // 오늘
            const SectionTitle('오늘의 운세'),
            SceneImage(tdGood ? 'cut06' : (today.expression == 'worry' ? 'cut07' : 'cut08'), aspect: 16 / 9),
            MuiSays('${today.ganji}, 오늘의 한마디는 \'${today.keyword}\'. ${today.text}', expression: today.expression),
            Text('도움 되는 기운: ${elementPlain[today.helpful]} · 조심할 때: ${today.cautionTime}',
                style: const TextStyle(color: Palette.ink2, fontSize: 13.5)),

            // 대운
            const SectionTitle('인생의 계절 (대운)'),
            MuiSays('대운은 10년마다 바뀌는 인생의 계절이에요. 손님은 ${r.daeunNumber}살 무렵부터 계절이 바뀌기 시작했어요.'),
            SizedBox(
              height: 92,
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
            ),
            if (cur != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('지금은 ${cur.pillar.ko} 대운, ${s.copy.extra['daeun'][cur.stemTenGod]}이에요.',
                    style: const TextStyle(color: Palette.ink2)),
              ),

            // 올해
            SectionTitle('${rb.year}년 ${yearGanjiKo(rb.year)}'),
            MuiSays(fr.yearlySummary, expression: 'smile'),

            // 세 줄 요약
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Palette.paper2, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('세 줄로 말하면', style: serif.copyWith(fontSize: 16)),
                const SizedBox(height: 6),
                for (final l in fr.shortVersion) Text(l, style: const TextStyle(height: 1.7)),
              ]),
            ),

            // 이야기책 안내
            const SectionTitle('더 깊은 이야기는 이야기책에 있어요'),
            MuiSays(s.copy.dialogue('paywall_teaser', seed: r.dayStem).text, expression: 'wink'),
            for (final ch in chapters)
              _ChapterRow(
                ch: ch,
                open: s.store.isOpen(profileId, ch.key, rb.year),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => StorybookScreen(profileId: profileId, initial: ch.key.index))),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StorybookScreen(profileId: profileId))),
              child: const Text('이야기책 펼치기'),
            ),
            const SizedBox(height: 4),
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

class _ChapterRow extends StatelessWidget {
  final Chapter ch;
  final bool open;
  final VoidCallback onTap;
  const _ChapterRow({required this.ch, required this.open, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Colors.white,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Palette.line)),
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: open ? Palette.red : Palette.paper2,
            foregroundColor: open ? Colors.white : Palette.ink,
            child: Text('${ch.key.index + 1}'),
          ),
          title: Text(ch.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(open ? '열림 · 다시 읽기' : '앞부분 무료 · 나머지 봉인', style: const TextStyle(fontSize: 12.5)),
          trailing: Icon(open ? Icons.menu_book_outlined : Icons.lock_outline, color: open ? Palette.red : Palette.muted),
        ),
      );
}

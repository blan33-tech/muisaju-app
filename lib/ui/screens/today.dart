import 'package:material_ui/material_ui.dart' hide Element;

import '../../content/episode.dart';
import '../../content/reading.dart';
import '../../engine/constants.dart';
import '../theme.dart';
import '../webtoon.dart';
import '../widgets.dart';
import 'gate_input.dart';
import 'reading.dart';

/// 오늘의 운세 탭 (컷 11). 무료, 매일 바뀐다.
class TodayScreen extends StatelessWidget {
  final String profileId;

  /// 1년 운세(제5화)로 이동
  final VoidCallback? onOpenYearly;
  const TodayScreen({super.key, required this.profileId, this.onOpenYearly});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, profileId);
    final t = rb.today(DateTime.now());
    final df = s.copy.base['daily_fortune'] as Map<String, dynamic>?;
    final day = t.date.day;
    final yearlyOpen = s.store.isOpen(profileId, ChapterKey.yearly, rb.year);

    // 문구 파일 v0.3의 daily_fortune이 있으면 그걸 쓰고, 없으면 예전 문구로
    final greet = df == null ? null : (df['greeting'] as List)[day % (df['greeting'] as List).length] as Map<String, dynamic>;
    final card = df == null ? null : df['by_sipsin'][t.tenGod] as Map<String, dynamic>?;
    final close = df == null ? null : (df['closing'] as List)[day % (df['closing'] as List).length] as Map<String, dynamic>;
    final lucky = card?['lucky'] as Map<String, dynamic>?;

    final pages = <(String, List<Widget>)>[
      ('오늘의 한마디', [
        scenePanel('cut11', [
          if (greet != null)
            Bubble(Speaker.mui, rb.f(greet['text']), expression: greet['expression'] ?? 'smile')
          else
            Bubble(Speaker.mui, rb.f(s.copy.dialogue('daily_push').text), expression: 'smile'),
          const Bubble(Speaker.guest, '오늘은 어떤 날이에요?'),
        ], caption: card?['title'] ?? '오늘의 한마디, ${t.keyword}'),
        closeUpPanel([
          if (card != null)
            for (final l in (card['lines'] as List).cast<String>()) Bubble(Speaker.mui, rb.f(l), expression: card['expression'] ?? t.expression)
          else
            Bubble(Speaker.mui, t.text, expression: t.expression),
        ]),
        if (close != null) closeUpPanel([Bubble(Speaker.mui, rb.f(close['text']), expression: close['expression'] ?? 'smile')]),
      ]),
      ('행운 부적', [
        paperPanel(Column(children: [
          for (final (k, v) in [
            ('오늘의 일진', '${t.ganji} (${t.tenGod}의 날)'),
            ('도움 되는 기운', '${elementPlain[t.helpful]} (${elementHanja[t.helpful]})'),
            if (lucky != null) ('행운의 색', '${lucky['color']}'),
            if (lucky != null) ('행운의 물건', '${lucky['item']}'),
            if (lucky != null) ('해 보면 좋은 일', '${lucky['action']}'),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 110, child: Text(k, style: const TextStyle(color: Palette.muted))),
                Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
              ]),
            ),
        ]), title: '오늘의 부적 종이'),
      ]),
      ('조심할 것', [
        closeUpPanel([
          const Bubble(Speaker.guest, '조심할 건 없어요?'),
          if (card?['caution'] != null) Bubble(Speaker.mui, rb.f(card!['caution']), expression: 'worry'),
          Bubble(Speaker.mui, '오늘은 ${t.cautionTime} 무렵에 서두르지 말고 한 번 더 살펴보세요.', expression: 'calm'),
        ]),
      ]),
    ];

    return DefaultTabController(
      length: pages.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${t.date.month}월 ${t.date.day}일 · ${t.ganji}'),
          bottom: TabBar(
            labelColor: Palette.red,
            indicatorColor: Palette.red,
            tabs: [for (final pg in pages) Tab(text: pg.$1)],
          ),
        ),
        body: PhoneFrame(
          child: TabBarView(children: [
            for (final pg in pages)
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                children: [
                  ...pg.$2,
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: onOpenYearly,
                    child: Text(yearlyOpen ? '이번 달 운세 보기 (제5화)' : '열두 달 미리 보기 (제5화)'),
                  ),
                  const Disclaimer(),
                ],
              ),
          ]),
        ),
      ),
    );
  }
}

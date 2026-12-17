import 'package:material_ui/material_ui.dart' hide Element;

import '../../content/reading.dart';
import '../../engine/constants.dart';
import '../theme.dart';
import '../widgets.dart';
import 'gate_input.dart';
import 'reading.dart';
import 'storybook.dart';

/// 오늘의 운세 재방문 화면 (컷 11)
class TodayScreen extends StatelessWidget {
  final String profileId;
  const TodayScreen({super.key, required this.profileId});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rb = builderFor(context, profileId);
    final t = rb.today(DateTime.now());
    final push = s.copy.dialogue('daily_push');
    final yearlyOpen = s.store.isOpen(profileId, ChapterKey.yearly, rb.year);
    return Scaffold(
      appBar: AppBar(title: Text('${t.date.month}월 ${t.date.day}일 오늘의 운세')),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            const SceneImage('cut11', aspect: 4 / 3),
            MuiSays(rb.f(push.text), expression: 'smile'),
            MuiSays(t.text, expression: t.expression),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Palette.line)),
              child: Column(children: [
                for (final (k, v) in [
                  ('오늘의 일진', '${t.ganji} (${t.tenGod}의 날)'),
                  ('도움 되는 기운', '${elementPlain[t.helpful]} (${elementHanja[t.helpful]})'),
                  ('조심할 때', t.cautionTime),
                  ('오늘의 한마디', t.keyword),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      Expanded(child: Text(k, style: const TextStyle(color: Palette.muted))),
                      Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => StorybookScreen(profileId: profileId, initial: ChapterKey.yearly.index))),
              child: Text(yearlyOpen ? '이번 달 운세 이어 읽기' : '${rb.year}년 열두 달 미리 보기'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingScreen(profileId: profileId))),
              child: const Text('내 사주 다시 보기'),
            ),
            const Disclaimer(),
          ],
        ),
      ),
    );
  }
}

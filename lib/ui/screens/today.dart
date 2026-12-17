import 'package:material_ui/material_ui.dart' hide Element;

import '../../content/episode.dart';
import '../../content/reading.dart';
import '../../engine/constants.dart';
import '../night.dart';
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

    const week = ['월', '화', '수', '목', '금', '토', '일'];
    final firstLine = card != null ? rb.f((card['lines'] as List).first as String) : t.text;
    final caution = card?['caution'] != null ? rb.f(card!['caution']) : '오늘은 ${t.cautionTime} 무렵에 서두르지 말고 한 번 더 살펴보세요.';
    return Scaffold(
      body: PhoneFrame(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const SafeArea(bottom: false, child: DancheongBand(height: 8)),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${t.date.year}년 ${t.date.month}월 ${t.date.day}일 ${week[t.date.weekday - 1]}요일',
                    style: const TextStyle(fontSize: 13, color: Palette.muted)),
                const NightTitle('오늘의 점괘', size: 30),
                const SizedBox(height: 16),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // 세로 점괘 부적: 오늘의 일진 + 한 단어
                  Container(
                    width: 82,
                    height: 330,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4A766),
                      border: Border.all(color: const Color(0xFF8A5A2B), width: 2),
                      boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 8, offset: Offset(0, 4))],
                    ),
                    padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
                    child: Column(children: [
                      Text(t.ganji.replaceAll('일', ''), style: const TextStyle(fontFamily: 'SongMyung', fontSize: 18, color: Color(0xFF7A2A16))),
                      Container(margin: const EdgeInsets.symmetric(vertical: 8), height: 2, width: 40, color: const Color(0xFF7A2A16)),
                      Expanded(
                        child: VerticalText(t.keyword,
                            style: const TextStyle(fontFamily: 'SongMyung', fontSize: 24, color: Color(0xFF7A2A16), height: 1.2)),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        ClipOval(
                          child: Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Palette.gold)),
                            child: Image.asset('assets/images/mui/${card?['expression'] ?? t.expression}.png', fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Image.asset('assets/images/mui/smile.png', fit: BoxFit.cover)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('무이의 한마디', style: TextStyle(fontFamily: 'SongMyung', fontSize: 17, color: Palette.gold)),
                      ]),
                      const SizedBox(height: 10),
                      SpeechBubble(Bubble(Speaker.mui, firstLine, expression: 'smile')),
                      const SizedBox(height: 8),
                      for (final (k, v) in [
                        ('오늘의 일진', '${t.ganji}'),
                        ('도움 되는 기운', '${elementPlain[t.helpful]}'),
                        if (lucky != null) ('행운의 색', '${lucky['color']}'),
                        if (lucky != null) ('행운의 물건', '${lucky['item']}'),
                        if (lucky != null) ('해 보면 좋은 일', '${lucky['action']}'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            SizedBox(width: 92, child: Text(k, style: const TextStyle(color: Palette.muted, fontSize: 13))),
                            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                          ]),
                        ),
                    ]),
                  ),
                ]),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(color: const Color(0xFF2A1416), border: Border.all(color: Palette.red)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(padding: EdgeInsets.only(top: 1), child: LineIcon(LineIconKind.warn, size: 20, color: Color(0xFFE2735E))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        const TextSpan(text: '조심할 것  ', style: TextStyle(color: Color(0xFFE2735E), fontWeight: FontWeight.w800)),
                        TextSpan(text: caution),
                      ]), style: const TextStyle(height: 1.6)),
                    ),
                  ]),
                ),
                const SizedBox(height: 24),
                const Text('무이의 오늘 이야기', style: TextStyle(fontFamily: 'SongMyung', fontSize: 20, color: Palette.gold)),
                const SizedBox(height: 10),
                scenePanel('cut11', [
                  if (greet != null)
                    Bubble(Speaker.mui, rb.f(greet['text']), expression: greet['expression'] ?? 'smile')
                  else
                    Bubble(Speaker.mui, rb.f(s.copy.dialogue('daily_push').text), expression: 'smile'),
                  const Bubble(Speaker.guest, '오늘은 어떤 날이에요?'),
                ], caption: card?['title'] ?? '오늘의 한마디, ${t.keyword}'),
                if (card != null && (card['lines'] as List).length > 1)
                  closeUpPanel([
                    for (final l in (card['lines'] as List).cast<String>().skip(1)) Bubble(Speaker.mui, rb.f(l), expression: card['expression'] ?? t.expression),
                  ]),
                if (close != null) closeUpPanel([Bubble(Speaker.mui, rb.f(close['text']), expression: close['expression'] ?? 'smile')]),
                OutlinedButton(
                  onPressed: onOpenYearly,
                  child: Text(yearlyOpen ? '이번 달 운세 보기 (제5화)' : '열두 달 미리 보기 (제5화)'),
                ),
                const Disclaimer(),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

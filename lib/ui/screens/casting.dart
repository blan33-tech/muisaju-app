import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../billing/backend.dart';
import '../../content/reading.dart';
import '../../engine/saju.dart';
import '../theme.dart';
import '../widgets.dart';
import 'gate_input.dart';
import 'reading.dart';

/// 사주 세우기 (컷 3 엽전 → 컷 4 오행 카드)
class CastingScreen extends StatefulWidget {
  final String profileId;
  const CastingScreen({super.key, required this.profileId});
  @override
  State<CastingScreen> createState() => _CastingScreenState();
}

class _CastingScreenState extends State<CastingScreen> {
  int step = 0; // 0 엽전, 1 카드, 2 완성
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 1400), (t) {
      if (!mounted) return;
      setState(() => step = (step + 1).clamp(0, 2));
      if (step == 2) t.cancel();
    });
    // 서버 동기화는 뒤에서 조용히 (실패해도 무시)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final s = AppScope.of(context);
      final p = s.store.byId(widget.profileId);
      if (p == null) return;
      if (await Backend.ensureSubject(s.store, p) != null) {
        await Backend.saveReading(p, calculateSaju(p.birth), targetYearOf(DateTime.now()));
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.store.byId(widget.profileId)!;
    final r = calculateSaju(p.birth);
    final calc = s.copy.dialogue('calculating', seed: step);
    return Scaffold(
      backgroundColor: Palette.night,
      appBar: AppBar(
        backgroundColor: Palette.night,
        foregroundColor: Palette.paper,
        title: Text('사주 세우기', style: serif.copyWith(color: Palette.paper, fontSize: 18)),
        actions: [
          if (step < 2) TextButton(onPressed: () => setState(() => step = 2), child: const Text('건너뛰기', style: TextStyle(color: Palette.line))),
        ],
      ),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: SceneImage(step == 0 ? 'cut03' : 'cut04', key: ValueKey(step == 0), aspect: 4 / 3),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(12)),
              child: MuiSays(step < 2 ? calc.text : '엽전이 떨어졌어요. 손님의 여덟 글자가 보이네요.',
                  expression: step < 2 ? 'calm' : 'surprise'),
            ),
            const SizedBox(height: 12),
            AnimatedOpacity(
              opacity: step >= 1 ? 1 : 0,
              duration: const Duration(milliseconds: 700),
              child: PillarTable(r),
            ),
            if (r.warnings.isNotEmpty && step == 2)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(r.warnings.join('\n'), style: const TextStyle(color: Palette.line, fontSize: 12.5, height: 1.6)),
              ),
            const SizedBox(height: 16),
            if (step == 2)
              FilledButton(
                onPressed: () => Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => ReadingScreen(profileId: widget.profileId))),
                child: const Text('무이의 풀이 듣기'),
              ),
          ],
        ),
      ),
    );
  }
}

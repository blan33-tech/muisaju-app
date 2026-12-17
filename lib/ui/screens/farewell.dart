import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets.dart';
import 'archive.dart';
import 'gate_input.dart';

/// 작별 · 알림 설정 (컷 14)
class FarewellScreen extends StatelessWidget {
  final bool settingsOnly;
  const FarewellScreen({super.key, this.settingsOnly = false});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final bye = s.copy.dialogue('farewell', seed: DateTime.now().day);
    return Scaffold(
      backgroundColor: settingsOnly ? Palette.paper : Palette.night,
      appBar: settingsOnly ? AppBar(title: const Text('아침 운세 알림')) : null,
      body: SafeArea(
        child: PhoneFrame(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (!settingsOnly) ...[
                const SceneImage('cut14'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(12)),
                  child: MuiSays('${bye.text} 내일 아침 마당에서 또 뵐까요?', expression: bye.expression, showName: true),
                ),
                const SizedBox(height: 12),
              ],
              const NotifyPicker(),
              const SizedBox(height: 16),
              if (!settingsOnly) ...[
                FilledButton(
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const GateScreen()), (_) => false),
                  child: const Text('인사하고 나가기'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Palette.paper),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArchiveScreen())),
                  child: const Text('보관함 둘러보기'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

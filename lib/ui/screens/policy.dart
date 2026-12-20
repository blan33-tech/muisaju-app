import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../night.dart';
import '../theme.dart';

/// 개인정보처리방침 (assets/legal/privacy.txt 를 그대로 보여 줌)
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  static Future<String> load() async {
    final raw = await rootBundle.loadString('assets/legal/privacy.txt');
    final email = AppConfig.supportEmail.isEmpty ? '(준비 중)' : AppConfig.supportEmail;
    return raw.replaceAll('%OFFICER%', AppConfig.privacyOfficer).replaceAll('%OWNER%', AppConfig.ownerName).replaceAll('%EMAIL%', email);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.paper,
      appBar: AppBar(title: const Text('개인정보처리방침')),
      body: NightBackground(
        child: FutureBuilder<String>(
          future: load(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final lines = snap.data!.split('\n');
            return SelectionArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                children: [
                  for (final l in lines)
                    if (l.startsWith('# '))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(l.substring(2), style: serif.copyWith(fontSize: 22, color: Palette.gold)),
                      )
                    else if (l.startsWith('## '))
                      Padding(
                        padding: const EdgeInsets.only(top: 18, bottom: 6),
                        child: Text(l.substring(3), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Palette.ink)),
                      )
                    else if (l.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(l, style: const TextStyle(fontSize: 14, height: 1.6, color: Palette.ink)),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

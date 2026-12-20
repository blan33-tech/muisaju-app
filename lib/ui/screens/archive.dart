import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/reading.dart';
import '../../data/notify.dart';
import '../night.dart';
import '../theme.dart';
import 'home.dart';
import '../widgets.dart';
import 'farewell.dart';
import 'gate_input.dart';
import 'policy.dart';
import '../../config.dart';

/// 두루마리 보관함 (컷 13)
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});
  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  bool busy = false;

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _restore() async {
    final s = AppScope.of(context);
    setState(() => busy = true);
    final n = await s.billing.restore(s.store, targetYearOf(DateTime.now()));
    if (!mounted) return;
    setState(() => busy = false);
    _snack(s.billing.isFake ? '개발용 결제 모드라 복원할 구매가 없어요.' : '열린 장 $n개를 확인했어요.');
  }

  Future<void> _export() async {
    final code = AppScope.of(context).store.exportProfiles();
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) _snack('프로필 코드를 복사했어요. 새 기기에서 "프로필 가져오기"에 붙여 넣어 주세요.');
  }

  Future<void> _import() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('프로필 가져오기'),
        content: TextField(controller: c, maxLines: 4, decoration: const InputDecoration(hintText: '복사해 둔 코드를 붙여 넣으세요')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('가져오기')),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    try {
      final n = await AppScope.of(context).store.importProfiles(code);
      _snack('손님 $n명을 가져왔어요.');
    } catch (_) {
      _snack('코드를 읽지 못했어요. 다시 복사해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final store = s.store;
    final year = targetYearOf(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('두루마리 보관함')),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            const SceneImage('cut13', aspect: 16 / 9),
            MuiSays(s.copy.dialogue('archive_saved').text, expression: 'smile'),
            const SizedBox(height: 8),
            for (final p in store.profiles)
              Card(
                elevation: 0,
                color: Palette.paper2,
                shape: const RoundedRectangleBorder(side: BorderSide(color: Palette.goldDim)),
                child: ListTile(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HomeShell(profileId: p.id))),
                  title: Text(p.name.isEmpty ? '손님' : p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      '${p.birth.year}. ${p.birth.month}. ${p.birth.day} ${p.birth.lunar ? '음력' : '양력'} · '
                      '${p.birth.hour == null ? '시간 모름' : '${p.birth.hour}:${p.birth.minute.toString().padLeft(2, '0')}'} · ${p.placeLabel}\n'
                      '${store.allOpen(p.id, year) ? '전체 풀이 열림' : '무료 풀이 · 전체 풀이는 1,900원'}',
                    ),
                    if (store.choicesOf(p.id)['epilogue_line'] case final line?)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                        decoration: BoxDecoration(color: Palette.wood, border: Border.all(color: Palette.goldDim)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('마음에 남은 한 줄 · ${store.choicesOf(p.id)['epilogue_label'] ?? ''}',
                              style: const TextStyle(color: Palette.gold, fontSize: 12, fontWeight: FontWeight.w800)),
                          Text(line, style: const TextStyle(fontSize: 13, height: 1.5, color: Palette.ink)),
                        ]),
                      ),
                  ]),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => InputScreen(editing: p)));
                      } else if (v == 'delete') {
                        await store.remove(p.id);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('정보 고치기')),
                      PopupMenuItem(value: 'delete', child: Text('지우기')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InputScreen())),
              icon: const LineIcon(LineIconKind.plus, size: 22),
              label: const Text('새 손님 사주 보기'),
            ),
            const SectionTitle('관리'),
            ListTile(
              leading: const LineIcon(LineIconKind.restore, size: 22),
              title: const Text('원스토어 구매 복원'),
              enabled: !busy,
              onTap: _restore,
            ),
            ListTile(leading: const LineIcon(LineIconKind.upload, size: 22), title: const Text('프로필 내보내기 (기기 바꿀 때)'), onTap: _export),
            ListTile(leading: const LineIcon(LineIconKind.download, size: 22), title: const Text('프로필 가져오기'), onTap: _import),
            ListTile(
              leading: const LineIcon(LineIconKind.bell, size: 22),
              title: const Text('아침 운세 알림 설정'),
              subtitle: Text(store.notifyHour == null ? '꺼짐' : '매일 오전 ${store.notifyHour}시'),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FarewellScreen(settingsOnly: true))),
            ),
            ListTile(
              leading: const LineIcon(LineIconKind.scroll, size: 22),
              title: const Text('개인정보처리방침'),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PolicyScreen())),
            ),
            if (AppConfig.supportEmail.isNotEmpty)
              ListTile(
                leading: const LineIcon(LineIconKind.warn, size: 22),
                title: const Text('문의·환불·기록 삭제 요청'),
                subtitle: Text(AppConfig.supportEmail),
                onTap: () {
                  Clipboard.setData(const ClipboardData(text: AppConfig.supportEmail));
                  _snack('이메일 주소를 복사했어요.');
                },
              ),
            const Disclaimer('결제 확인과 구매 복원을 위해 입력한 생년월일 등 풀이 정보와 결제 기록이 회원가입 없이 익명 번호로 서버에 저장돼요. 앱을 지우면 다른 기기에서 복원이 어려울 수 있으니 프로필 코드를 꼭 보관해 주세요.'),
          ],
        ),
      ),
    );
  }
}

/// 알림 시간 고르기 (작별 화면과 보관함에서 같이 씀)
class NotifyPicker extends StatelessWidget {
  const NotifyPicker({super.key});
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Palette.paper2, border: Border.all(color: Palette.goldDim)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('매일 아침 오늘의 운세 알림'),
          value: store.notifyHour != null,
          onChanged: (on) async {
            if (on) await DailyNotifier.requestPermission();
            await store.setNotifyHour(on ? 8 : null);
            await DailyNotifier.reschedule(store);
          },
        ),
        if (store.notifyHour != null)
          Wrap(spacing: 8, children: [
            for (final h in [7, 8, 9])
              ChoiceChip(
                label: Text('오전 $h:00'),
                selected: store.notifyHour == h,
                onSelected: (_) async {
                  await store.setNotifyHour(h);
                  await DailyNotifier.reschedule(store);
                },
              ),
          ]),
        const Text('인터넷 없이 기기 안에서 울리는 알림이에요.', style: TextStyle(fontSize: 12.5, color: Palette.muted)),
      ]),
    );
  }
}

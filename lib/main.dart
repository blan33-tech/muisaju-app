import 'package:material_ui/material_ui.dart';

import 'billing/backend.dart';
import 'billing/billing.dart';
import 'content/copy.dart';
import 'data/notify.dart';
import 'data/store.dart';
import 'ui/screens/gate_input.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final copy = await Copy.load();
  final store = await AppStore.load();
  // 서버는 결제 확인용. 실패해도 앱은 오프라인으로 돈다.
  await Backend.init();
  final billing = Billing.create();
  DailyNotifier.reschedule(store).catchError((_) {});
  runApp(AppScope(store: store, billing: billing, copy: copy, child: const MuiApp()));
}

class MuiApp extends StatelessWidget {
  const MuiApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '무이의 사주 신당',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        scrollBehavior: const AlwaysScrollbar(),
        home: const GateScreen(),
      );
}

/// 세로로 긴 화면마다 오른쪽에 스크롤 막대를 늘 보여 준다 (어디쯤인지, 어디가 끝인지 알 수 있게).
class AlwaysScrollbar extends MaterialScrollBehavior {
  const AlwaysScrollbar();
  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical) return child;
    return Scrollbar(
      controller: details.controller,
      thumbVisibility: true,
      interactive: true,
      thickness: 5,
      radius: const Radius.circular(4),
      child: child,
    );
  }
}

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
        home: const GateScreen(),
      );
}

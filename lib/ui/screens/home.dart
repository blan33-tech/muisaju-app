import 'package:material_ui/material_ui.dart';

import '../../content/reading.dart';
import '../theme.dart';
import 'archive.dart';
import 'today.dart';
import 'webtoon.dart';

/// 풀이를 본 뒤의 집: 웹툰 풀이 / 오늘의 운세 / 보관함 세 탭
class HomeShell extends StatefulWidget {
  final String profileId;
  final int initialTab;
  final ChapterKey? jumpTo;
  const HomeShell({super.key, required this.profileId, this.initialTab = 0, this.jumpTo});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int tab = widget.initialTab;
  final _webtoon = GlobalKey<WebtoonViewState>();

  void _openYearly() {
    setState(() => tab = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _webtoon.currentState?.jump(ChapterKey.yearly));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: tab, children: [
          WebtoonView(key: _webtoon, profileId: widget.profileId, jumpTo: widget.jumpTo),
          TodayScreen(profileId: widget.profileId, onOpenYearly: _openYearly),
          const ArchiveScreen(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          backgroundColor: Palette.paper2,
          indicatorColor: Palette.paper3,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories), label: '사주 풀이'),
            NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), selectedIcon: Icon(Icons.wb_sunny), label: '오늘의 운세'),
            NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: '보관함'),
          ],
        ),
      );
}

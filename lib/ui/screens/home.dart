import 'package:material_ui/material_ui.dart';

import '../../content/reading.dart';
import '../night.dart';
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
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(color: Palette.night, border: Border(top: BorderSide(color: Palette.line))),
          child: SafeArea(
            top: false,
            child: Row(children: [
              for (final (i, icon, label) in const [
                (0, LineIconKind.lantern, '사주 풀이'),
                (1, LineIconKind.flame, '오늘의 운세'),
                (2, LineIconKind.chest, '보관함'),
              ])
                Expanded(
                  child: Semantics(
                    selected: tab == i,
                    button: true,
                    child: InkWell(
                      onTap: () => setState(() => tab = i),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 9, 0, 11),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          LineIcon(icon, color: tab == i ? Palette.gold : const Color(0xFFA79F8F)),
                          const SizedBox(height: 3),
                          Text(label,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: tab == i ? Palette.gold : Palette.muted,
                                  fontWeight: tab == i ? FontWeight.w800 : FontWeight.w400)),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

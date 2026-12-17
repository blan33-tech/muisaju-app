import 'package:material_ui/material_ui.dart';

import 'night.dart';

/// 시안 B '밤의 신당' 팔레트: 밤 한지 바탕, 금빛 글자, 단청 붉은색.
/// 이름은 예전 그대로 두고(바탕=paper, 글자=ink) 값만 밤 색으로 바꿨다.
class Palette {
  static const ink = Color(0xFFEFE6D2); // 본문 글자
  static const ink2 = Color(0xFFD8CEB8);
  static const muted = Color(0xFFB5AB98); // 보조 글자
  static const line = Color(0xFF3A3D4A); // 가는 선
  static const paper = Color(0xFF16181F); // 바탕
  static const paper2 = Color(0xFF1F222B); // 한 단 밝은 면
  static const paper3 = Color(0xFF2A2D38); // 고른 칸
  static const red = Color(0xFFB3261E);
  static const redDark = Color(0xFF8A1C16);
  static const night = Color(0xFF0F1016);
  static const gold = Color(0xFFD9B45E);
  static const goldLight = Color(0xFFF1D58F);
  static const goldDim = Color(0xFF8A6D32);
  static const talisman = Color(0xFFE6C65D); // 부적 노랑
  static const talismanInk = Color(0xFF9C1F18); // 부적 붉은 글씨
  static const wood = Color(0xFF2A1D14); // 현판 나무
  static const bubbleInk = Color(0xFF16181F); // 흰 말풍선 안 글자
  static const dcGreen = Color(0xFF2E7D6B);
  static const dcRed = Color(0xFFC8402F);
  static const dcBlue = Color(0xFF2B5A9E);
}

/// 오행 색 (팔자표·그래프)
const Map<String, Color> elementColors = {
  'wood': Color(0xFF6FBF8A),
  'fire': Color(0xFFE2735E),
  'earth': Color(0xFFD9B45E),
  'metal': Color(0xFFE4E0D6),
  'water': Color(0xFF7FA6E0),
};

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'NanumGothic',
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.gold,
      brightness: Brightness.dark,
      primary: Palette.gold,
      onPrimary: Palette.paper,
      secondary: Palette.red,
      surface: Palette.paper,
      onSurface: Palette.ink,
      surfaceContainerHighest: Palette.paper3,
      outline: Palette.line,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: Palette.paper2,
    dividerColor: Palette.line,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Palette.gold,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'SongMyung', fontSize: 20, color: Palette.goldLight),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: Palette.gold,
      unselectedLabelColor: Palette.muted,
      indicatorColor: Palette.gold,
      dividerColor: Palette.line,
      labelStyle: TextStyle(fontFamily: 'NanumGothic', fontWeight: FontWeight.w800, fontSize: 14),
      unselectedLabelStyle: TextStyle(fontFamily: 'NanumGothic', fontSize: 14),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Palette.wood,
      contentTextStyle: TextStyle(color: Palette.goldLight, fontFamily: 'NanumGothic', height: 1.5),
      shape: RoundedRectangleBorder(side: BorderSide(color: Palette.gold, width: 1.5)),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Palette.paper2,
      shape: RoundedRectangleBorder(side: BorderSide(color: Palette.gold, width: 1.5)),
      titleTextStyle: TextStyle(fontFamily: 'SongMyung', fontSize: 20, color: Palette.goldLight),
      contentTextStyle: TextStyle(fontFamily: 'NanumGothic', fontSize: 15, color: Palette.ink, height: 1.6),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Palette.paper, shape: RoundedRectangleBorder()),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Palette.paper2,
      labelStyle: TextStyle(color: Palette.muted),
      hintStyle: TextStyle(color: Palette.muted),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: Palette.goldDim)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: Palette.gold, width: 2)),
      border: OutlineInputBorder(borderRadius: BorderRadius.zero),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Palette.paper2,
      selectedColor: Palette.wood,
      side: BorderSide(color: Palette.goldDim),
      labelStyle: TextStyle(color: Palette.ink, fontFamily: 'NanumGothic', fontSize: 13),
      shape: RoundedRectangleBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
        side: const WidgetStatePropertyAll(BorderSide(color: Palette.goldDim)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Palette.wood : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Palette.goldLight : Palette.ink),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Palette.gold : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Palette.paper),
      side: const BorderSide(color: Palette.gold, width: 1.5),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Palette.night),
    actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => const LineIcon(LineIconKind.back, size: 22)),
    iconTheme: const IconThemeData(color: Palette.gold),
    // 화면마다 밤 한지 바탕을 깐다 (Scaffold는 투명)
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: _NightTransitions(),
      TargetPlatform.iOS: _NightTransitions(),
      TargetPlatform.linux: _NightTransitions(),
      TargetPlatform.windows: _NightTransitions(),
      TargetPlatform.macOS: _NightTransitions(),
    }),
    popupMenuTheme: const PopupMenuThemeData(color: Palette.paper2, textStyle: TextStyle(color: Palette.ink)),
    listTileTheme: const ListTileThemeData(textColor: Palette.ink, iconColor: Palette.gold),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.red,
        foregroundColor: Palette.goldLight,
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, fontFamily: 'NanumGothic'),
        shape: const RoundedRectangleBorder(side: BorderSide(color: Palette.gold, width: 2)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.gold,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: Palette.gold, width: 1.5),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, fontFamily: 'NanumGothic'),
        shape: const RoundedRectangleBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Palette.muted, minimumSize: const Size(44, 44))),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(Palette.gold.withValues(alpha: 0.7)),
      trackVisibility: const WidgetStatePropertyAll(true),
      trackColor: WidgetStatePropertyAll(Palette.line.withValues(alpha: 0.35)),
      trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );
}

const serif = TextStyle(fontFamily: 'SongMyung', fontWeight: FontWeight.w400, color: Palette.goldLight);

class _NightTransitions extends PageTransitionsBuilder {
  const _NightTransitions();
  static const _inner = FadeForwardsPageTransitionsBuilder();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      _inner.buildTransitions(route, context, animation, secondaryAnimation, NightBackground(child: child));
}

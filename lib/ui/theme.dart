import 'package:material_ui/material_ui.dart';

/// 와이어프레임 팔레트: 먹색, 한지, 단청 붉은색
class Palette {
  static const ink = Color(0xFF1F1D1A);
  static const ink2 = Color(0xFF4E4840);
  static const muted = Color(0xFF5E5850);
  static const line = Color(0xFFCFC7B8);
  static const paper = Color(0xFFF3EFE6);
  static const paper2 = Color(0xFFE9E4D9);
  static const paper3 = Color(0xFFDDD6C8);
  static const red = Color(0xFFA8322A);
  static const redDark = Color(0xFF7E241E);
  static const night = Color(0xFF1F2A3A);
  static const gold = Color(0xFFC9A646);
}

/// 오행 색 (팔자표·그래프)
const Map<String, Color> elementColors = {
  'wood': Color(0xFF3F7D4E),
  'fire': Color(0xFFB5432F),
  'earth': Color(0xFFB08A3C),
  'metal': Color(0xFF8A8F98),
  'water': Color(0xFF2F4E7A),
};

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'NotoSansKR',
    colorScheme: ColorScheme.fromSeed(seedColor: Palette.red, primary: Palette.red, surface: Palette.paper),
    scaffoldBackgroundColor: Palette.paper,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.paper,
      foregroundColor: Palette.ink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'NotoSerifKR', fontSize: 18, color: Palette.ink, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.red,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'NotoSansKR'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.ink,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: Palette.line),
        textStyle: const TextStyle(fontSize: 15, fontFamily: 'NotoSansKR'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Palette.muted, minimumSize: const Size(44, 44))),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(Palette.red.withValues(alpha: 0.55)),
      trackVisibility: const WidgetStatePropertyAll(true),
      trackColor: WidgetStatePropertyAll(Palette.line.withValues(alpha: 0.35)),
      trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );
}

const serif = TextStyle(fontFamily: 'NotoSerifKR', fontWeight: FontWeight.w600, color: Palette.ink);

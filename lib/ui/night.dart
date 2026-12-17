// 시안 B '밤의 신당' 장식: 밤 한지 바탕, 단청 띠, 현판, 세로 부적, 봉인 도장, 손으로 그린 선 아이콘
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 앱 전체 바탕: 밤빛 한지 질감 (Scaffold는 투명)
class NightBackground extends StatelessWidget {
  final Widget child;
  const NightBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: Palette.paper,
          image: DecorationImage(
            image: AssetImage('assets/images/night.png'),
            repeat: ImageRepeat.repeat,
            scale: 2,
            opacity: 0.9,
          ),
        ),
        child: child,
      );
}

/// 단청 띠: 초록·빨강·흰·파랑·금이 되풀이되는 가는 띠
class DancheongBand extends StatelessWidget {
  final double height;
  const DancheongBand({super.key, this.height = 8});
  @override
  Widget build(BuildContext context) => SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _DancheongPainter()));
}

class _DancheongPainter extends CustomPainter {
  static const _pattern = <(Color, double)>[
    (Palette.dcGreen, 10),
    (Palette.dcRed, 4),
    (Palette.ink, 2),
    (Palette.dcBlue, 10),
    (Palette.gold, 4),
    (Palette.ink, 2),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    var x = 0.0;
    var i = 0;
    final p = Paint();
    while (x < size.width) {
      final (c, w) = _pattern[i % _pattern.length];
      p.color = c;
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      x += w;
      i++;
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// 현판: 짙은 나무 바탕 + 금 이중 테두리
class Hyeonpan extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  const Hyeonpan({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 14), this.onTap, this.color = Palette.wood});
  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: BoxDecoration(color: color, border: Border.all(color: Palette.gold, width: 2)),
      padding: const EdgeInsets.all(3),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Palette.goldDim, width: 1)),
        padding: padding,
        child: child,
      ),
    );
    if (onTap == null) return box;
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, child: box));
  }
}

/// 작은 금 딱지 (무료·열림 같은 표시)
class GoldTag extends StatelessWidget {
  final String text;
  final bool dark;
  const GoldTag(this.text, {super.key, this.dark = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        color: dark ? Palette.paper3 : Palette.gold,
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: dark ? Palette.gold : Palette.paper)),
      );
}

const _hanjaNum = ['一', '二', '三', '四', '五', '六', '七', '八', '九', '十'];
String hanjaNumber(int n) => n >= 1 && n <= 10 ? _hanjaNum[n - 1] : '$n';

/// 줄에 매달린 세로 부적 한 장 (第一話 + 세로 제목)
class Talisman extends StatelessWidget {
  final int number;
  final String title;
  final bool open;
  final VoidCallback? onTap;
  final double height;
  const Talisman({super.key, required this.number, required this.title, this.open = false, this.onTap, this.height = 186});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '제$number화 $title',
        child: GestureDetector(
          onTap: onTap,
          child: Column(children: [
            Container(width: 2, height: 16, color: Palette.muted),
            Container(
              height: height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Palette.talisman,
                border: Border.all(color: Palette.talismanInk, width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(children: [
                Text('第${hanjaNumber(number)}話', style: const TextStyle(fontFamily: 'SongMyung', fontSize: 14, color: Palette.talismanInk)),
                const SizedBox(height: 8),
                Expanded(child: VerticalText(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Palette.talismanInk, height: 1.15))),
                if (open) const Padding(padding: EdgeInsets.only(top: 4), child: SealStamp('開', size: 24)),
              ]),
            ),
          ]),
        ),
      );
}

/// 한글 세로쓰기: 글자를 한 줄에 하나씩 (빈칸은 조금 띄움)
class VerticalText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const VerticalText(this.text, {super.key, required this.style});
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final ch in text.characters)
            ch == ' ' ? const SizedBox(height: 8) : Text(ch, style: style),
        ]),
      );
}

/// 붉은 봉인 도장 (一 二 三 …)
class SealStamp extends StatelessWidget {
  final String text;
  final double size;
  final bool broken;
  const SealStamp(this.text, {super.key, this.size = 46, this.broken = false});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: broken ? Colors.transparent : Palette.red,
          border: Border.all(color: broken ? Palette.goldDim : Palette.redDark, width: size / 14),
          boxShadow: broken ? null : const [BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        alignment: Alignment.center,
        child: Container(
          width: size * 0.78,
          height: size * 0.78,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: broken ? Palette.goldDim : Palette.goldLight.withValues(alpha: 0.55), width: 1)),
          alignment: Alignment.center,
          child: Text(text, style: TextStyle(fontFamily: 'SongMyung', fontSize: size * 0.46, color: broken ? Palette.goldDim : Palette.goldLight, height: 1)),
        ),
      );
}

/// 밤 신당 제목: 송명체 금빛
class NightTitle extends StatelessWidget {
  final String text;
  final double size;
  const NightTitle(this.text, {super.key, this.size = 28});
  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(fontFamily: 'SongMyung', fontSize: size, color: Palette.gold, height: 1.2));
}

/// 손으로 그린 선 아이콘 (Material 아이콘 대신)
enum LineIconKind { lantern, flame, chest, chevron, back, lock, scroll, refresh, bell, plus, upload, download, restore, close, warn }

class LineIcon extends StatelessWidget {
  final LineIconKind kind;
  final double size;
  final Color color;
  const LineIcon(this.kind, {super.key, this.size = 24, this.color = Palette.gold});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _LinePainter(kind, color)));
}

class _LinePainter extends CustomPainter {
  final LineIconKind kind;
  final Color color;
  _LinePainter(this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path path() => Path();
    switch (kind) {
      case LineIconKind.lantern: // 등롱
        canvas.drawLine(const Offset(12, 3), const Offset(12, 5), p);
        canvas.drawPath(path()..moveTo(8, 5)..lineTo(16, 5)..lineTo(17, 8)..lineTo(17, 16)..lineTo(16, 19)..lineTo(8, 19)..lineTo(7, 16)..lineTo(7, 8)..close(), p);
        canvas.drawLine(const Offset(7, 10), const Offset(17, 10), p);
        canvas.drawLine(const Offset(7, 14), const Offset(17, 14), p);
        canvas.drawLine(const Offset(12, 19), const Offset(12, 21), p);
      case LineIconKind.flame: // 등잔불
        canvas.drawPath(path()..moveTo(12, 21)..cubicTo(9, 21, 7, 19, 7, 16)..cubicTo(7, 12, 12, 10, 12, 4)..cubicTo(12, 10, 17, 12, 17, 16)..cubicTo(17, 19, 15, 21, 12, 21), p);
        canvas.drawPath(path()..moveTo(12, 21)..cubicTo(10.8, 21, 10, 20, 10, 18.7)..cubicTo(10, 16.9, 12, 16, 12, 13.7)..cubicTo(12, 16, 14, 16.9, 14, 18.7)..cubicTo(14, 20, 13.2, 21, 12, 21), p);
      case LineIconKind.chest: // 반닫이
        canvas.drawRect(const Rect.fromLTRB(4, 8, 20, 20), p);
        canvas.drawPath(path()..moveTo(4, 8)..lineTo(7, 4)..lineTo(17, 4)..lineTo(20, 8), p);
        canvas.drawCircle(const Offset(12, 13), 1.6, p);
      case LineIconKind.chevron:
        canvas.drawPath(path()..moveTo(9, 5)..lineTo(16, 12)..lineTo(9, 19), p);
      case LineIconKind.back:
        canvas.drawPath(path()..moveTo(15, 5)..lineTo(8, 12)..lineTo(15, 19), p);
      case LineIconKind.lock: // 자물쇠
        canvas.drawRect(const Rect.fromLTRB(6, 11, 18, 20), p);
        canvas.drawPath(path()..moveTo(8.5, 11)..lineTo(8.5, 8)..arcToPoint(const Offset(15.5, 8), radius: const Radius.circular(3.5))..lineTo(15.5, 11), p);
        canvas.drawLine(const Offset(12, 14.5), const Offset(12, 16.5), p);
      case LineIconKind.scroll: // 두루마리
        canvas.drawRect(const Rect.fromLTRB(6, 5, 18, 19), p);
        canvas.drawLine(const Offset(4, 5), const Offset(20, 5), p);
        canvas.drawLine(const Offset(4, 19), const Offset(20, 19), p);
        canvas.drawLine(const Offset(9, 9), const Offset(15, 9), p);
        canvas.drawLine(const Offset(9, 12), const Offset(15, 12), p);
        canvas.drawLine(const Offset(9, 15), const Offset(13, 15), p);
      case LineIconKind.refresh: // 돌아가는 바람
        canvas.drawArc(const Rect.fromLTRB(5, 5, 19, 19), -math.pi * 0.25, math.pi * 1.6, false, p);
        canvas.drawPath(path()..moveTo(17.5, 3.5)..lineTo(17.8, 7.6)..lineTo(13.8, 7.2), p);
      case LineIconKind.bell: // 풍경
        canvas.drawLine(const Offset(12, 3), const Offset(12, 5), p);
        canvas.drawPath(path()..moveTo(7, 16)..lineTo(8, 8)..quadraticBezierTo(12, 4, 16, 8)..lineTo(17, 16)..close(), p);
        canvas.drawLine(const Offset(12, 16), const Offset(12, 19), p);
        canvas.drawPath(path()..moveTo(10, 19)..lineTo(14, 19)..lineTo(12, 22)..close(), p);
      case LineIconKind.plus:
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), p);
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), p);
      case LineIconKind.upload:
        canvas.drawPath(path()..moveTo(12, 16)..lineTo(12, 4)..moveTo(7, 9)..lineTo(12, 4)..lineTo(17, 9), p);
        canvas.drawLine(const Offset(5, 20), const Offset(19, 20), p);
      case LineIconKind.download:
        canvas.drawPath(path()..moveTo(12, 4)..lineTo(12, 16)..moveTo(7, 11)..lineTo(12, 16)..lineTo(17, 11), p);
        canvas.drawLine(const Offset(5, 20), const Offset(19, 20), p);
      case LineIconKind.restore: // 다시 받기 (화살 두른 상자)
        canvas.drawRect(const Rect.fromLTRB(6, 10, 18, 20), p);
        canvas.drawArc(const Rect.fromLTRB(8, 2, 16, 10), math.pi, math.pi, false, p);
        canvas.drawPath(path()..moveTo(14, 6)..lineTo(16, 6)..lineTo(16, 4), p);
      case LineIconKind.close:
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), p);
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), p);
      case LineIconKind.warn:
        canvas.drawPath(path()..moveTo(12, 4)..lineTo(21, 20)..lineTo(3, 20)..close(), p);
        canvas.drawLine(const Offset(12, 10), const Offset(12, 14), p);
        canvas.drawCircle(const Offset(12, 17), 0.4, p);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.kind != kind || old.color != color;
}

/// 금빛 뒤로 가기 (AppBar leading)
class NightBack extends StatelessWidget {
  const NightBack({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: '뒤로',
        onPressed: () => Navigator.maybePop(context),
        icon: const LineIcon(LineIconKind.back, size: 22),
      );
}

/// 결제로 열린 이야기의 시작 표시
class UnsealedTag extends StatelessWidget {
  const UnsealedTag({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const SealStamp('開', size: 30),
          const SizedBox(width: 8),
          const Text('봉인이 풀린 이야기', style: TextStyle(fontFamily: 'SongMyung', fontSize: 17, color: Palette.goldLight)),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 1, color: Palette.gold)),
        ]),
      );
}

/// 결제로 열린 컷: 왼쪽 금 띠
class UnsealedFrame extends StatelessWidget {
  final Widget child;
  const UnsealedFrame({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(left: 8),
        decoration: const BoxDecoration(border: Border(left: BorderSide(color: Palette.gold, width: 3))),
        child: child,
      );
}

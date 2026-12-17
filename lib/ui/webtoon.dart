// 웹툰 컷 그리기: 표지 컷, 장면 컷, 클로즈업 컷, 정보 컷, 봉인된 장면
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart' hide Element;

import '../content/episode.dart';
import '../content/reading.dart' show Block;
import 'theme.dart';

const double panelGap = 22;

/// 컷 테두리: 웹툰처럼 얇은 먹선 + 둥근 모서리
class PanelFrame extends StatelessWidget {
  final Widget child;
  final Color color;
  const PanelFrame({super.key, required this.child, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: panelGap),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Palette.ink, width: 1.4),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

/// 내레이션 상자 (컷 왼쪽 위)
class Caption extends StatelessWidget {
  final String text;
  const Caption(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Palette.night.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Palette.gold.withValues(alpha: 0.7)),
        ),
        child: Text(text, style: serif.copyWith(color: Palette.paper, fontSize: 14.5, height: 1.35)),
      );
}

/// 말풍선. 무이는 왼쪽 흰 풍선, 손님은 오른쪽 노란 풍선.
class SpeechBubble extends StatelessWidget {
  final Bubble b;
  final bool showName;
  const SpeechBubble(this.b, {super.key, this.showName = false});
  @override
  Widget build(BuildContext context) {
    final guest = b.who == Speaker.guest;
    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
      decoration: BoxDecoration(
        color: guest ? const Color(0xFFFFF4C9) : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(guest ? 18 : 4),
          topRight: Radius.circular(guest ? 4 : 18),
          bottomLeft: const Radius.circular(18),
          bottomRight: const Radius.circular(18),
        ),
        border: Border.all(color: Palette.ink, width: 1.2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (showName && !guest)
          const Text('무이', style: TextStyle(color: Palette.red, fontWeight: FontWeight.w700, fontSize: 12.5)),
        Text(b.text, style: TextStyle(fontSize: guest ? 14.5 : 15.5, height: 1.6)),
      ]),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(guest ? 56 : 0, 5, guest ? 0 : 36, 5),
      child: Align(alignment: guest ? Alignment.centerRight : Alignment.centerLeft, child: bubble),
    );
  }
}

/// 장 표지 컷
class TitlePanel extends StatelessWidget {
  final String scene, episode, title, teaser;
  const TitlePanel({super.key, required this.scene, required this.episode, required this.title, required this.teaser});
  @override
  Widget build(BuildContext context) => PanelFrame(
        color: Palette.night,
        child: Stack(children: [
          AspectRatio(aspectRatio: 4 / 5, child: _SceneFill(scene)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Palette.night.withValues(alpha: 0.2), Palette.night.withValues(alpha: 0.95)],
                  stops: const [0.4, 0.6, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: 18, right: 18, bottom: 18,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(episode, style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w700, letterSpacing: 2)),
              const SizedBox(height: 2),
              Text(title, style: serif.copyWith(color: Palette.paper, fontSize: 26, height: 1.25)),
              const SizedBox(height: 6),
              Text(teaser, style: const TextStyle(color: Palette.paper2, fontSize: 13.5, height: 1.55)),
            ]),
          ),
        ]),
      );
}

class _SceneFill extends StatelessWidget {
  final String scene;
  const _SceneFill(this.scene);
  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/scenes/$scene.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.3),
        semanticLabel: '무이 장면',
        errorBuilder: (_, _, _) => Image.asset('assets/images/scenes/cut09.jpg', fit: BoxFit.cover),
      );
}

/// 무이 클로즈업: 말하는 장면 그림(scenes/talk_*), 없으면 표정 시트 얼굴
class _CloseUp extends StatelessWidget {
  final String expression;
  final String? scene;
  const _CloseUp(this.expression, [this.scene]);
  @override
  Widget build(BuildContext context) {
    final face = _face();
    if (scene == null) return face;
    return AspectRatio(
      aspectRatio: 1.45,
      child: Image.asset(
        'assets/images/scenes/$scene.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.55),
        errorBuilder: (_, _, _) => face,
      ),
    );
  }

  Widget _face() => AspectRatio(
        aspectRatio: 2.2,
        child: Container(
          color: Palette.paper2,
          child: Image.asset(
            'assets/images/mui/$expression.png',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.45),
            errorBuilder: (_, _, _) => Image.asset('assets/images/mui/calm.png', fit: BoxFit.cover),
          ),
        ),
      );
}

/// 컷 하나 (장면·클로즈업·정보)
class PanelView extends StatelessWidget {
  final Panel p;
  final Widget Function(Panel p)? infoBuilder;
  const PanelView(this.p, {super.key, this.infoBuilder});

  @override
  Widget build(BuildContext context) {
    switch (p.kind) {
      case PanelKind.title:
        return const SizedBox.shrink(); // 표지는 화면에서 따로 그린다
      case PanelKind.choice:
        return ChoicePanel(p.info!);
      case PanelKind.info:
        return PanelFrame(
          color: const Color(0xFFFBF8F1),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Row(children: [
                Icon(Icons.description_outlined, size: 16, color: Palette.red),
                SizedBox(width: 4),
                Text('무이가 펼쳐 보인 종이', style: TextStyle(color: Palette.red, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 4),
              if (infoBuilder != null) infoBuilder!(p),
            ]),
          ),
        );
      case PanelKind.scene:
      case PanelKind.closeUp:
        final img = p.kind == PanelKind.scene
            ? AspectRatio(aspectRatio: 4 / 4.4, child: _SceneFill(p.scene!))
            : _CloseUp(p.expression, p.scene);
        return PanelFrame(
          color: p.kind == PanelKind.scene ? const Color(0xFFF7F3EA) : const Color(0xFFF1ECE1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Stack(children: [
              img,
              if (p.caption != null) Positioned(left: 10, top: 10, right: 60, child: Align(alignment: Alignment.topLeft, child: Caption(p.caption!))),
            ]),
            if (p.bubbles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (var i = 0; i < p.bubbles.length; i++) SpeechBubble(p.bubbles[i], showName: i == 0),
                ]),
              ),
          ]),
        );
    }
  }
}

/// 이어진 잠긴 컷 묶음: 흐린 그림 + 봉인 표시. 누르면 결제 안내.
class SealedPanels extends StatelessWidget {
  final List<Panel> panels;
  final VoidCallback onTap;
  const SealedPanels(this.panels, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final scene = panels.firstWhere((p) => p.scene != null, orElse: () => const Panel(PanelKind.scene, scene: 'cut12')).scene!;
    final bubbles = panels.fold<int>(0, (n, p) => n + p.bubbles.length);
    final captions = panels.map((p) => p.caption).whereType<String>().toList();
    return GestureDetector(
      onTap: onTap,
      child: PanelFrame(
        color: Palette.night,
        child: Stack(alignment: Alignment.center, children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 9, sigmaY: 9), child: _SceneFill(scene)),
          ),
          Positioned.fill(child: Container(color: Palette.night.withValues(alpha: 0.55))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline, color: Palette.gold, size: 26),
              const SizedBox(height: 6),
              Text('봉인된 장면 ${panels.length}컷 · 대사 $bubbles개',
                  style: serif.copyWith(color: Palette.paper, fontSize: 16)),
              if (captions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(captions.take(3).join(' · '),
                      textAlign: TextAlign.center, style: const TextStyle(color: Palette.paper2, fontSize: 12.5)),
                ),
              const SizedBox(height: 6),
              const Text('눌러서 봉인 풀기', style: TextStyle(color: Palette.gold, fontSize: 12.5)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// 장면 컷을 직접 짜서 넣을 때 쓰는 도우미 (프롤로그 등)
Widget scenePanel(String scene, List<Bubble> bubbles, {String? caption}) =>
    PanelView(Panel(PanelKind.scene, scene: scene, caption: caption, bubbles: bubbles));

final _prologueTalk = TalkPicker(1);

Widget closeUpPanel(List<Bubble> bubbles, {String? caption}) => PanelView(Panel(PanelKind.closeUp,
    scene: _prologueTalk.pick(bubbles.isEmpty ? 'calm' : bubbles.first.expression), caption: caption, bubbles: bubbles));

/// 표·그래프 같은 위젯을 종이 컷에 담는다
Widget paperPanel(Widget child, {String title = '무이가 펼쳐 보인 종이'}) => PanelFrame(
      color: const Color(0xFFFBF8F1),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.description_outlined, size: 16, color: Palette.red),
            const SizedBox(width: 4),
            Text(title, style: const TextStyle(color: Palette.red, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          child,
        ]),
      ),
    );

/// 화(장) 사이의 구분 표시
class EpisodeDivider extends StatelessWidget {
  final String text;
  const EpisodeDivider(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: panelGap),
        child: Row(children: [
          const Expanded(child: Divider(color: Palette.line)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text(text, style: const TextStyle(color: Palette.muted, fontSize: 12.5))),
          const Expanded(child: Divider(color: Palette.line)),
        ]),
      );
}

/// 선택지를 고르면 어디에 저장할지 (풀이 화면이 감싼다)
class ChoiceScope extends InheritedWidget {
  final void Function(String key, String id) onPick;
  const ChoiceScope({super.key, required this.onPick, required super.child});
  static ChoiceScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ChoiceScope>();
  @override
  bool updateShouldNotify(ChoiceScope old) => false;
}

/// 손님이 버튼으로 답하는 컷. 고르기 전엔 무이의 질문 + 버튼, 고른 뒤엔 손님 답 + 무이 반응.
class ChoicePanel extends StatelessWidget {
  final Block b;
  final void Function(String id)? onPick;
  const ChoicePanel(this.b, {super.key, this.onPick});

  @override
  Widget build(BuildContext context) {
    final pick = onPick ?? (String id) => ChoiceScope.maybeOf(context)?.onPick(b.choiceKey!, id);
    final chosen = b.pickedOpt;
    final skipped = b.picked == 'skip';
    final hasAsk = b.text.isNotEmpty;
    final bubbles = <Bubble>[
      if (hasAsk) Bubble(Speaker.mui, b.text, expression: 'smile'),
      if (chosen != null) ...[
        Bubble(Speaker.guest, chosen.label),
        for (final t in splitForBubbles(chosen.reply, max: 110)) Bubble(Speaker.mui, t, expression: 'smile'),
      ],
    ];
    if (skipped && !hasAsk) return const SizedBox.shrink();
    return PanelFrame(
      color: const Color(0xFFF1ECE1),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (hasAsk)
          Stack(children: [
            _CloseUp('smile', 'talk_lean'),
            const Positioned(left: 10, top: 10, child: Caption('무이의 질문')),
          ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!hasAsk && chosen == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text('손님 이야기 같나요?', style: TextStyle(color: Palette.red, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            for (var i = 0; i < bubbles.length; i++) SpeechBubble(bubbles[i], showName: i == 0 && bubbles[i].who == Speaker.mui),
            if (chosen == null && !skipped) ...[
              const SizedBox(height: 6),
              for (final o in b.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFF4C9),
                      foregroundColor: Palette.ink,
                      side: const BorderSide(color: Palette.ink, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      alignment: Alignment.centerLeft,
                    ),
                    onPressed: () => pick(o.id),
                    child: Text(o.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => pick('skip'),
                  child: const Text('건너뛰기', style: TextStyle(color: Palette.muted, fontSize: 13)),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

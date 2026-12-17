import 'package:material_ui/material_ui.dart' hide Element;

import '../billing/billing.dart';
import '../content/copy.dart';
import '../content/reading.dart';
import '../data/store.dart';
import '../engine/constants.dart';
import '../engine/saju.dart';
import 'theme.dart';

/// 앱 전역 의존성
class AppScope extends InheritedNotifier<AppStore> {
  final Billing billing;
  final Copy copy;
  const AppScope({super.key, required AppStore store, required this.billing, required this.copy, required super.child})
      : super(notifier: store);

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;
  AppStore get store => notifier!;
}

/// 장면 컷 (제미나이 그림). 같은 이름의 파일을 바꾸면 그림이 바뀐다.
class SceneImage extends StatelessWidget {
  final String cut; // 'cut01' ...
  final double aspect;
  const SceneImage(this.cut, {super.key, this.aspect = 3 / 4});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: aspect,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset('assets/images/scenes/$cut.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -0.35), semanticLabel: '무이 장면'),
        ),
      );
}

/// 무이 얼굴 + 말풍선
class MuiSays extends StatelessWidget {
  final String text;
  final String expression;
  final bool showName;
  const MuiSays(this.text, {super.key, this.expression = 'calm', this.showName = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipOval(
              child: Container(
                width: 48,
                height: 48,
                color: Palette.paper2,
                child: Image.asset('assets/images/mui/$expression.png', fit: BoxFit.cover, semanticLabel: '무이',
                    errorBuilder: (_, _, _) => Image.asset('assets/images/mui/calm.png')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(14), bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14),
                    topLeft: Radius.circular(4),
                  ),
                  border: Border.all(color: Palette.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showName) const Text('무이', style: TextStyle(color: Palette.red, fontWeight: FontWeight.w700, fontSize: 13)),
                    Text(text, style: const TextStyle(fontSize: 15.5, height: 1.6)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(text, style: serif.copyWith(fontSize: 19)),
      );
}

class Disclaimer extends StatelessWidget {
  final String text;
  const Disclaimer([this.text = '사주풀이는 재미와 참고를 위한 것이에요. 건강·투자·법률 판단에는 쓰지 마세요.', Key? key]) : super(key: key);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: Palette.muted)),
      );
}

Color elementColor(Element e) => elementColors[e.name]!;

/// 팔자표: 시 일 월 년 (오른쪽에서 왼쪽으로 읽는 전통 순서)
class PillarTable extends StatelessWidget {
  final SajuResult r;
  const PillarTable(this.r, {super.key});

  @override
  Widget build(BuildContext context) {
    final cols = [('시주', r.hour), ('일주', r.day), ('월주', r.month), ('연주', r.year)];
    Widget cell(String hanja, String ko, Element e, String sub, {bool me = false}) => Container(
          margin: const EdgeInsets.all(3),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: elementColor(e),
            borderRadius: BorderRadius.circular(8),
            border: me ? Border.all(color: Palette.gold, width: 3) : null,
          ),
          child: Column(children: [
            Text(hanja, style: const TextStyle(fontFamily: 'NotoSerifKR', fontSize: 28, color: Colors.white, height: 1.2)),
            Text('$ko · ${elementKo[e]}', style: const TextStyle(fontSize: 12, color: Colors.white)),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: Color(0xFFF3EFE6))),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Palette.line)),
      child: Row(
        children: [
          for (final (label, p) in cols)
            Expanded(
              child: Column(children: [
                Text(label, style: const TextStyle(fontSize: 12.5, color: Palette.muted)),
                if (p == null) ...[
                  Container(
                    margin: const EdgeInsets.all(3),
                    height: 156,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Palette.paper2, borderRadius: BorderRadius.circular(8)),
                    child: const Text('시간\n모름', textAlign: TextAlign.center, style: TextStyle(color: Palette.muted)),
                  ),
                ] else ...[
                  cell(stemHanja[p.stem], stemKo[p.stem], stemElement[p.stem], p.stemTenGod ?? '나 (일간)',
                      me: identical(p, r.day)),
                  cell(branchHanja[p.branch], branchKo[p.branch], branchElement[p.branch], p.branchTenGod),
                ],
              ]),
            ),
        ],
      ),
    );
  }
}

/// 오행 막대 그래프 (지장간 가중 비율)
class ElementBars extends StatelessWidget {
  final SajuResult r;
  const ElementBars(this.r, {super.key});

  @override
  Widget build(BuildContext context) {
    final maxP = r.percent.values.reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final e in elements)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 72, child: Text('${elementKo[e]}(${elementPlain[e]})', style: const TextStyle(fontSize: 14))),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Stack(children: [
                    Container(height: 18, decoration: BoxDecoration(color: Palette.paper2, borderRadius: BorderRadius.circular(9))),
                    Container(
                      height: 18,
                      width: maxP == 0 ? 0 : c.maxWidth * (r.percent[e]! / maxP).clamp(0.02, 1.0),
                      decoration: BoxDecoration(color: elementColor(e), borderRadius: BorderRadius.circular(9)),
                    ),
                  ]),
                ),
              ),
              SizedBox(
                width: 76,
                child: Text('${r.count[e]}글자 ${r.percent[e]!.round()}%',
                    textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, color: Palette.ink2)),
              ),
            ]),
          ),
      ],
    );
  }
}

/// 이야기책 블록 하나 그리기 (잠긴 블록은 흐리게 가린 미리보기)
class BlockView extends StatelessWidget {
  final Block b;
  final bool open;
  const BlockView(this.b, {super.key, required this.open});

  @override
  Widget build(BuildContext context) {
    if (b.locked && !open) return const SizedBox.shrink();
    switch (b.kind) {
      case BlockKind.dialogue:
        return MuiSays(b.text, expression: b.expression);
      case BlockKind.heading:
        return SectionTitle(b.text);
      case BlockKind.paragraph:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(b.text, style: const TextStyle(fontSize: 15.5, height: 1.75)),
        );
      case BlockKind.example:
        return _Card(title: '예를 들면', text: b.text, color: Palette.paper2);
      case BlockKind.advice:
        return _Card(title: '무이의 한마디', text: b.text, color: const Color(0xFFF6E7E3));
      case BlockKind.note:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(b.text, style: const TextStyle(fontSize: 12.5, color: Palette.muted)),
        );
      case BlockKind.facts:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Palette.line)),
          child: Column(children: [
            for (final (k, v) in b.facts)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(children: [
                  Expanded(child: Text(k, style: const TextStyle(color: Palette.muted))),
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
          ]),
        );
      case BlockKind.months:
        return MonthGrid(months: b.months, open: open);
    }
  }
}

class _Card extends StatelessWidget {
  final String title, text;
  final Color color;
  const _Card({required this.title, required this.text, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Palette.red, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 15, height: 1.7)),
        ]),
      );
}

/// 1년 운세 달력: 한 단어는 무료, 달마다 풀이·표시는 유료
class MonthGrid extends StatefulWidget {
  final List<MonthInfo> months;
  final bool open;
  const MonthGrid({super.key, required this.months, required this.open});
  @override
  State<MonthGrid> createState() => _MonthGridState();
}

class _MonthGridState extends State<MonthGrid> {
  int? sel;
  @override
  Widget build(BuildContext context) {
    final nowMonth = DateTime.now().month;
    final m = sel == null ? null : widget.months[sel!];
    return Column(children: [
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.05,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: [
          for (final x in widget.months)
            Material(
              color: sel == x.index ? Palette.paper3 : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: x.solarMonth == nowMonth ? Palette.red : Palette.line, width: x.solarMonth == nowMonth ? 2 : 1),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => sel = x.index),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${x.solarMonth}월', style: const TextStyle(fontSize: 13, color: Palette.muted)),
                    Text(x.keyword, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    if (widget.open && x.mark != null)
                      Text(x.mark == 'good' ? '◎' : '△',
                          style: TextStyle(color: x.mark == 'good' ? Palette.red : Palette.muted, fontSize: 13)),
                  ]),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (m != null)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Palette.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${m.solarMonth}월 무렵 · ${m.ganji} · ${m.tenGod}', style: serif.copyWith(fontSize: 16)),
            const SizedBox(height: 6),
            if (widget.open) ...[
              Text(m.text, style: const TextStyle(height: 1.7)),
              if (m.markNote != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                      '${m.mark == 'good' ? '◎ 힘이 실리는 달' : '△ 쉬어 갈 달'}: ${m.markNote}',
                      style: TextStyle(color: m.mark == 'good' ? Palette.red : Palette.muted, height: 1.6)),
                ),
            ] else
              const Text('이달의 풀이와 힘이 실리는 달·쉬어 갈 달 표시는 봉인을 풀면 보여요.', style: TextStyle(color: Palette.muted)),
          ]),
        ),
      if (widget.open)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('◎ 힘이 실리는 달  △ 쉬어 갈 달 · 달은 절기(입춘~) 기준이라 양력 초순과 조금 어긋나요.',
              style: TextStyle(fontSize: 12, color: Palette.muted)),
        ),
    ]);
  }
}

/// 장 하나의 봉인 상자 (가격 버튼 포함)
class SealBox extends StatelessWidget {
  final Chapter chapter;
  final String price;
  final String bundlePrice;
  final int lockedCount;
  final int openedCount;
  final VoidCallback onBuyOne;
  final VoidCallback onBuyAll;
  final bool busy;
  const SealBox({
    super.key, required this.chapter, required this.price, required this.bundlePrice, required this.lockedCount,
    required this.openedCount, required this.onBuyOne, required this.onBuyAll, this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final cheaperSingles = lockedCount * chapterPriceKrw < bundlePriceKrw;
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.night,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.lock_outline, color: Palette.gold, size: 20),
          const SizedBox(width: 6),
          Text('봉인된 이야기 ${chapter.blocks.where((b) => b.locked).length}군데', style: serif.copyWith(color: Palette.paper, fontSize: 16)),
        ]),
        const SizedBox(height: 8),
        Text(chapter.teaser, style: const TextStyle(color: Palette.paper, height: 1.6)),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: busy ? null : onBuyOne,
          child: Text('이 장만 열기 · $price'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: busy ? null : onBuyAll,
          style: OutlinedButton.styleFrom(foregroundColor: Palette.paper, side: const BorderSide(color: Palette.gold)),
          child: Text('다섯 장 모두 열기 · $bundlePrice'),
        ),
        if (openedCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              cheaperSingles
                  ? '이미 $openedCount장을 여셨어요. 남은 $lockedCount장은 따로 여는 게 더 싸요 (${won(lockedCount * chapterPriceKrw)}).'
                  : '이미 연 장이 있어도 묶음은 $bundlePrice 그대로예요.',
              style: const TextStyle(color: Palette.line, fontSize: 12.5),
            ),
          ),
        const SizedBox(height: 6),
        const Text('한 번 열면 보관함에서 언제든 다시 볼 수 있어요. 1년 운세는 그해 것만 열려요.',
            style: TextStyle(color: Palette.line, fontSize: 12)),
      ]),
    );
  }
}

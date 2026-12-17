import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:muisaju/content/copy.dart';
import 'package:muisaju/content/reading.dart';
import 'package:muisaju/engine/saju.dart';

void main() {
  setUpAll(() {
    final extra = jsonDecode(File('assets/copy/mui_extra.json').readAsStringSync()) as Map<String, dynamic>;
    mergeInto(extra, jsonDecode(File('assets/copy/mui_extra_plus.json').readAsStringSync()) as Map<String, dynamic>);
    Copy.setForTest(Copy(jsonDecode(File('assets/copy/yeonhwa_copy.json').readAsStringSync()), extra));
  });

  test('무작위 2천 명: 다섯 장이 모두 만들어지고 자리 표시가 남지 않는다', () {
    final r = Random(7);
    final names = ['김하늘', '이도윤', '박서연', '손님', '', '최민준', '정지우'];
    for (var i = 0; i < 2000; i++) {
      final s = calculateSaju(BirthInput(
        year: 1930 + r.nextInt(90), month: 1 + r.nextInt(12), day: 1 + r.nextInt(28),
        hour: r.nextBool() ? r.nextInt(24) : null, minute: r.nextInt(60),
        gender: r.nextBool() ? Gender.male : Gender.female,
      ));
      // 선택지: 처음 만든 풀이에서 질문을 찾아 아무 답이나 고른 뒤 다시 만든다
      final rb0 = ReadingBuilder(Copy.instance, s, name: names[i % names.length], year: 2027);
      final asks = [
        for (final ch in rb0.chapters()) ...ch.blocks.where((b) => b.kind == BlockKind.choice),
        rb0.visitChoice()!, rb0.epilogueChoice()!,
      ];
      final picks = <String, String>{};
      for (final q in asks) {
        expect(q.options.length, inInclusiveRange(2, 4), reason: q.choiceKey);
        picks[q.choiceKey!] = q.options[r.nextInt(q.options.length)].id;
      }
      final rb = ReadingBuilder(Copy.instance, s, name: names[i % names.length], year: 2027, picks: picks);
      final chs = rb.chapters();
      final choiceTexts = <String>[
        for (final q in [for (final ch in chs) ...ch.blocks.where((b) => b.kind == BlockKind.choice), rb.visitChoice()!, rb.epilogueChoice()!])
          for (final o in q.options) '${q.text}${o.label}${o.reply}',
        rb.focusClose() ?? '',
      ];
      for (final t in choiceTexts) {
        expect(t.contains(RegExp(r'\{[a-z_]+\}')), isFalse, reason: t);
      }
      expect(chs.length, 5);
      final texts = <String>[
        for (final ch in chs) ...[ch.title, ch.recap, ch.exampleLine, ch.teaser,
          for (final bl in ch.blocks) ...[bl.text, for (final f in bl.facts) '${f.$1}${f.$2}', for (final m in bl.months) m.text + m.keyword + (m.markNote ?? '')]],
        ...rb.free().shortVersion,
        rb.free().yongsinText,
        for (final l in rb.summaryPanels(allPaid: false)) l.text,
        rb.today(DateTime(2026, 12, 16)).text,
        for (final m in rb.months()) ...[m.detail ?? '', ...m.doList, m.dont ?? '', m.ageTip ?? ''],
        if (rb.daeunStory(DateTime(2026, 12, 17)) case final d?) ...[...d.lines, d.example ?? '', ...d.transition],
        rb.threeGifts().strength, rb.threeGifts().caution, rb.threeGifts().yearNote,
      ];
      for (final t in texts) {
        expect(t.contains(RegExp(r'\{[a-z_]+\}')), isFalse, reason: t);
      }
      for (final ch in chs) {
        expect(ch.blocks.any((b) => b.locked) || ch.key == ChapterKey.name, isTrue, reason: '${ch.key} 유료 부분 없음');
        expect(ch.blocks.any((b) => !b.locked), isTrue);
      }
      expect(rb.months().length, 12);
    }
  });

  test('발음오행: 김(ㄱ)=목, 하(ㅎ)=토, 늘(ㄴ)=화, 민(ㅁ)=수, 수(ㅅ)=금', () {
    expect(ReadingBuilder.soundElement('김')!.name, 'wood');
    expect(ReadingBuilder.soundElement('하')!.name, 'earth');
    expect(ReadingBuilder.soundElement('늘')!.name, 'fire');
    expect(ReadingBuilder.soundElement('민')!.name, 'water');
    expect(ReadingBuilder.soundElement('수')!.name, 'metal');
  });
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../content/copy.dart';
import '../../data/store.dart';
import '../../engine/calendar.dart';
import '../../engine/constants.dart';
import '../../engine/saju.dart';
import '../night.dart';
import '../theme.dart';
import 'home.dart';
import '../widgets.dart';
import 'archive.dart';
import 'casting.dart';

/// 입장 · 신당 대문 (컷 1)
class GateScreen extends StatelessWidget {
  const GateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final store = s.store;
    final me = store.profiles.isEmpty ? null : store.profiles.last;
    final seed = Random().nextInt(100);
    final line = me == null ? s.copy.dialogue('greeting_first', seed: seed) : s.copy.dialogue('greeting_return', seed: seed);
    final name = (me?.name.trim().isEmpty ?? true) ? '손님' : me!.name.trim();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Stack(children: [
                  const SceneImage('cut01'),
                  const Positioned(left: 0, right: 0, bottom: 0, child: DancheongBand(height: 10)),
                ]),
                const SizedBox(height: 16),
                const Center(child: NightTitle('무이의 사주 신당', size: 32)),
                const SizedBox(height: 4),
                const Center(child: Text('등불이 켜진 밤, 여덟 글자를 펼쳐 드려요', style: TextStyle(color: Palette.muted, fontSize: 13))),
                const SizedBox(height: 12),
                MuiSays(fill(line.text, {'name': name}), expression: line.expression, showName: true),
                const SizedBox(height: 16),
                if (me != null) ...[
                  FilledButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HomeShell(profileId: me.id, initialTab: 1))),
                    child: Text('$name님 오늘의 운세'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: Palette.gold),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HomeShell(profileId: me.id))),
                    child: const Text('내 사주 다시 보기'),
                  ),
                ] else
                  FilledButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InputScreen())),
                    child: const Text('신당에 들어가기'),
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Palette.gold),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArchiveScreen())),
                  child: Text(me == null ? '전에 받은 풀이 보기 (보관함)' : '보관함 · 다른 손님 사주 보기'),
                ),
                const Disclaimer('사주풀이는 재미와 참고를 위한 것이에요.'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 화면 폭을 휴대폰 크기로 묶어 주는 틀 (웹 미리보기용)
class PhoneFrame extends StatelessWidget {
  final Widget child;
  const PhoneFrame({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: child),
  );
}

/// 정보 입력 (컷 2)
class InputScreen extends StatefulWidget {
  final Profile? editing;
  const InputScreen({super.key, this.editing});
  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  final _name = TextEditingController();
  Gender gender = Gender.female;
  bool lunar = false;
  bool leap = false;
  int year = 1995, month = 1, day = 1;
  int hour = 7, minute = 30;
  bool unknownHour = false;
  int region = 0;
  int? city;
  bool agreed = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final p = widget.editing;
    if (p != null) {
      final b = p.birth;
      _name.text = p.name;
      gender = b.gender;
      lunar = b.lunar;
      leap = b.isLeapMonth;
      year = b.year;
      month = b.month;
      day = b.day;
      unknownHour = b.hour == null;
      hour = b.hour ?? 7;
      minute = b.minute;
      final (r0, c0) = parseBirthPlace(p.placeLabel);
      region = r0;
      city = c0;
      agreed = true;
    }
  }

  int get maxDay {
    if (!lunar) return DateTime.utc(year, month + 1, 0).day;
    return lunarToJdn(LunarDate(year, month, 30, isLeapMonth: leap && leapAvailable)) == null ? 29 : 30;
  }

  bool get leapAvailable => lunar && leapMonthOf(year) == month;

  Widget _drop<T>(String label, T value, List<(T, String)> items, ValueChanged<T> on) => Expanded(
    child: DropdownButtonFormField<T>(
      key: ValueKey('$label$value${items.length}'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
      items: [for (final (v, t) in items) DropdownMenuItem(value: v, child: Text(t))],
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      onChanged: (v) => setState(() {
        FocusManager.instance.primaryFocus?.unfocus();
        on(v as T);
      }),
    ),
  );

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!agreed) {
      setState(() => error = '아래 확인란에 체크해 주세요.');
      return;
    }
    if (day > maxDay) day = maxDay;
    final birth = BirthInput(
      lunar: lunar,
      year: year,
      month: month,
      day: day,
      isLeapMonth: leapAvailable && leap,
      hour: unknownHour ? null : hour,
      minute: unknownHour ? 0 : minute,
      gender: gender,
      longitude: birthPlaceLongitude(region, city),
    );
    try {
      calculateSaju(birth);
    } catch (e) {
      setState(() => error = '날짜를 다시 확인해 주세요.');
      return;
    }
    // 확인 단계: "1990년생 여성 손님, 맞으시지요?"
    final ok = await _confirm(calculateSaju(birth));
    if (ok != true || !mounted) return;
    final store = AppScope.of(context).store;
    final p = widget.editing ?? Profile(id: Profile.newId(), name: '', birth: birth, placeLabel: '', createdAt: DateTime.now());
    p
      ..name = _name.text.trim()
      ..birth = birth
      ..placeLabel = birthPlaceLabel(region, city);
    if (widget.editing != null) p.remoteId = null;
    store.upsert(p);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => CastingScreen(profileId: p.id)));
  }

  Future<bool?> _confirm(SajuResult r) {
    final cs = AppScope.of(context).copy.base['confirm_step'] as Map<String, dynamic>?;
    final sd = r.solarDate;
    final v = {
      'birth_year': '${sd.year}',
      'birth_month': '${sd.month}',
      'birth_day': '${sd.day}',
      'gender_word': gender == Gender.male ? '남성' : '여성',
      'name': _name.text.trim().isEmpty ? '손님' : _name.text.trim(),
    };
    final asks = (cs?['ask'] as List?) ?? const [];
    final ask = asks.isEmpty
        ? '${sd.year}년 ${sd.month}월 ${sd.day}일, ${v['gender_word']} 손님, 맞으시지요?'
        : fill((asks[sd.day % asks.length] as Map)['text'] as String, v);
    final edit = ((cs?['edit'] as List?)?.firstOrNull as Map?)?['text'] as String?;
    final timeText = unknownHour ? '태어난 시각 모름' : '$hour시 ${minute.toString().padLeft(2, '0')}분';
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('무이가 확인해요'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MuiSays(ask, expression: 'calm'),
          const SizedBox(height: 8),
          Text(
            '${lunar ? '음력 $year.$month.$day${leapAvailable && leap ? '(윤달)' : ''} → 양력 ' : '양력 '}${sd.year}.${sd.month}.${sd.day}'
            ' · $timeText · ${birthPlaceLabel(region, city)}',
            style: const TextStyle(fontSize: 13, color: Palette.muted),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx, false);
              if (edit != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(edit)));
            },
            child: const Text('고칠게요'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('네, 맞아요')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppScope.of(context).copy;
    final ask = copy.dialogue('ask_birth');
    final now = DateTime.now().year;
    if (day > maxDay) day = maxDay;
    return Scaffold(
      appBar: AppBar(title: const Text('손님 정보')),
      // 빈 곳을 누르거나 화면을 밀면 키보드를 닫는다
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: PhoneFrame(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              const SceneImage('cut02', aspect: 16 / 9),
              MuiSays(ask.text, expression: ask.expression),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                maxLength: 10,
                textInputAction: TextInputAction.done,
                onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                decoration: const InputDecoration(labelText: '이름 또는 별명 (한글이면 이름 풀이에 쓰여요)', border: OutlineInputBorder()),
              ),
              const Text('성별', style: TextStyle(color: Palette.muted)),
              const SizedBox(height: 6),
              SegmentedButton<Gender>(
                segments: const [
                  ButtonSegment(value: Gender.female, label: Text('여성')),
                  ButtonSegment(value: Gender.male, label: Text('남성')),
                ],
                selected: {gender},
                onSelectionChanged: (s) => setState(() => gender = s.first),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('양력')),
                  ButtonSegment(value: true, label: Text('음력')),
                ],
                selected: {lunar},
                onSelectionChanged: (s) => setState(() => lunar = s.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _drop<int>('년', year, [for (var y = now; y >= 1900; y--) (y, '$y')], (v) => year = v),
                  const SizedBox(width: 8),
                  _drop<int>('월', month, [for (var m = 1; m <= 12; m++) (m, '$m')], (v) => month = v),
                  const SizedBox(width: 8),
                  _drop<int>('일', day, [for (var d = 1; d <= maxDay; d++) (d, '$d')], (v) => day = v),
                ],
              ),
              if (leapAvailable)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: leap,
                  onChanged: (v) => setState(() => leap = v ?? false),
                  title: Text('윤$month월이에요'),
                ),
              const SizedBox(height: 16),
              const Text('태어난 시각', style: TextStyle(color: Palette.muted)),
              const SizedBox(height: 6),
              if (!unknownHour)
                Row(
                  children: [
                    _drop<int>('시', hour, [for (var h = 0; h < 24; h++) (h, '$h시')], (v) => hour = v),
                    const SizedBox(width: 8),
                    _drop<int>('분', minute, [for (var m = 0; m < 60; m++) (m, '$m분')], (v) => minute = v),
                  ],
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: unknownHour,
                onChanged: (v) => setState(() => unknownHour = v ?? false),
                title: const Text('시간을 몰라요 (시주 없이 풀이해요)'),
              ),
              if (unknownHour) MuiSays(copy.dialogue('unknown_hour').text),
              const SizedBox(height: 8),
              Row(
                children: [
                  _drop<int>('태어난 곳 (시·도)', region, [for (var i = 0; i < birthRegions.length; i++) (i, birthRegions[i].name)], (v) {
                    region = v;
                    city = null;
                  }),
                ],
              ),
              if (birthRegions[region].cities.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    _drop<int>('시·군 (몰라도 괜찮아요)', city ?? -1, [
                      (-1, '${birthRegions[region].short} 어딘가 (도 대표로 계산)'),
                      for (var i = 0; i < birthRegions[region].cities.length; i++) (i, birthRegions[region].cities[i].$1),
                    ], (v) => city = v < 0 ? null : v),
                  ],
                ),
              ],
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  birthRegions[region].short == '해외'
                      ? '해외에서 태어났다면 태어난 시각을 한국 시간으로 바꿔 넣어 주세요. 보정은 서울 기준으로 해요.'
                      : '지역마다 해의 시간이 달라 태어난 시각을 맞춰 보정해요 (서울은 약 32분, 부산은 약 24분).',
                  style: const TextStyle(fontSize: 12.5, color: Palette.muted),
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: agreed,
                onChanged: (v) => setState(() => agreed = v ?? false),
                title: const Text(
                  '사주풀이는 재미와 참고를 위한 것이며, 입력한 정보는 이 기기에 저장되고 결제 확인을 위해 서버에는 생년월일시만 보관된다는 점을 확인했어요.',
                  style: TextStyle(fontSize: 13.5),
                ),
              ),
              if (error != null) Text(error!, style: const TextStyle(color: Palette.red)),
              const SizedBox(height: 8),
              FilledButton(onPressed: _submit, child: const Text('사주 세우기')),
            ],
          ),
        ),
      ),
    );
  }
}

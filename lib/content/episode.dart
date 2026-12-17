// 이야기책 블록 → 웹툰 컷(패널) 흐름으로 바꾼다.
//
// 연출 규칙
// - 장마다 표지 컷(제N화)으로 시작한다.
// - 제목 블록마다 새 장면 그림을 깔고, 내레이션 상자에 제목을 쓴다.
// - 긴 해설은 문장 단위로 잘라 말풍선 여러 개로 나눈다. 한 컷에 말풍선은 세 개까지.
// - 말풍선이 넘치면 무이의 얼굴을 크게 잡은 클로즈업 컷으로 이어 간다.
// - '예를 들면'과 '무이의 한마디' 앞에는 손님의 짧은 대사를 넣어 대화처럼 흐르게 한다.
// - 표·달력 같은 정보는 무이가 펼쳐 보이는 종이(정보 컷)로 넣는다.
// - 잠긴 블록은 잠긴 컷이 되고, 화면에서는 이어진 잠긴 컷을 '봉인된 장면'으로 묶는다.
import 'reading.dart';

enum Speaker { mui, guest }

class Bubble {
  final Speaker who;
  final String text;
  final String expression;
  const Bubble(this.who, this.text, {this.expression = 'calm'});
}

enum PanelKind { title, scene, closeUp, info, choice }

class Panel {
  final PanelKind kind;
  final String? scene; // 장면 그림 이름 (cut05, ep_p1 …)
  final String? caption; // 내레이션 상자
  final List<Bubble> bubbles;
  final Block? info; // 정보 컷의 내용
  final bool locked;
  const Panel(this.kind, {this.scene, this.caption, this.bubbles = const [], this.info, this.locked = false});

  /// 클로즈업 컷에 쓸 표정
  String get expression => bubbles.isEmpty ? 'calm' : bubbles.first.expression;
}

class Episode {
  final Chapter chapter;
  final List<Panel> panels;
  const Episode(this.chapter, this.panels);
}

/// 장마다 돌려 쓰는 장면 그림 (제목 블록에 장면이 지정되지 않았을 때)
const Map<ChapterKey, List<String>> scenePool = {
  ChapterKey.personality: ['cut09', 'ep_p1', 'ep_p2', 'ep_p3', 'ep_p4', 'ep_g1'],
  ChapterKey.wealth: ['ep_w1', 'ep_w2', 'ep_w3', 'ep_g1'],
  ChapterKey.relations: ['ep_r1', 'ep_r2', 'ep_r3', 'ep_g1'],
  ChapterKey.name: ['ep_n1', 'ep_n2', 'ep_g1'],
  ChapterKey.yearly: ['cut10', 'ep_y1', 'ep_y2', 'ep_y3'],
};

const _guestOnTaleEnd = ['와, 그분 잘 풀리셨네요.', '저도 해 볼 수 있을 것 같아요.', '왠지 제 이야기 같아요.', '그런 방법이 있었네요.'];
const _muiTaleClose = [
  '그분 이야기, 남 일 같지 않지요? 손님도 작은 것 하나부터 바꿔 보시면 돼요.',
  '같은 기운을 타고나도 이야기는 이렇게 달라진답니다. 손님 이야기도 그래요.',
  '그분도 처음엔 반신반의하셨어요. 그런데 작은 한 걸음이 결국 길이 되더라고요.',
  '이 이야기는 여기까지예요. 다음 장은 손님이 써 내려가실 차례지요.',
];

/// 말하는 클로즈업 컷: 표정마다 돌려 쓰는 무이 상반신 그림
const Map<String, List<String>> talkByExpression = {
  'calm': ['talk_nod', 'talk_tea', 'talk_explain', 'talk_lean', 'talk_fan'],
  'smile': ['talk_explain', 'talk_laugh', 'talk_point', 'talk_tea'],
  'wink': ['talk_point', 'talk_fan', 'adv_1'],
  'worry': ['talk_serious', 'em_1'],
  'surprise': ['talk_point', 'talk_explain'],
  'thinking': ['talk_fan', 'talk_lean'],
};
const List<String> examplePool = ['ex_1', 'ex_2', 'ex_3', 'ex_4', 'ep_g2'];
const List<String> empathyPool = ['em_1', 'ep_g1', 'em_2', 'ep_g3'];
const List<String> talePool = ['tale_1', 'tale_2'];
const List<String> advicePool = ['adv_1', 'talk_point', 'talk_serious'];

/// 클로즈업 그림을 차례로 고른다 (같은 그림이 이어지지 않게)
class TalkPicker {
  final Map<String, int> _n = {};
  final int _offset;
  String? _last;
  TalkPicker([this._offset = 0]);
  String pick(String expression) => from(talkByExpression[expression] ?? talkByExpression['calm']!, expression);
  String from(List<String> pool, [String key = '_']) {
    final i = (_n[key] ?? 0) + _offset;
    _n[key] = (_n[key] ?? 0) + 1;
    var s = pool[i % pool.length];
    if (s == _last && pool.length > 1) {
      s = pool[(i + 1) % pool.length];
      _n[key] = _n[key]! + 1;
    }
    _last = s;
    return s;
  }
}

const Map<ChapterKey, String> coverScene = {
  ChapterKey.personality: 'cut09',
  ChapterKey.wealth: 'ep_w1',
  ChapterKey.relations: 'ep_r1',
  ChapterKey.name: 'ep_n1',
  ChapterKey.yearly: 'cut10',
};

const _guestOnHeading = [
  '그럼 이번엔 「{h}」 이야기인가요?',
  '「{h}」… 그건 뭔가요?',
  '저는 「{h}」 쪽이 어떤지 궁금해요.',
  '「{h}」도 알려 주세요.',
];
const _guestOnExample = ['예를 들면요?', '조금 더 쉽게 말해 주실래요?', '어떤 느낌인지 그려지면 좋겠어요.'];
const _guestOnAdvice = ['그럼 저는 어떻게 하면 좋을까요?', '제가 할 수 있는 건요?', '한마디만 해 주세요.'];

/// 문장 단위로 잘라 말풍선 길이(대략 90자)에 맞게 묶는다.
List<String> splitForBubbles(String text, {int max = 90}) {
  final sentences = <String>[];
  final re = RegExp(r'[^.?!…]+[.?!…]+["”’)]*\s*|[^.?!…]+$');
  for (final m in re.allMatches(text)) {
    final t = m.group(0)!.trim();
    if (t.isNotEmpty) sentences.add(t);
  }
  if (sentences.isEmpty) return [text];
  final out = <String>[];
  var cur = '';
  for (final s in sentences) {
    if (cur.isEmpty) {
      cur = s;
    } else if (cur.length + s.length + 1 <= max) {
      cur = '$cur $s';
    } else {
      out.add(cur);
      cur = s;
    }
  }
  if (cur.isNotEmpty) out.add(cur);
  return out;
}

class EpisodeBuilder {
  final Chapter ch;
  final int seed;

  /// 문구 파일의 guest_reactions (empathy_hit, curious, worried, relieved, happy, tale_lead)
  final Map<String, List<String>> reactions;
  /// 이미 나온 대사 (같은 장의 다른 소제목과 함께 써서 같은 말이 되풀이되지 않게)
  final Set<String> used;
  EpisodeBuilder(this.ch, {this.seed = 0, this.reactions = const {}, Set<String>? used})
      : _talk = TalkPicker(seed * 2),
        used = used ?? <String>{};
  final TalkPicker _talk;
  int _ex = 0, _em = 0, _tale = 0, _adv = 0;
  String? _closeUpScene;
  int _muiRun = 0;

  String? _react(String kind, List<String> fallback) {
    final l = reactions[kind];
    return _fresh(l == null || l.isEmpty ? fallback : l);
  }

  /// 아직 안 나온 말을 고른다. 다 나왔으면 null (말풍선을 넣지 않는다).
  String? _fresh(List<String> list) {
    for (var k = 0; k < list.length; k++) {
      final t = list[(seed + _turn + k) % list.length];
      if (!used.contains(t)) {
        _turn++;
        used.add(t);
        return t;
      }
    }
    return null;
  }

  void _guest(String? t, {required bool locked, bool direct = false}) {
    if (t == null) return;
    if (direct) {
      _muiRun = 0;
      _bubbles.add(Bubble(Speaker.guest, t));
    } else {
      _say(Bubble(Speaker.guest, t), locked: locked);
    }
  }

  final _panels = <Panel>[];
  final _bubbles = <Bubble>[];
  String? _scene;
  String? _caption;
  bool _locked = false;
  bool _hasImage = false;
  int _pool = 0;
  int _turn = 0;


  String _nextScene() {
    final pool = scenePool[ch.key]!;
    final s = pool[(_pool + seed) % pool.length];
    _pool++;
    return s;
  }

  void _flush() {
    if (_bubbles.isEmpty && _caption == null) {
      _scene = null;
      return;
    }
    final kind = _hasImage ? PanelKind.scene : PanelKind.closeUp;
    String? scene = _scene;
    if (!_hasImage) {
      final e = _bubbles.firstWhere((b) => b.who == Speaker.mui, orElse: () => _bubbles.isEmpty ? const Bubble(Speaker.mui, '') : _bubbles.first).expression;
      scene = _closeUpScene ?? _talk.pick(e);
    }
    _closeUpScene = null;
    _panels.add(Panel(kind, scene: scene, caption: _caption, bubbles: List.of(_bubbles), locked: _locked));
    _bubbles.clear();
    _caption = null;
    _scene = null;
    _hasImage = false;
  }

  void _startScene(String scene, {String? caption, required bool locked}) {
    _flush();
    _scene = scene;
    _hasImage = true;
    _caption = caption;
    _locked = locked;
  }

  void _say(Bubble b, {required bool locked}) {
    if (b.who == Speaker.mui && b.text.length > 15 && !used.add(b.text)) return; // 같은 말 되풀이 안 함
    // 무이 말풍선이 3개 넘게 이어지면 손님 맞장구를 하나 끼운다
    if (b.who == Speaker.mui) {
      if (_muiRun >= 3) {
        final nod = _react('nod', const ['아하.', '그렇구나…', '계속 들려주세요.']);
        _muiRun = 0;
        if (nod != null) _say(Bubble(Speaker.guest, nod), locked: locked);
      }
      _muiRun++;
    } else {
      _muiRun = 0;
    }
    if (locked != _locked || _bubbles.length >= 3) {
      _flush();
      _locked = locked;
    }
    _bubbles.add(b);
  }

  Episode build() {
    _panels.add(Panel(PanelKind.title, scene: coverScene[ch.key], caption: '제${ch.key.index + 1}화'));
    var headings = 0;
    for (final b in ch.blocks) {
      switch (b.kind) {
        case BlockKind.heading:
          _startScene(b.scene ?? _nextScene(), caption: b.text, locked: b.locked);
          if (headings++ % 2 == 1) {
            _guest(_fresh(_guestOnHeading)?.replaceAll('{h}', b.text), locked: b.locked, direct: true);
          }
        case BlockKind.dialogue:
          for (final t in splitForBubbles(b.text, max: 110)) {
            _say(Bubble(Speaker.mui, t, expression: b.expression), locked: b.locked);
          }
        case BlockKind.paragraph:
          for (final t in splitForBubbles(b.text)) {
            _say(Bubble(Speaker.mui, t, expression: 'calm'), locked: b.locked);
          }
        case BlockKind.example:
          _startScene(examplePool[(seed + _ex++) % examplePool.length], caption: '예를 들면', locked: b.locked);
          _guest(_react('curious', _guestOnExample), locked: b.locked, direct: true);
          for (final t in splitForBubbles(b.text, max: 100)) {
            _say(Bubble(Speaker.mui, t, expression: 'smile'), locked: b.locked);
          }
        case BlockKind.advice:
          _flush();
          _locked = b.locked;
          _caption = '무이의 한마디';
          _closeUpScene = advicePool[(seed + _adv++) % advicePool.length];
          _guest(_fresh(_guestOnAdvice), locked: b.locked, direct: true);
          for (final t in splitForBubbles(b.text, max: 100)) {
            _say(Bubble(Speaker.mui, t, expression: 'wink'), locked: b.locked);
          }
        case BlockKind.empathy:
          _startScene(empathyPool[(seed + _em++) % empathyPool.length], caption: '이런 적 있지요?', locked: b.locked);
          for (final t in b.text.split('\n')) {
            _say(Bubble(Speaker.mui, t, expression: 'wink'), locked: b.locked);
          }
          if (!b.quiet) _guest(_react('empathy_hit', const ['맞아요… 딱 저예요.']), locked: b.locked);
        case BlockKind.tale:
          final lines = b.text.split('\n');
          _startScene(_tale++ % 3 == 2 ? _nextScene() : talePool[(seed + _tale) % talePool.length], caption: '예전 손님 이야기', locked: b.locked);
          // 손님 반응은 '그래서'로 시작하는 해결 줄 바로 앞에 (없으면 마지막 줄 앞)
          var leadAt = lines.indexWhere((l) => l.trim().startsWith('그래서'));
          if (leadAt <= 0) leadAt = lines.length > 1 ? lines.length - 1 : -1;
          for (var i = 0; i < lines.length; i++) {
            if (i == leadAt) _guest(_react('tale_lead', const ['그래서요?']), locked: b.locked);
            _say(Bubble(Speaker.mui, lines[i], expression: i == lines.length - 1 ? 'smile' : 'calm'), locked: b.locked);
          }
          // 이야기 끝맺음: 손님 반응 + 무이가 손님 이야기로 이어 주는 말
          _guest(_react('tale_end', _guestOnTaleEnd), locked: b.locked);
          final close = _fresh(_muiTaleClose);
          if (close != null) _say(Bubble(Speaker.mui, close, expression: 'smile'), locked: b.locked);
          _flush();
        case BlockKind.pair:
          final pq = b.text.split('\n');
          _say(Bubble(Speaker.guest, pq.first), locked: b.locked);
          if (pq.length > 1) _say(Bubble(Speaker.mui, pq[1], expression: 'smile'), locked: b.locked);
        case BlockKind.conclusion:
          // 소제목을 닫는 한 줄 결론: 따로 한 컷
          _flush();
          _locked = false;
          _caption = '정리';
          _closeUpScene = 'talk_nod';
          _say(Bubble(Speaker.mui, b.text, expression: 'smile'), locked: false);
          _flush();
        case BlockKind.comfort:
          _flush();
          _locked = b.locked;
          _say(Bubble(Speaker.mui, b.text, expression: 'smile'), locked: b.locked);
          _guest(_react('relieved', const ['왠지 위로가 되네요.']), locked: b.locked);
        case BlockKind.deep:
          // 유료 깊은 해설: 소제목 상자를 단 한 컷 (속마음 / 되풀이되는 일 / 처방)
          _flush();
          _locked = b.locked;
          _caption = b.title;
          _closeUpScene = b.title == '무이의 처방'
              ? advicePool[(seed + _adv++) % advicePool.length]
              : _talk.pick(b.expression);
          _muiRun = 0;
          for (final line in b.text.split('\n')) {
            for (final t in splitForBubbles(line, max: 110)) {
              _bubbles.add(Bubble(Speaker.mui, t, expression: b.expression));
            }
          }
          _flush();
        case BlockKind.choice:
          // 손님이 버튼으로 답하는 컷: 화면에서 따로 그린다
          _flush();
          _muiRun = 0;
          if (b.options.isNotEmpty) _panels.add(Panel(PanelKind.choice, info: b));
        case BlockKind.facts:
        case BlockKind.prescription:
        case BlockKind.months:
        case BlockKind.note:
          _flush();
          _panels.add(Panel(PanelKind.info, info: b, locked: b.locked));
      }
    }
    _flush();
    return Episode(ch, _panels);
  }
}

/// 화면에 그릴 단위: 컷 하나, 또는 이어진 잠긴 컷 묶음
class PanelGroup {
  final List<Panel> panels;
  final bool sealed;
  const PanelGroup(this.panels, this.sealed);
}

/// 잠긴 컷이 이어지면 하나의 '봉인된 장면'으로 묶는다. 열린 장이면 묶지 않는다.
List<PanelGroup> groupPanels(List<Panel> panels, {required bool open}) {
  final out = <PanelGroup>[];
  for (final p in panels) {
    final sealed = p.locked && !open;
    if (sealed && out.isNotEmpty && out.last.sealed) {
      out.last.panels.add(p);
    } else {
      out.add(PanelGroup([p], sealed));
    }
  }
  return out;
}

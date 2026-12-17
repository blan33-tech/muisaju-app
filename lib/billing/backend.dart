// Supabase 연결: 익명 로그인 → 대상자(saju_subjects) 등록 → 열린 장 조회 → 구매 검증 호출
// 네트워크가 없거나 실패하면 null/false 를 돌려주고 앱은 기기 안 상태로 계속 동작한다.
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../data/store.dart';
import '../engine/saju.dart';

class Backend {
  static bool _ready = false;

  static Future<void> init() async {
    if (!AppConfig.useBackend) return;
    try {
      await Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseKey);
      _ready = true;
    } catch (e) {
      debugPrint('Supabase init 실패: $e');
    }
  }

  static SupabaseClient? get _c => _ready ? Supabase.instance.client : null;

  /// 익명 로그인 (이미 로그인돼 있으면 그대로)
  static Future<String?> userId() async {
    final c = _c;
    if (c == null) return null;
    try {
      if (c.auth.currentUser == null) await c.auth.signInAnonymously();
      return c.auth.currentUser?.id;
    } catch (e) {
      debugPrint('익명 로그인 실패: $e');
      return null;
    }
  }

  static String _label(String n) {
    final t = n.trim().isEmpty ? '손님' : n.trim();
    return t.length > 20 ? t.substring(0, 20) : t;
  }

  static String _date(int y, int m, int d) => '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

  /// 대상자를 서버에 등록하고 remoteId 를 채운다. 이미 있으면 그대로.
  static Future<String?> ensureSubject(AppStore store, Profile p) async {
    if (p.remoteId != null) return p.remoteId;
    final c = _c;
    final uid = await userId();
    if (c == null || uid == null) return null;
    try {
      final b = p.birth;
      final row = await c.from('saju_subjects').insert({
        'user_id': uid,
        'label': _label(p.name),
        'is_self': store.profiles.isNotEmpty && store.profiles.last.id == p.id,
        'gender': b.gender.name,
        'calendar': b.lunar ? 'lunar' : 'solar',
        'is_leap_month': b.lunar && b.isLeapMonth,
        'birth_date': _date(b.year, b.month, b.day),
        'birth_time': b.hour == null ? null : '${b.hour.toString().padLeft(2, '0')}:${b.minute.toString().padLeft(2, '0')}:00',
        'birth_longitude': b.longitude,
      }).select('id').single();
      p.remoteId = row['id'] as String;
      await store.upsert(p);
      return p.remoteId;
    } catch (e) {
      debugPrint('대상자 등록 실패: $e');
      return null;
    }
  }

  /// 풀이 기록 (결제와 무관, 보관용). 실패해도 무시
  static Future<void> saveReading(Profile p, SajuResult r, int targetYear) async {
    final c = _c;
    if (c == null || p.remoteId == null) return;
    try {
      await c.from('readings').insert({
        'user_id': c.auth.currentUser!.id,
        'subject_id': p.remoteId,
        'reading_type': 'basic',
        'target_year': targetYear,
        'input_snapshot': p.birth.toJson(),
        'chart': {
          'eight': r.eightChars,
          'count': {for (final e in r.count.entries) e.key.name: e.value},
          'tenGods': r.tenGodCount,
          'daeunNumber': r.daeunNumber,
        },
        'summary': r.eightChars,
        'engine_version': AppConfig.engineVersion,
      });
    } catch (e) {
      debugPrint('풀이 기록 실패: $e');
    }
  }

  /// 서버 기준 열린 장 (구매 복원)
  static Future<List<({String chapter, int? year})>?> openChapters(String subjectId, int year) async {
    final c = _c;
    if (c == null || await userId() == null) return null;
    try {
      final rows = await c.rpc('get_open_chapters', params: {'p_subject_id': subjectId, 'p_target_year': year}) as List;
      return [
        for (final r in rows) (chapter: r['chapter'] as String, year: (r['target_year'] as num?)?.toInt()),
      ];
    } catch (e) {
      debugPrint('열린 장 조회 실패: $e');
      return null;
    }
  }

  /// 원스토어 결제 후 서버 검증. 성공하면 열린 장 목록, 이미 열린 장이면 'already'
  static Future<({List<String> opened, String? error})> verify({
    required String productId,
    required String purchaseToken,
    required String subjectId,
    required int targetYear,
  }) async {
    final c = _c;
    if (c == null) return (opened: <String>[], error: 'offline');
    try {
      final res = await c.functions.invoke('verify-onestore-purchase', body: {
        'productId': productId,
        'purchaseToken': purchaseToken,
        'subjectId': subjectId,
        'targetYear': targetYear,
      });
      final data = res.data as Map<String, dynamic>;
      return (opened: (data['opened'] as List? ?? const []).cast<String>(), error: null);
    } on FunctionException catch (e) {
      final code = e.details is Map ? (e.details as Map)['code'] : null;
      return (opened: <String>[], error: code == 'P0005' ? 'already' : 'verify_${e.status}');
    } catch (e) {
      return (opened: <String>[], error: '$e');
    }
  }
}

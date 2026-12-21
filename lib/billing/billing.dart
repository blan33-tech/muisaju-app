// 결제: 원스토어(실제) / 개발용 가짜 결제
//
// 흐름 (원스토어)
// 1. 상품 조회 → launchPurchaseFlow(developerPayload = '<userId>:<subjectId>:<targetYear>')
// 2. purchasesUpdatedStream 으로 결과 수신 → Edge Function verify-onestore-purchase 로 검증
//    (서버가 장을 열고 consume 까지 처리)
// 3. 검증 결과의 opened 장을 기기에 반영
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_onestore_inapp/flutter_onestore_inapp.dart';

import '../config.dart';
import '../content/reading.dart';
import '../data/store.dart';
import 'backend.dart';

class PurchaseOutcome {
  final bool ok;
  final List<ChapterKey> opened;
  final String? message;
  const PurchaseOutcome(this.ok, this.opened, [this.message]);
}

List<ChapterKey> chaptersOfProduct(String productId) => ChapterKey.values;

abstract class Billing {
  static Billing create() => (AppConfig.fakeBilling || kIsWeb) ? FakeBilling() : OneStoreBilling();

  bool get isFake;

  /// 상품 가격 표시 (원스토어에서 받아 오면 그 값, 아니면 기본값)
  Future<Map<String, String>> prices();

  Future<PurchaseOutcome> buy(AppStore store, Profile p, String productId, int targetYear);

  /// 구매 복원: 서버의 열린 장을 다시 받아 온다
  Future<int> restore(AppStore store, int targetYear);
}

String won(int n) => '${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}원';

Map<String, String> defaultPrices() => {fullProductId: won(fullPriceKrw)};

/// 개발용: 돈이 나가지 않고 기기 안에서만 장을 연다
class FakeBilling implements Billing {
  @override
  bool get isFake => true;

  @override
  Future<Map<String, String>> prices() async => defaultPrices();

  @override
  Future<PurchaseOutcome> buy(AppStore store, Profile p, String productId, int targetYear) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final keys = chaptersOfProduct(productId).where((k) => !store.isOpen(p.id, k, targetYear)).toList();
    await store.open(p.id, keys, targetYear);
    return PurchaseOutcome(true, keys, '개발용 결제로 열었어요 (실제 결제 아님)');
  }

  @override
  Future<int> restore(AppStore store, int targetYear) async => 0;
}

class OneStoreBilling implements Billing {
  final _client = PurchaseClientManager.instance;
  final _products = <String, ProductDetail>{};
  StreamSubscription<List<PurchaseData>>? _sub;
  Completer<List<PurchaseData>>? _pending;
  bool _inited = false;

  @override
  bool get isFake => false;

  void _init() {
    if (_inited) return;
    _inited = true;
    _client.initialize(AppConfig.oneStorePublicKey);
    _sub = _client.purchasesUpdatedStream.listen(
      (list) => _pending?.complete(list),
      onError: (Object e) => _pending?.completeError(e),
    );
  }

  Future<void> _loadProducts() async {
    _init();
    if (_products.isNotEmpty) return;
    final ids = [fullProductId];
    final res = await _client.queryProductDetails(productIds: ids, productType: ProductType.inapp);
    for (final d in res.productDetailsList) {
      _products[d.productId] = d;
    }
  }

  @override
  Future<Map<String, String>> prices() async {
    try {
      await _loadProducts();
    } catch (_) {}
    final out = defaultPrices();
    _products.forEach((id, d) => out[id] = d.price);
    return out;
  }

  @override
  Future<PurchaseOutcome> buy(AppStore store, Profile p, String productId, int targetYear) async {
    final uid = await Backend.userId();
    final subjectId = await Backend.ensureSubject(store, p);
    if (uid == null || subjectId == null) {
      return const PurchaseOutcome(false, [], '인터넷 연결을 확인해 주세요. 결제 확인에는 연결이 필요해요.');
    }
    await _loadProducts();
    final detail = _products[productId];
    if (detail == null) return const PurchaseOutcome(false, [], '원스토어에서 상품을 찾지 못했어요.');

    // 예전 결제가 소비되지 않고 남아 있으면 원스토어가 '이미 보유한 상품'이라며 새 결제를 막는다.
    // 결제 전에 먼저 정리한다.
    await _settleLeftovers(store, targetYear);

    var r = await _launch(detail, '$uid:$subjectId:$targetYear');
    if (r.responseCode == PurchaseResponse.itemAlreadyOwned) {
      await _settleLeftovers(store, targetYear);
      r = await _launch(detail, '$uid:$subjectId:$targetYear');
    }
    if (!r.isSuccess()) {
      _pending = null;
      return PurchaseOutcome(false, [], _messageOf(r));
    }
    final List<PurchaseData> list;
    try {
      list = await _pending!.future.timeout(const Duration(minutes: 5));
    } catch (e) {
      return const PurchaseOutcome(false, [], null);
    } finally {
      _pending = null;
    }
    final mine = list.where((x) => x.productId == productId).toList();
    if (mine.isEmpty) return const PurchaseOutcome(false, [], '결제 결과를 받지 못했어요.');
    return _verifyAndApply(store, p, mine.first, subjectId, targetYear);
  }

  Future<IapResult> _launch(ProductDetail detail, String payload) {
    _pending = Completer<List<PurchaseData>>();
    return _client.launchPurchaseFlow(productDetail: detail, developerPayload: payload);
  }

  String? _messageOf(IapResult r) {
    switch (r.responseCode) {
      case PurchaseResponse.userCanceled:
        return null;
      case PurchaseResponse.itemAlreadyOwned:
        return '앞선 결제가 아직 정리 중이에요. 보관함에서 "구매 복원"을 누른 뒤 다시 시도해 주세요. (앞선 결제가 풀이를 열지 못했다면 3일 안에 자동으로 취소돼요)';
      case PurchaseResponse.needLogin:
        return '원스토어에 로그인한 뒤 다시 시도해 주세요.';
      case PurchaseResponse.needUpdate:
        return '원스토어 앱(또는 원스토어 서비스)을 업데이트한 뒤 다시 시도해 주세요.';
      default:
        return '결제를 시작하지 못했어요. (${r.responseCode.name}${(r.message ?? '').isEmpty ? '' : ': ${r.message}'})';
    }
  }

  /// 소비되지 않고 남은 구매를 서버로 확인(장 열기)한 뒤 소비해서, 다음 결제가 막히지 않게 한다.
  Future<void> _settleLeftovers(AppStore store, int targetYear) async {
    try {
      final res = await _client.queryPurchases(productType: ProductType.inapp);
      for (final d in res.purchasesList) {
        final parts = (d.developerPayload ?? '').split(':');
        if (parts.length != 3) continue;
        final p = store.profiles.where((x) => x.remoteId == parts[1]).firstOrNull;
        final year = int.tryParse(parts[2]) ?? targetYear;
        final v = await Backend.verify(
            productId: d.productId, purchaseToken: d.purchaseToken, subjectId: parts[1], targetYear: year);
        if (v.error == null) {
          if (p != null) {
            await store.open(p.id, v.opened.map((s) => ChapterKey.values.byName(s)).toList(), year);
          }
          await _consume(d);
        }
      }
    } catch (e) {
      debugPrint('남은 구매 정리 실패: $e');
    }
  }

  /// 서버가 장을 연 뒤 기기에서도 소비 처리 (서버 소비가 실패했을 때를 대비, 두 번 해도 문제없음)
  Future<void> _consume(PurchaseData d) async {
    try {
      final r = await _client.consumePurchase(purchaseData: d);
      if (!r.isSuccess()) debugPrint('소비 실패: ${r.responseCode} ${r.message}');
    } catch (e) {
      debugPrint('소비 실패: $e');
    }
  }

  Future<PurchaseOutcome> _verifyAndApply(
      AppStore store, Profile p, PurchaseData d, String subjectId, int targetYear) async {
    final v = await Backend.verify(
      productId: d.productId,
      purchaseToken: d.purchaseToken,
      subjectId: subjectId,
      targetYear: targetYear,
    );
    if (v.error == 'already') {
      return const PurchaseOutcome(false, [], '이미 열린 풀이라 결제는 3일 안에 자동으로 취소돼요.');
    }
    if (v.error != null) {
      return const PurchaseOutcome(false, [], '결제 확인이 늦어지고 있어요. 잠시 뒤 보관함에서 "구매 복원"을 눌러 주세요.');
    }
    final keys = v.opened.map((s) => ChapterKey.values.byName(s)).toList();
    await store.open(p.id, keys, targetYear);
    await _consume(d);
    return PurchaseOutcome(true, keys);
  }

  @override
  Future<int> restore(AppStore store, int targetYear) async {
    var n = 0;
    // 1) 검증이 끝나지 않은(소비 안 된) 구매가 있으면 다시 검증하고 소비
    _init();
    await _settleLeftovers(store, targetYear);
    // 2) 서버에 기록된 열린 장 받아 오기
    for (final p in store.profiles) {
      if (p.remoteId == null) continue;
      final rows = await Backend.openChapters(p.remoteId!, targetYear);
      if (rows == null) continue;
      n += rows.length;
      await store.replaceFromServer(p.id, rows);
    }
    return n;
  }

  void dispose() => _sub?.cancel();
}

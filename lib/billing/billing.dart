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

List<ChapterKey> chaptersOfProduct(String productId) => productId == bundleProductId
    ? ChapterKey.values
    : [ChapterKey.values.firstWhere((k) => k.productId == productId)];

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

Map<String, String> defaultPrices() => {
      for (final k in ChapterKey.values) k.productId: won(chapterPriceKrw),
      bundleProductId: won(bundlePriceKrw),
    };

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
    final ids = [...ChapterKey.values.map((k) => k.productId), bundleProductId];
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

    _pending = Completer<List<PurchaseData>>();
    final r = await _client.launchPurchaseFlow(
      productDetail: detail,
      developerPayload: '$uid:$subjectId:$targetYear',
    );
    if (!r.isSuccess()) {
      _pending = null;
      return PurchaseOutcome(false, [], r.responseCode == PurchaseResponse.userCanceled ? null : r.message);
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

  Future<PurchaseOutcome> _verifyAndApply(
      AppStore store, Profile p, PurchaseData d, String subjectId, int targetYear) async {
    final v = await Backend.verify(
      productId: d.productId,
      purchaseToken: d.purchaseToken,
      subjectId: subjectId,
      targetYear: targetYear,
    );
    if (v.error == 'already') {
      return const PurchaseOutcome(false, [], '이미 열린 장이라 결제는 3일 안에 자동으로 취소돼요.');
    }
    if (v.error != null) {
      return const PurchaseOutcome(false, [], '결제 확인이 늦어지고 있어요. 잠시 뒤 보관함에서 "구매 복원"을 눌러 주세요.');
    }
    final keys = v.opened.map((s) => ChapterKey.values.byName(s)).toList();
    await store.open(p.id, keys, targetYear);
    return PurchaseOutcome(true, keys);
  }

  @override
  Future<int> restore(AppStore store, int targetYear) async {
    var n = 0;
    // 1) 검증이 끝나지 않은(소비 안 된) 구매가 있으면 다시 검증
    try {
      _init();
      final res = await _client.queryPurchases(productType: ProductType.inapp);
      for (final d in res.purchasesList) {
        final parts = (d.developerPayload ?? '').split(':');
        if (parts.length != 3) continue;
        final p = store.profiles.where((x) => x.remoteId == parts[1]).firstOrNull;
        if (p == null) continue;
        await _verifyAndApply(store, p, d, parts[1], int.tryParse(parts[2]) ?? targetYear);
      }
    } catch (_) {}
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

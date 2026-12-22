// 원스토어 구매 검증 → 대상자의 이야기책 다섯 장 잠금 해제 → consume  (한 번 결제 reading_full 1,900원)
// 호출: 앱이 원스토어 결제 성공 직후 { productId, purchaseToken, subjectId, targetYear } 를 Authorization(사용자 JWT)과 함께 POST
//   productId: reading_full (현재 유일한 상품. 1년 운세는 targetYear 해의 것이 열림)
//   targetYear: 1년 운세 연도(예: 2027). 다른 장을 살 때도 항상 보낸다.
// 앱은 결제할 때 developerPayload = `${userId}:${subjectId}:${targetYear}` 로 넣는다.
// 응답: { subjectId, targetYear, opened: [...장], alreadyGranted }  /  409 { code: 'P0005' } = 이미 열린 장(자동 환불됨)
// 필요한 시크릿: ONESTORE_CLIENT_SECRET (원스토어 콘솔 > 라이선스 관리)
// 구매는 먼저 상용 서버에서 찾고, 없으면 검증(샌드박스) 서버에서 찾는다 (결제테스트 계정의 구매).
// 참고: https://onestore-dev.gitbook.io/dev/tools/billing/v21/serverapi
import { createClient } from "npm:@supabase/supabase-js@2";

const CLIENT_ID = Deno.env.get("ONESTORE_CLIENT_ID") ?? "0001015491";
const CLIENT_SECRET = Deno.env.get("ONESTORE_CLIENT_SECRET")!;
const PROD = "https://iap-apis.onestore.net";
const SANDBOX = "https://sbpp.onestore.net";

// 상용/샌드박스 토큰은 따로 관리
const cachedTokens: Record<string, { value: string; expiresAt: number }> = {};

async function onestoreToken(API_BASE: string): Promise<string> {
  // 만료 600초 전이면 재발급
  const cachedToken = cachedTokens[API_BASE];
  if (cachedToken && cachedToken.expiresAt - Date.now() > 600_000) return cachedToken.value;
  const res = await fetch(`${API_BASE}/v7/oauth/token`, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "client_credentials",
      client_id: CLIENT_ID,
      client_secret: CLIENT_SECRET,
    }),
  });
  if (!res.ok) throw new Error(`onestore token ${res.status}`);
  const j = await res.json();
  cachedTokens[API_BASE] = { value: j.access_token, expiresAt: Date.now() + (j.expires_in ?? 3600) * 1000 };
  return cachedTokens[API_BASE].value;
}

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method" }, 405);

  // 1) 호출한 사용자 확인
  const authHeader = req.headers.get("Authorization") ?? "";
  const userClient = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user } } = await userClient.auth.getUser();
  if (!user) return json({ error: "unauthorized" }, 401);

  const { productId, purchaseToken, subjectId, targetYear } = await req.json();
  if (typeof productId !== "string" || typeof purchaseToken !== "string" || typeof subjectId !== "string" ||
      !Number.isInteger(targetYear)) {
    return json({ error: "bad_request" }, 400);
  }

  // 2) 원스토어 서버에 구매 상세 조회 (관리형 상품)
  let token = "", base = "", detail: any = null, lastStatus = 0;
  for (const API_BASE of [PROD, SANDBOX]) {
    try {
      token = await onestoreToken(API_BASE);
      base = `${API_BASE}/v7/apps/${CLIENT_ID}/purchases/inapp/products/${encodeURIComponent(productId)}/${encodeURIComponent(purchaseToken)}`;
      const r = await fetch(base, { headers: { Authorization: `Bearer ${token}` } });
      lastStatus = r.status;
      if (r.ok) { detail = await r.json(); break; }
    } catch (_) { /* 다음 서버 시도 */ }
  }
  if (!detail) return json({ error: "store_lookup_failed", status: lastStatus }, 502);

  // purchaseState: 0 구매완료, 1 취소 / developerPayload: 앱이 결제 시 넣은 '<userId>:<subjectId>:<targetYear>'
  if (detail.purchaseState !== 0) return json({ error: "not_purchased" }, 409);
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  const consume = async (purchaseId: string | null) => {
    if (detail.consumptionState !== 0) return true;
    const c = await fetch(`${base}/consume`, {
      method: "POST",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ developerPayload: detail.developerPayload }),  // 구매 때 넣은 payload 와 같아야 함(아니면 DeveloperPayloadNotMatch)
    });
    if (c.ok) {
      if (purchaseId) await admin.rpc("mark_purchase_consumed", { p_purchase_id: purchaseId });
      return true;
    }
    console.error("consume failed", c.status, await c.text());
    return false;
  };

  if (detail.developerPayload !== `${user.id}:${subjectId}:${targetYear}`) {
    // 앱을 지웠다 다시 깔면 익명 사용자가 바뀌어 예전 구매의 payload 와 맞지 않는다.
    // 이미 장을 열어 준(서버에 기록된) 구매라면 소비만 해서 다음 결제가 막히지 않게 한다.
    const { data: prev } = await admin.from("purchases").select("id")
      .eq("store", "onestore").eq("purchase_token", purchaseToken).maybeSingle();
    if (prev) {
      const ok = await consume(prev.id);
      return json({ subjectId, targetYear, opened: [], alreadyGranted: true, consumedOnly: ok });  // 서버 소비가 실패해도 200: 앱이 기기에서 소비한다
    }
    return json({ error: "payload_mismatch" }, 403);
  }

  // 3) 장 잠금 해제 (같은 토큰 재전송은 멱등, 이미 열린 장만 다시 결제하면 거부)
  const { data, error } = await admin.rpc("grant_purchase", {
    p_user_id: user.id,
    p_subject_id: subjectId,
    p_product_id: productId,
    p_target_year: targetYear,
    p_purchase_token: purchaseToken,
    p_store_order_id: detail.purchaseId ?? null,
    p_developer_payload: detail.developerPayload ?? null,
    p_price_krw: null,
    p_purchased_at: detail.purchaseTime ? new Date(detail.purchaseTime).toISOString() : null,
    p_raw: detail,
  });
  if (error) {
    // 이미 열린 풀이를 또 결제(P0005) 등: consume하지 않으면 원스토어가 3일 뒤 자동 취소(환불)한다.
    const status = ["P0002", "P0003", "P0004", "P0005"].includes(error.code) ? 409 : 500;
    return json({ error: "grant_failed", code: error.code, detail: error.message }, status);
  }
  const granted = data[0];

  // 4) 소비 처리(재구매 가능하게). consume은 acknowledge를 겸한다. 3일 안에 안 하면 원스토어가 자동 취소.
  // 실패해도 지급은 이미 끝남. 앱이 기기에서도 소비하고, 다음 결제 전에 남은 구매를 다시 보내 재시도한다.
  await consume(granted.purchase_id);

  return json({ subjectId, targetYear, opened: granted.opened, alreadyGranted: granted.already_granted });
});

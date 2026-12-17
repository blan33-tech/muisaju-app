# 무이의 사주 신당 (Flutter 안드로이드 앱)

원스토어 단독 출시용 오프라인 사주풀이 앱. 사주 계산·풀이 문구는 전부 기기 안에서 돌고, 서버(Supabase)는 결제 확인과 열린 장 기록에만 쓴다.

## 화면 흐름 (와이어프레임 기준)
입장(컷1) → 정보 입력(컷2) → 사주 세우기(컷3·4) → 무료 풀이(컷5~8) → 이야기책 다섯 장(컷9·10, 장마다 봉인) → 결제(컷12) → 정리(요약) → 작별·알림(컷14) / 보관함(컷13) / 오늘의 운세 재방문(컷11)

## 무료와 유료
| | 무료 | 장마다 990원 · 묶음 3,900원 |
|---|---|---|
| 기본 | 팔자표, 오행 그래프, 신강·신약, 용신과 개운법, 대운 10개, 오늘의 운세(매일), 올해 한 줄, 세 줄 요약 | |
| 1 성정 | 도입 대사, 일간 요약과 첫 문단, 오행 다섯 요약, 신강약 요약, 용신 개운법 | 나머지 문단, 비유(예를 들면), 무이의 한마디 |
| 2 재물 | 재물 유형과 첫 문단, 재주·재물·벗 개수, 재물에 좋은 색·방향·숫자 | 십신별 풀이, 재물이 트이는 대운 시기 |
| 3 인연 | 배우자 자리 풀이, 짝의 별 요약과 첫 문단, 벗·스승 소개 | 벗·스승 상세, 인연이 다가오는 대운 시기 |
| 4 이름 | 이름 글자별 소리 오행, 어울림 판정과 첫 문단 | 소리의 흐름, 어울리는 별명 첫소리 |
| 5 1년 운세 | 올해 요약과 첫 문단, 열두 달 한 단어 | 달마다 풀이, 힘이 실리는 달·쉬어 갈 달 |

원스토어 productId: `chapter_personality`, `chapter_wealth`, `chapter_relations`, `chapter_name`, `chapter_yearly`(그해만), `storybook_bundle`.
결제 시 developerPayload = `<userId>:<subjectId>:<targetYear>` → Edge Function `verify-onestore-purchase` 가 검증·해제·consume.

## 폴더
- `lib/engine/` 사주 계산 (saju-engine TypeScript 포팅. `test/engine_crosscheck_test.dart` 가 원본 결과 3,000건과 대조) + `analysis.dart` 신강·신약, 용신(억부 간이 판단), 월운, 일진
- `lib/content/` 문구 조합. `assets/copy/yeonhwa_copy.json`(무이 기본 문구) + `assets/copy/mui_extra.json`(재물·인연·이름·월운·일진·대운 문구, 이번에 새로 씀)
- `lib/billing/` 원스토어 결제, 개발용 가짜 결제, Supabase 연결
- `lib/data/` 기기 저장(프로필·열린 장), 아침 알림
- `lib/ui/` 화면

## 이미지 바꾸기
`assets/images/scenes/cut01~15.jpg`(장면 컷)와 `assets/images/mui/{smile,worry,surprise,calm,wink,thinking}.png`(표정)는 제미나이로 만든 그림이다(2026-12-17 반영). 장면: 제미나이 장면 1~13 → cut01~13, 밤 대문 작별 → cut14, 손꼽아 정리하는 요약 장면 → cut15. 표정은 표정 시트(3×2)에서 잘라 냈다. 바꿀 때는 같은 파일 이름으로 덮어쓰면 된다. 제미나이 그림 오른쪽 아래의 반짝이 표시는 출시 전에 지우거나 다시 뽑는 것을 권한다.

## 실행과 빌드
```
flutter pub get
flutter test                       # 엔진 교차검증 + 풀이 조합 2천 명 검사
flutter run                        # 개발용 가짜 결제 (돈 안 나감)
flutter build apk --release --dart-define=FAKE_BILLING=false --dart-define=ONESTORE_PUBLIC_KEY=<라이선스 키>
```
- 출시 전 할 일: 원스토어 앱 등록(패키지명 `kr.muisaju.app`), 상품 6개 등록, 라이선스 키 입력, Edge Function 배포, Supabase 익명 로그인 켜기, 서명 키(keystore) 만들기, 앱 아이콘.
- `.github/workflows/build-apk.yml`: GitHub 저장소에 올리면 APK를 자동으로 만든다.

## 알려진 한계
- 신강·신약과 용신은 억부법 간이 판단(조후 미반영). 앱 안에 고지함.
- 이름 풀이는 한글 발음오행(훈민정음 해례본 분류)만. 한자 획수·자원오행은 아직.
- 익명 로그인이라 앱을 지우면 다른 기기에서 구매 복원이 어렵다. 보관함의 프로필 내보내기 코드로 프로필은 옮길 수 있음. 계정 연결은 다음 단계.

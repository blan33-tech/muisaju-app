// 앱 설정. 빌드할 때 --dart-define 으로 바꿀 수 있다.
//   flutter build apk --dart-define=FAKE_BILLING=false --dart-define=ONESTORE_PUBLIC_KEY=...
class AppConfig {
  /// Supabase 프로젝트 saju-app (서울). 공개(publishable) 키라 앱에 넣어도 된다.
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://askpsglvsfgxwqeljxih.supabase.co');
  static const supabaseKey =
      String.fromEnvironment('SUPABASE_KEY', defaultValue: 'sb_publishable_hnGqLR9ZepiXQLffdvRrZw_hWBJpo07');

  /// true 면 원스토어 대신 개발용 가짜 결제 (돈이 나가지 않고 기기 안에서만 열림).
  /// 원스토어 client ID 와 Edge Function 배포 전까지 기본값 true.
  static const fakeBilling = bool.fromEnvironment('FAKE_BILLING', defaultValue: true);

  /// 원스토어 개발자센터 > 인앱 > 라이선스 키 (Base64 공개 키)
  /// 공개 키라 앱에 넣어도 된다 (무이의 사주, PID 0001015491)
  static const oneStorePublicKey = String.fromEnvironment('ONESTORE_PUBLIC_KEY',
      defaultValue: 'MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQCD3S+binKN0Cl8si4m4/yi3iF54MCEIY7018B2NeYsBlVztR2e/bazYzil2Q6pCM2Xs83mqT/5fMJF+oL737Nugh6GB/PMHre0CWlks0qD7H2GXMqtrHF306gMYy1KyeHW8fhN8AQz6F/xEKd4NCS9BFFqB2D8PTLO7xteMp/K4wIDAQAB');

  /// 서버 동기화 (익명 로그인, 대상자·풀이 기록, 구매 검증). 네트워크가 없으면 조용히 건너뜀
  static const useBackend = bool.fromEnvironment('USE_BACKEND', defaultValue: true);

  /// 개인정보처리방침에 들어가는 운영자 이름과 문의 이메일 (원스토어 판매자 정보와 같게)
  static const ownerName = String.fromEnvironment('OWNER_NAME', defaultValue: '무이의 사주 운영자');
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'blan33@gmail.com');
  static const privacyOfficer = String.fromEnvironment('PRIVACY_OFFICER', defaultValue: '강동헌');

  static const engineVersion = 'dart-1.0.0 (ts-0.1.0 포팅, 신강약·용신 간이판단 v1)';
}

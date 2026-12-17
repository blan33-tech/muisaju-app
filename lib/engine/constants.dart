// 천간, 지지, 오행, 지장간, 12운성 등 사주 계산용 기본 상수
// (saju-engine/src/data/constants.ts 를 Dart 로 옮김)

enum Element { wood, fire, earth, metal, water }

enum YinYang { yang, yin }

const List<Element> elements = Element.values;
const Map<Element, String> elementKo = {
  Element.wood: '목', Element.fire: '화', Element.earth: '토', Element.metal: '금', Element.water: '수',
};
const Map<Element, String> elementHanja = {
  Element.wood: '木', Element.fire: '火', Element.earth: '土', Element.metal: '金', Element.water: '水',
};
const Map<Element, String> elementPlain = {
  Element.wood: '나무', Element.fire: '불', Element.earth: '흙', Element.metal: '쇠', Element.water: '물',
};

/// 천간 (0 갑 ~ 9 계)
const List<String> stemKo = ['갑', '을', '병', '정', '무', '기', '경', '신', '임', '계'];
const List<String> stemHanja = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
const List<Element> stemElement = [
  Element.wood, Element.wood, Element.fire, Element.fire, Element.earth,
  Element.earth, Element.metal, Element.metal, Element.water, Element.water,
];
YinYang stemYinYang(int s) => s % 2 == 0 ? YinYang.yang : YinYang.yin;

/// 지지 (0 자 ~ 11 해)
const List<String> branchKo = ['자', '축', '인', '묘', '진', '사', '오', '미', '신', '유', '술', '해'];
const List<String> branchHanja = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
const List<String> branchAnimalKo = ['쥐', '소', '호랑이', '토끼', '용', '뱀', '말', '양', '원숭이', '닭', '개', '돼지'];
const List<Element> branchElement = [
  Element.water, Element.earth, Element.wood, Element.wood, Element.earth, Element.fire,
  Element.fire, Element.earth, Element.metal, Element.metal, Element.earth, Element.water,
];

/// 지지 음양 (체 기준). 십신은 정기(본기) 천간으로 판단한다.
YinYang branchYinYang(int b) => b % 2 == 0 ? YinYang.yang : YinYang.yin;

/// 지장간: [천간 인덱스, 사령 일수], 여기 → 중기 → 정기. 마지막 원소가 정기(본기).
/// 한국에서 널리 쓰는 월률분야 표 (申의 여기는 戊 7일 설).
const List<List<List<int>>> hiddenStems = [
  /* 子 */ [[8, 10], [9, 20]],
  /* 丑 */ [[9, 9], [7, 3], [5, 18]],
  /* 寅 */ [[4, 7], [2, 7], [0, 16]],
  /* 卯 */ [[0, 10], [1, 20]],
  /* 辰 */ [[1, 9], [9, 3], [4, 18]],
  /* 巳 */ [[4, 7], [6, 7], [2, 16]],
  /* 午 */ [[2, 10], [5, 9], [3, 11]],
  /* 未 */ [[3, 9], [1, 3], [5, 18]],
  /* 申 */ [[4, 7], [8, 7], [6, 16]],
  /* 酉 */ [[6, 10], [7, 20]],
  /* 戌 */ [[7, 9], [3, 3], [4, 18]],
  /* 亥 */ [[4, 7], [0, 7], [8, 16]],
];

/// 십신 (순서 고정: 비견 겁재 식신 상관 편재 정재 편관 정관 편인 정인)
const List<String> tenGods = ['비견', '겁재', '식신', '상관', '편재', '정재', '편관', '정관', '편인', '정인'];
const Map<String, String> tenGodHanja = {
  '비견': '比肩', '겁재': '劫財', '식신': '食神', '상관': '傷官', '편재': '偏財',
  '정재': '正財', '편관': '偏官', '정관': '正官', '편인': '偏印', '정인': '正印',
};

/// 12운성 (장생부터 순서대로)
const List<String> twelveStages = ['장생', '목욕', '관대', '건록', '제왕', '쇠', '병', '사', '묘', '절', '태', '양'];

/// 천간별 장생 지지 (양간 순행, 음간 역행)
const List<int> longLifeBranch = [11, 6, 2, 9, 2, 9, 5, 0, 8, 3];

/// 24절기 이름 (소한부터)
const List<String> solarTermKo = [
  '소한', '대한', '입춘', '우수', '경칩', '춘분', '청명', '곡우', '입하', '소만', '망종', '하지',
  '소서', '대서', '입추', '처서', '백로', '추분', '한로', '상강', '입동', '소설', '대설', '동지',
];

/// 서울 시청 경도
const double seoulLongitude = 126.978;

/// 태어난 곳: 특별시·광역시·도 단위. 도는 시·군을 더 고를 수 있다 (고르지 않으면 도 대표 경도).
class BirthRegion {
  final String name; // 화면에 보이는 이름
  final String short; // 저장용 짧은 이름 (예: 경기)
  final double longitude; // 대표 경도 (시청·도의 가운데쯤)
  final List<(String, double)> cities;
  const BirthRegion(this.name, this.short, this.longitude, [this.cities = const []]);
  bool get isAbroadOrUnknown => short == '해외' || short == '모름';
}

const List<BirthRegion> birthRegions = [
  BirthRegion('서울특별시', '서울', 126.978),
  BirthRegion('부산광역시', '부산', 129.075),
  BirthRegion('대구광역시', '대구', 128.601),
  BirthRegion('인천광역시', '인천', 126.705),
  BirthRegion('광주광역시', '광주', 126.851),
  BirthRegion('대전광역시', '대전', 127.385),
  BirthRegion('울산광역시', '울산', 129.311),
  BirthRegion('세종특별자치시', '세종', 127.289),
  BirthRegion('경기도', '경기', 127.10, [
    ('수원', 127.009), ('성남', 127.127), ('고양', 126.832), ('용인', 127.178), ('부천', 126.766),
    ('안산', 126.831), ('평택', 127.113), ('의정부', 127.034), ('파주', 126.780), ('남양주', 127.216),
  ]),
  BirthRegion('강원특별자치도', '강원', 128.20, [
    ('춘천', 127.730), ('원주', 127.920), ('강릉', 128.876), ('속초', 128.592), ('동해', 129.114), ('삼척', 129.165),
  ]),
  BirthRegion('충청북도', '충북', 127.70, [('청주', 127.489), ('충주', 127.926), ('제천', 128.191), ('옥천', 127.571)]),
  BirthRegion('충청남도', '충남', 126.85, [
    ('천안', 127.114), ('아산', 127.002), ('공주', 127.119), ('논산', 127.099), ('서산', 126.450), ('홍성', 126.661), ('보령', 126.613),
  ]),
  BirthRegion('전북특별자치도', '전북', 127.10, [('전주', 127.148), ('익산', 126.957), ('군산', 126.737), ('정읍', 126.856), ('남원', 127.390)]),
  BirthRegion('전라남도', '전남', 126.90, [
    ('목포', 126.392), ('여수', 127.662), ('순천', 127.487), ('나주', 126.711), ('광양', 127.696), ('해남', 126.599),
  ]),
  BirthRegion('경상북도', '경북', 128.75, [
    ('포항', 129.343), ('경주', 129.225), ('구미', 128.344), ('안동', 128.729), ('김천', 128.114), ('영주', 128.624),
  ]),
  BirthRegion('경상남도', '경남', 128.30, [
    ('창원', 128.681), ('김해', 128.889), ('진주', 128.108), ('양산', 129.037), ('거제', 128.621), ('통영', 128.433),
  ]),
  BirthRegion('제주특별자치도', '제주', 126.53, [('제주시', 126.531), ('서귀포', 126.560)]),
  BirthRegion('해외 (서울 기준으로 계산)', '해외', 126.978),
  BirthRegion('잘 모름 (서울 기준으로 계산)', '모름', 126.978),
];

/// 저장할 이름: '경기 성남', '경기' (시·군을 고르지 않음), '서울'
String birthPlaceLabel(int region, int? city) {
  final r = birthRegions[region];
  return city == null ? r.short : '${r.short} ${r.cities[city].$1}';
}

double birthPlaceLongitude(int region, int? city) {
  final r = birthRegions[region];
  return city == null ? r.longitude : r.cities[city].$2;
}

/// 저장된 이름에서 다시 고른 값으로 (예전 이름 '경기 수원', '서울'도 읽힘)
(int, int?) parseBirthPlace(String label) {
  final parts = label.trim().split(' ');
  final ri = birthRegions.indexWhere((r) => r.short == parts.first || r.name == label);
  if (ri < 0) return (0, null);
  if (parts.length < 2) return (ri, null);
  final ci = birthRegions[ri].cities.indexWhere((c) => c.$1 == parts.sublist(1).join(' '));
  return (ri, ci < 0 ? null : ci);
}


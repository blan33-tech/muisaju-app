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

/// 출생지 선택지 (경도). 입력 화면에서 쓴다.
const List<(String, double)> birthPlaces = [
  ('서울', 126.978), ('인천', 126.705), ('경기 수원', 127.009), ('강원 춘천', 127.730),
  ('강원 강릉', 128.876), ('대전', 127.385), ('세종', 127.289), ('충북 청주', 127.489),
  ('충남 천안', 127.114), ('광주', 126.851), ('전북 전주', 127.148), ('전남 목포', 126.392),
  ('대구', 128.601), ('경북 포항', 129.343), ('경북 안동', 128.729), ('부산', 129.075),
  ('울산', 129.311), ('경남 창원', 128.681), ('제주', 126.531),
];

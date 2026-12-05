enum EntryType { expense, income }

class Category {
  final String id; // 예: 'food'
  final String name; // 예: '식비'
  final bool isFixed; // 고정비면 true
  // 월 한도 기록(4-13). 키 = 한도를 바꾼 기간 '2026-11', 값 = 한도(원). null이면 그 달부터 한도 없음
  final Map<String, int?> limits;

  const Category({
    required this.id,
    required this.name,
    required this.isFixed,
    this.limits = const {},
  });
}

class Entry {
  final String id;
  final EntryType type;
  final int amount; // 1 ~ 100,000,000
  final DateTime date; // 날짜만 사용 (시간은 무시)
  final String? categoryId; // 지출만. 수입은 null
  final String? memo; // 예: '배달 치킨' (선택)
  final bool regret; // 지출만 의미 있음

  const Entry({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    this.categoryId,
    this.memo,
    this.regret = false,
  });
}

class AppData {
  final int? baseDay; // 기준일 1~28. null이면 첫 실행 전
  final List<Category> categories;
  final List<Entry> entries;

  const AppData({
    required this.baseDay,
    required this.categories,
    required this.entries,
  });
}

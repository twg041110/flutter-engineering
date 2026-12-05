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

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'isFixed': isFixed, 'limits': limits};

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'],
        name: json['name'],
        isFixed: json['isFixed'],
        limits: (json['limits'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, v as int?)),
      );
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name, // 'expense' 또는 'income'
        'amount': amount,
        'date': date.toIso8601String().substring(0, 10), // '2026-11-10'
        'categoryId': categoryId,
        'memo': memo,
        'regret': regret,
      };

  factory Entry.fromJson(Map<String, dynamic> json) => Entry(
        id: json['id'],
        type: EntryType.values.byName(json['type']),
        amount: json['amount'],
        date: DateTime.parse(json['date']),
        categoryId: json['categoryId'],
        memo: json['memo'],
        regret: json['regret'],
      );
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

  Map<String, dynamic> toJson() => {
        'baseDay': baseDay,
        'categories': [for (final c in categories) c.toJson()],
        'entries': [for (final e in entries) e.toJson()],
      };

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
        baseDay: json['baseDay'],
        categories: [
          for (final c in json['categories']) Category.fromJson(c),
        ],
        entries: [for (final e in json['entries']) Entry.fromJson(e)],
      );
}

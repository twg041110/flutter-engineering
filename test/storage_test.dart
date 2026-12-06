import 'package:flutter_test/flutter_test.dart';
import 'package:regret_budget/default_categories.dart';
import 'package:regret_budget/models.dart';
import 'package:regret_budget/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    // 테스트용 가짜 저장소 (매 테스트마다 빈 상태로 시작)
    SharedPreferences.setMockInitialValues({});
  });

  test('저장한 적이 없으면 첫 실행 상태(기준일 없음, 기본 카테고리, 기록 없음)', () async {
    final data = await loadAppData();
    expect(data.baseDay, null);
    expect(
      data.categories.map((c) => c.id),
      defaultCategories.map((c) => c.id),
    );
    expect(data.entries, isEmpty);
  });

  test('저장 → 불러오기 하면 모든 값이 같다', () async {
    final original = AppData(
      baseDay: 7,
      categories: [
        const Category(
          id: 'food',
          name: '식비',
          isFixed: false,
          limits: {'2026-10': 300000, '2026-11': null}, // null = 그 달부터 한도 없음
        ),
        const Category(id: 'custom_1764900000000', name: '술', isFixed: true),
      ],
      entries: [
        Entry(
          id: 'e1',
          type: EntryType.expense,
          amount: 28000,
          date: DateTime(2026, 11, 10),
          categoryId: 'food',
          memo: '배달 치킨',
          regret: true,
        ),
        Entry(
          id: 'e2',
          type: EntryType.income,
          amount: 1200000,
          date: DateTime(2026, 11, 7),
        ),
      ],
    );

    await saveAppData(original);
    final loaded = await loadAppData();

    expect(loaded.baseDay, 7);

    expect(loaded.categories.length, 2);
    for (var i = 0; i < 2; i++) {
      final a = original.categories[i], b = loaded.categories[i];
      expect(b.id, a.id);
      expect(b.name, a.name);
      expect(b.isFixed, a.isFixed);
      expect(b.limits, a.limits);
    }
    expect(loaded.categories[0].limits.containsKey('2026-11'), true);

    expect(loaded.entries.length, 2);
    for (var i = 0; i < 2; i++) {
      final a = original.entries[i], b = loaded.entries[i];
      expect(b.id, a.id);
      expect(b.type, a.type);
      expect(b.amount, a.amount);
      expect(b.date, a.date);
      expect(b.categoryId, a.categoryId);
      expect(b.memo, a.memo);
      expect(b.regret, a.regret);
    }
  });
}

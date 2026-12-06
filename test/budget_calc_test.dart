import 'package:flutter_test/flutter_test.dart';
import 'package:regret_budget/budget_calc.dart';
import 'package:regret_budget/default_categories.dart';
import 'package:regret_budget/models.dart';

DateTime d(int y, int m, int day) => DateTime(y, m, day);

Entry expense(String categoryId, int amount, DateTime date,
        {bool regret = false}) =>
    Entry(
      id: 'e',
      type: EntryType.expense,
      amount: amount,
      date: date,
      categoryId: categoryId,
      regret: regret,
    );

Entry income(int amount, DateTime date, {bool regret = false}) => Entry(
      id: 'i',
      type: EntryType.income,
      amount: amount,
      date: date,
      regret: regret,
    );

/// 9장 "화면 확인" 예시 데이터 (기준일 7일, 11월 기간)
List<Entry> sample({bool chickenRegret = true}) => [
      income(1200000, d(2026, 11, 7)),
      expense('rent', 500000, d(2026, 11, 7)),
      expense('food', 28000, d(2026, 11, 10), regret: chickenRegret), // 치킨
      expense('food', 17000, d(2026, 11, 12), regret: true), // 편의점 야식
      expense('food', 105000, d(2026, 11, 15)),
      expense('cafe', 24000, d(2026, 11, 9)),
      expense('transport', 18000, d(2026, 11, 16)),
    ];

void main() {
  final today = d(2026, 11, 16);

  group('기간 계산', () {
    test('기준일 7, 오늘 11/16 → 11/7 ~ 12/6', () {
      final p = periodFor(7, today);
      expect(p.start, d(2026, 11, 7));
      expect(p.end, d(2026, 12, 6));
    });

    test('기준일 25, 오늘 11/2 → 10/25 ~ 11/24', () {
      final p = periodFor(25, d(2026, 11, 2));
      expect(p.start, d(2026, 10, 25));
      expect(p.end, d(2026, 11, 24));
    });

    test('기준일 25: 11/24 기록은 10/25 기간, 11/25 기록은 11/25 기간', () {
      expect(periodFor(25, d(2026, 11, 24)).start, d(2026, 10, 25));
      expect(periodFor(25, d(2026, 11, 25)).start, d(2026, 11, 25));
    });

    test('기준일 1, 오늘 2/15 → 2/1 ~ 2/28', () {
      final p = periodFor(1, d(2026, 2, 15));
      expect(p.start, d(2026, 2, 1));
      expect(p.end, d(2026, 2, 28));
    });

    test('기준일 28, 오늘 2026-01-10 → 2025-12-28 ~ 2026-01-27', () {
      final p = periodFor(28, d(2026, 1, 10));
      expect(p.start, d(2025, 12, 28));
      expect(p.end, d(2026, 1, 27));
    });
  });

  group('기간 이동', () {
    final periods = selectablePeriods(7, today);

    test('고를 수 있는 기간은 12개, 첫째는 이번 기간, 마지막은 2025-12-07 ~ 2026-01-06', () {
      expect(periods.length, 12);
      expect(periods.first.start, d(2026, 11, 7));
      expect(periods.first.end, d(2026, 12, 6));
      expect(periods.last.start, d(2025, 12, 7));
      expect(periods.last.end, d(2026, 1, 6));
    });

    test('이번 기간에서 다음(›) 불가 / 이전(‹)은 10/7 ~ 11/6', () {
      expect(canGoNewer(0), false);
      expect(canGoOlder(0), true);
      expect(periods[1].start, d(2026, 10, 7));
      expect(periods[1].end, d(2026, 11, 6));
    });

    test('12번째 기간에서 이전(‹) 불가', () {
      expect(canGoOlder(11), false);
      expect(canGoNewer(11), true);
    });

    test('지난 기간(10/7 시작)을 고르면 그 기간 기록만 들어간다', () {
      final entries = [
        ...sample(),
        income(300000, d(2026, 10, 7)),
        expense('food', 20000, d(2026, 11, 6), regret: true),
      ];
      expect(remaining(entries, periods[1]), 280000);
      expect(regretTotal(entries, periods[1]), 20000);
    });
  });

  group('카테고리 예산 상태', () {
    test('한도 300,000, 지출 150,000 → 정상', () {
      expect(budgetStatus(150000, 300000), BudgetStatus.normal);
    });

    test('한도와 같음 → 정상 / 1원 많음 → 초과, 초과 금액 1', () {
      expect(budgetStatus(300000, 300000), BudgetStatus.normal);
      expect(budgetStatus(300001, 300000), BudgetStatus.over);
      expect(overAmount(300001, 300000), 1);
    });

    test('한도 없는 카테고리 → 상태 없음, 지출만 합산', () {
      final p = periodFor(7, today);
      expect(budgetStatus(150000, null), null);
      expect(spentIn(sample(), p, 'food'), 150000);
    });
  });

  group('남은 돈', () {
    final p = periodFor(7, today);

    test('수입 1,200,000, 지출 692,000 → 508,000', () {
      expect(incomeTotal(sample(), p), 1200000);
      expect(expenseTotal(sample(), p), 692000);
      expect(remaining(sample(), p), 508000);
    });

    test('수입 100,000, 지출 150,000 → -50,000', () {
      final entries = [
        income(100000, d(2026, 11, 8)),
        expense('food', 150000, d(2026, 11, 9)),
      ];
      expect(remaining(entries, p), -50000);
    });

    test('다른 기간의 기록은 합계에 포함되지 않는다', () {
      final entries = [
        ...sample(),
        income(999, d(2026, 11, 6)),
        expense('food', 999, d(2026, 12, 7)),
      ];
      expect(remaining(entries, p), 508000);
    });
  });

  group('금액 검증', () {
    test('0 ✗ · 1 ✓ · 1억 ✓ · 1억 1원 ✗ · 빈 값 ✗ · "12a" ✗', () {
      expect(parseAmount('0'), null);
      expect(parseAmount('1'), 1);
      expect(parseAmount('100000000'), 100000000);
      expect(parseAmount('100000001'), null);
      expect(parseAmount(''), null);
      expect(parseAmount('12a'), null);
    });

    test('천 단위 쉼표: 0 · 1,000 · 150,000 · 100,000,000', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(999), '999');
      expect(formatNumber(1000), '1,000');
      expect(formatNumber(150000), '150,000');
      expect(formatNumber(100000000), '100,000,000');
      expect(formatNumber(-50000), '-50,000'); // 남은 돈이 마이너스일 때
    });
  });

  group('월별 한도', () {
    const food = Category(
      id: 'food',
      name: '식비',
      isFixed: false,
      limits: {'2026-10': 300000, '2026-11': 250000},
    );

    test('기간 키는 기간 시작일의 연·월', () {
      expect(periodKey(periodFor(7, today)), '2026-11');
      expect(periodKey(periodFor(25, d(2026, 11, 2))), '2026-10');
    });

    test('9월 없음 / 10월 300,000 / 11월 250,000 / 12월 250,000', () {
      expect(limitFor(food, '2026-09'), null);
      expect(limitFor(food, '2026-10'), 300000);
      expect(limitFor(food, '2026-11'), 250000);
      expect(limitFor(food, '2026-12'), 250000);
    });

    test('11월에 200,000으로 바꾸면 11월만 바뀌고 10월은 그대로', () {
      final changed = setLimit(food, '2026-11', 200000);
      expect(limitFor(changed, '2026-11'), 200000);
      expect(limitFor(changed, '2026-10'), 300000);
    });

    test('한도 입력: 빈칸 ✓(한도 없음) · 250000 ✓ · 0 ✗ · 1억 1원 ✗ · "12a" ✗', () {
      expect(isValidLimitInput(''), true);
      expect(isValidLimitInput('  '), true);
      expect(isValidLimitInput('250000'), true);
      expect(isValidLimitInput('0'), false);
      expect(isValidLimitInput('100000001'), false);
      expect(isValidLimitInput('12a'), false);
    });

    test('11월에 빈칸으로 바꾸면 11월부터 한도 없음, 10월은 그대로', () {
      final changed = setLimit(food, '2026-11', null);
      expect(limitFor(changed, '2026-11'), null);
      expect(limitFor(changed, '2026-12'), null);
      expect(limitFor(changed, '2026-10'), 300000);
    });
  });

  group('카테고리 추가·삭제', () {
    const drink = Category(id: 'custom_1', name: '술', isFixed: false);
    final food = defaultCategories.firstWhere((c) => c.id == 'food');

    test('기록이 없는 추가 카테고리 → 삭제 가능 / 기록이 하나라도 있으면 → 삭제 불가', () {
      expect(canDelete(drink, sample()), true);
      // 지난 기간 기록이어도 삭제 불가
      final withDrink = [...sample(), expense('custom_1', 9000, d(2025, 1, 3))];
      expect(canDelete(drink, withDrink), false);
    });

    test('기본 카테고리(food 등) → 삭제·이름 수정 불가', () {
      expect(canDelete(food, []), false);
      expect(canRename(food), false);
      expect(canRename(drink), true);
    });

    test('술 ✓ · 빈 값 ✗ · 공백만 ✗ · 11자 ✗ · 식비 ✗ · "  술  " → 술', () {
      expect(validateCategoryName('술', defaultCategories), '술');
      expect(validateCategoryName('', defaultCategories), null);
      expect(validateCategoryName('   ', defaultCategories), null);
      expect(validateCategoryName('가' * 11, defaultCategories), null);
      expect(validateCategoryName('가' * 10, defaultCategories), '가' * 10);
      expect(validateCategoryName('식비', defaultCategories), null);
      expect(validateCategoryName('  술  ', defaultCategories), '술');
    });

    test('새 카테고리는 id가 custom_ + 생성 시각이고, 이름 수정이 된다', () {
      final c = newCategory('술', false, DateTime(2026, 11, 16, 9, 30));
      expect(c.id, 'custom_${DateTime(2026, 11, 16, 9, 30).millisecondsSinceEpoch}');
      expect(c.name, '술');
      expect(c.isFixed, false);
      expect(c.limits, isEmpty);
      expect(canRename(c), true);
    });

    test('이름을 바꿔도 id·고정/변동·한도 기록은 그대로', () {
      final c = setLimit(drink, '2026-11', 50000);
      final renamed = renameCategory(c, '소주');
      expect(renamed.name, '소주');
      expect(renamed.id, 'custom_1');
      expect(renamed.isFixed, false);
      expect(limitFor(renamed, '2026-11'), 50000);
    });
  });

  group('홈 화면 표시', () {
    test('기간 이름: 올해면 11월, 올해가 아니면 2025년 12월', () {
      expect(periodName(periodFor(7, today), today), '11월');
      expect(periodName(periodFor(7, d(2025, 12, 10)), today), '2025년 12월');
    });

    test('기간 표시: 11월 7일 – 12월 6일, 해가 바뀌어도 월·일만', () {
      expect(periodRange(periodFor(7, today)), '11월 7일 – 12월 6일');
      expect(periodRange(periodFor(28, d(2026, 1, 10))), '12월 28일 – 1월 27일');
    });

    test('예산 목록: 그 기간 한도가 있거나 지출이 있는 카테고리만, 기본 순서대로', () {
      final categories = [
        for (final c in defaultCategories)
          c.id == 'food'
              ? setLimit(c, '2026-11', 300000)
              : c.id == 'shopping'
                  ? setLimit(c, '2026-11', 100000) // 한도만 있고 지출 없음
                  : c.id == 'hobby'
                      ? setLimit(c, '2026-12', 50000) // 다음 기간부터 한도
                      : c,
      ];
      final shown = budgetCategories(categories, sample(), periodFor(7, today));
      expect([for (final c in shown) c.id],
          ['food', 'cafe', 'transport', 'shopping', 'rent']);
    });

    test('막대 비율: 절반 0.5, 한도 초과는 1까지만, 0원은 0', () {
      expect(barRatio(150000, 300000), 0.5);
      expect(barRatio(300001, 300000), 1.0);
      expect(barRatio(0, 300000), 0.0);
    });
  });

  group('내역 화면', () {
    Entry e(String id, int amount, DateTime date,
            {EntryType type = EntryType.expense, bool regret = false}) =>
        Entry(
            id: id,
            type: type,
            amount: amount,
            date: date,
            categoryId: type == EntryType.expense ? 'food' : null,
            regret: regret);
    final list = [
      e('a', 1200000, d(2026, 11, 7), type: EntryType.income),
      e('b', 28000, d(2026, 11, 16)),
      e('c', 1500, d(2026, 11, 16)),
      e('d', 17000, d(2026, 11, 15), regret: true),
      e('old', 9000, d(2026, 11, 6)), // 지난 기간
    ];

    test('날짜 소제목: 오늘 / 어제 · 11월 15일 / 11월 7일', () {
      expect(dayLabel(d(2026, 11, 16), today), '오늘');
      expect(dayLabel(d(2026, 11, 15), today), '어제 · 11월 15일');
      expect(dayLabel(d(2026, 11, 7), today), '11월 7일');
      expect(dayLabel(d(2026, 12, 31), d(2027, 1, 1)), '어제 · 12월 31일');
    });

    test('날짜별 묶기: 그 기간만, 최근 날짜 먼저, 같은 날은 나중에 넣은 기록이 위', () {
      final groups = groupByDate(list, periodFor(7, today));
      expect(groups.keys.toList(), [d(2026, 11, 16), d(2026, 11, 15), d(2026, 11, 7)]);
      expect([for (final x in groups[d(2026, 11, 16)]!) x.id], ['c', 'b']);
    });

    test('후회 켜기·끄기: 그 기록만 바뀌고, 수입은 바뀌지 않는다', () {
      final p = periodFor(7, today);
      final on = toggleRegret(list, 'b');
      expect(regretTotal(on, p), 45000);
      expect(regretTotal(toggleRegret(on, 'b'), p), 17000);
      expect(toggleRegret(list, 'a').first.regret, false); // 수입
    });

    test('기록 지우기·바꾸기: id로 찾아서 그 기록만', () {
      final p = periodFor(7, today);
      expect(expenseTotal(removeEntry(list, 'b'), p), 18500);
      final edited = replaceEntry(
          list, e('d', 20000, d(2026, 11, 15), regret: true)); // 같은 id
      expect(edited.length, list.length);
      expect(regretTotal(edited, p), 20000);
    });
  });

  group('후회', () {
    final p = periodFor(7, today);

    test('변동비 192,000 중 후회 45,000 → 합계 45,000, 비율 23%', () {
      expect(regretTotal(sample(), p), 45000);
      expect(regretPercent(sample(), defaultCategories, p), 23);
    });

    test('후회 하나(치킨 28,000)를 끄면 합계가 그만큼 줄어든다', () {
      expect(regretTotal(sample(chickenRegret: false), p), 17000);
    });

    test('수입 기록은 후회 합계에 들어가지 않는다', () {
      final entries = [...sample(), income(50000, d(2026, 11, 8), regret: true)];
      expect(regretTotal(entries, p), 45000);
    });
  });
}

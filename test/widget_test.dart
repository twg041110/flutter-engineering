import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regret_budget/budget_calc.dart';
import 'package:regret_budget/default_categories.dart';
import 'package:regret_budget/main.dart';
import 'package:regret_budget/models.dart';
import 'package:regret_budget/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 기준일 7일로 첫 실행을 마친 상태 (식비는 2026-10부터 한도 300,000)
void savedData() {
  final categories = [...defaultCategories];
  categories[0] = setLimit(categories[0], '2026-10', 300000);
  final data = AppData(baseDay: 7, categories: categories, entries: const []);
  SharedPreferences.setMockInitialValues({'app_data': jsonEncode(data.toJson())});
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('처음 실행하면 온보딩이 나오고, 시작하기를 누르면 저장 후 탭 화면으로 간다',
      (tester) async {
    await tester.pumpWidget(const RegretBudgetApp());
    await tester.pumpAndSettle();
    expect(find.text('한 달이 시작되는 날을 골라 주세요'), findsOneWidget);

    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('limit_food')), '300000');
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('홈 화면은 6단계에서 만들어요'), findsOneWidget);
    final saved = await loadAppData();
    expect(saved.baseDay, 1); // 기본값 1일
    final key = periodKey(periodFor(1, DateTime.now()));
    expect(limitFor(saved.categories[0], key), 300000);
  });

  testWidgets('기준일이 저장돼 있으면 온보딩 없이 탭 화면이 나온다', (tester) async {
    savedData();
    await tester.pumpWidget(const RegretBudgetApp());
    await tester.pumpAndSettle();

    expect(find.text('한 달이 시작되는 날을 골라 주세요'), findsNothing);
    expect(find.text('홈 화면은 6단계에서 만들어요'), findsOneWidget);
  });

  testWidgets('설정: 0은 안내가 뜨고 저장 안 됨, 250000은 이번 기간부터 저장', (tester) async {
    savedData();
    await tester.pumpWidget(const RegretBudgetApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();

    final period = periodFor(7, DateTime.now());
    final key = periodKey(period);
    expect(find.text('바꾼 한도는 ${period.start.month}월부터 적용돼요'), findsOneWidget);
    expect(find.text('300000'), findsOneWidget); // 지난 기간 한도가 이어져서 보임

    final food = find.byKey(const ValueKey('limit_food'));
    await tester.enterText(food, '0');
    await tester.pumpAndSettle();
    expect(find.text('1원 ~ 1억 원 사이로 입력해 주세요'), findsOneWidget);
    expect(limitFor((await loadAppData()).categories[0], key), 300000);

    await tester.enterText(food, '250000');
    await tester.pumpAndSettle();
    final saved = (await loadAppData()).categories[0];
    expect(limitFor(saved, key), 250000);
    expect(limitFor(saved, '2026-10'), 300000); // 지난 기간은 그대로
  });
}

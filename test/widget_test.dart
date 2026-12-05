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
void savedData({
  List<Category> extra = const [],
  List<Entry> entries = const [],
}) {
  final categories = [...defaultCategories, ...extra];
  categories[0] = setLimit(categories[0], '2026-10', 300000);
  final data = AppData(baseDay: 7, categories: categories, entries: entries);
  SharedPreferences.setMockInitialValues({'app_data': jsonEncode(data.toJson())});
}

const drink = Category(id: 'custom_1', name: '술', isFixed: false);

Future<void> openApp(WidgetTester tester) async {
  // 기본 테스트 화면(800×600)은 휴대폰보다 낮아서 아래쪽 칸이 안 보인다 → 휴대폰 크기로
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const RegretBudgetApp());
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

bool saveEnabled(WidgetTester tester) =>
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, '저장'))
        .onPressed !=
    null;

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

  testWidgets('설정 › 카테고리별 한도: 0은 안내가 뜨고 저장 안 됨, 250000은 이번 기간부터 저장', (
    tester,
  ) async {
    savedData();
    await openApp(tester);
    await tapText(tester, '설정');
    await tapText(tester, '카테고리별 한도');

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

  stepFiveTests();
}

void stepFiveTests() {
  group('5단계 입력 화면', () {
    testWidgets('0원·1억 1원은 저장 버튼이 꺼지고, 28,000원 식비는 저장된다', (tester) async {
      savedData();
      await openApp(tester);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.text('기록 추가'), findsOneWidget);

      final amount = find.byKey(const ValueKey('amount'));
      await tester.enterText(amount, '0');
      await tester.pumpAndSettle();
      expect(find.text('1원 ~ 1억 원 사이로 입력해 주세요'), findsOneWidget);
      await tapText(tester, '식비');
      expect(saveEnabled(tester), false);

      await tester.enterText(amount, '100000001');
      await tester.pumpAndSettle();
      expect(find.text('100,000,001원'), findsOneWidget);
      expect(saveEnabled(tester), false);

      await tester.enterText(amount, '28000');
      await tester.pumpAndSettle();
      expect(find.text('28,000원'), findsOneWidget);
      final memo = find.byKey(const ValueKey('memo'));
      await tester.scrollUntilVisible(
        memo,
        100,
        scrollable: find.byType(Scrollable).first,
      ); // 화면 아래쪽이라 스크롤
      await tester.enterText(memo, '배달 치킨');
      await tapText(tester, '저장');

      expect(find.text('기록 추가'), findsNothing); // 이전 화면으로 돌아감
      final e = (await loadAppData()).entries.single;
      expect(e.type, EntryType.expense);
      expect(e.amount, 28000);
      expect(e.categoryId, 'food');
      expect(e.memo, '배달 치킨');
      expect(e.regret, false);
    });

    testWidgets('지출은 카테고리를 골라야 저장되고, 수입은 카테고리 없이 저장된다', (tester) async {
      savedData();
      await openApp(tester);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('amount')), '1200000');
      await tester.pumpAndSettle();
      expect(saveEnabled(tester), false); // 카테고리를 안 고름

      await tapText(tester, '수입');
      expect(find.text('식비'), findsNothing); // 수입은 카테고리 없음
      await tapText(tester, '저장');
      final e = (await loadAppData()).entries.single;
      expect(e.type, EntryType.income);
      expect(e.categoryId, null);
    });

    testWidgets('+ 로 술(변동)을 추가하면 바로 선택되고, 저장하면 술 기록이 된다', (tester) async {
      savedData();
      await openApp(tester);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('amount')), '9000');
      await tester.pumpAndSettle();
      final add = find.byKey(const ValueKey('add_category'));
      await tester.ensureVisible(add); // 화면 아래쪽이라 스크롤
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();

      final name = find.byKey(const ValueKey('category_name'));
      await tester.enterText(name, '식비');
      await tester.pumpAndSettle();
      expect(find.text('1~10자, 다른 카테고리와 겹치지 않게 입력해 주세요'), findsOneWidget);
      await tester.enterText(name, '  술  ');
      await tester.pumpAndSettle(); // 다시 그려야 추가 버튼이 켜짐
      await tapText(tester, '추가');
      expect(saveEnabled(tester), true); // 술이 이미 선택돼 있음
      await tapText(tester, '저장');

      final saved = await loadAppData();
      final added = saved.categories.last;
      expect(added.name, '술');
      expect(added.isFixed, false);
      expect(added.id.startsWith('custom_'), true);
      expect(saved.entries.single.categoryId, added.id);
    });
  });

  testWidgets('날짜 칸을 누르면 한국어 달력이 뜬다', (tester) async {
    savedData();
    await openApp(tester);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();

    expect(find.text('날짜 선택'), findsOneWidget);
    expect(find.text('취소'), findsOneWidget);
    expect(find.text('확인'), findsOneWidget);
  });

  group('5단계 설정', () {
    testWidgets('기준일 줄에 7일이 보이고, 3일을 고르면 확인 창 후 저장된다', (tester) async {
      savedData();
      await openApp(tester);
      await tapText(tester, '설정');
      expect(find.text('7일'), findsOneWidget);
      expect(find.text('1.0.0'), findsOneWidget);

      await tapText(tester, '한 달이 시작되는 날');
      await tapText(tester, '3일');
      expect(find.text('기준일을 바꾸면 기록이 새 기간으로 다시 묶여요'), findsOneWidget);
      await tapText(tester, '바꾸기');
      expect(find.text('3일'), findsOneWidget);
      expect((await loadAppData()).baseDay, 3);
    });

    testWidgets('기록이 있는 술은 삭제가 안 되고 이름만 바뀐다', (tester) async {
      savedData(
        extra: [drink],
        entries: [
          Entry(
            id: 'e1',
            type: EntryType.expense,
            amount: 9000,
            date: DateTime(2025, 1, 3),
            categoryId: 'custom_1',
          ),
        ],
      );
      await openApp(tester);
      await tapText(tester, '설정');
      await tapText(tester, '카테고리 관리');
      await tapText(tester, '식비'); // 기본 카테고리는 눌러도 창이 안 뜸
      expect(find.text('카테고리 수정'), findsNothing);

      await tapText(tester, '술');
      expect(find.text('이 카테고리로 쓴 기록이 있어서 삭제할 수 없어요'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '삭제'))
            .onPressed,
        null,
      );
      await tester.enterText(find.byKey(const ValueKey('category_name')), '소주');
      await tester.pumpAndSettle(); // 다시 그려야 저장 버튼이 켜짐
      await tapText(tester, '저장');

      expect(find.text('소주'), findsOneWidget);
      final c = (await loadAppData()).categories.last;
      expect((c.id, c.name), ('custom_1', '소주'));
    });

    testWidgets('기록이 없는 술은 삭제된다', (tester) async {
      savedData(extra: [drink]);
      await openApp(tester);
      await tapText(tester, '설정');
      await tapText(tester, '카테고리 관리');
      await tapText(tester, '술');
      await tapText(tester, '삭제');

      expect(find.text('술'), findsNothing);
      expect((await loadAppData()).categories.length, defaultCategories.length);
    });

    testWidgets('모든 데이터 지우기 → 확인하면 첫 실행 화면이 나온다', (tester) async {
      savedData(extra: [drink]);
      await openApp(tester);
      await tapText(tester, '설정');
      await tapText(tester, '모든 데이터 지우기');
      expect(find.text('모든 기록과 설정이 지워져요. 되돌릴 수 없어요'), findsOneWidget);
      await tapText(tester, '지우기');

      expect(find.text('한 달이 시작되는 날을 골라 주세요'), findsOneWidget);
      final saved = await loadAppData();
      expect(saved.baseDay, null);
      expect(saved.categories.length, defaultCategories.length);
    });
  });
}

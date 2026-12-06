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
  SharedPreferences.setMockInitialValues({
    'app_data': jsonEncode(data.toJson()),
  });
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

  testWidgets('처음 실행하면 온보딩이 나오고, 시작하기를 누르면 저장 후 탭 화면으로 간다', (tester) async {
    await tester.pumpWidget(const RegretBudgetApp());
    await tester.pumpAndSettle();
    expect(find.text('한 달이 시작되는 날을 골라 주세요'), findsOneWidget);

    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('limit_food')), '300000');
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();

    expect(find.text('이번 달 남은 돈'), findsOneWidget);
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
    expect(find.text('이번 달 남은 돈'), findsOneWidget);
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
  stepSixTests();
  stepSevenTests();
  stepEightTests();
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

/// 9장 예시 데이터를 오늘이 속한 기간에 맞춰 저장 (기준일 7일)
/// 한도는 지난 기간에 넣어 둬서 이번 기간에도 이어진다. 지난 기간에는 식비 10,000원 하나.
void homeData({int cafeLimit = 80000}) {
  final periods = selectablePeriods(7, DateTime.now());
  final now = periods[0].start, before = periods[1].start;
  final prevKey = periodKey(periods[1]);
  const limits = {'food': 300000, 'transport': 60000, 'rent': 500000};
  final categories = [
    for (final c in defaultCategories)
      c.id == 'cafe'
          ? setLimit(c, prevKey, cafeLimit)
          : limits.containsKey(c.id)
          ? setLimit(c, prevKey, limits[c.id])
          : c,
  ];
  var n = 0;
  Entry e(
    int amount,
    String? category, {
    bool regret = false,
    DateTime? date,
  }) => Entry(
    id: 'e${n++}',
    type: category == null ? EntryType.income : EntryType.expense,
    amount: amount,
    date: date ?? now,
    categoryId: category,
    regret: regret,
  );
  final entries = [
    e(1200000, null),
    e(500000, 'rent'),
    e(28000, 'food', regret: true), // 치킨
    e(17000, 'food', regret: true), // 편의점 야식
    e(105000, 'food'),
    e(24000, 'cafe'),
    e(18000, 'transport'),
    e(10000, 'food', date: before), // 지난 기간
  ];
  final data = AppData(baseDay: 7, categories: categories, entries: entries);
  SharedPreferences.setMockInitialValues({
    'app_data': jsonEncode(data.toJson()),
  });
}

Finder richText(String text) => find.text(text, findRichText: true);

void stepSixTests() {
  group('6단계 홈', () {
    final today = DateTime.now();
    final periods = selectablePeriods(7, today);

    testWidgets('체크리스트 1~4: 기간, 남은 돈, 후회 요약, 예산 막대', (tester) async {
      homeData();
      await openApp(tester);

      expect(find.text(periodName(periods[0], today)), findsOneWidget);
      expect(find.text(periodRange(periods[0])), findsOneWidget);
      expect(find.text('508,000원'), findsOneWidget);
      expect(find.text('수입 1,200,000원 · 지출 692,000원'), findsOneWidget);
      expect(find.text('이번 달 후회한 지출'), findsOneWidget);
      expect(find.text('45,000원'), findsOneWidget);
      expect(find.text('변동비의 23%'), findsOneWidget);
      expect(richText('150,000 / 300,000원'), findsOneWidget);
      expect(richText('500,000 / 500,000원'), findsOneWidget);
      expect(find.text('고정'), findsOneWidget); // 월세
      expect(find.textContaining('초과'), findsNothing);
      expect(find.text('쇼핑'), findsNothing); // 한도도 지출도 없음
    });

    testWidgets('한도를 넘으면 빨간 초과 글자', (tester) async {
      homeData(cafeLimit: 20000);
      await openApp(tester);
      expect(richText('24,000 / 20,000원'), findsOneWidget);
      expect(find.text('4,000원 초과'), findsOneWidget);
    });

    testWidgets('체크리스트 9: ‹ 누르면 지난 기간, 이번 기간에서는 › 안 눌림', (tester) async {
      homeData();
      await openApp(tester);
      IconButton button(IconData icon) =>
          tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));
      expect(button(Icons.chevron_right).onPressed, null);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      final name = periodName(periods[1], today);
      expect(find.text(name), findsOneWidget);
      expect(find.text(periodRange(periods[1])), findsOneWidget);
      expect(find.text('$name 남은 돈'), findsOneWidget);
      expect(find.text('-10,000원'), findsOneWidget); // 그 기간 기록만
      expect(find.text('아직 후회한 지출이 없어요'), findsOneWidget);
      expect(richText('10,000 / 300,000원'), findsOneWidget);
      expect(button(Icons.chevron_right).onPressed, isNotNull);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('이번 달 남은 돈'), findsOneWidget);
    });

    testWidgets('체크리스트 10: 기간 이름을 누르면 목록, 고르면 그 기간으로', (tester) async {
      homeData();
      await openApp(tester);
      await tapText(tester, periodName(periods[0], today));
      final p = periods[1];
      expect(find.byIcon(Icons.check), findsOneWidget); // 지금 보는 기간
      await tapText(tester, '${p.start.year}년 ${p.start.month}월');

      expect(find.text('${periodName(p, today)} 남은 돈'), findsOneWidget);
    });

    testWidgets('체크리스트 5: + 로 지출을 추가하면 홈 숫자가 바로 바뀐다', (tester) async {
      homeData();
      await openApp(tester);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('amount')), '10000');
      await tester.pumpAndSettle();
      await tapText(tester, '식비');
      await tapText(tester, '저장');

      expect(find.text('498,000원'), findsOneWidget);
      expect(richText('160,000 / 300,000원'), findsOneWidget);
    });

    testWidgets('체크리스트 13: 식비 한도를 250,000으로 바꾸면 이번 기간만 바뀐다', (tester) async {
      homeData();
      await openApp(tester);
      await tapText(tester, '설정');
      await tapText(tester, '카테고리별 한도');
      await tester.enterText(
        find.byKey(const ValueKey('limit_food')),
        '250000',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byType(BackButton),
      ); // 앱이 한국어라 pageBack()은 'Back'을 못 찾음
      await tester.pumpAndSettle();
      await tapText(tester, '홈');

      expect(richText('150,000 / 250,000원'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(richText('10,000 / 300,000원'), findsOneWidget); // 지난 기간은 그대로
    });
  });
}

/// homeData의 기록 id: e2 = 식비 28,000(후회), e3 = 식비 17,000(후회), e6 = 교통 18,000, e7 = 지난 기간 식비 10,000
void stepSevenTests() {
  group('7단계 내역', () {
    final today = DateTime.now();
    final periods = selectablePeriods(7, today);

    Future<void> openHistory(WidgetTester tester) async {
      homeData();
      await openApp(tester);
      await tapText(tester, '내역');
    }

    Future<Entry> savedEntry(String id) async =>
        (await loadAppData()).entries.firstWhere((e) => e.id == id);

    testWidgets('체크리스트 6: 후회 요약과 날짜별 목록', (tester) async {
      await openHistory(tester);
      expect(find.text('내역'), findsWidgets);
      expect(find.text('이번 달 후회한 지출'), findsOneWidget);
      expect(find.text('45,000원'), findsOneWidget);
      expect(find.text('변동비의 23%'), findsOneWidget);
      expect(find.text(dayLabel(periods[0].start, today)), findsOneWidget);
      expect(find.text('-28,000원'), findsOneWidget);
      expect(find.text('+1,200,000원'), findsOneWidget);
      expect(find.text('-10,000원'), findsNothing); // 지난 기간 기록은 안 보임
    });

    testWidgets('체크리스트 7: 후회를 끄고 켜면 내역과 홈 합계가 바로 바뀐다', (tester) async {
      await openHistory(tester);
      final chicken = find.byKey(const ValueKey('regret_e2'));
      // 켜짐은 글자로도 구분 (6-1): 켜짐 '✓ 후회', 꺼짐 '후회'
      expect(
        find.descendant(of: chicken, matching: find.text('✓ 후회')),
        findsOneWidget,
      );
      await tester.tap(chicken);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: chicken, matching: find.text('후회')),
        findsOneWidget,
      );
      expect(find.text('17,000원'), findsOneWidget);
      expect(find.text('변동비의 9%'), findsOneWidget); // 17,000 ÷ 192,000
      expect((await savedEntry('e2')).regret, false);

      await tapText(tester, '홈');
      expect(find.text('17,000원'), findsOneWidget);
      await tapText(tester, '내역');
      await tester.tap(chicken);
      await tester.pumpAndSettle();
      expect(find.text('45,000원'), findsOneWidget);
    });

    testWidgets('체크리스트 8: 휴지통을 눌러 삭제하면 홈과 내역 합계가 바로 바뀐다', (tester) async {
      await openHistory(tester);
      expect(
        find.byKey(const ValueKey('delete_e0')),
        findsOneWidget,
      ); // 수입도 삭제 가능
      await tester.tap(find.byKey(const ValueKey('delete_e6'))); // 교통 18,000
      await tester.pumpAndSettle();
      expect(find.text('이 기록을 삭제할까요?'), findsOneWidget);
      await tapText(tester, '삭제');

      expect(find.text('-18,000원'), findsNothing);
      expect((await loadAppData()).entries.any((e) => e.id == 'e6'), false);
      await tapText(tester, '홈');
      expect(find.text('526,000원'), findsOneWidget);
    });

    testWidgets('체크리스트 14: 치킨을 눌러 30,000으로 고치면 남은 돈 506,000·후회 47,000', (
      tester,
    ) async {
      await openHistory(tester);
      await tester.tap(find.byKey(const ValueKey('entry_e2')));
      await tester.pumpAndSettle();
      expect(find.text('기록 수정'), findsOneWidget);
      expect(find.text('28,000원'), findsOneWidget); // 값이 채워져 있음

      await tester.enterText(find.byKey(const ValueKey('amount')), '30000');
      await tester.pumpAndSettle();
      await tapText(tester, '저장');

      expect(find.text('47,000원'), findsOneWidget);
      final e = await savedEntry('e2'); // 같은 기록(id 유지), 후회 유지
      expect((e.amount, e.regret, e.categoryId), (30000, true, 'food'));
      expect((await loadAppData()).entries.length, 8);
      await tapText(tester, '홈');
      expect(find.text('506,000원'), findsOneWidget);
    });

    testWidgets('지출을 수입으로 고치면 카테고리와 후회가 지워진다', (tester) async {
      await openHistory(tester);
      await tester.tap(find.byKey(const ValueKey('entry_e2')));
      await tester.pumpAndSettle();
      await tapText(tester, '수입');
      await tapText(tester, '저장');

      final e = await savedEntry('e2');
      expect((e.type, e.categoryId, e.regret), (EntryType.income, null, false));
    });

    testWidgets('지난 기간에서도 후회가 되고, 홈도 같은 기간을 본다', (tester) async {
      await openHistory(tester);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      final name = periodName(periods[1], today);
      expect(find.text('$name 후회한 지출'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('regret_e7')));
      await tester.pumpAndSettle();
      expect(find.text('10,000원'), findsOneWidget);

      await tapText(tester, '홈');
      expect(find.text('$name 남은 돈'), findsOneWidget);
    });
  });
}

void stepEightTests() {
  testWidgets('8단계: 앱을 껐다 켜도 기준일·한도·기록·후회 표시가 그대로', (tester) async {
    await openApp(tester); // 저장된 데이터 없음 → 첫 실행
    await tester.tap(find.text('1일'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7일').last);
    await tester.pumpAndSettle();
    await tapText(tester, '다음');
    await tester.enterText(find.byKey(const ValueKey('limit_food')), '300000');
    await tester.pumpAndSettle();
    await tapText(tester, '시작하기');

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('amount')), '28000');
    await tester.enterText(find.byKey(const ValueKey('memo')), '배달 치킨');
    await tester.pumpAndSettle();
    await tapText(tester, '식비');
    await tapText(tester, '저장');
    await tapText(tester, '내역');
    await tapText(tester, '후회');
    expect(find.text('✓ 후회'), findsOneWidget);

    // 앱 끄기 → 다시 켜기: 화면을 모두 없앤 뒤 저장소에서 새로 불러온다
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const RegretBudgetApp());
    await tester.pumpAndSettle();

    expect(find.text('한 달이 시작되는 날을 골라 주세요'), findsNothing);
    expect(richText('28,000 / 300,000원'), findsOneWidget); // 한도·기록
    expect(find.text('28,000원'), findsOneWidget); // 후회 합계
    await tapText(tester, '내역');
    expect(find.text('배달 치킨'), findsOneWidget);
    expect(find.text('✓ 후회'), findsOneWidget);
    await tapText(tester, '설정');
    expect(find.text('7일'), findsOneWidget); // 기준일
  });
}

// CLAUDE.md 4장의 계산 규칙. 화면 코드 없이 순수 함수만 둔다.
import 'models.dart';

// ── 4-1 기간 ──

/// 한 기간. start ~ end 둘 다 포함, 날짜만 사용
class Period {
  final DateTime start;
  final DateTime end;
  const Period(this.start, this.end);

  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }
}

// DateTime은 0월·13월을 알아서 작년 12월·내년 1월로 바꿔 준다.
Period _periodStarting(int year, int month, int baseDay) => Period(
    DateTime(year, month, baseDay), DateTime(year, month + 1, baseDay - 1));

/// date가 속한 기간
Period periodFor(int baseDay, DateTime date) {
  final month = date.day >= baseDay ? date.month : date.month - 1;
  return _periodStarting(date.year, month, baseDay);
}

// ── 4-11 기간 이동 ──

const periodCount = 12;

/// 이번 기간 포함 최근 12개, 최신이 0번
List<Period> selectablePeriods(int baseDay, DateTime today) {
  final current = periodFor(baseDay, today);
  return [
    for (var i = 0; i < periodCount; i++)
      _periodStarting(current.start.year, current.start.month - i, baseDay),
  ];
}

bool canGoNewer(int index) => index > 0; // ›
bool canGoOlder(int index) => index < periodCount - 1; // ‹

/// 기간 이름: 시작일의 월. 올해가 아니면 연도를 붙인다 ('11월', '2025년 12월')
String periodName(Period p, DateTime today) => p.start.year == today.year
    ? '${p.start.month}월'
    : '${p.start.year}년 ${p.start.month}월';

/// '11월 7일 – 12월 6일'
String periodRange(Period p) =>
    '${p.start.month}월 ${p.start.day}일 – ${p.end.month}월 ${p.end.day}일';

// ── 4-3 남은 돈 ──

Iterable<Entry> _inPeriod(List<Entry> entries, Period p, EntryType type) =>
    entries.where((e) => e.type == type && p.contains(e.date));

int _sum(Iterable<Entry> entries) => entries.fold(0, (s, e) => s + e.amount);

int incomeTotal(List<Entry> entries, Period p) =>
    _sum(_inPeriod(entries, p, EntryType.income));

int expenseTotal(List<Entry> entries, Period p) =>
    _sum(_inPeriod(entries, p, EntryType.expense));

int remaining(List<Entry> entries, Period p) =>
    incomeTotal(entries, p) - expenseTotal(entries, p);

/// 한 카테고리에 쓴 돈
int spentIn(List<Entry> entries, Period p, String categoryId) => _sum(
    _inPeriod(entries, p, EntryType.expense)
        .where((e) => e.categoryId == categoryId));

// ── 4-6 예산 상태 ──

enum BudgetStatus { normal, over }

/// 한도가 없으면 null
BudgetStatus? budgetStatus(int spent, int? limit) {
  if (limit == null) return null;
  return spent > limit ? BudgetStatus.over : BudgetStatus.normal;
}

int overAmount(int spent, int limit) => spent > limit ? spent - limit : 0;

/// 막대 채움 비율 0~1 (한도를 넘어도 100%까지만)
double barRatio(int spent, int limit) => (spent / limit).clamp(0.0, 1.0);

/// 홈 예산 목록에 보일 카테고리: 그 기간 한도가 있거나 지출이 있는 것 (6-3)
List<Category> budgetCategories(
        List<Category> categories, List<Entry> entries, Period p) =>
    [
      for (final c in categories)
        if (limitFor(c, periodKey(p)) != null || spentIn(entries, p, c.id) > 0) c
    ];

// ── 4-7 후회 ──

int regretTotal(List<Entry> entries, Period p) =>
    _sum(_inPeriod(entries, p, EntryType.expense).where((e) => e.regret));

/// 후회 합계 ÷ 변동비 지출 합계, 정수 %로 반올림
int regretPercent(List<Entry> entries, List<Category> categories, Period p) {
  final variableIds = {for (final c in categories) if (!c.isFixed) c.id};
  final variable = _sum(_inPeriod(entries, p, EntryType.expense)
      .where((e) => variableIds.contains(e.categoryId)));
  if (variable == 0) return 0; // 변동비 지출이 없으면 0%
  return (regretTotal(entries, p) * 100 / variable).round();
}

/// 후회 켜기·끄기. 지출만 바뀐다 (수입은 후회 불가)
List<Entry> toggleRegret(List<Entry> entries, String id) => [
      for (final e in entries)
        e.id == id && e.type == EntryType.expense
            ? Entry(
                id: e.id,
                type: e.type,
                amount: e.amount,
                date: e.date,
                categoryId: e.categoryId,
                memo: e.memo,
                regret: !e.regret)
            : e
    ];

// ── 6-5 내역 ──

/// 날짜 소제목: '오늘', '어제 · 11월 15일', '11월 7일'
String dayLabel(DateTime day, DateTime today) {
  final md = '${day.month}월 ${day.day}일';
  if (day == DateTime(today.year, today.month, today.day)) return '오늘';
  if (day == DateTime(today.year, today.month, today.day - 1)) return '어제 · $md';
  return md;
}

/// 그 기간 기록을 날짜별로 묶는다. 최근 날짜가 먼저, 같은 날은 나중에 넣은 기록이 위
Map<DateTime, List<Entry>> groupByDate(List<Entry> entries, Period p) {
  final groups = <DateTime, List<Entry>>{};
  for (final e in entries.reversed) {
    if (!p.contains(e.date)) continue;
    final day = DateTime(e.date.year, e.date.month, e.date.day);
    (groups[day] ??= []).add(e);
  }
  final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return {for (final day in days) day: groups[day]!};
}

List<Entry> removeEntry(List<Entry> entries, String id) =>
    [for (final e in entries) if (e.id != id) e];

/// 같은 id의 기록을 바꾼다 (기록 수정)
List<Entry> replaceEntry(List<Entry> entries, Entry entry) =>
    [for (final e in entries) e.id == entry.id ? entry : e];

// ── 4-8 금액 ──

const maxAmount = 100000000;

/// 올바르면 금액, 아니면 null
int? parseAmount(String input) {
  final n = int.tryParse(input);
  if (n == null || n < 1 || n > maxAmount) return null;
  return n;
}

/// 천 단위 쉼표: 150000 → '150,000'
String formatNumber(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

// ── 4-12 카테고리 추가·수정·삭제 ──

/// 올바르면 앞뒤 공백을 뺀 이름, 아니면 null
String? validateCategoryName(String input, List<Category> categories) {
  final name = input.trim();
  if (name.isEmpty || name.length > 10) return null;
  if (categories.any((c) => c.name == name)) return null;
  return name;
}

/// 직접 추가하는 카테고리. id = 'custom_' + 생성 시각
Category newCategory(String name, bool isFixed, DateTime now) => Category(
    id: 'custom_${now.millisecondsSinceEpoch}', name: name, isFixed: isFixed);

/// 이름만 바꾼 새 카테고리 (id·고정/변동·한도 기록은 그대로)
Category renameCategory(Category c, String name) =>
    Category(id: c.id, name: name, isFixed: c.isFixed, limits: c.limits);

bool canRename(Category c) => c.id.startsWith('custom_');

/// 직접 추가했고, 그 카테고리로 쓴 기록이 하나도 없을 때만
bool canDelete(Category c, List<Entry> entries) =>
    canRename(c) && !entries.any((e) => e.categoryId == c.id);

// ── 4-13 월별 한도 ──

/// 기간 키: 기간 시작일의 연·월 '2026-11'
String periodKey(Period p) =>
    '${p.start.year}-${p.start.month.toString().padLeft(2, '0')}';

/// key 이하인 기록 중 가장 최근 것. 없으면 null
int? limitFor(Category c, String key) {
  String? latest;
  for (final k in c.limits.keys) {
    if (k.compareTo(key) <= 0 && (latest == null || k.compareTo(latest) > 0)) {
      latest = k;
    }
  }
  return latest == null ? null : c.limits[latest];
}

/// 한도 입력칸 검사: 빈칸(한도 없음)이거나 올바른 금액이면 true
bool isValidLimitInput(String input) =>
    input.trim().isEmpty || parseAmount(input.trim()) != null;

/// key 기간의 한도를 바꾼 새 카테고리 (같은 키는 덮어씀)
Category setLimit(Category c, String key, int? limit) => Category(
      id: c.id,
      name: c.name,
      isFixed: c.isFixed,
      limits: {...c.limits, key: limit},
    );

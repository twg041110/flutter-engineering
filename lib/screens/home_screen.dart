import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';

/// 홈 화면 (6-3): 남은 돈, 수입·지출, 후회 요약, 카테고리별 예산
class HomeScreen extends StatelessWidget {
  final AppData data;
  final int periodIndex; // 지금 보는 기간 (0 = 이번 기간). 내역과 함께 쓰므로 앱 맨 위가 가진다
  final ValueChanged<int> onPeriodChanged;

  const HomeScreen({
    super.key,
    required this.data,
    required this.periodIndex,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final periods = selectablePeriods(data.baseDay!, today);
    final p = periods[periodIndex];
    final entries = data.entries;
    // 이번 기간이면 '이번 달', 지난 기간이면 '10월'
    final which = periodIndex == 0 ? '이번 달' : periodName(p, today);
    final left = remaining(entries, p);
    final shown = budgetCategories(data.categories, entries, p);

    return ColoredBox(
      color: kPageBg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), // 아래는 + 버튼 자리
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: PeriodHeader(
              title: '홈',
              periods: periods,
              index: periodIndex,
              onChanged: onPeriodChanged,
            ),
          ),
          const SizedBox(height: 16),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$which 남은 돈', style: kLabelStyle),
                const SizedBox(height: 4),
                Text(
                  '${formatNumber(left)}원',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: left < 0 ? kRedText : kText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '수입 ${formatNumber(incomeTotal(entries, p))}원 · '
                  '지출 ${formatNumber(expenseTotal(entries, p))}원',
                  style: kLabelStyle,
                ),
              ],
            ),
          ),
          RegretSummary(
            label: '$which 후회한 지출',
            total: regretTotal(entries, p),
            percent: regretPercent(entries, data.categories, p),
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '예산',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: kText,
                  ),
                ),
                if (shown.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      '한도를 정하거나 지출을 기록하면 여기에 보여요',
                      style: TextStyle(fontSize: 14, color: kSubText),
                    ),
                  ),
                for (final c in shown)
                  _BudgetRow(
                    category: c,
                    spent: spentIn(entries, p, c.id),
                    limit: limitFor(c, periodKey(p)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 흰색 둥근 카드 (카드형 화면)
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

/// 예산 한 줄: 아이콘 + `식비 ··· 150,000 / 300,000원` + 둥근 막대 (4-6)
class _BudgetRow extends StatelessWidget {
  final Category category;
  final int spent;
  final int? limit; // 그 기간 한도. 없으면 막대 없이 쓴 돈만

  const _BudgetRow({
    required this.category,
    required this.spent,
    required this.limit,
  });

  @override
  Widget build(BuildContext context) {
    final limit = this.limit;
    final over =
        limit != null && budgetStatus(spent, limit) == BudgetStatus.over;
    final barColor = category.isFixed ? kFixedBar : (over ? kRedBar : kPrimary);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryIcon(category),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(fontSize: 15, color: kText),
                    ),
                    const SizedBox(width: 8),
                    // 금액이 길어 자리가 모자라면 글자를 조금 줄인다
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                            TextSpan(
                              text: formatNumber(spent),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: kText,
                              ),
                              children: [
                                TextSpan(
                                  text: limit == null
                                      ? '원'
                                      : ' / ${formatNumber(limit)}원',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w400,
                                    color: kSubText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (limit != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    height: 8,
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: kLine,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FractionallySizedBox(
                      widthFactor: barRatio(spent, limit),
                      child: Container(
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
                // 상태는 색만이 아니라 글자로도 (6-1)
                if (category.isFixed)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      '고정',
                      style: TextStyle(fontSize: 12, color: kSubText),
                    ),
                  )
                else if (over)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${formatNumber(overAmount(spent, limit))}원 초과',
                      style: const TextStyle(fontSize: 12, color: kRedText),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

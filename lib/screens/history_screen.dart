import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';
import 'entry_form_screen.dart';

/// 내역 화면 (6-5): 후회 요약, 날짜별 기록 목록, 후회 버튼, 삭제(휴지통), 수정(누르기)
class HistoryScreen extends StatelessWidget {
  final AppData data;
  final ValueChanged<AppData> onChanged;
  final int periodIndex; // 홈과 같은 기간을 본다
  final ValueChanged<int> onPeriodChanged;

  const HistoryScreen({
    super.key,
    required this.data,
    required this.onChanged,
    required this.periodIndex,
    required this.onPeriodChanged,
  });

  void _setEntries(List<Entry> entries) => onChanged(
    AppData(
      baseDay: data.baseDay,
      categories: data.categories,
      entries: entries,
    ),
  );

  Future<void> _delete(BuildContext context, Entry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('이 기록을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: kRedText),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok == true) _setEntries(removeEntry(data.entries, e.id));
  }

  void _edit(BuildContext context, Entry e) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          EntryFormScreen(data: data, onChanged: onChanged, entry: e),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final periods = selectablePeriods(data.baseDay!, today);
    final p = periods[periodIndex];
    final which = periodIndex == 0 ? '이번 달' : periodName(p, today);
    final groups = groupByDate(data.entries, p);
    final names = {for (final c in data.categories) c.id: c.name};

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 96), // 아래는 + 버튼 자리
      children: [
        PeriodHeader(
          title: '내역',
          periods: periods,
          index: periodIndex,
          onChanged: onPeriodChanged,
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              RegretSummary(
                label: '$which 후회한 지출',
                total: regretTotal(data.entries, p),
                percent: regretPercent(data.entries, data.categories, p),
              ),
              if (groups.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      '이 기간에 기록이 없어요',
                      style: TextStyle(fontSize: 14, color: kSubText),
                    ),
                  ),
                ),
              for (final MapEntry(key: day, value: entries)
                  in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 4),
                  child: Text(
                    dayLabel(day, today),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: kSubText,
                    ),
                  ),
                ),
                for (final e in entries)
                  _EntryRow(
                    entry: e,
                    category: e.type == EntryType.income
                        ? '수입'
                        : names[e.categoryId] ?? '',
                    onTap: () => _edit(context, e),
                    onDelete: () => _delete(context, e),
                    onRegret: () =>
                        _setEntries(toggleRegret(data.entries, e.id)),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 기록 한 줄: 내용 / 작게 카테고리 · 오른쪽 금액 + 후회 버튼 + 휴지통 (장표 ①)
class _EntryRow extends StatelessWidget {
  final Entry entry;
  final String category;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onRegret;

  const _EntryRow({
    required this.entry,
    required this.category,
    required this.onTap,
    required this.onDelete,
    required this.onRegret,
  });

  @override
  Widget build(BuildContext context) {
    final income = entry.type == EntryType.income;
    final memo = entry.memo;
    return InkWell(
      key: ValueKey('entry_${entry.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    memo ?? category,
                    style: const TextStyle(fontSize: 15, color: kText),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category,
                    style: const TextStyle(fontSize: 12, color: kSubText),
                  ),
                ],
              ),
            ),
            Text(
              '${income ? '+' : '-'}${formatNumber(entry.amount)}원',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: income ? kPrimary : kText,
              ),
            ),
            const SizedBox(width: 10),
            // 수입은 후회 불가 → 같은 너비만 비워서 금액 줄을 맞춘다
            income
                ? const SizedBox(width: 60)
                : _RegretButton(
                    key: ValueKey('regret_${entry.id}'),
                    on: entry.regret,
                    onTap: onRegret,
                  ),
            IconButton(
              key: ValueKey('delete_${entry.id}'),
              onPressed: onDelete,
              tooltip: '삭제',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.delete_outline, size: 22, color: kRedText),
            ),
          ],
        ),
      ),
    );
  }
}

/// 후회 버튼: 켜짐 = 보라 배경 흰 글자 '✓ 후회', 꺼짐 = 흰 배경 회색 테두리 '후회' (6-5)
class _RegretButton extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;

  const _RegretButton({super.key, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: on, // 화면 읽기 기능에는 켜짐/꺼짐을 따로 알려 준다
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 60,
          height: 44, // 누르는 영역 최소 44 (6-1)
          child: Center(
            child: Container(
              width: 58,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? kPurple : Colors.white,
                border: Border.all(
                  color: on ? kPurple : const Color(0xFFD5D8DC),
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                on ? '✓ 후회' : '후회',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                  color: on ? Colors.white : kSubText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
